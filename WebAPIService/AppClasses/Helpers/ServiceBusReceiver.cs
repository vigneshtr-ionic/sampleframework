using System;
using System.Threading.Tasks;
using DisprzEventCore.Models;
using Azure.Messaging.ServiceBus;
using System.Collections.Generic;
using WebApiService.DTOs.Common;
using Newtonsoft.Json;
using DisprzEventCore.Utils;
using WebApiService.DTOs.Corporate;
using System.Diagnostics;
using WebApiService.AppClasses.Helpers.Activity;
using WebApiService.AppClasses.Authentication;
using WebApiService.DTOs;
using WebApiService.App_Start;
using DisprzCoreLibrary.NetFramework.Installer;
using WebApiService.DbModels;
using Microsoft.ApplicationInsights;
using Microsoft.ApplicationInsights.DataContracts;
using System.Linq;
using WebApiService.AppClasses.Constants;
using DisprzCommonLibrary.Dapper.Interface;
using WebApiService.SQLFiles;

namespace WebApiService.AppClasses.Helpers
{
    /// <summary>
    /// configuring the service bus listener connection along with the processor options
    /// </summary>
    public class ServiceBusReceiver
    {
        public void ReceiveTopicEvents()
        {
            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var serviceBusDetails = eventConfig.ServiceBusDetails;
                List<ServiceBusTopicDetail> serviceBusTopicDetails = new List<ServiceBusTopicDetail>();
                foreach (ServiceBusDetails serviceBusDetail in serviceBusDetails)
                {
                    string connectionString = serviceBusDetail.ConnectionString;
                    List<TopicDetails> topicInfo = serviceBusDetail.TopicDetails;
                    foreach (TopicDetails topic in topicInfo)
                    {
                        string topicName = topic.Topic;
                        List<QueueDetails> queueDetails = topic.QueueDetails;
                        foreach (QueueDetails queueDetail in queueDetails)
                        {                           
                                string queueName = queueDetail.Queue;
                                int maxConcurrent = queueDetail.MaxConcurrent;

                                ServiceBusProcessorOptions serviceBusProcessorOptions = new ServiceBusProcessorOptions()
                                {
                                    AutoCompleteMessages = false,
                                    MaxAutoLockRenewalDuration = TimeSpan.FromMinutes(120),
                                    MaxConcurrentCalls = maxConcurrent
                                };

                                ServiceBusTopicDetail topicDetail = new ServiceBusTopicDetail(connectionString, topicName, queueName, maxConcurrent);
                                DisprzEventServiceProvider.CloudEventHelper.TopicBasedSubscription(EventHandler, topicDetail, serviceBusProcessorOptions, false);
                            }
                        }
                    }
                }            
            catch (Exception e)
            {
                LogHelper.logError("Unable to listen to the service bus", e);
            }
        }
        private async Task EventHandler(DisprzMessage incomingEvent)
        { 
            dynamic data = incomingEvent.Data;
            string dbPointer = incomingEvent.MessageContext.ClientId;
            string region = incomingEvent.MessageContext.Region;
            var telemetryClient = DisprzAIBackgroundServiceProvider.AIBGTelemetryClient;
            using (var requestTelemetry = telemetryClient.StartOperation<RequestTelemetry>(incomingEvent.Type))
            {
                requestTelemetry.Telemetry.Context.GlobalProperties.Add("region", region);
                requestTelemetry.Telemetry.Context.GlobalProperties.Add("dbPointer", dbPointer);
                requestTelemetry.Telemetry.Context.GlobalProperties.Add("operationName", incomingEvent.Type);
                try
                { 
                    int skillId = 0;
                    int moduleId = 0;
                    int batchId = 0;
                    int sessionId = 0;
                    int userId = incomingEvent.MessageContext.UserId ?? 0;
                    string accessTokenString = string.Empty;
                    switch (incomingEvent.Type)
                    {
                        case "com.skilltronapi.welcomeemail.send":
                            List<int> userIds = JsonConvert.DeserializeObject<List<int>>(data.userIds.ToString());
                            bool ccToManager = (bool)data.ccToManager;
                            DBEntityHelper.welcomeEmailEvent(userIds, ccToManager, dbPointer);
                            break;
                        case "com.skilltronapi.usercreation.action":
                            await DBEntityHelper.triggerMethodsOnUserCreationEvent(incomingEvent);
                            break;
                        case "com.skilltronapi.markactivity.complete":
                            ModuleCompletionType moduleStatus = null;
                            ModuleAudience updatedAudienceRecord = null;
                            skillId = JsonConvert.DeserializeObject<int>(data.skillId.ToString());
                            moduleId = JsonConvert.DeserializeObject<int>(data.moduleId.ToString());
                            int activityId = JsonConvert.DeserializeObject<int>(data.activityId.ToString());
                            MinimalisticUser appUser = JsonConvert.DeserializeObject<MinimalisticUser>(data.appUser.ToString());
                            if (data.moduleStatus != null && data.updatedAudienceRecord != null)
                            {
                                moduleStatus = JsonConvert.DeserializeObject<ModuleCompletionType>(data.moduleStatus.ToString());
                                updatedAudienceRecord = JsonConvert.DeserializeObject<ModuleAudience>(data.updatedAudienceRecord.ToString());
                            }
                            else
                            {
                                break;
                            }
                            accessTokenString = data.accessTokenString.ToString();
                            await DBEntityHelper.markActivityAsCompleteEvent(skillId, moduleId, activityId, appUser, moduleStatus, accessTokenString, updatedAudienceRecord);
                            break;
                        case "com.skilltronapi.recompute.moduleandskill.analytics":
                            skillId = JsonConvert.DeserializeObject<int>(data.skillId.ToString());
                            moduleId = JsonConvert.DeserializeObject<int>(data.moduleId.ToString());
                            DBModuleEntityHelper.recomputeSelfPacedModuleProgressWithCompletion(dbPointer, moduleId);
                            break;
                        case "com.skilltronapi.leaderboard-existingpoints-recompute":
                            int newCompletionPercent = (int)data.newCompletionPercent;
                            int oldCompletionPercent = (int)data.oldCompletionPercent;
                            bool thresholdChanged = (bool)data.thresholdChanged;

                            await DBEntityHelper.RecalculateLeaderboardPointsFromSettings(dbPointer, thresholdChanged, newCompletionPercent, oldCompletionPercent);
                            break;
                        case "com.skilltronapi.add.dblog":
                            var dbLogs = JsonConvert.DeserializeObject<List<CustomDynamicTableEntity>>(data.dbLogs.ToString());

                            await AzureTableStorageHelper.AddDbLogs(dbLogs);
                            break;
                        case "com.skilltronapi.buzzpost-send-email":
                            var userIdsToSendEmail = JsonConvert.DeserializeObject<List<int>>(data.userIds.ToString());
                            var buzzPostId = (int)data.buzzPostId;
                            var currentUserFirstName = data.currentUserFirstName.ToString();

                            await DBEntityHelper.SendBuzzPostEmails(dbPointer, userIdsToSendEmail, buzzPostId, currentUserFirstName);
                            break;
                        case "com.skilltronapi.sendemail.unusedaccounts":
                            List<int> unusedAccountsUserIds = null;
                            if (data.userIds != null)
                            {
                                unusedAccountsUserIds = JsonConvert.DeserializeObject<List<int>>(data.userIds.ToString());
                            }
                            DBEntityHelper.ProcessUnusedEmailForUsersEvent(dbPointer, unusedAccountsUserIds);
                            break;
                        case "com.skilltronapi.userdeletion.send.facecontroller":
                            List<int> usersToDelete = JsonConvert.DeserializeObject<List<int>>(data.userIds.ToString());
                            await DBEntityHelper.DeleteImageFromFaceController(usersToDelete, dbPointer);
                            break;
                        case "com.skilltronapi.log.modulesearch":
                            List<string> searchString = JsonConvert.DeserializeObject<List<string>>(data.searchString.ToString());
                            MinimalisticUser user = JsonConvert.DeserializeObject<MinimalisticUser>(data.user.ToString());
                            int count = (int)data.count;
                            DBEntityHelper.logModuleSearchOperation(searchString, count, user);
                            break;
                        case "com.skilltronapi.assignment.revert-learner-status":
                            string accessToken = data.accessTokenString.ToString();
                            DBEntityHelper.ProcessAssignmentChangesToLearner((int)data.assignmentId, (int)data.learnerUserId, (int)data.userId, dbPointer, accessToken);
                            break;
                        case "com.modularapi.activity.embedpagesunderdocumentactivity":
                            string documentActivityId = data.activityId.ToString();
                            string activityType = data.activityType.ToString();
                            string manifestUrl = data.manifestUrl;
                            int _userId = (int)incomingEvent.MessageContext.UserId;
                            string _accessToken = GenerateAccessToken(region, dbPointer, _userId);
                            ActivityHelper activityHelper = new ActivityHelper(_accessToken);
                            DocumentActivityDetails activityDetails = activityHelper.GetInteractivePPTActivityDetails(int.Parse(documentActivityId), int.Parse(activityType), manifestUrl);
                            activityHelper.EmbedPagesUnderDocumentActivity(activityDetails, true);
                            break;

                        case "com.skilltronapi.mark.classroom.batch-complete":
                            moduleId = (int)data.moduleId;
                            batchId = (int)data.batchId;
                            DBModuleEntityHelper.ProcessClassroomBatchCompletion(moduleId, batchId, dbPointer);
                            break;

                        case "com.skilltronapi.update.classroom.audience-attendance":
                            userId = (int)data.userId;
                            skillId = (int)data.skillId;
                            moduleId = (int)data.moduleId;
                            batchId = (int)data.batchId;
                            accessTokenString = data.accessTokenString.ToString();
                            MinimalisticUser currUser = JsonConvert.DeserializeObject<MinimalisticUser>(data.currUser.ToString());
                            List<int> participantIds = JsonConvert.DeserializeObject<List<int>>(data.participantIds.ToString());
                            List<int> audiencesToNotifyPostReads = JsonConvert.DeserializeObject<List<int>>(data.audiencesToNotifyPostReads.ToString());
                            List<AttendanceMarkingEventUserObject> attendanceUpdateUserObjects = JsonConvert.DeserializeObject<List<AttendanceMarkingEventUserObject>>(data.attendanceUpdateUserObjects.ToString());
                            List<int> audienceIds = JsonConvert.DeserializeObject<List<int>>(data.audienceIds.ToString());
                            bool isSurveyAvailable = (bool)data.isSurveyAvailable;
                            List<int> presentUsersInBatch = JsonConvert.DeserializeObject<List<int>>(data.presentUsersInBatch.ToString());
                            List<int> absentUsersInBatch = JsonConvert.DeserializeObject<List<int>>(data.absentUsersInBatch.ToString());
                            List<EvaluationUserRunStatus> userSubmissionStatus = JsonConvert.DeserializeObject<List<EvaluationUserRunStatus>>(data.userSubmissionStatus.ToString());
                            List<int> stateChangedAudienceIds = JsonConvert.DeserializeObject<List<int>>(data.stateChangedAudienceIds.ToString());
                            List<int> moduleAudiencesToSetTimeSpent = JsonConvert.DeserializeObject<List<int>>(data.moduleAudiencesToSetTimeSpent.ToString());
                            List<int> audienceToUpdateNotification = JsonConvert.DeserializeObject<List<int>>(data.audienceToUpdateNotification.ToString());

                            await DBModuleEntityHelper.ProcessUpdateClassroomAudienceAttendance(userId, skillId, moduleId, batchId, accessTokenString, currUser, dbPointer, participantIds,
                                                                                           audiencesToNotifyPostReads, attendanceUpdateUserObjects, audienceIds,
                                                                                           isSurveyAvailable, presentUsersInBatch, absentUsersInBatch, userSubmissionStatus,
                                                                                           stateChangedAudienceIds, moduleAudiencesToSetTimeSpent, audienceToUpdateNotification);
                            break;
                        case "com.skilltronapi.update.classroom.unmarked-audience-attendance-absent":
                            userId = (int)data.userId;
                            sessionId = (int)data.sessionId;
                            moduleId = (int)data.moduleId;
                            batchId = (int)data.batchId;
                            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                            var audiences = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUnmarkedUserDetails), queries =>
                            {
                                return UnityConfig.GetService<IDapperHelper>().QueryList<ModuleAudienceWithMetaTnfo>(queries, new { moduleId, batchId, sessionId }, dbPointer);
                            });
                            DBModuleEntityHelper.markAttendanceForLearners(moduleId, batchId, sessionId, 1, audiences, dbPointer, userId); //marking all learners as absent
                            break;
                        case "com.skilltronapi.update.module.journey-sync":
                            moduleId = (int)data.moduleId;
                            bool canUpdatePoints = (bool)data.canUpdatePoints;
                            DBEntityHelper.UpdateModuleChangesToJourney(moduleId, dbPointer, canUpdatePoints);
                            break;

                        case "com.skilltronapi.assignment.grade-learner":
                            accessTokenString = data.accessTokenString.ToString();
                            AssignmentGradeRequest assignmentGradeRequest = JsonConvert.DeserializeObject<AssignmentGradeRequest>(data.assignmentGradeRequest.ToString());
                            MinimalisticUser learnerUser = JsonConvert.DeserializeObject<MinimalisticUser>(data.learnerUser.ToString());
                            userId = (int)data.userId;
                            int moduleAuthorId = (int)data.moduleAuthorId;
                            int managerId = (int)data.managerId;
                            int evaluatorId = (int)data.evaluatorId;
                            List<QuestionUserResponses> userResponseCollection = JsonConvert.DeserializeObject<List<QuestionUserResponses>>(data.userResponseCollection.ToString());
                            int totalQuestions = (int)data.totalQuestions;
                            string currLanguage = data.currLanguage.ToString();
                            await DBModuleEntityHelper.ProcessAssignmentGradeToLearner(assignmentGradeRequest, dbPointer, accessTokenString, userId, moduleAuthorId, managerId, evaluatorId,
                                                                                        learnerUser, currLanguage, userResponseCollection, totalQuestions);
                            break;

                        case "com.skilltronapi.usercreation.assign-skill-to-users":
                            accessTokenString = data.accessTokenString.ToString();
                            List<UserInfo> usersInfo = JsonConvert.DeserializeObject<List<UserInfo>>(data.usersInfo.ToString());
                            DBModuleEntityHelper.AssignMandatorySkillsToUsersOnCreation(usersInfo, dbPointer, accessTokenString);
                            break;

                        case "com.skilltronapi.usercreation.assign-modules-to-users":
                            accessTokenString = data.accessTokenString.ToString();
                            AddLearnerRequest learnerData = JsonConvert.DeserializeObject<AddLearnerRequest>(data.learnerData.ToString());
                            DBModuleEntityHelper.AssignCompulsorySkillModulesOnUserCreation(learnerData, dbPointer, accessTokenString);
                            break;

                        case "com.skilltronapi.usercreation.send-assignment-email":
                            List<int> newUserIdsMapped = JsonConvert.DeserializeObject<List<int>>(data.userIds.ToString());
                            DBEntityHelper.sendSkillAssignmentEmailToUsers(dbPointer, new SkillAssignmentEmailRequest
                            {
                                skillId = (int)data.skillId,
                                userIds = newUserIdsMapped
                            });
                            break;
                        case "com.skilltronapi.update.create.certificate":
                            List<int> learnerIds = JsonConvert.DeserializeObject<List<int>>(data.learnerIds.ToString());
                            int entityId = (int)data.entityId;
                            int certificateType = (int)data.certificateType;
                            await DBEntityHelper.handleBulkCertificateCreationEvent(dbPointer, learnerIds, entityId, certificateType);
                            break;
                        case "com.skilltronapi.ilt.enroll-reportees":
                            moduleId = (int)data.moduleId;
                            batchId = (int)data.batchId;
                            managerId = (int)data.managerId;
                            int enrollingUserId = (int)data.learnerId;
                            int enrollingMode = (int)data.enrollingMode;
                            accessTokenString = data.accessTokenString.ToString();
                            string graphToken = data.graphToken.ToString();
                            await DBModuleEntityHelper.EnrollReporteesToILTModuleAsync(moduleId, batchId, enrollingUserId, enrollingMode, managerId, dbPointer, accessTokenString, graphToken);
                            break;
                        case "com.skilltronapi.module.certificate":
                            moduleId = (int)data.moduleId;
                            userId = (int)data.userId;
                            certificateType = (int)data.certificateType;
                            accessTokenString = GenerateAccessToken(region, dbPointer, userId);
                            await DBModuleEntityHelper.GenerateCertificateForUserEvent(moduleId, userId, certificateType, dbPointer, accessTokenString);
                            break;
                        case "com.skilltronapi.journey.entity-sync":
                            int itemId = (int)data.itemId;
                            int itemType = (int)data.itemType;
                            userId = (int)data.userId;
                            DBModuleEntityHelper.ProcessJourneyEntitySync(userId, dbPointer, itemId, (LearningItemType)itemType);
                            break;
                        case "com.skilltronapi.users.import":
                            var usersDetails = JsonConvert.DeserializeObject<List<UserInfoSensitive>>(data.usersDetails?.ToString());
                            var toAddInAllSkills = (bool)data.toAddInAllSkills;
                            var canUpdateSkillMapping = (bool)data.canUpdateSkillMapping;
                            var isDeltaUpdate = (bool)data.isDeltaUpdate;
                            var isPermissionsUpdate = (bool)data.isPermissionsUpdate;
                            var userLanguage = data.currLanguage?.ToString();
                            var processToken = data.processToken?.ToString();
                            var shouldHash = (bool)data.shouldHash;
                            accessTokenString = GenerateAccessToken(region, dbPointer, userId);
                            await DBEntityHelper.ProcessImportUsersAsync(usersDetails, toAddInAllSkills, canUpdateSkillMapping, isDeltaUpdate, isPermissionsUpdate, dbPointer, region, userId, userLanguage, accessTokenString, processToken, shouldHash);
                            break;
                        case "com.skilltronapi.mooc.enroll-learners":
                            accessTokenString = data.accessTokenString.ToString();
                            ModulePublishRequest publishRequest = JsonConvert.DeserializeObject<ModulePublishRequest>(data.modulePublishdata.ToString());
                            publishRequest.selectedLearnerIds = DBEntityHelper.EnrollToPartnerCourse(publishRequest, dbPointer, accessTokenString);
                            await DBEntityHelper.publishMoocModuleToUsers(dbPointer, publishRequest, accessTokenString);
                            break;
                        case "com.platformnotification.classroom.email":
                            var userLevelEmailNotifications = JsonConvert.DeserializeObject<List<ClassroomEmailNotifications>>(data.emailNotifications.ToString());
                            var classRoomEmailType = (int)data.emailType;
                            DBEntityHelper.sendClassroomNotifications(userLevelEmailNotifications, classRoomEmailType, dbPointer);
                            break;
                        case "com.platformnotification.selfpaced.email":
                            var learnerIdForEmail = JsonConvert.DeserializeObject<List<int>>(data.learnerIds.ToString());
                            var skillModule = JsonConvert.DeserializeObject<SkillModule>(data.module.ToString());
                            var skillName = data.skillName.ToString();
                            var skillImageUrl = data.skillImageUrl.ToString();
                            var emailType = (int)data.emailType;
                            var enrollmentType = (int)data.enrollmentType;
                            var currentUserId = (int)data.userId;
                            var isHostedModule = (bool)data.isHostedModule;
                            await DBEntityHelper.sendPublishedModuleNotification(dbPointer, learnerIdForEmail.ToArray(), skillModule, skillName, skillImageUrl, emailType, enrollmentType, currentUserId, isHostedModule);
                            break;
                        case "com.skilltronapi.module.publishlater":
                            ModulePublishRequest publishLaterRequest = JsonConvert.DeserializeObject<ModulePublishRequest>(data.request.ToString());
                            var authorid = (int)data.trainerUserId;
                            var userdbPointer = data.dbPointer.ToString();
                            await DBModuleEntityHelper.publishSelfpacedByJobAsync(publishLaterRequest, authorid, userdbPointer);
                            break;
                        case "com.skilltronapi.classroom.batch-update.send-notification":
                            skillId = (int)data.skillId;
                            skillName = data.skillName.ToString();
                            accessTokenString = data.accessTokenString.ToString();
                            ModuleBatchRequest moduleBatchRequest = JsonConvert.DeserializeObject<ModuleBatchRequest>(data.moduleBatch?.ToString());
                            Module_Batches oldbatchRecord = JsonConvert.DeserializeObject<Module_Batches>(data.oldBatchDetail?.ToString());
                            string timeZoneKey = data.timeZoneKey.ToString();
                            bool triggerBatchUpdate = (bool)data.triggerBatchUpdate;
                            await DBModuleEntityHelper.sendBatchUpdateEmailsInThread(dbPointer, skillName, moduleBatchRequest, oldbatchRecord, skillId, timeZoneKey, triggerBatchUpdate, accessTokenString);
                            break;

                        default:
                            LogHelper.logInfo(EventCoreConstants.EventHandlerCode + " - Implementation not available for type " + incomingEvent.Type + " and event id " + incomingEvent.Id);
                            throw new Exception("Implementation not available for this type for type " + incomingEvent.Type + " and event id " + incomingEvent.Id);
                    }
                }
                catch(Exception e)
                {
                requestTelemetry.Telemetry.Success = false;
                requestTelemetry.Telemetry.ResponseCode = "500";
                requestTelemetry.Telemetry.Context.GlobalProperties.Add("Exception", e.Message);
                requestTelemetry.Telemetry.Context.GlobalProperties.Add("Trace", e.StackTrace);
                requestTelemetry.Telemetry.Context.GlobalProperties.Add("InnerException", e.InnerException?.Message);
                    var logObject = new ListenerException(incomingEvent.Type, e.InnerException?.Message, e.StackTrace, e.Message);
                LogHelper.logError("Event error crashing", e, new { incomingEvent.Type, e.InnerException?.Message, e.StackTrace }, dbPointer, true);
                    throw;
                }
                finally
                {
                    telemetryClient.TrackEvent($"{incomingEvent.Type} completed");
                    telemetryClient.Flush();
                }

            }

        }

        private string GenerateAccessToken(string region, string dbPointer, int userId)
        {
            AccessToken accessToken = new AccessToken
            {
                generatedOn = DateTime.UtcNow,
                isSystemLogin = true,
                expiry = 5,
                dbPointer = dbPointer,
                userId = userId,
                region = region
            };
            return CryptoHelper.Encrypt(accessToken);
        }
    }

    internal class ListenerException
    {
        public string Type { get; }
        public string Message { get; }
        public string StackTrace { get; }
        public string Item { get; }

        public ListenerException(string type, string message, string stackTrace, string item)
        {
            Type = type;
            Message = message;
            StackTrace = stackTrace;
            Item = item;
        }

        public override bool Equals(object obj)
        {
            return obj is ListenerException other &&
                   Type == other.Type &&
                   Message == other.Message &&
                   StackTrace == other.StackTrace &&
                   Item == other.Item;
        }

        public override int GetHashCode()
        {
            return HashCode.Combine(Type, Message, StackTrace, Item);
        }
    }
}
