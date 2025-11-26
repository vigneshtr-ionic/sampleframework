using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Models.Constants;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Azure.Cosmos.Table;
using Microsoft.Practices.EnterpriseLibrary.TransientFaultHandling;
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
using System.Web;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Common;
using WebApiService.Utils;
using AccessToken = WebApiService.AppClasses.Authentication.AccessToken;
using ApiAccessModerator = WebApiService.AppClasses.ApiAccess.ApiAccessModerator;
using CryptoHelper = WebApiService.AppClasses.Helpers.CryptoHelper;

namespace WebApiService.DbModels
{
    public partial class Skilltron_ClientConnection : DbContext
    {
        public string DbPointer { get; set; }
        private static DatabaseConnectionType primaryDbConnection { get; set; } //this should get value from read setting
        private static DatabaseConnectionType dbWriteConfig { get; set; }
        private static Dictionary<Type, EntitySetBase> _mappingCache = new Dictionary<Type, EntitySetBase>();
        private static readonly object lockObject = new object();

        public Skilltron_ClientConnection(string dbPointer, bool useReadReplica = false, DatabaseConnectionType? dbType = DatabaseConnectionType.MSSQL)
               : base(getClientDBConnectionString(dbPointer, useReadReplica, dbType))
        {
            DbPointer = dbPointer;
            SetDbConnectionTypeFromSetting(dbPointer);
#if DEBUG
            this.Database.Log = s => Debug.WriteLine(s);
#endif
            ((IObjectContextAdapter)this).ObjectContext.CommandTimeout = 120;
            if (dbType == DatabaseConnectionType.MSSQL)
            {
              
                RetryPolicy policy = new RetryPolicy<SqlDatabaseTransientErrorDetectionStrategy>(10, TimeSpan.FromSeconds(5), TimeSpan.FromSeconds(2));
                policy.Retrying += (sender, e) => logSQLConnectionRetry(sender, e, dbPointer); ;

                policy.ExecuteAction(() =>
                {
                    var connection = (SqlConnection)(this.Database.Connection);
                    try
                    {
                        connection.Open();
                        new SqlCommand("declare @i int", connection).ExecuteNonQuery();
                        connection.Close();
                    }
                    catch (Exception ex)
                    {
                        connection.Close();
                        LogHelper.logError($"Error happened during DB transient check", ex, dbPointer);
                        throw ex;
                    }
                });
            }
        }
        private static void SetDbConnectionTypeFromSetting(string dbPointer)
        {
            var configHelper = UnityConfig.GetService<IConfigHelper>();
            var databaseConfigs = configHelper.GetDBConfig(CacheKeyContants.Database_Config(), dbPointer);
            primaryDbConnection = databaseConfigs.PrimaryDatabase;
            dbWriteConfig = databaseConfigs.DatabaseWriteConfig;
        }
        private void logSQLConnectionRetry(object sender, RetryingEventArgs e, string dbPointer)
        {
            LogHelper.logInfo($"Retry happened for Transient DB call. Count {e.CurrentRetryCount}", null, dbPointer);
        }
        public static string getClientDBConnectionString(string dbPointer, bool useReadReplica = false, DatabaseConnectionType? type = null)
        {
            if (type != null)
            {
                return type == DatabaseConnectionType.MSSQL ? GetSqlDBConnectionString(dbPointer, useReadReplica) : GetPostgresConnectionString(dbPointer);
            }
            SetDbConnectionTypeFromSetting(dbPointer);
            return primaryDbConnection == DatabaseConnectionType.MSSQL ? GetSqlDBConnectionString(dbPointer, useReadReplica) : GetPostgresConnectionString(dbPointer);
        }


