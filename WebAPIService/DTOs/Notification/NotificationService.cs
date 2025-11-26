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
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers;
using WebApiService.DbModels;
using WebApiService.DTOs.Admin.UserDeviceNotification;
using System.Threading.Tasks;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Constants;
using System.Net.Http;
using WebApiService.Utils;
using SQLFileConstants = WebApiService.SQLFiles.SQLFileConstants;

namespace WebApiService.DTOs.Notification
{
    public class NotificationService
    {
        private static ServiceBusSender _clientSender = ServiceBusHelper._client.CreateSender("notification");
        public void Insert(string dbPointer, List<Notifications> notifications, string accessTokenString, int userId = 0)
        {
            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                TaskWithContext.Run(async () =>
                {
                    if (notifications != null && notifications.Count > 0)
                    {
                        var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                        var learnerIdsJson = JsonConvert.SerializeObject(notifications.Select(obj => obj.User_Id).ToList());
                        var languagePreferences = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserLanguagePreference), queries =>
                        {
                            return UnityConfig.GetService<IDapperHelper>().QueryList<UserPrefLanguage>(queries, new
                            {
                                learnerIds = learnerIdsJson
                            }, dbPointer).GroupBy(a => a.userPrefLang).ToList();
                        });

                        foreach (var languPref in languagePreferences)
                        {
                            var currentGroupUsers = languPref.Select(a => a.userId).ToList();
                            var currentGroupNotifications = notifications.Where(noti => currentGroupUsers.Contains(noti.User_Id)).ToList();

                            var firstNotificationData = GetNotificationData(currentGroupNotifications[0]);

                            List<List<Notifications>> chunks = AppHelpers.ListPartitionToChunks<Notifications>(currentGroupNotifications, 500);
                            for (int i = 0; i < chunks.Count; i++)
                            {
                                var userIdsToPush = chunks[i].Select(obj => obj.User_Id).ToList();
                                var request = new
                                {
                                    userIds = userIdsToPush,
                                    Notification = firstNotificationData
                                };
                                var notificationToAddData = new
                                {
                                    data = request,
                                    task = "notifications-push-for-users",
                                    dbPointer = dbPointer.ToLower(),
                                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                                    userId = userId,
                                    action = "push-for-users"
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
                                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming psuh notification for users ", e);
                                }
                            }
                        }
                    }
                });
                TaskWithContext.Run(async () =>
                {
                    var firstNotificationData = GetNotificationData(notifications[0]);
                    var userIdsToInsert = notifications.Select(obj => obj.User_Id).ToList();

                    List<List<int>> chunks = AppHelpers.ListPartitionToChunks<int>(userIdsToInsert, 25000);
                    for (int i = 0; i < chunks.Count; i++)
                    {
                        var request = new
                        {
                            userIds = chunks[i],
                            Notification = firstNotificationData
                        };
                        var notificationToAddData = new
                        {
                            data = request,
                            task = "notifications-insert-to-db",
                            dbPointer = dbPointer.ToLower(),
                            region = ConfigurationManager.AppSettings["DeploymentRegion"],
                            userId = userId,
                            action = "insert-to-db"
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
                            LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification insert to DB ", e);
                        }
                    }
                });
            }
            catch (AggregateException aggEx)
            {
                aggEx.Handle(inner =>
                {
                    LogHelper.logError("Aggregate error on InsertNotification ", inner, notifications, dbPointer);

                    return true;
                });
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error on InsertNotification ", ex, notifications, dbPointer);
            }
        }
        private Dictionary<string, object> GetNotificationData(Notifications notification)
        {
            Dictionary<string, object> notificationData = new Dictionary<string, object>();
            notificationData["userId"] = notification.User_Id;
            notificationData["entityId"] = notification.Entity_Id;
            notificationData["eventType"] = notification.Event_Type;
            notificationData["eventData"] = notification.Event_Data;
            notificationData["updatedOn"] = notification.Updated_On;
            notificationData["isDismissed"] = false;
            notificationData["dismissedOn"] = null;
            notificationData["isRead"] = false;

            return notificationData;
        }
        public static void sendPushNotification(List<string> notificationTokenIds, dynamic notificationDisplay, string accessTokenString, string dbPointer, string imageUrl = "", int userId = 0)
        {
            TaskWithContext.Run(async () =>
            {
                try
                {
                    var eventConfig = AppHelpers.getEventConfig();
                    List<List<string>> chunks = AppHelpers.ListPartitionToChunks<string>(notificationTokenIds, 500);
                    for (int i = 0; i < chunks.Count; i++)
                    {
                        var request = new
                        {
                            notificationTokenIds = chunks[i],
                            notificationDisplay = notificationDisplay,
                            imageUrl = imageUrl
                        };
                        var notificationToAddData = new
                        {
                            data = request,
                            task = "notifications-push-for-tokenids",
                            dbPointer = dbPointer.ToLower(),
                            region = ConfigurationManager.AppSettings["DeploymentRegion"],
                            userId = userId,
                            action = "push-for-tokenids"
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
                            LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming sendPushNotification", e);
                        }
                    }

                }
                catch (AggregateException aggEx)
                {
                    aggEx.Handle(inner =>
                    {
                        LogHelper.logError("Aggregate error on sendPushNotification ", inner, notificationDisplay, dbPointer);

                        return true;
                    });
                }
                catch (Exception ex)
                {
                    LogHelper.logError("error on sendPushNotification ", ex, notificationDisplay, dbPointer);
                }
            });

        }

        public static void SendPushNotifications(string dbPointer, string accessTokenString, List<Notifications> notifications, int userId = 0)
        {

            TaskWithContext.Run(async () =>
            {
                try
                {
                    if (notifications != null && notifications.Count > 0)
                    {
                        var eventConfig = AppHelpers.getEventConfig();
                        using (var Db = new Skilltron_ClientConnection(dbPointer))
                        {
                            var languagePreferenceQuery = @"CREATE TABLE #tblUserIds ( userId INT ); 
                                                INSERT INTO #tblUserIds Select value from 
                                                openjson(@learnerIds,'$') 
                                                Select User_Id as userId,
                                                ISNULL(User_Preferred_Language,'en') as userPrefLang from Users
                                                JOIN #tblUserIds on Users.User_Id = #tblUserIds.userId";

                            var userIdsJson = JsonConvert.SerializeObject(notifications.Select(obj => obj.User_Id).ToList());

                            var languagePreferences = Db.Database.Connection.Query<UserPrefLanguage>(languagePreferenceQuery, new
                            {
                                learnerIds = userIdsJson
                            }).GroupBy(a => a.userPrefLang).ToList();

                            foreach (var languPref in languagePreferences)
                            {
                                var currentGroupUsers = languPref.Select(a => a.userId).ToList();
                                var currentGroupNotifications = notifications.Where(noti => currentGroupUsers.Contains(noti.User_Id)).ToList();

                                var firstNotificationData = new NotificationService().GetNotificationData(currentGroupNotifications[0]);

                                List<List<Notifications>> chunks = AppHelpers.ListPartitionToChunks<Notifications>(currentGroupNotifications, 500);
                                for (int i = 0; i < chunks.Count; i++)
                                {
                                    var userIdsToPush = chunks[i].Select(obj => obj.User_Id).ToList();
                                    var request = new
                                    {
                                        userIds = userIdsToPush,
                                        Notification = firstNotificationData
                                    };
                                    var notificationToAddData = new
                                    {
                                        data = request,
                                        task = "notifications-push-for-users",
                                        dbPointer = dbPointer.ToLower(),
                                        region = ConfigurationManager.AppSettings["DeploymentRegion"],
                                        userId = userId,
                                        action = "push-for-users"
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
                                        LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming send push notifications", e);
                                    }
                                }
                            }
                        }
                    }
                }
                catch (AggregateException aggEx)
                {
                    aggEx.Handle(inner =>
                    {
                        LogHelper.logError("Aggregate error on SendPushNotifications ", inner, notifications, dbPointer);

                        return true;
                    });
                }
                catch (Exception ex)
                {
                    LogHelper.logError("error on SendPushNotifications ", ex, notifications, dbPointer);
                }
            });
        }

        public static async Task RemoveNotification(string dbPointer, int userId, List<int> userIds, List<int> eventTypes, int entityId, string accessTokenString)
        {
            var eventConfig = AppHelpers.getEventConfig();
            List<List<int>> chunks = AppHelpers.ListPartitionToChunks<int>(userIds, 10000);
            for (int i = 0; i < chunks.Count; i++)
            {
                var request = new
                {
                    userIds = chunks[i],
                    entityId,
                    eventTypes
                };
                var notificationToAddData = new
                {
                    data = request,
                    task = "notifications-delete-by-userids-entityid-entitytypes",
                    dbPointer = dbPointer.ToLower(),
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    action = "delete-by-entity-types-users",
                    userId = userId
                };
                try
                {
                    var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.notifications", null, notificationToAddData, new MessageContext(
                            dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.WEB_UI
                        )
                    );
                    await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                }
                catch (Exception e)
                {
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification delete by userId, entityIds and eventType", e);
                }
            }
        }

        public static async Task RemoveNotification(string dbPointer, int userId, int entityId, int eventType, string accessTokenString)
        {
            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var request = new
                {
                    userId = userId,
                    entityId = entityId,
                    eventType = eventType
                };
                var notificationToAddData = new
                {
                    data = request,
                    task = "notifications-delete-by-userid-entityid-entitytype",
                    dbPointer = dbPointer.ToLower(),
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    userId = userId,
                    action = "delete-by-userid-entityid-entitytype"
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
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification delete by userId, entityId and entityType ", e);
                }
            }
            catch (AggregateException aggEx)
            {
                aggEx.Handle(inner =>
                {
                    LogHelper.logError("Aggregate error on RemoveNotification ", inner, null, dbPointer);

                    return true;
                });
            }
            catch (Exception ex)
            {
                LogHelper.logError("error on RemoveNotification ", ex, null, dbPointer);
            }
        }

        public static async Task RemoveNotificationByIds(string dbPointer, List<string> notificationIds, string accessTokenString, int userId)
        {
            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                List<List<string>> chunks = AppHelpers.ListPartitionToChunks<string>(notificationIds, 10000);
                for (int i = 0; i < chunks.Count; i++)
                {
                    var notificationToAddData = new
                    {
                        data = chunks[i],
                        task = "notifications-delete-by-ids",
                        dbPointer = dbPointer.ToLower(),
                        region = ConfigurationManager.AppSettings["DeploymentRegion"],
                        userId = userId,
                        action = "delete-by-ids"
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
                        LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification delete by ids ", e);
                    }
                }
            }
            catch (AggregateException aggEx)
            {
                aggEx.Handle(inner =>
                {
                    LogHelper.logError("Aggregate error on RemoveNotificationByIds ", inner, null, dbPointer);

                    return true;
                });
            }
            catch (Exception ex)
            {
                LogHelper.logError("error on RemoveNotificationByIds ", ex, null, dbPointer);
            }
        }

        public static async Task RemoveNotification(string dbPointer, int userId, List<int> entityIds, int eventType, string accessTokenString)
        {
            var eventConfig = AppHelpers.getEventConfig();
            List<List<int>> chunks = AppHelpers.ListPartitionToChunks<int>(entityIds, 10000);
            for (int i = 0; i < chunks.Count; i++)
            {
                var request = new
                {
                    userId = userId,
                    entityIds = chunks[i],
                    eventType = eventType
                };
                var notificationToAddData = new
                {
                    data = request,
                    task = "notifications-delete-by-userid-entityids-entitytype",
                    dbPointer = dbPointer.ToLower(),
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    userId = userId,
                    action = "delete-by-userid-entityids-entitytype"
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
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification delete by userId, entityIds and eventType", e);
                }
            }
        }

        public static async Task RemoveNotification(string dbPointer, int userId, int entityId, List<int> eventTypes, string accessTokenString)
        {
            var eventConfig = AppHelpers.getEventConfig();
            List<List<int>> chunks = AppHelpers.ListPartitionToChunks<int>(eventTypes, 10000);
            for (int i = 0; i < chunks.Count; i++)
            {
                var request = new
                {
                    userId = userId,
                    entityId = entityId,
                    eventTypes = chunks[i]
                };
                var notificationToAddData = new
                {
                    data = request,
                    task = "notifications-delete-by-userid-entityid-eventtypes",
                    dbPointer = dbPointer.ToLower(),
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    userId = userId,
                    action = "delete-by-userid-entityid-eventtypes"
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
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification delete by userId, entityIds and eventType", e);
                }
            }
        }

        public static async Task RemoveNotification(string dbPointer, List<int> entityIds, int eventType, string accessTokenString, int userId = 0)
        {
            var eventConfig = AppHelpers.getEventConfig();
            List<List<int>> chunks = AppHelpers.ListPartitionToChunks<int>(entityIds, 10000);
            for (int i = 0; i < chunks.Count; i++)
            {
                var request = new
                {
                    entityIds = chunks[i],
                    eventType = eventType
                };
                var notificationToAddData = new
                {
                    data = request,
                    task = "notifications-delete-by-entityids-eventtype",
                    dbPointer = dbPointer.ToLower(),
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    userId = userId,
                    action = "delete-by-entityids-eventtype"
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
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification delete by entityIds and eventType", e);
                }
            }
        }
        public static async Task RemoveNotification(string dbPointer, int entityId, List<int> eventTypes, string accessTokenString, int userId = 0)
        {
            var eventConfig = AppHelpers.getEventConfig();
            List<List<int>> chunks = AppHelpers.ListPartitionToChunks<int>(eventTypes, 10000);
            for (int i = 0; i < chunks.Count; i++)
            {
                var request = new
                {
                    entityId = entityId,
                    eventTypes = chunks[0]
                };
                var notificationToAddData = new
                {
                    data = request,
                    task = "notifications-delete-by-entityid-eventtypes",
                    dbPointer = dbPointer.ToLower(),
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    userId = userId,
                    action = "delete-by-entityid-eventtypes"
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
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification delete by entityId and eventTypes", e);
                }
            }
        }

        public static async Task RemoveAllNotifications(string dbPointer, int entityId, int eventType, string accessTokenString, int userId = 0)
        {
            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var request = new
                {
                    entityId = entityId,
                    eventType = eventType
                };
                var notificationToAddData = new
                {
                    data = request,
                    task = "notifications-delete-by-entityid-eventtype",
                    dbPointer = dbPointer.ToLower(),
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    userId = userId,
                    action = "delete-by-entityid-eventtype"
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
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification delete by entityId and entityType", e);
                }
            }
            catch (AggregateException aggEx)
            {
                aggEx.Handle(inner =>
                {
                    LogHelper.logError("Aggregate error on RemoveAllNotifications ", inner, null, dbPointer);

                    return true;
                });
            }
            catch (Exception ex)
            {
                LogHelper.logError("error on RemoveAllNotifications ", ex, null, dbPointer);
            }
        }

        public static async Task RemoveAllNotificationsForUser(string dbPointer, int userId, string accessTokenString)
        {
            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var request = new
                {
                    userId = userId
                };
                var notificationToAddData = new
                {
                    data = request,
                    task = "notifications-delete-by-userid",
                    dbPointer = dbPointer.ToLower(),
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    userId = userId,
                    action = "delete-by-userid"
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
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification delete by userId", e);
                }
            }
            catch (AggregateException aggEx)
            {
                aggEx.Handle(inner =>
                {
                    LogHelper.logError("Aggregate error on RemoveAllNotificationsForUser ", inner, null, dbPointer);

                    return true;
                });
            }
            catch (Exception ex)
            {
                LogHelper.logError("error on RemoveAllNotificationsForUser ", ex, null, dbPointer);
            }
        }

        public static string DismissAllNotfication(DismissNotficationRequest dismissAllNotficationRequest)
        {
            try
            {
                WebClient webClient = new WebClient
                {
                    Headers =
                    {
                        ["Content-type"] = "application/json"
                    },
                    Encoding = Encoding.UTF8
                };

                string response = webClient.UploadString(
                                $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.DISPRZFUNCTIONSAPIURL, dismissAllNotficationRequest.dbPointer)}DeleteNotifications", "POST",
                                JsonConvert.SerializeObject(dismissAllNotficationRequest));
                dynamic responseObject = JsonConvert.DeserializeObject<dynamic>(response);

                return Convert.ToString(responseObject.invocationId);
            }
            catch (Exception ex)
            {
                LogHelper.logError("error on DismissAllNotfication ", ex, null, dismissAllNotficationRequest.dbPointer);
                return null;
            }

        }

        public static float getDeleteNotificationProgress(string dbPointer, string invocationId)
        {
            try
            {
                WebClient webClient = new WebClient
                {
                    Headers =
                    {
                        ["Content-type"] = "application/json"
                    },
                    Encoding = Encoding.UTF8
                };

                string response = webClient.DownloadString(
                            $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.DISPRZFUNCTIONSAPIURL, dbPointer)}GetProgress?invocationId={invocationId}");
                dynamic responseObject = JsonConvert.DeserializeObject<dynamic>(response);

                return responseObject.percentageCompleted;
            }
            catch (Exception ex)
            {
                LogHelper.logError("error on getDeleteNotificationProgress ", ex, null, dbPointer);
                return -1;
            }
        }



        public static NotificationsResponse<NotificationServiceModel> GetNotificationsForUser(string dbPointer, string accessTokenString, int userId, int takeCount, string continuationToken)
        {
            Dictionary<string, string> headers = new Dictionary<string, string>();
            headers.Add("Access-Token", accessTokenString);
            if (!string.IsNullOrEmpty(continuationToken))
            {
                headers.Add("continuationToken", continuationToken);
            }

            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.NOTIFICATIONSERVICEURL, dbPointer)}{NotificationConstants.NOTIFICATIONS_FOR_USER_API_URL}";
            apiUrl = apiUrl + $"/?takeCount={takeCount}&continuationToken={continuationToken}";
            NotificationsResponse<NotificationServiceModel> response = ApiHelper.makeAPIGetCall<NotificationsResponse<NotificationServiceModel>>
                (apiUrl, headers, NotificationHttpClient.NotificationClient);

            return response;
        }

        public static void UpdateNotifications(string dbPointer, string accessTokenString, NotificationServiceModel notification, int userId = 0)
        {
            TaskWithContext.Run(async () =>
            {
                try
                {
                    var eventConfig = AppHelpers.getEventConfig();

                    var notificationToAddData = new
                    {
                        data = notification,
                        task = "notifications-update",
                        dbPointer = dbPointer.ToLower(),
                        region = ConfigurationManager.AppSettings["DeploymentRegion"],
                        userId = userId,
                        action = "update"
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
                        LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming notification update notification", e);
                    }
                }
                catch (AggregateException aggEx)
                {
                    aggEx.Handle(inner =>
                    {
                        LogHelper.logError("Aggregate error on UpdateNotifications ", inner, notification, dbPointer);

                        return true;
                    });
                }
                catch (Exception ex)
                {
                    LogHelper.logError("error on UpdateNotifications ", ex, notification, dbPointer);
                }
            });
        }

        public static NotificationServiceModel GetNotification(string dbPointer, string accessTokenString, int userId, int entityId, int entityType)
        {
            Dictionary<string, string> headers = new Dictionary<string, string>();
            headers.Add("Access-Token", accessTokenString);


            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.NOTIFICATIONSERVICEURL, dbPointer)}";
            apiUrl = apiUrl + $"/user/{userId}/entities/{entityId}/entitytypes/{entityType}/notifications";
            NotificationServiceModel response = ApiHelper.makeAPIGetCall<NotificationServiceModel>(apiUrl, headers, NotificationHttpClient.NotificationClient);
            return response;
        }
        public static List<NotificationServiceModel> GetNotifications(string dbPointer, string accessTokenString, int entityId, int entityType)
        {
            Dictionary<string, string> headers = new Dictionary<string, string>();
            headers.Add("Access-Token", accessTokenString);


            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.NOTIFICATIONSERVICEURL, dbPointer)}{NotificationConstants.NOTIFICATIONS_API_URL}";
            apiUrl = apiUrl + $"?entityId={entityId}&entityType={entityType}";
            List<NotificationServiceModel> response = ApiHelper.makeAPIGetCall<List<NotificationServiceModel>>(apiUrl, headers, NotificationHttpClient.NotificationClient);
            return response;
        }
    }
}