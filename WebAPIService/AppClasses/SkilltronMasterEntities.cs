using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Models.Constants;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Npgsql;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.Entity;
using System.Data.Entity.Core.EntityClient;
using System.Data.Entity.Core.Metadata.Edm;
using System.Data.Entity.Core.Objects;
using System.Data.Entity.Infrastructure;
using System.Data.SqlClient;
using System.Diagnostics;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;
using Unity;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Enums;
using WebApiService.Utils;

namespace WebApiService.DbModels
{
    public partial class SkilltronMasterEntities : DbContext
    {
        public string DbPointer { get; set; }
        private static DatabaseConnectionType primaryDbConnection { get; set; } //this should get value from read setting
        private static DatabaseConnectionType dbWriteConfig { get; set; }
        private static Dictionary<Type, EntitySetBase> _mappingCache = new Dictionary<Type, EntitySetBase>();
        private static readonly object lockObject = new object();
        public ISqlFileQueryHelper sqlFileQueryHelper = UnityConfig.GetService<ISqlFileQueryHelper>();

        public SkilltronMasterEntities()
       : base(GetDBConnectionString(null, null))
        {
        }

        public SkilltronMasterEntities(string dbPointer, DatabaseConnectionType? dbType = null)
            : base(GetDBConnectionString(dbPointer, dbType))
        {
            DbPointer = dbPointer;
            SetDbConnectionTypeFromSetting(dbPointer);
            this.Database.Log = s => Debug.WriteLine(s);
        }
        private static void SetDbConnectionTypeFromSetting(string dbPointer)
        {
            var container = UnityConfig.GetConfiguredContainer();
            var configHelper = container.Resolve<IConfigHelper>();
            var databaseConfigs = configHelper.GetDBConfig(CacheKeyContants.Database_Config(), dbPointer);
            primaryDbConnection = databaseConfigs.PrimaryDatabase;
            dbWriteConfig = databaseConfigs.DatabaseWriteConfig;
        }
        private static string GetDBConnectionString(string dbPointer, DatabaseConnectionType? type = null)
        {
            if (type != null)
            {
                return type == DatabaseConnectionType.MSSQL ? GetSqlDBMasterConnectionString() : GetPostgresMasterConnectionString();
            }
            SetDbConnectionTypeFromSetting(dbPointer);
            return primaryDbConnection == DatabaseConnectionType.MSSQL ? GetSqlDBMasterConnectionString() : GetPostgresMasterConnectionString();
        }
        private static string GetSqlDBMasterConnectionString()
        {
            var connectionHelper = UnityConfig.GetService<IConnectionHelper>();
            var accessTokenHelper = UnityConfig.GetService<IAccessTokenHelper>();
            var sqlConnectionStringName = primaryDbConnection == DatabaseConnectionType.POSTGRESQL ? "PostgresMasterEntities" : "SkilltronMasterEntities";
            var clientDBConnectionString = ConfigurationManager.ConnectionStrings[sqlConnectionStringName];
            var entityConnectionBuilder = new EntityConnectionStringBuilder(clientDBConnectionString.ToString());
            var connectionStringBuilder = new SqlConnectionStringBuilder(connectionHelper.GetSkilltronMasterConnectionString(accessTokenHelper.Region));

            entityConnectionBuilder.ProviderConnectionString = connectionStringBuilder.ToString();

            return entityConnectionBuilder.ToString();

        }
        private static string GetPostgresMasterConnectionString()
        { 
            var pgConnectionStringName = primaryDbConnection == DatabaseConnectionType.MSSQL ? "SkilltronMasterEntities" : "PostgresMasterEntities";
            var clientDBConnectionString = ConfigurationManager.ConnectionStrings[pgConnectionStringName];
            var connectionHelper = UnityConfig.GetService<IConnectionHelper>();
            var accessTokenHelper = UnityConfig.GetService<IAccessTokenHelper>();
            int maxPoolSize = Convert.ToInt32(CustomConfigurationProvider.AppSettings("PostgresMaxPoolSize"));

            var connectionStringData = connectionHelper.GetPostgresMasterConnectionString(accessTokenHelper.Region);
            var entityConnectionBuilder = new EntityConnectionStringBuilder(clientDBConnectionString.ToString());
            var connectionStringBuilder = new NpgsqlConnectionStringBuilder(entityConnectionBuilder.ProviderConnectionString)
            {
                Database = connectionStringData.Database,
                Host = connectionStringData.Host,
                Password = connectionStringData.Password,
                Username = connectionStringData.UserName,
                PersistSecurityInfo = true,
                MaxPoolSize = maxPoolSize > 0 ? maxPoolSize : 100,
            };
            entityConnectionBuilder.ProviderConnectionString = connectionStringBuilder.ToString();
            return entityConnectionBuilder.ToString();
        }
        public override int SaveChanges()
        {
            Dictionary<string, List<DbEntityEntry>> keyValuePairs = new Dictionary<string, List<DbEntityEntry>>();

            if (dbWriteConfig == DatabaseConnectionType.BOTH)
                PrepareChangeTrackerList(keyValuePairs);

            int response = base.SaveChanges();

            if (keyValuePairs.Any() && dbWriteConfig == DatabaseConnectionType.BOTH)
                UpsertChangesToRelevantDB(keyValuePairs);

            return response;
        }
        /// <summary>
        /// Save changes to the postgres db
        /// </summary>
        /// <returns></returns>
        public int SaveChangesToPostgres()
        {
            return base.SaveChanges();
        }
        private void PrepareChangeTrackerList(Dictionary<string, List<DbEntityEntry>> keyValuePairs)
        {
            ChangeTracker.Entries().ToList().ForEach((a) =>
            {
                if (a.State != EntityState.Unchanged)
                {
                    Type entryEntityType = a.Entity.GetType();
                    string tableName = GetTableName(entryEntityType);
                    string key = $"{a.State}${tableName}";

                    if (!keyValuePairs.ContainsKey(key))
                    {
                        keyValuePairs[key] = new List<DbEntityEntry>();
                    }

                    keyValuePairs[key].Add(a);
                }
            });
        }
        private string GetTableName(Type type)
        {
            EntitySetBase es = GetEntitySet(type);

            return es.MetadataProperties["Name"].Value.ToString();
        }
        private void UpsertChangesToRelevantDB(Dictionary<string, List<DbEntityEntry>> changedEntries)
        {
            TaskWithContext.Run(() =>
            {
                lock (lockObject)
                {
                    var connectionType = primaryDbConnection == DatabaseConnectionType.MSSQL ? DatabaseConnectionType.POSTGRESQL : DatabaseConnectionType.MSSQL;
                    using (var sqlConnection = new SkilltronMasterEntities(DbPointer, connectionType))
                    {
                        foreach (var keyValuePair in changedEntries)
                        {
                            var key = keyValuePair.Key;
                            var entries = keyValuePair.Value;

                            foreach (var entry in entries)
                            {
                                var keyNames = key.Split('$');
                                Enum.TryParse(keyNames[0], true, out EntityState currentState);
                                Type entryEntityType = entry.Entity.GetType();
                                string tableName = GetTableName(entryEntityType);
                                tableName = $"WebApiService.DbModels.{tableName}";
                                var tableType = Type.GetType(tableName);
                                var tableObject = (IPostgreMasterDBEntity)Activator.CreateInstance(tableType);
                                if (currentState == EntityState.Added)
                                {
                                    tableObject.InsertRecordsToPostgreTable(entry.CurrentValues, sqlConnection);
                                }
                                else if (currentState == EntityState.Modified)
                                {
                                    var primaryKeyName = GetPrimaryKeyName(entryEntityType).First();
                                    var property = entryEntityType.GetProperty(primaryKeyName);
                                    var val = entry.Entity.GetPropertyValue(property.Name);
                                    tableObject.UpdateRecordsToPostgreTable(val, entry.CurrentValues, sqlConnection);
                                }
                                else if (currentState == EntityState.Deleted)
                                {
                                    //var primaryKeyName = GetPrimaryKeyName(entryEntityType).First();
                                    //var property = entryEntityType.GetProperty(primaryKeyName);
                                    //var val = entry.Value.Entity.GetPropertyValue(property.Name);
                                    //tableObject.DeleteRecordsFromPostgreTable(val, entry.Value.CurrentValues, pgSQLConnection);
                                }
                            }
                        }

                        sqlConnection.SaveChangesToPostgres();
                    }
                }
            });
        }
        private EntitySetBase GetEntitySet(Type type)
        {
            if (!_mappingCache.ContainsKey(type))
            {
                ObjectContext octx = ((IObjectContextAdapter)this).ObjectContext;

                string typeName = ObjectContext.GetObjectType(type).Name;

                var es = octx.MetadataWorkspace
                                .GetItemCollection(DataSpace.SSpace)
                                .GetItems<EntityContainer>()
                                .SelectMany(c => c.BaseEntitySets
                                                .Where(e => e.Name == typeName))
                                .FirstOrDefault();

                if (es == null)
                    throw new ArgumentException("Entity type not found in GetTableName", typeName);

                _mappingCache.Add(type, es);
            }

            return _mappingCache[type];
        }
        private List<string> GetPrimaryKeyName(Type type)
        {
            EntitySetBase es = GetEntitySet(type);
            return es.ElementType.KeyMembers.Select(member => member.Name).ToList();
        }
    }
}