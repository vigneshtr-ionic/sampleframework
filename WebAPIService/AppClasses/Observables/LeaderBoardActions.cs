using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Data.Entity;
using System.Data.SqlClient;
using System.Diagnostics;
using System.Linq;
using System.Threading.Tasks;
using WebApiService.App_Start;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.Utils;
using WebApiService.SQLFiles;
using WebApiService.Utils;

namespace WebApiService.AppClasses.Observables
{
    public class LeaderBoardActions : IApplicationEvents
    { 
        private readonly IDapperHelper _dapperHelper;
        public LeaderBoardActions(IDapperHelper dapperHelper)
        {
            _dapperHelper = dapperHelper;
        }
        public GamificationPointsSetting getGamificationPointsSetting(string dbPointer)
        {
            try
            {
                string gamificationPointsMetaData = "";
                using (var db = new Skilltron_ClientConnection(dbPointer))
                {
                    var gamificationSetting =
                        DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.GAMIFICATION_POINTS_CONFIG, db);
                    if (gamificationSetting != null)
                    {
                        gamificationPointsMetaData = gamificationSetting.Setting_Value;
                    }
                }
                if (string.IsNullOrEmpty(gamificationPointsMetaData))
                {
                    return new GamificationPointsSetting();
                }

                //logging points metadata
                LogHelper.logInfo("gamification points", gamificationPointsMetaData, dbPointer);

                return JsonConvert.DeserializeObject<LeaderboardConfiguration>(gamificationPointsMetaData).pointsTable;
            }
            catch (Exception ex)
            {
                LogHelper.logError("exception in LeaderBoardActions.getGamificationPointsSetting", ex, null, dbPointer: dbPointer);
                return null;
            }
        }
        public async Task<GamificationPointsSetting> checkAndUpdateOverridePoint(string dbPointer, GamificationPointsSetting gamificationPointsSetting, int moduleId, string eventName)
        {
            try
            {
                var overRidePoint = await DBModuleEntityHelper.getLeaderBoardOverRidePoint(dbPointer, moduleId, eventName);
                
                // Log the retrieved override point
                LogHelper.logInfo($"Retrieved override point: {overRidePoint}", new { moduleId, eventName }, dbPointer);

                if (overRidePoint >= 0)
                {
                    gamificationPointsSetting.GetType().GetProperty(eventName).SetValue(gamificationPointsSetting, overRidePoint);
                }
                return gamificationPointsSetting;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.checkAndUpdateOverridePoint", ex, new { moduleId, eventName }, dbPointer);
                return null;
            }
        }