        private static string GetSqlDBConnectionString(string dbPointer, bool useReadReplica = false)
        {
            var connectionHelper = UnityConfig.GetService<IConnectionHelper>();
            var sqlConnectionStringName = primaryDbConnection == DatabaseConnectionType.POSTGRESQL ? "Skilltron_ClientConnection_both" : "Skilltron_ClientConnection";
            var clientDBConnectionString = ConfigurationManager.ConnectionStrings[sqlConnectionStringName];
            var entityConnectionBuilder = new EntityConnectionStringBuilder(clientDBConnectionString.ToString());
            var connectionStringBuilder = new SqlConnectionStringBuilder(connectionHelper.GetConnectionString(dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"]));


            entityConnectionBuilder.ProviderConnectionString = connectionStringBuilder.ToString();

            return entityConnectionBuilder.ToString();
        }

        private static string GetPostgresConnectionString(string dbPointer)
        {
            //var primaryDbConnection = DBType.MSSQL;
            // if primary database connected to MSSql then Postgres db should send identity values from SQL 
            var pgConnectionStringName = primaryDbConnection == DatabaseConnectionType.MSSQL ? "Postgres_ClientConnection_both" : "Postgres_ClientConnection";
            var clientDBConnectionString = ConfigurationManager.ConnectionStrings[pgConnectionStringName];
            var connectionHelper = UnityConfig.GetService<IConnectionHelper>();
            var connectionStringData = connectionHelper.GetPostgreDbConnectionString(dbPointer);
            var entityConnectionBuilder = new EntityConnectionStringBuilder(clientDBConnectionString.ToString());
            int maxPoolSize = Convert.ToInt32(CustomConfigurationProvider.AppSettings("PostgresMaxPoolSize"));
            var connectionStringBuilder = new NpgsqlConnectionStringBuilder(entityConnectionBuilder.ProviderConnectionString)
            {
                Database = connectionStringData.Database,
                Host = connectionStringData.Host,
                Password = connectionStringData.Password,
                Username = connectionStringData.UserName,
                PersistSecurityInfo = true,
                MaxPoolSize = maxPoolSize > 0 ? maxPoolSize : 100
            };
            entityConnectionBuilder.ProviderConnectionString = connectionStringBuilder.ToString();
            return entityConnectionBuilder.ToString();
        }

        public override int SaveChanges()
        {
            var changedEntries = ChangeTracker.Entries();
            var deletedEntries = changedEntries.Where(e => e.State == EntityState.Deleted);

            if (primaryDbConnection == DatabaseConnectionType.MSSQL)
            {
                foreach (var entry in deletedEntries)
                {
                    Type entryEntityType = entry.Entity.GetType();
                    string tableName = GetTableName(entryEntityType);
                    tableName = $"WebApiService.DbModels.{tableName}";

                    var tableType = Type.GetType(tableName);
                    var tableObject = (IDbEntity)Activator.CreateInstance(tableType);
                    tableObject.pushDeletionRecordintoCloneTable(entry.OriginalValues, this);
                }
            }

            if (dbWriteConfig == DatabaseConnectionType.POSTGRESQL)
                AddTenantId(changedEntries);

            List<DynamicTableEntity> entities = GetDbLogData();

            // Dictionary to store changed entries
            Dictionary<string, List<DbEntityEntry>> keyValuePairs = new Dictionary<string, List<DbEntityEntry>>();

            // Prepare the list of changed entries
            if (dbWriteConfig == DatabaseConnectionType.BOTH)
                PrepareChangeTrackerList(keyValuePairs);

            int response = base.SaveChanges();

            // Upsert changes to relevant DB
            if (keyValuePairs.Any() && dbWriteConfig == DatabaseConnectionType.BOTH)
                UpsertChangesToSecondaryDB(keyValuePairs);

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
        private void UpsertChangesToSecondaryDB(Dictionary<string, List<DbEntityEntry>> changedEntries)
        {
            var changesInfo = new Dictionary<string, List<DbPropertyChangeInfo>>();
            TaskWithContext.Run(async () =>
            {
                try
                {
                    lock (lockObject)
                    {
                        var connectionType = primaryDbConnection == DatabaseConnectionType.MSSQL ? DatabaseConnectionType.POSTGRESQL : DatabaseConnectionType.MSSQL;
                        using (var sqlConnection = new Skilltron_ClientConnection(DbPointer, false, connectionType))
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
                                    var tableObject = (ISecondaryDbEntity)Activator.CreateInstance(tableType);

                                    // Storing current values to dictionary
                                    var changeInfoList = new List<DbPropertyChangeInfo>();
                                    var propertyValues = entry.CurrentValues;
                                    var propertyNames = propertyValues.PropertyNames.ToList();
                                    var propertyValueDictionary = propertyNames.ToDictionary(name => name, name => propertyValues.GetValue<object>(name));
                                    changeInfoList.Add(new DbPropertyChangeInfo { CurrentState = currentState, EntryEntityType = entryEntityType, PropertyValues = propertyValueDictionary });
                                    changesInfo[key] = changeInfoList;

                                    if (currentState == EntityState.Added)
                                    {
                                        tableObject.InsertRecordsToSecondaryDbTable(entry.CurrentValues, sqlConnection);
                                    }
                                    else if (currentState == EntityState.Modified)
                                    {
                                        var primaryKeyName = GetPrimaryKeyName(entryEntityType).First();
                                        var property = entryEntityType.GetProperty(primaryKeyName);
                                        var val = entry.Entity.GetPropertyValue(property.Name);
                                        tableObject.UpdateRecordsToSecondaryDbTable(val, entry.CurrentValues, sqlConnection);
                                    }
                                    else if (currentState == EntityState.Deleted)
                                    {
                                        var primaryKeyName = GetPrimaryKeyName(entryEntityType).First();
                                        var property = entryEntityType.GetProperty(primaryKeyName);
                                        var val = entry.Entity.GetPropertyValue(property.Name);
                                        tableObject.DeleteRecordsFromSecondaryDbTable(val, entry.CurrentValues, sqlConnection);
                                    }
                                }
                            }
                            sqlConnection.SaveChangesToPostgres();
                        }
                    }
                }
                catch (Exception ex)
                {
                    var eventsHelper = UnityConfig.GetService<IEventsHelper>();
                    var data = new
                    {
                        DbPointer,
                        primaryDbConnection,
                        dbWriteConfig,
                        changesInfo,
                        ex
                    };
                    await eventsHelper.AddMessageAsync(data, "com.skilltronapi.entityframework.sqlexecution.retry", null, null);
                }
            });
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
        private void AddTenantId(IEnumerable<DbEntityEntry> entries)
        {
            foreach (var entry in entries.Where(e => e.State == EntityState.Added))
            {
                var entityType = entry.Entity.GetType();
                var tenantIdProperty = entityType.GetProperty("Tenant_Id");
                tenantIdProperty?.SetValue(entry.Entity, DbPointer.ToLower());
            }
        }

        private List<DynamicTableEntity> GetDbLogData()
        {
            AccessToken accessToken = null;
            string dbPointer = string.Empty;
            try
            {

                if (HttpContext.Current != null)
                {
                    var accesstokenString = AccessHelper.getAccessTokenString(HttpContext.Current.Request);
                    // Checking for accesstokenString not null or empty. Also checking for not "null" since this comes as "null" sometimes.
                    if (!string.IsNullOrEmpty(accesstokenString) && accesstokenString != "null")
                    {
                        try
                        {
                            accessToken = CryptoHelper.Decrpt<AccessToken>(accesstokenString);
                            if(accessToken != null)
                            {
                                dbPointer = accessToken?.dbPointer;
                            }
                            
                        }
                        catch (Exception ex)
                        {
                            LogHelper.logError($"Error on parsing accesstokenString in GetDbLogData", ex, new { accesstokenString = accesstokenString });
                        }
                    }
                    else
                    {
                        var headerValues = HttpContext.Current.Request.Headers.GetValues("Learntron-Api-Token");
                        if (headerValues != null)
                        {
                            var headerValueList = headerValues as IList<string> ?? headerValues.ToList();
                            var apiAccessToken = headerValueList.First();
                            if (ApiAccessModerator.isApiAccessTokenValid(apiAccessToken))
                            {
                                dbPointer = ApiAccessModerator.getDBPointerFromApiKeyOrToken(apiAccessToken);
                            }
                        }
                    }
                }

                var changedEntries = ChangeTracker.Entries();
                // dbPointer is assigned in the above logic. Should not perform the insert if the dbPointer is empty from the above result.
                // This should not log for Amazon instance, due to the volume and the usage pattern
                if (changedEntries != null && (!string.IsNullOrEmpty(dbPointer) && (dbPointer.ToLower() != "amazon" && dbPointer.ToLower() != "amazonamflex" && dbPointer.ToLower() != "amazonamxl" && dbPointer.ToLower() != "amazonindia2022")))
                {
                    List<DynamicTableEntity> entities = new List<DynamicTableEntity>();

                    foreach (var entry in changedEntries)
                    {
                        if (entry.State == EntityState.Added || entry.State == EntityState.Modified || entry.State == EntityState.Deleted)
                        {
                            IDictionary<string, EntityProperty> properties = new Dictionary<string, EntityProperty>();

                            Type entryEntityType = entry.Entity.GetType();
                            string tableName = GetTableName(entryEntityType);

                            properties.Add("TableName", new EntityProperty(tableName));
                            properties.Add("Operation", new EntityProperty(entry.State.ToString()));

                            if (accessToken != null)
                            {
                                properties.Add("UserId", new EntityProperty(accessToken.userId));
                                properties.Add("SessionIdentifier", new EntityProperty(accessToken.uniqueId));
                            }


                            if (entry.State == EntityState.Added || entry.State == EntityState.Modified)
                            {
                                var currentValues = entry.CurrentValues;
                                if (currentValues != null)
                                {
                                    foreach (var propertyName in currentValues.PropertyNames)
                                    {
                                        string columnName = entry.State == EntityState.Added ? propertyName : $"{propertyName}_CurrentValue";
                                        if (propertyName != "Global_Row_Id")
                                        {
                                            properties.Add(columnName, EntityProperty.CreateEntityPropertyFromObject(currentValues[propertyName]));
                                        }
                                    }
                                }
                            }


                            if (entry.State == EntityState.Modified || entry.State == EntityState.Deleted)
                            {
                                var originalValues = entry.OriginalValues;
                                if (originalValues != null)
                                {
                                    foreach (var propertyName in originalValues.PropertyNames)
                                    {
                                        string columnName = entry.State == EntityState.Deleted ? propertyName : $"{propertyName}_OriginalValue";
                                        if (propertyName != "Global_Row_Id")
                                        {
                                            properties.Add(columnName, EntityProperty.CreateEntityPropertyFromObject(originalValues[propertyName]));
                                        }
                                    }
                                }
                            }

                            if (!string.IsNullOrEmpty(dbPointer))
                            {
                                var entity = new DynamicTableEntity();
                                entity.PartitionKey = $"{dbPointer.ToLower()}";
                                entity.Properties = properties;
                                entities.Add(entity);
                            }
                        }
                    }
                    return entities;
                }

            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error on GetDbLogData", ex, dbPointer);
            }

            return null;
        }

        private void AddDbLog(DynamicTableEntity entity)
        {
            try
            {
                AzureTableStorageHelper.InsertOrMergeData(entity, "SkilltronDBUpdates");
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error on AddDbLog", ex, entity.PartitionKey);
            }
        }

        private string GetTableName(Type type)
        {
            EntitySetBase es = GetEntitySet(type);

            return es.MetadataProperties["Name"].Value.ToString();
        }

        private List<string> GetPrimaryKeyName(Type type)
        {
            EntitySetBase es = GetEntitySet(type);
            return es.ElementType.KeyMembers.Select(member => member.Name).ToList();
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

        #region Restricted Admin functions

        private IQueryable<int> getAllowedUserIdsForAdminAccess(int adminUserId)
        {
            var restrictionsByFieldId = this.Admin_User_Data_Access_Restrictions
                .Where(r => r.Admin_User_Id == adminUserId)
                .GroupBy(r => r.Field_Id)
                .Select(entry => new AllowedFieldListItemIds
                {
                    fieldId = entry.Key,
                    listItemIds = entry.Select(value => value.List_Item_Id).ToList()
                })
                .ToList();

            IQueryable<int> allowedUserIds = null;
            if (restrictionsByFieldId.Any())
            {
                var userMetaDataRecords = this.User_Meta_Data.AsQueryable();
                restrictionsByFieldId.ForEach(fieldIdRestriction =>
                {
                    var listItemIdStrings = fieldIdRestriction.listItemIds.Select(l => l.ToString()).ToList();
                    var filteredUserMetaUserIds = userMetaDataRecords.Where(rec => rec.Field_Id == fieldIdRestriction.fieldId &&
                                                                           listItemIdStrings.Contains(rec.Field_Value)).Select(rec => rec.User_Id).Distinct();
                    if (allowedUserIds == null)
                    {
                        allowedUserIds = filteredUserMetaUserIds;
                    }
                    else
                    {
                        allowedUserIds = allowedUserIds.Intersect(filteredUserMetaUserIds).AsQueryable();
                    }

                });
            }

            return allowedUserIds;
        }

        private IQueryable<int> getDeletedAllowedUserIdsForAdminAccess(int adminUserId)
        {
            var restrictionsByFieldId = this.Admin_User_Data_Access_Restrictions
                .Where(r => r.Admin_User_Id == adminUserId)
                .GroupBy(r => r.Field_Id)
                .Select(entry => new AllowedFieldListItemIds
                {
                    fieldId = entry.Key,
                    listItemIds = entry.Select(value => value.List_Item_Id).ToList()
                })
                .ToList();

            IQueryable<int> allowedUserIds = null;
            if (restrictionsByFieldId.Any())
            {
                var userMetaDataRecords = this.User_Meta_Data_DELETED.AsQueryable();
                restrictionsByFieldId.ForEach(fieldIdRestriction =>
                {
                    var listItemIdStrings = fieldIdRestriction.listItemIds.Select(l => l.ToString()).ToList();
                    var filteredUserMetaUserIds = userMetaDataRecords.Where(rec => rec.Field_Id == fieldIdRestriction.fieldId &&
                                                                           listItemIdStrings.Contains(rec.Field_Value)).Select(rec => rec.User_Id).Distinct();
                    if (allowedUserIds == null)
                    {
                        allowedUserIds = filteredUserMetaUserIds;
                    }
                    else
                    {
                        allowedUserIds = allowedUserIds.Intersect(filteredUserMetaUserIds).AsQueryable();
                    }

                });
            }

            return allowedUserIds;
        }
        public List<int> getAdminRestrictedUserIds(int adminUserId)
        {
            var userIds = this.getAllowedUserIdsForAdminAccess(adminUserId);
            var userIdslist = userIds != null ? userIds.Select(uId => uId).ToList() : null;
            return userIdslist;
        }

        public IQueryable<Users> getAdminRestrictedUsers(int adminUserId)
        {
            var userIds = this.getAllowedUserIdsForAdminAccess(adminUserId);
            var toReturn = userIds != null ? Users.Where(session => userIds.Contains(session.User_Id)) : Users;
            return toReturn;
        }

        public IQueryable<User_Restricted_Devices> getAdminRestrictedUserDevices(int adminUserId)
        {
            var userIds = this.getAllowedUserIdsForAdminAccess(adminUserId);
            var toReturn = userIds != null ? User_Restricted_Devices.Where(users => userIds.Contains(users.User_Id)) : User_Restricted_Devices;
            return toReturn;
        }

        public IQueryable<User_Sessions> getAdminRestrictedUserSessions(int adminUserId)
        {
            var userIds = this.getAllowedUserIdsForAdminAccess(adminUserId);
            var toReturn = userIds != null ? User_Sessions.Where(session => userIds.Contains(session.User_Id)) : User_Sessions;
            return toReturn;
        }

        public IQueryable<User_Sessions_DELETED> getAdminRestrictedDeletedUserSessions(int adminUserId)
        {
            var userIds = this.getDeletedAllowedUserIdsForAdminAccess(adminUserId);
            var toReturn = userIds != null ? User_Sessions_DELETED.Where(session => userIds.Contains(session.User_Id)) : User_Sessions_DELETED;
            return toReturn;
        }

        public IQueryable<Module_Audiences> getAdminRestrictedModuleAudiences(int adminUserId)
        {
            var userIds = this.getAllowedUserIdsForAdminAccess(adminUserId);
            var toReturn = userIds != null ? Module_Audiences.Where(session => userIds.Contains(session.User_Id)) : Module_Audiences;
            return toReturn;
        }

        public IQueryable<Skill_Users_Mapping> getAdminRestrictedSkillUsersMapping(int adminUserId)
        {
            var userIds = this.getAllowedUserIdsForAdminAccess(adminUserId);
            var toReturn = userIds != null ? Skill_Users_Mapping.Where(session => userIds.Contains(session.User_Id)) : Skill_Users_Mapping;
            return toReturn;
        }

        public IQueryable<Skill_Users_Mapping> getAdminRestrictedSkillUsersMappingInclusive(int adminUserId)
        {
            var userIds = this.getAllowedUserIdsForAdminAccess(adminUserId);
            var toReturn = userIds != null ? Skill_Users_Mapping.Where(session => userIds.Contains(session.User_Id) || adminUserId == session.User_Id) : Skill_Users_Mapping;
            return toReturn;
        }

        public IQueryable<Learner_Activity_Analytics> getAdminRestrictedLearnerActivityAnalytics(int adminUserId)
        {
            var userIds = this.getAllowedUserIdsForAdminAccess(adminUserId);
            var toReturn = userIds != null ? Learner_Activity_Analytics.Where(session => userIds.Contains(session.User_Id)) : Learner_Activity_Analytics;
            return toReturn;
        }

        #endregion

        public IQueryable<Users> getActiveUsers()
        {
            var allowedStatus = new int[] { (int)UserStatus.ACTIVE, (int)UserStatus.LOCKED };
            return this.Users.Where(user => allowedStatus.Contains(user.User_Status));
        }

        #region Skill Master Level Functions
        /// <summary>
        /// Method to get all reportees
        /// </summary>
        /// <param name="managerId"></param>
        /// <param name="managerTypeId"></param>
        /// <returns></returns>
        public IQueryable<Users> GetAllReporteesByManagerTypeId(int managerId, int managerTypeId = 0)
        {
            return (from manager in User_Managers
                where manager.Manager_Id == managerId
                    && ( manager.Manager_Type_Id == 0 || manager.Manager_Type_Id == managerTypeId )
                select manager.Users1).Distinct();
        }
        #endregion

        //public IQueryable<Modules> getSkillModulesForSkillMaster(int skillMasterUserId, int skillId)
        //{
        //    var skillPermissions = (from permission in this.User_Roles
        //                            join skillUser in this.Skill_Users_Mapping on permission.User_Role_Name equals skillUser.Skill_User_Role_Name
        //                            where skillUser.Skill_ID == skillId && 
        //                            skillUser.User_Id == skillMasterUserId && 
        //                            skillUser.User_Context_Id == (int) UserContexts.SKILLMASTER
        //                            select permission.User_Role_Permission_Id).Distinct().ToList();

        //    var moduleIdsAsLearnerInSkill = (from moduleAudience in this.Module_Audiences
        //                                     where moduleAudience.User_Id == skillMasterUserId &&
        //                                     moduleAudience.Modules.Skill_ID == skillId
        //                                     select moduleAudience.Module_ID); // trainer can be a learner on the skill and assigned some modules

        //    // Get the Skill's modules which skillMasterUserId is not assigned
        //    var allModulesInSkill = this.Modules.Where(m => m.Skill_ID == skillId && !moduleIdsAsLearnerInSkill.Contains(m.Module_ID));

        //    var allSelfPacedModules = allModulesInSkill.Where(m => m.Module_Type == (int)ModuleTypes.SELFPACED);
        //    IEnumerable<Modules> selfPacedModulesSet = Enumerable.Empty<Modules>();
        //    if (skillPermissions.Contains((int)SkillLevelPermissionTypes.VIEW_SELFPACED_MODULES))
        //    {
        //        // We need all SP modules for users with VIEW Permission
        //        selfPacedModulesSet = selfPacedModulesSet.Concat(allSelfPacedModules);
        //    } else
        //    {                
        //        if (skillPermissions.Contains((int)SkillLevelPermissionTypes.ADD_SELFPACED_MODULES))
        //        {
        //            var spModulesToEdit = allSelfPacedModules.Where(m => m.Module_Author == skillMasterUserId || !this.Module_Trainers_View.Any(
        //                moderator => moderator.Trainer_Type == "privateauthor" &&
        //                moderator.Module_Id == m.Module_ID));
        //            selfPacedModulesSet = selfPacedModulesSet.Concat(spModulesToEdit);
        //        }
        //    }
        //    allSelfPacedModules = selfPacedModulesSet.AsQueryable();

        //    var allMoocModules = allModulesInSkill.Where(m => m.Module_Type == (int)ModuleTypes.MOOC);
        //    IEnumerable<Modules> moocModulesSet = Enumerable.Empty<Modules>();
        //    if (skillPermissions.Contains((int)SkillLevelPermissionTypes.VIEW_MOOC_MODULES))
        //    {
        //        // We need all MOOC modules for users with VIEW Permission
        //        moocModulesSet = moocModulesSet.Concat(allMoocModules);
        //    }
        //    else
        //    {                
        //        if (skillPermissions.Contains((int)SkillLevelPermissionTypes.ADD_MOOC_MODULES))
        //        {
        //            var moocModulesToEdit = allMoocModules.Where(m => m.Module_Author == skillMasterUserId || !this.Module_Trainers_View.Any(
        //                moderator => moderator.Trainer_Type == "privateauthor" &&
        //                moderator.Module_Id == m.Module_ID));
        //            moocModulesSet = moocModulesSet.Concat(moocModulesToEdit);
        //        }                
        //    }
        //    allMoocModules = moocModulesSet.AsQueryable();

        //    var allLiveModules = allModulesInSkill.Where(m => m.Module_Type == (int)ModuleTypes.LIVE);
        //    IEnumerable<Modules> liveModulesSet = Enumerable.Empty<Modules>();
        //    if (skillPermissions.Contains((int)SkillLevelPermissionTypes.VIEW_LIVE_MODULES))
        //    {
        //        // We need all LIVE modules for users with VIEW Permission
        //        liveModulesSet = liveModulesSet.Concat(allLiveModules);
        //    }
        //    else
        //    {
        //        if (skillPermissions.Contains((int)SkillLevelPermissionTypes.SCHEDULE_LIVE_MODULES))
        //        {
        //            var liveModulesToEdit = allLiveModules.Where(m => m.Module_Author == skillMasterUserId || !this.Module_Trainers_View.Any(
        //                moderator => moderator.Trainer_Type == "privateauthor" &&
        //                moderator.Module_Id == m.Module_ID));
        //            liveModulesSet = liveModulesSet.Concat(liveModulesToEdit);
        //        }
        //        if (skillPermissions.Contains((int)SkillLevelPermissionTypes.DELIVER_LIVE_MODULES))
        //        {
        //            // what modules can skillMasterUserId deliver
        //            var modulesToDeliver = allLiveModules.Where(m => this.Module_Trainers_View.Any(
        //                presenter => presenter.Trainer_Type == "presenter" && 
        //                presenter.Module_Id == m.Module_ID && 
        //                presenter.Trainer_Id == skillMasterUserId));
        //            liveModulesSet = liveModulesSet.Concat(modulesToDeliver);
        //        }
        //        if (skillPermissions.Contains((int)SkillLevelPermissionTypes.MODERATE_LIVE_MODULES))
        //        {
        //            // what modules can skillMasterUserId moderate
        //            var modulesToModerate = allLiveModules.Where(m => this.Module_Trainers_View.Any(
        //                moderator => moderator.Trainer_Type == "moderator" &&
        //                moderator.Module_Id == m.Module_ID &&
        //                moderator.Trainer_Id == skillMasterUserId));
        //            liveModulesSet = liveModulesSet.Concat(modulesToModerate);
        //        }
        //    }
        //    allLiveModules = liveModulesSet.AsQueryable();

        //    var allClassroomModules = allModulesInSkill.Where(m => m.Module_Type == (int)ModuleTypes.CLASSROOM);
        //    IEnumerable<Modules> classroomModulesSet = Enumerable.Empty<Modules>();
        //    if (skillPermissions.Contains((int)SkillLevelPermissionTypes.VIEW_CLASSROOM_MODULES))
        //    {
        //        // Do Nothing
        //        classroomModulesSet = classroomModulesSet.Concat(allClassroomModules);
        //    }
        //    else
        //    {
        //        if (skillPermissions.Contains((int)SkillLevelPermissionTypes.ADD_CLASSROOM_MODULES))
        //        {
        //            var classroomModulesToEdit = allClassroomModules.Where(m => m.Module_Author == skillMasterUserId || !this.Module_Trainers_View.Any(
        //                moderator => moderator.Trainer_Type == "privateauthor" &&
        //                moderator.Module_Id == m.Module_ID));
        //            classroomModulesSet = classroomModulesSet.Concat(classroomModulesToEdit);
        //        }
        //        if (skillPermissions.Contains((int)SkillLevelPermissionTypes.DELIVER_CLASSROOM_MODULES))
        //        {
        //            // what modules can skillMasterUserId deliver
        //            var modulesToDeliver = allClassroomModules.Where(m => m.Module_Batch_Instructors.Any(batch => batch.Instructor_User_Id == skillMasterUserId));
        //            classroomModulesSet = classroomModulesSet.Concat(modulesToDeliver);
        //        }
        //    }
        //    allClassroomModules = classroomModulesSet.AsQueryable();


        //    return allSelfPacedModules.Concat(allMoocModules).Concat(allLiveModules).Concat(allClassroomModules);
        //}

    }
}