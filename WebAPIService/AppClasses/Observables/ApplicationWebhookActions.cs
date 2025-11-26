using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Diagnostics;
using System.EnterpriseServices;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Threading.Tasks;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.K12;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Observables
{
    public class ApplicationWebhookActions : IApplicationEvents, IUserEvents
    {
        public ApplicationWebHookSetting getWebhookSetting(string dbPointer)
        {
            try
            {
                Application_Settings setting = null;
                using (var db = new Skilltron_ClientConnection(dbPointer))
                {
                    setting =
                       DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.APPLICATION_WEBHOOK_ACTIONS,
                           db);

                }

                if (setting != null && !string.IsNullOrEmpty(setting.Setting_Value))
                {
                    return JsonConvert.DeserializeObject<ApplicationWebHookSetting>(setting.Setting_Value);
                }
                LogHelper.logTrace($"Webhook setting not found for {dbPointer} db", dbPointer: dbPointer);
                return new ApplicationWebHookSetting();
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in fetching webhook setting", ex, dbPointer: dbPointer);
                return new ApplicationWebHookSetting();
            }
        }


        public async Task onBuzzPostCreated(MinimalisticUser currUser, int buzzPostId)
        {

        }
        public async Task onBuzzPostCommentCreated(MinimalisticUser currUser, int buzzPostId, int buzzPostCommentId)
        {

        }

        public async Task onMaxScoreCredit(MinimalisticUser user, int activityId, int activityType)
        {

        }

        public async Task onSelfPacedModuleActivityCompleted(MinimalisticUser user, int activityId)
        {
            try
            {
                var webhookSetting = getWebhookSetting(user.dbPointer);
                var dataString = JsonConvert.SerializeObject(new
                {
                    userId = user.UserId,
                    userName = user.UserName,
                    activityId = activityId,
                    dbPointer = user.dbPointer
                });
                LogHelper.logTrace($"onSelfPacedModuleActivityCompleted invoke started", new { activityId, userId = user.UserId }, user.dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.activityCompletedEvent, null, "POST", dataString);
                LogHelper.logTrace($"onSelfPacedModuleActivityCompleted invoke completed", new { activityId, userId = user.UserId }, user.dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebHookSetting.onSelfPacedModuleActivityCompleted invoke", ex, dbPointer: user.dbPointer);
            }
        }

        public async Task onSelfPacedModuleCompleted(MinimalisticUser user, int moduleId, bool isEarlyCompletion)
        {
            try
            {
                var webhookSetting = getWebhookSetting(user.dbPointer);
                var dataString = JsonConvert.SerializeObject(new
                {
                    userId = user.UserId,
                    userName = user.UserName,
                    moduleId = moduleId,
                    dbPointer = user.dbPointer,
                    SFMethod = 1
                });
                LogHelper.logTrace($"onSelfPacedModuleCompleted invoke started for module", new { moduleId, userId = user.UserId, isEarlyCompletion }, user.dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.selfPacedModuleCompletedEvent, null, "POST", dataString);
                LogHelper.logTrace($"onSelfPacedModuleCompleted invoke completed for module", new { moduleId, userId = user.UserId, isEarlyCompletion }, user.dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onSelfPacedModuleCompleted invoke", ex, dbPointer: user.dbPointer);
            }
        }

        public async Task onUserLogin(MinimalisticUser user, bool isFirstLogin)
        {
            try
            {
                var webhookSetting = getWebhookSetting(user.dbPointer);
                var dataString = JsonConvert.SerializeObject(new
                {
                    userId = user.UserId,
                    userName = user.UserName,
                    userFullName = $"{user.FirstName} {user.LastName}",
                    dbPointer = user.dbPointer,
                    isFirstLogin = isFirstLogin
                });
                LogHelper.logTrace($"onUserLogin invoke started for userId {user.UserId}", null, user.dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.userLoginEvent, null, "POST", dataString);
                LogHelper.logTrace($"onUserLogin invoke completed for userId {user.UserId}", null, user.dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onUserLogin invoke", ex, dbPointer: user.dbPointer);
            }
        }

        public void onActivityLaunchedInBatch(MinimalisticUser user, int activityId, int batchId)
        {
            try
            {
                var webhookSetting = getWebhookSetting(user.dbPointer);
                if (!string.IsNullOrEmpty(webhookSetting.activityPublishedForBatchEvent))
                {
                    using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                    {
                        var data = (from lessonPlan in Db.Lesson_Plans
                                    join activity in Db.Activities on lessonPlan.Item_Id equals activity.Activity_ID
                                    join lessonExecution in Db.Lesson_Execution on lessonPlan.Plan_Item_Key equals lessonExecution.Plan_Item_Key
                                    where activity.Activity_ID == activityId && lessonPlan.Item_Id == activityId
                                    && (lessonPlan.Item_Type == (int)LessonTopicItemTypes.ACTIVITY || lessonPlan.Item_Type == (int)LessonTopicItemTypes.INCLASSACTIVITY)
                                    && lessonExecution.Batch_Id == batchId
                                    select new ActivityLaunchDetailedData()
                                    {
                                        activityId = activity.Activity_ID,
                                        activityName = activity.Activity_Name,
                                        activityType = activity.Activity_Type_ID,
                                        lessonName = lessonPlan.Lessons.Lesson_Name,
                                        lessonId = lessonPlan.Lesson_Id,
                                        courseName = lessonPlan.Lessons.Courses.Course_Name,
                                        courseId = lessonPlan.Lessons.Course_Id,
                                        batchName = lessonExecution.Batches.Batch_Name,
                                        dueByUTC = lessonExecution.Due_By,
                                        dueBy = "",
                                        url = "",
                                        learners = lessonExecution.Batches.Batches_User_Mapping.Where(s => s.User_Context_Id == (int)UserContexts.STUDENT && !string.IsNullOrEmpty(s.Users.Email)).Select(s => new EmailRecipients()
                                        {
                                            emailAddress = s.Users.Email,
                                            displayName = s.Users.Display_Name
                                        }).ToList()
                                    }).FirstOrDefault();


                        if (data.dueByUTC.HasValue)
                        {
                            string timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                            var timeZone = TimeZoneInfo.FindSystemTimeZoneById(timeZoneKey);
                            var time = TimeZoneInfo.ConvertTimeFromUtc(data.dueByUTC.Value,
                                          timeZone);

                            data.dueBy = string.Format("{0:dd MMM, yyyy} at {1:hh:mm tt}", time, time);
                        }

                        var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;

                        data.url = $@"{clientUrl}/#!/course/{data.courseId}/{data.lessonId}/{data.activityId}";

                        var dataString = JsonConvert.SerializeObject(data);
                        LogHelper.logTrace($"onActivityLaunchedInBatch invoke started for activity", new { activityId, batchId, userId = user.UserId }, user.dbPointer);
                        InvokeWebClientCaller(webhookSetting, webhookSetting.activityPublishedForBatchEvent, null, "POST", dataString);
                        LogHelper.logTrace($"onActivityLaunchedInBatch invoke completed for activity", new { activityId, batchId, userId = user.UserId }, user.dbPointer);
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.ApplicationWebhookActions invoke", ex, dbPointer: user.dbPointer);
            }
        }


        public async Task onAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            //var webhookSetting = getWebhookSetting(user.DBPointer);
            //if (!string.IsNullOrEmpty(webhookSetting.attendanceMarkedEvent))
            //{
            //    using (var client = new WebClient())
            //    {
            //        var dataString = JsonConvert.SerializeObject(new
            //        {
            //            userId = user.UserId,
            //            userName = user.UserName,
            //            startDate = batchStartDate,
            //            endDate = batchEndDate,
            //            isAbsent = isAbsent,
            //            dbPointer = user.DBPointer,
            //            SFMethod = 2
            //        });
            //        client.Headers.Add(HttpRequestHeader.ContentType, "application/json");
            //        client.UploadString(new Uri(webhookSetting.attendanceMarkedEvent), "POST", dataString);
            //    }
            //}
        }

        public async Task onClassroomSurveySubmitted(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            try
            {
                var webhookSetting = getWebhookSetting(user.dbPointer);
                var dataString = JsonConvert.SerializeObject(new
                {
                    userId = user.UserId,
                    userName = user.UserName,
                    startDate = batchStartDate,
                    endDate = batchEndDate,
                    isAbsent = isAbsent,
                    dbPointer = user.dbPointer,
                    SFMethod = 2
                });
                LogHelper.logTrace($"onClassroomSurveySubmitted invoke started for module", new { moduleId, userId = user.UserId }, user.dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.classroomSurveySubmittedEvent, null, "POST", dataString);
                LogHelper.logTrace($"onClassroomSurveySubmitted invoke completed for module", new { moduleId, userId = user.UserId }, user.dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onClassroomSurveySubmitted invoke", ex, dbPointer: user.dbPointer);
            }
        }

        public async Task onClassroomModuleEnrolled(MinimalisticUser user, int moduleId, int batchId, bool isSelfEnrolled)
        {
            try
            {
                var webhookSetting = getWebhookSetting(user.dbPointer);
                var queryParams = $"batchId={batchId}&userId={user.UserId}&dbPointer={user.dbPointer}";
                LogHelper.logTrace($"onClassroomModuleEnrolled invoke started for module", new { moduleId, batchId, isSelfEnrolled, userId = user.UserId }, user.dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.classroomModuleEnrollEvent, queryParams);
                LogHelper.logTrace($"onClassroomModuleEnrolled invoke completed for module", new { moduleId, batchId, isSelfEnrolled, userId = user.UserId }, user.dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onClassroomModuleEnrolled invoke", ex, dbPointer: user.dbPointer);
            }
        }

        public async Task onSelfPacedModuleSurveySubmitted(MinimalisticUser user, int moduleId)
        {

        }

        public void onJourneyPushedToLearner(MinimalisticUser trainer, MinimalisticUser currUser, int journeyId)
        {
            try
            {
                var webhookSetting = getWebhookSetting(trainer.dbPointer);
                var queryParams = $"journeyId={journeyId}&trainerId={trainer.UserId}&userId={currUser.UserId}&dbPointer={currUser.dbPointer}";
                LogHelper.logTrace($"onJourneyPushedToLearner invoke started for journey", new { journeyId, userId = currUser.UserId }, currUser.dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.journeyPushedToLearnerEvent, queryParams);
                LogHelper.logTrace($"onJourneyPushedToLearner invoke completed for journey", new { journeyId, userId = currUser.UserId }, currUser.dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onJourneyPushedToLearner invoke", ex, dbPointer: currUser.dbPointer);

            }
        }

        public async Task onMoocModuleCompleted(MinimalisticUser user, int moduleId)
        {

        }

        public async Task onExternalILTAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {

        }

        public async Task onUserCreated(MinimalisticUser currUser)
        {
            try
            {
                var webhookSetting = getWebhookSetting(currUser.dbPointer);
                var queryParams = $"userId={currUser.UserId}&dbPointer={currUser.dbPointer}";
                LogHelper.logTrace($"onUserCreated invoke started for userId {currUser.UserId}", null, currUser.dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.userCreationEvent, queryParams);
                LogHelper.logTrace($"onUserCreated invoke completed for userId {currUser.UserId}", null, currUser.dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onUserCreated invoke", ex, dbPointer: currUser.dbPointer);

            }
        }
        public async Task onUserCreated(List<MinimalisticUser> users, string dbPointer)
        {
            var webhookSetting = getWebhookSetting(dbPointer);
            if (string.IsNullOrEmpty(webhookSetting.userCreationEvent))
            {
                LogHelper.logTrace($"base url is empty in InvokeWebClientCaller call");
                return;
            }
            users.ForEach(currUser =>
            {
                try
                {  
                    var queryParams = $"userId={currUser.UserId}&dbPointer={currUser.dbPointer}";
                    LogHelper.logTrace($"onUserCreated invoke started for userId {currUser.UserId}", null, currUser.dbPointer);
                    InvokeWebClientCaller(webhookSetting, webhookSetting.userCreationEvent, queryParams);
                    LogHelper.logTrace($"onUserCreated invoke completed for userId {currUser.UserId}", null, currUser.dbPointer); 
                }
                catch (Exception ex)
                {
                    LogHelper.logError("Exception in ApplicationWebhookActions.onUserCreated invoke", ex, dbPointer: currUser.dbPointer);

                }
            });
        }
        public async Task onUserAttributeChanged(MinimalisticUser currUser, List<UserAttributeChange> userAttributeChanges)
        {
        }
        public async Task onJourneyCompleted(MinimalisticUser user, int journeyId, string journeyName)
        {
        }
        public async Task onJourneyProgress(string dbPointer, List<int> userIds, int journeyId)
        {
        }

        public async Task onArtifactArticleCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
        }

        public async Task onArtifactVideoCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
        }

        #region IUserEvents method implementations

        public void onArtifactView(int userId, string dbPointer, object eventData)
        {
        }

        public async Task onArtifactComplete(int userId, string dbPointer, string artifactId, object eventData)
        {
        }

        public Task onModuleEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            try
            {
                var webhookSetting = getWebhookSetting(dbPointer);
                var queryParams = $"userId={userId}&dbPointer={dbPointer}&moduleId={moduleId}&moduleType={(int)moduleType}";
                LogHelper.logTrace($"onModuleEnroll invoke started for module", new { moduleId, userId }, dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.moduleEnrollEvent, queryParams);
                LogHelper.logTrace($"onModuleEnroll invoke completed for module", new { moduleId, userId }, dbPointer);
                return Task.CompletedTask;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onModuleEnroll invoke", ex, new { userId, moduleId, eventData }, dbPointer);
                return null;
            }

        }

        public async Task onModuleUnEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            try
            {
                var webhookSetting = getWebhookSetting(dbPointer);
                var queryParams = $"userId={userId}&dbPointer={dbPointer}&moduleId={moduleId}&moduleType={(int)moduleType}";
                LogHelper.logTrace($"onModuleUnEnroll invoke started for module", new { moduleId, userId }, dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.moduleUnEnrollEvent, queryParams);
                LogHelper.logTrace($"onModuleUnEnroll invoke completed for module", new { moduleId, userId }, dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onModuleUnEnroll invoke", ex, new { userId, moduleId, eventData }, dbPointer);
            }
        }

        public void onModuleView(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
        }

        public async Task onModuleComplete(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            try
            {
                var webhookSetting = getWebhookSetting(dbPointer);
                var queryParams = $"userId={userId}&dbPointer={dbPointer}&moduleId={moduleId}&moduleType={(int)moduleType}";
                LogHelper.logTrace($"onModuleComplete invoke started for module", new { moduleId, userId }, dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.moduleCompletedEvent, queryParams);
                LogHelper.logTrace($"onModuleComplete invoke completed for module", new { moduleId, userId }, dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onModuleComplete invoke", ex, new { userId, moduleId, eventData }, dbPointer);
            }
        }

        public async Task onClassroomModuleCompleted(MinimalisticUser user, int moduleId, int batchId = 0)
        {
            try
            {
                var webhookSetting = getWebhookSetting(user.dbPointer);
                var queryParams = $"userId={user.UserId}&dbPointer={user.dbPointer}&moduleId={moduleId}";
                LogHelper.logInfo($"onClassroomModuleCompleted called for module", new { moduleId, userId = user.UserId }, user.dbPointer);
                LogHelper.logTrace($"onClassroomModuleCompleted invoke started for module", new { moduleId, userId = user.UserId }, user.dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.classroomModuleCompletedEvent, queryParams);
                LogHelper.logTrace($"onClassroomModuleCompleted invoke completed for module", new { moduleId, userId = user.UserId }, user.dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onClassroomModuleCompleted invoke", ex, new { user.UserId, moduleId }, dbPointer: user.dbPointer);
            }
        }

        public async Task onLiveModuleCompleted(MinimalisticUser user, int moduleId, string eventIdentifier)
        {
            try
            {
                var webhookSetting = getWebhookSetting(user.dbPointer);
                var queryParams = $"userId={user.UserId}&dbPointer={user.dbPointer}&moduleId={moduleId}";
                LogHelper.logTrace($"onLiveModuleCompleted invoke started for module", new { moduleId, userId = user.UserId }, user.dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.liveModuleCompletedEvent, queryParams);
                LogHelper.logTrace($"onLiveModuleCompleted invoke completed for module", new { moduleId, userId = user.UserId }, user.dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onLiveModuleCompleted invoke", ex, new { user.UserId, moduleId, eventIdentifier }, dbPointer: user.dbPointer);
            }
        }

        public async Task onArtifactPodcastCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
        }

        public void onAssessmentGraded(MinimalisticUser trainerUser, int learnerUserId, int assessmentId)
        {
            try
            {
                var webhookSetting = getWebhookSetting(trainerUser.dbPointer);
                var queryParams = $"trainerUserId={trainerUser.UserId}&learnerUserId={learnerUserId}&dbPointer={trainerUser.dbPointer}&region={ConfigurationManager.AppSettings["DeploymentRegion"]}&assessmentId={assessmentId}";
                LogHelper.logTrace($"onAssessmentGraded invoke started for assessment", new { userId = learnerUserId, assessmentId }, trainerUser.dbPointer);
                InvokeWebClientCaller(webhookSetting, webhookSetting.assessmentGradingEvent, queryParams);
                LogHelper.logTrace($"onAssessmentGraded invoke completed  for assessment", new { userId = learnerUserId, assessmentId }, trainerUser.dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in ApplicationWebhookActions.onAssessmentGraded invoke", ex, new { trainerUser.UserId, learnerUserId, assessmentId }, dbPointer: trainerUser.dbPointer);
            }
        }

        private string BuildUrlWithParams(string baseUrl, string parameters)
        {
            if (string.IsNullOrWhiteSpace(parameters))
            {
                return baseUrl;
            }
            var urlJoiner = baseUrl.Contains("?") ? "&" : "?";
            return baseUrl + urlJoiner + parameters;
        }

        private void InvokeWebClientCaller(ApplicationWebHookSetting webhookSetting, string baseUrl, string queryParams = "", string callType = "GET", string dataString = "")
        {
            if (string.IsNullOrEmpty(baseUrl))
            {
                LogHelper.logTrace($"base url is empty in InvokeWebClientCaller call");
                return;
            }
            try
            {
                using (var client = new WebClient())
                {
                    webhookSetting.customHeaders.ForEach(header =>
                    {
                        if (header.isValid() && string.IsNullOrEmpty(client.Headers.Get(header.headerName)))
                        {
                            client.Headers.Add(header.headerName.Trim(), header.headerValue.Trim());
                        }
                    });
                    client.Headers.Add(HttpRequestHeader.ContentType, "application/json");

                    var webHookFunctionUrl = new Uri(BuildUrlWithParams(baseUrl, queryParams));

                    if (callType == "GET")
                    {
                        client.DownloadString(webHookFunctionUrl);
                    }
                    else if (callType == "POST")
                    {
                        client.UploadString(webHookFunctionUrl, callType, dataString);
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error happened while calling InvokeWebClient", ex, (callType == "GET") ? queryParams : dataString);
            }
        }

        public async Task onLiveModuleProgress(MinimalisticUser user, int moduleId)
        {

        }

        public Task onModuleProgress(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return Task.CompletedTask;
        }

        #endregion
    }
}