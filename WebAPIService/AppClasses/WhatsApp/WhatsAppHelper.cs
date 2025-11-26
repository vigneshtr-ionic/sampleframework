using Azure.Messaging.ServiceBus;
using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data.SqlClient;
using System.Linq;
using System.Threading.Tasks;
using WebApiService.App_Start;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.Models;
using WebApiService.SQLFiles;

namespace WebApiService.AppClasses.WhatsApp
{
    public class WhatsAppHelper
    {
        public static async Task SendWhatsApp<T>(List<T> whatsAppList, WhatsAppType whatsAppType, string dbPointer, int userId = 0)
        {
            if (CheckWhatsAppEnabled(dbPointer) && CheckWhatsAppTypeEnabled(dbPointer, whatsAppType))
            {
                var eventConfig = AppHelpers.getEventConfig();

                var recCount = 0;
                while (recCount < whatsAppList.Count)
                {
                    var whatsAppListToPush = whatsAppList.Skip(recCount).Take(100).ToList();
                    recCount += whatsAppListToPush.Count;

                    var whatsAppNotificationRequest = new WhatsAppNotificationRequest<T>
                    {
                        whatsAppList = whatsAppListToPush,
                        whatsAppType = whatsAppType
                    };

                    var payload = new
                    {
                        data = whatsAppNotificationRequest,
                        task = "whatsapp-notification",
                        dbPointer = dbPointer.ToLower(),
                        region = ConfigurationManager.AppSettings["DeploymentRegion"],
                        action = "whatsapp",
                        userId = userId
                    };

                    try
                    {
                        var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.notifications", null, payload, new MessageContext(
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
                LogHelper.logInfo($"whatsAppType {whatsAppType} is not enabled", null, dbPointer);
            }
            
        }

        private static bool CheckWhatsAppEnabled(string dbPointer)
        {
            bool isEnabled;
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            isEnabled = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckWhatsAppConfigurationIsEnabledFileNmae), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries,null, dbPointer);
            });
            return isEnabled;
        }

        private static bool CheckWhatsAppTypeEnabled(string dbPointer, WhatsAppType whatsAppType)
        {
            bool isEnabled;
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            isEnabled = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckWhatAppNotificationEnabledByTypeFilename), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { whatsAppType = whatsAppType }, dbPointer);
            });
            return isEnabled;
        }
    }

}