        public async Task updateScoreToUser(Skilltron_ClientConnection Db, int userId, decimal score, string eventIdentifier, int eventEntityId)
        {
            try
            {
                int? skillId = null;
                if (getModuleEventIdentifiers().Contains(eventIdentifier.ToLower()))
                {
                    skillId = getSkillIdForModuleId(Db, eventEntityId);
                }
                else if (getActivityEventIdentifiers().Contains(eventIdentifier.ToLower()))
                {
                    skillId = getSkillIdForActivityId(Db, eventEntityId);
                }
                else if (eventIdentifier.ToLower() == "onbuzzpostcreated")
                {
                    skillId = getSkillIdForBuzzPost(Db, eventEntityId);
                }
                else if (eventIdentifier.ToLower() == "onbuzzpostcommentcreated")
                {
                    skillId = getSkillIdForBuzzPostComment(Db, eventEntityId);
                }
                if (skillId == 0)
                {
                    skillId = null;
                }

                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@entityId", eventEntityId);
                queryParameters.Add("@eventIdentifier", eventIdentifier);
                queryParameters.Add("@points", score);
                queryParameters.Add("@userId", userId);
                queryParameters.Add("@skillId", skillId);
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateLeaderBoardPointFileName), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Execute(queries, queryParameters, Db.DbPointer);
                });  

                // We need check for the duplicate reward points for PostgreSQl also. 
                //Once moving to NoSQL please do check this also isLeaderBoardPointAlreadyAwarded
                var sysConfigPostgres = AppHelpers.getSystemConfigurationPostgreSQL(Db.DbPointer);
                if (sysConfigPostgres != null && sysConfigPostgres.EnableLeaderboard)
                {
                    //Raise an event for postgres db update which can be listened by modular api
                    await DBEntityHelper.publishLeaderboardLogAddEvent(userId, eventIdentifier, eventEntityId, score, skillId ?? 0, Db.DbPointer);
                }
            
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.updateScoreToUser", ex, new { userId, eventEntityId, eventIdentifier, Db.DbPointer },null, true);
            }
        }

        public bool CheckLearderBoardLogIsExists(Skilltron_ClientConnection Db, int userId, decimal score, string eventIdentifier, int eventEntityId)
        {
            try
            {
                bool isExists = false;

                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                isExists = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.IsLeaderboardLogExist), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { eventEntityId = eventEntityId, eventIdentifier = eventIdentifier, userId = userId }, Db.DbPointer);
                });
                return isExists;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardActions.checkLeaderBoardAlreadyExists", ex, new { userId, eventEntityId, eventIdentifier });
                return false;
            }
        }

        public async Task onBuzzPostCreated(MinimalisticUser currUser, int buzzPostId)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(currUser.dbPointer);
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(currUser.dbPointer))
                {
                    await updateScoreToUser(Db, currUser.UserId, pointsSetting.buzzPostCreation, "onBuzzPostCreated", buzzPostId);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onBuzzPostCreated", ex, new { currUser.UserId, buzzPostId }, currUser.dbPointer);
            }
        }
        public async Task onBuzzPostCommentCreated(MinimalisticUser currUser, int buzzPostId, int buzzPostCommentId)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(currUser.dbPointer);
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(currUser.dbPointer))
                {
                    await updateScoreToUser(Db, currUser.UserId, pointsSetting.buzzPostCommentCreation, "onBuzzPostCommentCreated", buzzPostCommentId);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onBuzzPostCommentCreated", ex, new { buzzPostCommentId, buzzPostId, currUser.UserId }, currUser.dbPointer);
            }
        }

        public async Task onMaxScoreCredit(MinimalisticUser user, int activityId, int activityType)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(user.dbPointer);
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    await updateScoreToUser(Db, user.UserId, pointsSetting.maxScoreCredit, "onMaxScoreCredit", activityId);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onMaxScoreCredit", ex, new { activityId, activityType, user.UserId }, user.dbPointer);
            }
        }

        public async Task onSelfPacedModuleActivityCompleted(MinimalisticUser user, int activityId)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(user.dbPointer);

                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                    var activityType = await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetActivityTypeFromActivityId), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().QueryAsync<int>(queries, new { activityId = activityId }, user.dbPointer);
                    });

                    decimal score = 0;
                    string eventType = string.Empty;

                    switch ((ActivityTypes)activityType)
                    {
                        case ActivityTypes.DIGITALWHITEBOARD:
                            score = pointsSetting.documentActivityCompletion;
                            eventType = "onDocumentActivityCompleted";
                            break;
                        case ActivityTypes.ASSIGNMENT:
                            score = pointsSetting.assignmentActivityCompletion;
                            eventType = "onAssignmentActivityCompleted";
                            break;
                        case ActivityTypes.QUIZ:
                            var result = await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetQuizResultForAUserByActivity), queries =>
                            {
                                return UnityConfig.GetService<IDapperHelper>().QueryAsync<string>(queries, new { activityId = activityId, userId = user.UserId }, user.dbPointer);
                            });

                            switch (result)
                            {
                                case "Pass":
                                    score = pointsSetting.quizActivityPassCompletion;
                                    eventType = "onQuizActivityPassCompleted";
                                    break;
                                case "Fail":
                                    score = pointsSetting.quizActivityFailCompletion;
                                    eventType = "onQuizActivityFailCompleted";
                                    break;
                            }
                            break;
                        case ActivityTypes.WEBLINK:
                            score = pointsSetting.webLinkActivityCompletion;
                            eventType = "onWebLinkActivityCompleted";
                            break;
                        case ActivityTypes.VIDEO:
                            score = pointsSetting.videoActivityCompletion;
                            eventType = "onVideoActivityCompleted";
                            break;
                        case ActivityTypes.INTERACTIVE:
                            score = pointsSetting.interactiveActivityCompletion;
                            eventType = "onInteractiveActivityCompleted";
                            break;
                        case ActivityTypes.YOUTUBE:
                            score = pointsSetting.youTubeActivityCompletion;
                            eventType = "onYouTubeActivityCompleted";
                            break;
                        case ActivityTypes.FLASHCARD:
                            score = pointsSetting.flashCardActivityCompletion;
                            eventType = "onFlashCardActivityCompleted";
                            break;
                        case ActivityTypes.QUIZ_V2:
                            //No need to perform since, LeaderBoard points will be handled in modular Quiz service for quiz 2.0
                            return;
                        default:
                            score = pointsSetting.selfPacedModuleActivityCompletion;
                            eventType = "onSelfPacedModuleActivityCompleted";
                            break;

                    }

                    if (!CheckLearderBoardLogIsExists(Db, user.UserId, score, eventType, activityId))
                    {
                        await updateScoreToUser(Db, user.UserId, score, eventType, activityId);
                    }

                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onSelfPacedModuleActivityCompleted", ex, new { activityId, user.UserId }, user.dbPointer);
            }
        }

        public async Task onSelfPacedModuleCompleted(MinimalisticUser user, int moduleId, bool isEarlyCompletion)
        {
            try
            {
                var pointsSetting = await checkAndUpdateOverridePoint(user.dbPointer, getGamificationPointsSetting(user.dbPointer), moduleId, "selfPacedModuleCompletion");
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    await updateScoreToUser(Db, user.UserId, pointsSetting.selfPacedModuleCompletion, "onSelfPacedModuleCompleted", moduleId);
                    if (isEarlyCompletion)
                    {
                        await updateScoreToUser(Db, user.UserId, pointsSetting.earlySelfPacedModuleCompletion, "onearlySelfPacedModuleCompletion", moduleId);
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onSelfPacedModuleCompleted", ex, new { moduleId, user.UserId, isEarlyCompletion }, user.dbPointer);
            }
        }

        public async Task onUserLogin(MinimalisticUser user, bool isFirstLogin)
        {
            try
            { 
                var pointsSetting = getGamificationPointsSetting(user.dbPointer);
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var clientTimeZone = DBEntityHelper.getClientTimeZoneKey(Db);
                    TimeZoneInfo timeZoneInfo = TimeZoneInfo.FindSystemTimeZoneById(clientTimeZone);
                    DateTime clientDateTime = TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, timeZoneInfo);

                    var currentDate = clientDateTime.ToString("dd-MM-yyyy");
                    string cacheKey = $"{user.dbPointer}~{user.UserId}~loginDetails";

                    if (isFirstLogin)
                    {
                        await updateScoreToUser(Db, user.UserId, pointsSetting.firstLogin, "onUserFirstLogin", user.UserId);
                    }
                    else
                    {
                        string lastLoginDateFromCache = RedisHelper.getItem(cacheKey);
                        if (!string.IsNullOrEmpty(lastLoginDateFromCache))
                        {
                            if (!lastLoginDateFromCache.Equals(currentDate, StringComparison.InvariantCultureIgnoreCase))
                            {
                                await updateScoreToUser(Db, user.UserId, pointsSetting.login, "onUserLogin", user.UserId);
                            }
                        }
                        else
                        {
                            await updateScoreToUser(Db, user.UserId, pointsSetting.login, "onUserLogin", user.UserId);
                        }
                    }
                    RedisHelper.saveItem(cacheKey, currentDate);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onUserLogin", ex, new { user.UserId }, user.dbPointer, true);
            }
        }

        public void onActivityLaunchedInBatch(MinimalisticUser user, int activityId, int batchId)
        {

        }

        public async Task onAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            try
            {
                var pointsSetting = await checkAndUpdateOverridePoint(user.dbPointer, getGamificationPointsSetting(user.dbPointer), moduleId, "classroomModuleCompletion");
                var eventIdentifier = "onClassroomModuleCompletion";
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var eventLog = (from logRecord in Db.Leaderboard_Log where logRecord.Event_Identifier == eventIdentifier && logRecord.User_Id == user.UserId && logRecord.Event_Entity_Id == moduleId select logRecord).FirstOrDefault();
                    if (eventLog != null)
                    {
                        if (isAbsent)
                        {
                            Db.Leaderboard_Log.Remove(eventLog);
                            var leaderBoardItem = Db.Leaderboard.FirstOrDefault(s => s.User_Id == user.UserId);
                            if (leaderBoardItem != null)
                            {
                                leaderBoardItem.Score -= eventLog.Points_Earned;
                            }
                            Db.SaveChanges();
                        }
                    }
                    else
                    {
                        if (!isAbsent)
                        {
                            await updateScoreToUser(Db, user.UserId, pointsSetting.classroomModuleCompletion, eventIdentifier, moduleId);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onAttendanceMarked", ex, new { moduleId, user.UserId, batchId, batchStartDate, batchEndDate, isAbsent }, user.dbPointer);
            }
        }

        public async Task onExternalILTAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(user.dbPointer);
                var eventIdentifier = "externalClassroomModuleCompletion";
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var eventLog = (from logRecord in Db.Leaderboard_Log where logRecord.Event_Identifier == eventIdentifier && logRecord.User_Id == user.UserId && logRecord.Event_Entity_Id == moduleId select logRecord).FirstOrDefault();
                    if (eventLog != null)
                    {
                        if (isAbsent)
                        {
                            Db.Leaderboard_Log.Remove(eventLog);
                            var leaderBoardItem = Db.Leaderboard.FirstOrDefault(s => s.User_Id == user.UserId);
                            if (leaderBoardItem != null)
                            {
                                leaderBoardItem.Score -= eventLog.Points_Earned;
                            }
                            Db.SaveChanges();
                        }
                    }
                    else
                    {
                        if (!isAbsent)
                        {
                            await updateScoreToUser(Db, user.UserId, pointsSetting.externalClassroomModuleCompletion, eventIdentifier, moduleId);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onExternalILTAttendanceMarked", ex, new { moduleId, user.UserId, batchId, batchStartDate, batchEndDate, isAbsent }, user.dbPointer);
            }
        }

        public async Task onClassroomSurveySubmitted(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(user.dbPointer);
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    // This method is called by typeform webhook. It may get called more than once if the azure function does not return expected result. i.e 200 OK. So getting log record and added this condition.
                    var leaderBoardLogRecord = (from log in Db.Leaderboard_Log
                                                where log.Event_Entity_Id == moduleId
                                                && log.Event_Identifier.Equals("onClassroomSurveySubmitted", StringComparison.InvariantCultureIgnoreCase)
                                                && log.User_Id == user.UserId
                                                select log).FirstOrDefault();
                    if (leaderBoardLogRecord == null)
                    {
                        await updateScoreToUser(Db, user.UserId, pointsSetting.classroomModuleSurveySubmission, "onClassroomSurveySubmitted", moduleId);
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onClassroomSurveySubmitted", ex, new { moduleId, user.UserId, batchId, batchStartDate, batchEndDate, isAbsent }, user.dbPointer);
            }
        }

        public async Task onClassroomModuleEnrolled(MinimalisticUser user, int moduleId, int batchId, bool isSelfEnrolled)
        {

        }

        public async Task onSelfPacedModuleSurveySubmitted(MinimalisticUser user, int moduleId)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(user.dbPointer);
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var leaderBoardLogRecord = (from log in Db.Leaderboard_Log
                                                where log.Event_Entity_Id == moduleId
                                                && log.Event_Identifier.Equals("onSelfPacedModuleSurveySubmitted", StringComparison.InvariantCultureIgnoreCase)
                                                && log.User_Id == user.UserId
                                                select log).FirstOrDefault();
                    if (leaderBoardLogRecord == null)
                    {
                        await updateScoreToUser(Db, user.UserId, pointsSetting.selfPacedModuleSurveySubmission, "onSelfPacedModuleSurveySubmitted", moduleId);
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onSelfPacedModuleSurveySubmitted", ex, new { moduleId, user.UserId }, user.dbPointer);
            }

        }

        public void onJourneyPushedToLearner(MinimalisticUser trainer, MinimalisticUser currUser, int journeyId)
        {

        }

        public async Task onMoocModuleCompleted(MinimalisticUser user, int moduleId)
        {
            try
            {
                var pointsSetting = await checkAndUpdateOverridePoint(user.dbPointer, getGamificationPointsSetting(user.dbPointer), moduleId, "moocModuleCompletion");
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {

                    await updateScoreToUser(Db, user.UserId, pointsSetting.moocModuleCompletion, "onMoocModuleCompleted", moduleId);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onMoocModuleCompleted", ex, new { moduleId, user.UserId }, user.dbPointer);
            }
        }

        public async Task onUserCreated(MinimalisticUser user)
        {

        }
        public async Task onUserCreated(List<MinimalisticUser> user, string dbPointer)
        {

        }
        public async Task onUserCreated(List<MinimalisticUser> user)
        {

        }
        public async Task onUserAttributeChanged(MinimalisticUser user, List<UserAttributeChange> userAttributeChanges)
        {

        }
        public async Task onJourneyCompleted(MinimalisticUser user, int journeyId, string journeyName)
        {
            try
            {
                var pointsSetting = await checkAndUpdateOverridePoint(user.dbPointer, getGamificationPointsSetting(user.dbPointer), journeyId, "journeyCompletion");
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    await updateScoreToUser(Db, user.UserId, pointsSetting.journeyCompletion, "onJourneyCompleted", journeyId);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onJourneyCompleted", ex, new { journeyName, journeyId, user.UserId }, user.dbPointer);
            }
        }

        public async Task onJourneyProgress(string dbPointer, List<int> userIds, int journeyId)
        {
        }

        public async Task onArtifactArticleCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(user.dbPointer);
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    await updateScoreToUser(Db, user.UserId, pointsSetting.artifactArticleCompletion, "onArtifactArticleCompleted", clientArtifactId);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onArtifactArticleCompleted", ex, new { clientArtifactId, artifactId, user.UserId }, user.dbPointer);
            }
        }

        public async Task onArtifactVideoCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(user.dbPointer);
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    await updateScoreToUser(Db, user.UserId, pointsSetting.artifactVideoCompletion, "onArtifactVideoCompleted", clientArtifactId);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onArtifactVideoCompleted", ex, new { clientArtifactId, artifactId, user.UserId }, user.dbPointer);
            }

        }

        public async Task onArtifactPodcastCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(user.dbPointer);
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    await updateScoreToUser(Db, user.UserId, pointsSetting.artifactPodcastCompletion, "onArtifactPodcastCompleted", clientArtifactId);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onArtifactPodcastCompleted", ex, new { clientArtifactId, artifactId, user.UserId }, user.dbPointer);
            }
        }

        public async Task onClassroomModuleCompleted(MinimalisticUser user, int moduleId, int batchId = 0)
        {

        }

        public async Task onLiveModuleCompleted(MinimalisticUser user, int moduleId, string eventIdentifier)
        {
            try
            {
                var pointsSetting = getGamificationPointsSetting(user.dbPointer);
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    if (eventIdentifier == "onAttendLiveClass")
                        await updateScoreToUser(Db, user.UserId, pointsSetting.attendLiveClass, "onAttendLiveClass", moduleId);
                    else if (eventIdentifier == "onWatchRecordingReplay")
                        await updateScoreToUser(Db, user.UserId, pointsSetting.watchRecordingReplay, "onWatchRecordingReplay", moduleId);
                    else
                        await updateScoreToUser(Db, user.UserId, pointsSetting.attendLiveClassAndWatchRecordingReplay, "onAttendLiveClassAndWatchRecordingReplay", moduleId);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onLiveModuleCompleted", ex, new { eventIdentifier, moduleId, user.UserId }, user.dbPointer);
            }
        }
        private int getSkillIdForActivityId(Skilltron_ClientConnection Db, int activityId)
        {
            var skillId = (from moduleActivityMapping in Db.Module_Activities_Mapping
                           join module in Db.Modules on moduleActivityMapping.Module_ID equals module.Module_ID
                           where moduleActivityMapping.Activity_ID == activityId
                           select module.Skill_ID).FirstOrDefault();

            return skillId;
        }
        private int getSkillIdForModuleId(Skilltron_ClientConnection Db, int moduleId)
        {
            var skillId = (from module in Db.Modules
                           where module.Module_ID == moduleId
                           select module.Skill_ID).FirstOrDefault();

            return skillId;
        }
        private int getSkillIdForBuzzPost(Skilltron_ClientConnection Db, int buzzPostId)
        {
            var buzzPost = (from buzz in Db.BuzzPosts
                            where buzz.BuzzPost_Id == buzzPostId
                            select buzz).FirstOrDefault();

            if (buzzPost != null && buzzPost.BuzzPost_Share_Type == 3)
            {
                return buzzPost.Buzz_Context_Id;
            }

            return 0;
        }
        private int getSkillIdForBuzzPostComment(Skilltron_ClientConnection Db, int buzzPostCommentId)
        {
            var buzzPost = (from buzzComment in Db.BuzzPost_Comments
                            join buzz in Db.BuzzPosts on buzzComment.BuzzPost_Id equals buzz.BuzzPost_Id
                            where buzzComment.Comment_Id == buzzPostCommentId
                            select buzz).FirstOrDefault();

            if (buzzPost != null && buzzPost.BuzzPost_Share_Type == 3)
            {
                return buzzPost.Buzz_Context_Id;
            }

            return 0;
        }
        private List<string> getModuleEventIdentifiers()
        {
            List<string> moduleEventIdentifiers = new List<string>
            {
                "onselfpacedmodulecompleted",
                "onearlyselfpacedmodulecompletion",
                "onclassroommodulecompletion",
                "externalclassroommodulecompletion",
                "onclassroomsurveysubmitted",
                "onselfpacedmodulesurveysubmitted",
                "onmoocmodulecompleted"
            };
            return moduleEventIdentifiers;
        }
        private List<string> getActivityEventIdentifiers()
        {
            List<string> activityEventIdentifiers = new List<string>
            {
                "onmaxscorecredit",
                "ondocumentactivitycompleted",
                "onassignmentactivitycompleted",
                "onquizactivitypasscompleted",
                "onquizactivityfailcompleted",
                "onweblinkactivitycompleted",
                "onvideoactivitycompleted",
                "oninteractiveactivitycompleted",
                "onyoutubeactivitycompleted",
                "onflashcardactivitycompleted",
                "onselfpacedmoduleactivitycompleted"
            };
            return activityEventIdentifiers;
        }

        public void onAssessmentGraded(MinimalisticUser trainerUser, int userId, int assessmentId)
        {

        }

        public async Task onLiveModuleProgress(MinimalisticUser user, int moduleId)
        {
            try
            {
                //to delete log if the threshold is not met after continued session synced
                var eventIdentifier = "onAttendLiveClass";
                using (Skilltron_ClientConnection Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    string query = @"declare @points decimal=0,@count int=0
                                    set @points = (select Sum(Points_Earned) from Leaderboard_Log WHERE Event_Entity_Id = @entityId
                                        AND Event_Identifier = @eventIdentifier AND User_Id = @userId)
										
                                delete from Leaderboard_Log WHERE Event_Entity_Id = @entityId
                                        AND Event_Identifier = @eventIdentifier AND User_Id = @userId
										set @count = (select @@ROWCOUNT)
									 IF EXISTS(select 1 from Leaderboard where User_Id = @userId) and @count > 0
                                    BEGIN
	                                    UPDATE Leaderboard SET Score = Score - @points,Available_Points = ((Score - @points) - Redeemed_Points),Updated_On = GETUTCDATE() where User_Id = @userId
                                    END
                                    ";
                    DynamicParameters queryParameters = new DynamicParameters();
                    queryParameters.Add("@entityId", moduleId);
                    queryParameters.Add("@eventIdentifier", eventIdentifier);
                    queryParameters.Add("@userId", user.UserId);

                    await Db.Database.Connection.ExecuteAsync(query, queryParameters, commandTimeout: 600);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in LeaderBoardAction.onLiveModuleProgress", ex, new { moduleId, user.UserId }, user.dbPointer);
            }

        }
    }

}