using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Observables
{
    interface IApplicationEvents
    {
        Task onBuzzPostCreated(MinimalisticUser currUser, int buzzPostId);
        Task onBuzzPostCommentCreated(MinimalisticUser currUser, int buzzPostId, int buzzPostCommentId);
        Task onUserLogin(MinimalisticUser user, bool isFirstLogin);
        Task onUserCreated(MinimalisticUser user);
        Task onUserCreated(List<MinimalisticUser> users, string dbPointer);
        Task onUserAttributeChanged(MinimalisticUser user, List<UserAttributeChange> userAttributeChanges);

        Task onMaxScoreCredit(MinimalisticUser user, int activityId, int activityType);

        Task onSelfPacedModuleCompleted(MinimalisticUser user, int moduleId, bool isEarlyCompletion);
        Task onSelfPacedModuleActivityCompleted(MinimalisticUser user, int activityId);
        Task onSelfPacedModuleSurveySubmitted(MinimalisticUser user, int moduleId);

        void onActivityLaunchedInBatch(MinimalisticUser user, int activityId, int batchId);

        Task onAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent);
        Task onExternalILTAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent);
        Task onClassroomSurveySubmitted(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent);
        Task onClassroomModuleEnrolled(MinimalisticUser user, int moduleId, int batchId, bool isSelfEnrolled);
        void onJourneyPushedToLearner(MinimalisticUser trainer, MinimalisticUser currUser, int journeyId);
        Task onMoocModuleCompleted(MinimalisticUser user, int moduleId);

        Task onJourneyCompleted(MinimalisticUser user, int journeyId, string journeyName);

        Task onJourneyProgress(string dbPointer, List<int> userIds, int journeyId);

        Task onArtifactArticleCompleted(MinimalisticUser user, int clientArtifactId, string artifactId);
        Task onArtifactVideoCompleted(MinimalisticUser user, int clientArtifactId, string artifactId);
        Task onArtifactPodcastCompleted(MinimalisticUser user, int clientArtifactId, string artifactId);

        Task onClassroomModuleCompleted(MinimalisticUser user, int moduleId, int batchId = 0);
        Task onLiveModuleCompleted(MinimalisticUser user, int moduleId,string eventIdentifier);
        Task onLiveModuleProgress(MinimalisticUser user, int moduleId);
        void onAssessmentGraded(MinimalisticUser trainerUser, int learnerId, int assessmentId);   
    }
}
