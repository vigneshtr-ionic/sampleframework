using Azure.Messaging.ServiceBus;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Azure.Cosmos.Table;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Text.Json;
using System.Threading.Tasks;
using System.Web;

namespace WebApiService.AppClasses.Helpers
{
    public static class ServiceBusHelper
    {
        public static ServiceBusClient _client = new ServiceBusClient(CustomConfigurationProvider.AppSettings("ServiceBusConnectionString"));

        public static void SendMessage(Dictionary<string, object> payload, string topicPath, Dictionary<string, object> applicationProperties = null, ServiceBusSender clientSender = null)
        {
            if (clientSender == null)
            {
                clientSender = _client.CreateSender(topicPath);
            }

            var messagePayload = JsonConvert.SerializeObject(payload);
            ServiceBusMessage message = new ServiceBusMessage(messagePayload);

            message.ApplicationProperties.Add("DbPointer", payload["dbPointer"].ToString().ToLower());
            if (applicationProperties != null)
            {
                foreach (var keyValue in applicationProperties)
                {
                    message.ApplicationProperties.Add(keyValue);
                }
            }

            try
            {
                clientSender.SendMessageAsync(message).GetAwaiter().GetResult();
            }
            catch (Exception e)
            {
                addFailuresEntry(payload, topicPath);
                LogHelper.logError("Error on service bus queue message sender", e, payload, payload["dbPointer"].ToString());
            }
        }

        private static void addFailuresEntry(Dictionary<string, object> payload, string topicPath)
        {
            var entity = new DynamicTableEntity();
            try
            {
                entity.PartitionKey = payload["dbPointer"].ToString().ToLower();
                entity.RowKey = DateTime.UtcNow.ToString("yyyyMMddHHmmssfffffff");
                var properties = new Dictionary<string, EntityProperty>();
                properties.Add("payload", new EntityProperty(JsonConvert.SerializeObject(payload)));
                properties.Add("topicpath", new EntityProperty(topicPath));
                entity.Properties = properties;
                AzureTableStorageHelper.InsertOrMergeData(entity, "DisprzQueueFailures");
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error on Adding Queue failures", ex, entity.PartitionKey);
            }
        }
    }
}