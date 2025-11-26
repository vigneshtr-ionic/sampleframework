using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;
using System.Threading.Tasks;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Observables
{
    public class ApplicationEventsLogger : IApplicationEvents
    {

        public async Task onBuzzPostCreated(MinimalisticUser currUser, int buzzPostId)
        {
            LogHelper.logInfo($"BuzzpostCreated-{currUser.dbPointer}-{currUser.UserId}-{buzzPostId}");
        }
        public async Task onBuzzPostCommentCreated(MinimalisticUser currUser, int buzzPostId, int buzzPostCommentId)
        {
            LogHelper.logInfo($"BuzzpostCommentCreated-{currUser.dbPointer}-{currUser.UserId}-{buzzPostId}-{buzzPostCommentId}");
        }

        public async Task onMaxScoreCredit(MinimalisticUser user, int activityId, int activityType)
        {
            LogHelper.logInfo($"MaxScoreCredit-{user.dbPointer}-{user.UserId}-{activityId}-{activityType}");
        }

        public async Task onSelfPacedModuleActivityCompleted(MinimalisticUser user, int activityId)
        {
            LogHelper.logInfo($"SelfpacedModuleActivityCompleted-{user.dbPointer}-{user.UserId}-{activityId}");
        }

        public async Task onSelfPacedModuleCompleted(MinimalisticUser user, int moduleId, bool isEarlyCompletion)
        { 
            LogHelper.logInfo($"SelfpacedModuleCompleted-{user.dbPointer}-{user.UserId}-{moduleId}-{isEarlyCompletion}");
        }

        public async Task onUserLogin(MinimalisticUser user,bool isFirstLogin)
        {
            LogHelper.logInfo($"userLogin-{user.dbPointer}-{user.UserId}-{isFirstLogin}");
        }

        public void onActivityLaunchedInBatch(MinimalisticUser user, int activityId, int batchId)
        {
            LogHelper.logInfo($"onActivityLaunchedInBatch-{user.dbPointer}-{user.UserId}-{activityId}-{batchId}");
        }

        public async Task onAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            LogHelper.logInfo($"onAttendanceMarked-{user.dbPointer}-{user.UserId}-{moduleId}-{batchId}-{batchStartDate}-{batchEndDate}-{isAbsent}");
        }

        public async Task onClassroomSurveySubmitted(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            LogHelper.logInfo($"onClassroomSurveySubmitted-{user.dbPointer}-{user.UserId}-{moduleId}-{batchId}-{batchStartDate}-{batchEndDate}-{isAbsent}");
        }

        public async Task onClassroomModuleEnrolled(MinimalisticUser user, int moduleId, int batchId, bool isSelfEnrolled)
        {

        }
       
        public async Task onSelfPacedModuleSurveySubmitted(MinimalisticUser user, int moduleId)
        {
            LogHelper.logInfo($"onSelfPacedModuleSurveySubmitted-{user.dbPointer}-{user.UserId}-{moduleId}");
        }

        public void onJourneyPushedToLearner(MinimalisticUser trainer, MinimalisticUser currUser, int journeyId)
        {
            LogHelper.logInfo($"onJourneyPushedToLearner-{currUser.dbPointer}-{trainer.UserId}-{currUser.UserId}-{journeyId}");
        }

        public async Task onMoocModuleCompleted(MinimalisticUser user, int moduleId)
        {
            LogHelper.logInfo($"MoocModuleCompleted-{user.dbPointer}-{user.UserId}-{moduleId}");
        }

        public async Task onExternalILTAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            LogHelper.logInfo($"External ILT Attendance Marked-{user.dbPointer}-{user.UserId}-{moduleId}");
        }

        public async Task onUserCreated(MinimalisticUser user)
        {
            LogHelper.logInfo($"New user created-{user.dbPointer}-{user.UserId}");
        }
        public async Task onUserCreated(List<MinimalisticUser> users, string dbPointer)
        {
            LogHelper.logInfo($"New user createds-{dbPointer}-{users.Count}");
        }
        public async Task onUserAttributeChanged(MinimalisticUser user, List<UserAttributeChange> userAttributeChanges)
        {
            LogHelper.logInfo($"User attribute values changed for user - {user.UserId}-{user.dbPointer}");
        }
        public async Task onJourneyCompleted(MinimalisticUser user, int journeyId, string journeyName)
        {
            LogHelper.logInfo($"Journey completed by user -{user.dbPointer}-{user.UserId}-{journeyId}");
        }

        public async Task onJourneyProgress(string dbPointer, List<int> userIds, int journeyId)
        {
            LogHelper.logInfo($"Journey progressed by user -{dbPointer}-{String.Join(",",userIds)}-{journeyId}");
        }

        public async Task onArtifactArticleCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
            LogHelper.logInfo($"Artifact (Article) completed by user -{user.dbPointer}-{user.UserId}-{clientArtifactId}-{artifactId}");
        }

        public async Task onArtifactVideoCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
            LogHelper.logInfo($"Artifact (Video) completed by user -{user.dbPointer}-{user.UserId}-{clientArtifactId}-{artifactId}");
        }

        public async Task onClassroomModuleCompleted(MinimalisticUser user, int moduleId, int batchId = 0)
        {
            LogHelper.logInfo($"Classroom module completed by user -{user.dbPointer}-{user.UserId}-{moduleId}");
        }

        public async Task onLiveModuleCompleted(MinimalisticUser user, int moduleId, string eventIdentifier)
        {
            LogHelper.logInfo($"Live module completed by user -{user.dbPointer}-{user.UserId}-{moduleId}");
        }

        public async Task onArtifactPodcastCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
            LogHelper.logInfo($"Artifact (Podcast) completed by user -{user.dbPointer}-{user.UserId}-{clientArtifactId}-{artifactId}");
        }

        public void onAssessmentGraded(MinimalisticUser trainerUser, int userId, int assessmentId)
        {
            
        }

        public async Task onLiveModuleProgress(MinimalisticUser user, int moduleId)
        {
            
        }
    }
}