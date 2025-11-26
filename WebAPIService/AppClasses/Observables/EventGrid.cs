using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Threading.Tasks;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Observables
{
    public class EventGrid : IApplicationEvents
    {
        public void onActivityLaunchedInBatch(MinimalisticUser user, int activityId, int batchId)
        {

        }

        public async Task onArtifactArticleCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {

        }

        public async Task onArtifactPodcastCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {

        }

        public async Task onArtifactVideoCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {

        }

        public void onAssessmentGraded(MinimalisticUser trainerUser, int learnerId, int assessmentId)
        {

        }

        public async Task onAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {

        }

        public async Task onBuzzPostCommentCreated(MinimalisticUser currUser, int buzzPostId, int buzzPostCommentId)
        {

        }

        public async Task onBuzzPostCreated(MinimalisticUser currUser, int buzzPostId)
        {

        }

        public async Task onClassroomModuleCompleted(MinimalisticUser user, int moduleId, int batchId = 0)
        {
            var eventRequest = new
            {
                DbPointer = user.dbPointer,
                ContentId = moduleId.ToString(),
                ContentType = UserEventLoggerItemType.MODULE,
                UserId = user.UserId,
                ModuleId = moduleId
            };

            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", CloudEventTypes.EVENT_GRID_CLASSROOM_MODULE_COMPLETION, null, eventRequest, new MessageContext(user.dbPointer.ToLower(), ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.EVENT_HANDLER));
                _ = await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error publishing classroom module completed event via event core framework ", e);
            }
        }

        public async Task onClassroomModuleEnrolled(MinimalisticUser user, int moduleId, int batchId, bool isSelfEnrolled)
        {

        }

        public async Task onClassroomSurveySubmitted(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {

        }

        public async Task onExternalILTAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {

        }

        public async Task onJourneyCompleted(MinimalisticUser user, int journeyId, string journeyName)
        {

        }

        public async Task onJourneyProgress(string dbPointer, List<int> userIds, int journeyId)
        {

        }

        public void onJourneyPushedToLearner(MinimalisticUser trainer, MinimalisticUser currUser, int journeyId)
        {

        }

        public async Task onLiveModuleCompleted(MinimalisticUser user, int moduleId, string eventIdentifier)
        {
            var eventRequest = new
            {
                DbPointer = user.dbPointer,
                ContentId = moduleId.ToString(),
                ContentType = UserEventLoggerItemType.MODULE,
                UserId = user.UserId,
                ModuleId = moduleId
            };

            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", CloudEventTypes.EVENT_GRID_LIVE_MODULE_COMPLETION, null, eventRequest, new MessageContext(user.dbPointer.ToLower(), ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.EVENT_HANDLER));
                _ = await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error publishing live module completed event via event core framework ", e);
            }
        }

        public async Task onLiveModuleProgress(MinimalisticUser user, int moduleId)
        {

        }

        public async Task onMaxScoreCredit(MinimalisticUser user, int activityId, int activityType)
        {

        }

        public async Task onMoocModuleCompleted(MinimalisticUser user, int moduleId)
        {
            var eventRequest = new
            {
                DbPointer = user.dbPointer,
                ContentId = moduleId.ToString(),
                ContentType = UserEventLoggerItemType.MODULE,
                UserId = user.UserId,
                ModuleId = moduleId
            };

            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", CloudEventTypes.EVENT_GRID_MOOC_MODULE_COMPLETION, null, eventRequest, new MessageContext(user.dbPointer.ToLower(), ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.EVENT_HANDLER));
                _ = await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error publishing mooc module completed event via event core framework ", e);
            }
        }

        public async Task onSelfPacedModuleActivityCompleted(MinimalisticUser user, int activityId)
        {

        }

        public async Task onSelfPacedModuleCompleted(MinimalisticUser user, int moduleId, bool isEarlyCompletion)
        {
            var eventRequest = new
            {
                DbPointer = user.dbPointer,
                ContentId = moduleId.ToString(),
                ContentType = UserEventLoggerItemType.MODULE,
                UserId = user.UserId,
                ModuleId = moduleId
            };

            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", CloudEventTypes.EVENT_GRID_SELFPACED_MODULE_COMPLETION, null, eventRequest, new MessageContext(user.dbPointer.ToLower(), ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.EVENT_HANDLER));
                _ = await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error publishing selfpaced module completed event via event core framework ", e);
            }
        }

        public async Task onSelfPacedModuleSurveySubmitted(MinimalisticUser user, int moduleId)
        {

        }

        public async Task onUserAttributeChanged(MinimalisticUser user, List<UserAttributeChange> userAttributeChanges)
        {

        }

        public async Task onUserCreated(MinimalisticUser user)
        {

        }
        public async Task onUserCreated(List<MinimalisticUser> user, string dbPointer)
        {

        }

        public async Task onUserLogin(MinimalisticUser user, bool isFirstLogin)
        {

        }
    }
}