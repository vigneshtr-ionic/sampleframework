using Azure.Messaging.ServiceBus;
using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data.SqlClient;
using System.Linq;
using System.Threading.Tasks;
using WebApiService.App_Start;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.Models;
using WebApiService.SQLFiles;

namespace WebApiService.AppClasses.SMS
{
    public static class SmsHelper
    {
        public static async Task sendSmsAsync(string dbPointer, List<dynamic> smsList, SMSType smsType, bool skipSmsTypeEnabledCheck = false, int userId = 0)
        {
            if (skipSmsTypeEnabledCheck || checkSmsTypeEnabled(dbPointer, smsType))
            {
                var eventConfig = AppHelpers.getEventConfig();
                List<List<dynamic>> chunks = AppHelpers.ListPartitionToChunks<dynamic>(smsList, 4000);
                for (int i = 0; i < chunks.Count; i++)
                {
                    var smsNotificationRequest = new SmsNotificationRequest
                    {
                        smsList = chunks[i],
                        smsType = smsType
                    };
                    var notificationToAddData = new
                    {
                        data = smsNotificationRequest,
                        task = "sms-notification",
                        dbPointer = dbPointer.ToLower(),
                        region = ConfigurationManager.AppSettings["DeploymentRegion"],
                        action = "sms",
                        userId = userId
                    };
                    try
                    {
                        var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.notifications", null, notificationToAddData, new MessageContext(
                                dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI
                            )
                        );
                        await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                    }
                    catch (Exception e)
                    {
                        LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while sending sms notification for users ", e);
                    }
                }
            }
            else
            {
                LogHelper.logInfo($"SMS Type {smsType} disabled", null, dbPointer);
            }
        }
        private static bool checkSmsTypeEnabled(string dbPointer, SMSType smsType)
        {
            bool isEnabled;
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            isEnabled = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckSmsNotificationIsEnabledByTypeFilename), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { smsType = smsType }, dbPointer);
            });
            return isEnabled;
        }
    }
}