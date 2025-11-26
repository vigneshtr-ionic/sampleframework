using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Azure.Cosmos.Table;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Threading.Tasks;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Helpers
{
    public static class AzureTableStorageHelper
    {
        static CloudStorageAccount storageAccount;
        static CloudTableClient tableClient;
        static CloudTable tableSkilltronDbUpdates;
        static CloudTable tableDisprzOrders;
        static CloudTable tableQueueFailures;

        public static async Task InsertOrMergeData(DynamicTableEntity data, string tableName)
        {
            try
            {
                TableOperation insertOrMergeOperation = TableOperation.InsertOrMerge(data);
                TableResult result = await GetTable(tableName).ExecuteAsync(insertOrMergeOperation);
            }
            catch(Exception ex)
            {
                LogHelper.logError("Error on InsertOrMergeData in AzureTableStorageHelper.", ex, new { data = data, tableName = tableName });
            }
        }
        public static List<DynamicTableEntity> QueryList(string tableName, TableQuery tableQuery)
        {
            CloudTable table = GetTable(tableName);
            return table.ExecuteQuery(tableQuery).ToList();
        }
        public static DynamicTableEntity Query(string tableName, TableQuery tableQuery)
        {
            CloudTable table = GetTable(tableName);
            return table.ExecuteQuery(tableQuery).FirstOrDefault();
        }
        public static async Task AddDbLogs(List<CustomDynamicTableEntity> entities)
        {
            foreach (var customEntity in entities)
            {
                try
                {
                    var entity = new DynamicTableEntity();
                    entity.PartitionKey = customEntity.PartitionKey;
                    entity.RowKey = DateTime.UtcNow.ToString("yyyyMMddHHmmssfffffff");

                    IDictionary<string, EntityProperty> properties = new Dictionary<string, EntityProperty>();
                    foreach(var prop in customEntity.Properties)
                    {
                        properties.Add(prop.Key, EntityProperty.CreateEntityPropertyFromObject(prop.Value));
                    }
                    entity.Properties = properties;
                    await InsertOrMergeData(entity, "SkilltronDBUpdates");
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Error on AddDbLog", ex, customEntity.PartitionKey);
                }
            }
        }
        private static CloudTable GetTable(string tableName)
        {
            CloudTable table = null;
            switch (tableName.ToLower())
            {
                case "skilltrondbupdates":
                    if (tableSkilltronDbUpdates == null)
                    {
                        tableSkilltronDbUpdates = GetTableClient().GetTableReference(tableName);
                    }

                    table = tableSkilltronDbUpdates;
                    break;
                case "disprzorders":
                    if (tableDisprzOrders == null)
                    {
                        tableDisprzOrders = GetTableClient().GetTableReference(tableName);
                    }

                    table = tableDisprzOrders;
                    break;
                case "disprzqueuefailures":
                    if (tableQueueFailures == null)
                    {
                        tableQueueFailures = GetTableClient().GetTableReference(tableName);
                    }

                    table = tableQueueFailures;
                    break;
            }
            return table;            
        }
        private static CloudTableClient GetTableClient()
        {
            if(tableClient == null)
            {
                tableClient = CreateStorageAccountFromConnectionString().CreateCloudTableClient(new TableClientConfiguration());
            }

            return tableClient;
        }
        private static CloudStorageAccount CreateStorageAccountFromConnectionString()
        {
            if (storageAccount == null)
            {
                try
                {
                    storageAccount = CloudStorageAccount.Parse(CustomConfigurationProvider.AppSettings("DBLogStorageConnectionString"));
                }
                catch (FormatException fEx)
                {
                    LogHelper.logError("Invalid storage account information provided.", fEx);
                    throw;
                }
                catch (ArgumentException aEx)
                {
                    LogHelper.logError("Invalid storage account information provided.", aEx);
                    throw;
                }
            }

            return storageAccount;
        }
    }
}