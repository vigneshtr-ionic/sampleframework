using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Configuration;
using System.Diagnostics;
using System.Threading.Tasks;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using DisprzCommonLibrary.Models.Enums;

namespace WebApiService.AppClasses.Observables
{
    public class ModuleEventActions : IUserEvents
    {
        public async Task onModuleComplete(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            var metaData = eventData.GetPropertyValue("meta");
            var topicKey = AppHelpers.getExternalConfigUrl(ExternalConfigs.MODULECOMPLETIONEVENTTOPIC, dbPointer);
            var moduleCompletionEventRequest = new ModuleEventPayload()
            {
                DbPointer = dbPointer,
                ContentId = moduleId.ToString(),
                ContentType = UserEventLoggerItemType.MODULE,
                UserId = userId,
                BatchId = int.TryParse(metaData.GetPropertyValue("batchId")?.ToString(), out var parsedBatchId)
                            ? parsedBatchId
                            : 0,
                Region = metaData.GetPropertyValue("Region").ToString()
            };
            var moduleCompletionCloudEvent = new CloudEventPayload()
            {
                cloudEventSource = $"/{UserEventLoggerItemType.MODULE}",
                cloudEventType = CloudEventTypes.MODULE_COMPLETION_EVENT_TYPE,
                cloudEventSubject = CloudEventSubjects.MODULE_COMPLETED,
                eventPayload = moduleCompletionEventRequest
            };

            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", CloudEventTypes.MODULE_COMPLETION_EVENT_TYPE, null, moduleCompletionEventRequest, new MessageContext(dbPointer.ToLower(), ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.EVENT_HANDLER));
                _ = await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error publishing event via event core framework ", e);
            }
        }

        public void onArtifactView(int userId, string dbPointer, object eventData)
        {
            return;
        }

        public async Task onArtifactComplete(int userId, string dbPointer, string artifactId, object eventData)
        {
            return;
        }

        public async Task onModuleEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            var moduleEnrollmentEventRequest = new
            {
                UserId = userId,
                ModuleId = moduleId,
                ContentId = moduleId.ToString(),
                ContentType = UserEventLoggerItemType.MODULE
            };

            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", CloudEventTypes.MODULE_ENROLLED_EVENT_TYPE, null, moduleEnrollmentEventRequest, new MessageContext(dbPointer.ToLower(), ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.EVENT_HANDLER));
                _ = await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error publishing module enrolled event via event core framework ", e);
            }
        }

        public async Task onModuleUnEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            var moduleEnrollmentEventRequest = new
            {
                DbPointer = dbPointer,
                ContentId = moduleId.ToString(),
                ContentType = UserEventLoggerItemType.MODULE,
                UserId = userId,
                ModuleId = moduleId
            };

            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", CloudEventTypes.MODULE_UNENROLLED_EVENT_TYPE, null, moduleEnrollmentEventRequest, new MessageContext(dbPointer.ToLower(), ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.EVENT_HANDLER));
                _ = await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error publishing module unenrolled event via event core framework ", e);
            }

        }

        public void onModuleView(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return;
        }

        public async Task onModuleProgress(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            //var data = DBEntityHelper.getModuleAudienceDetails(dbPointer, userId, moduleId);
            //var moduleActivityViewCount = DBEntityHelper.GetModuleActivityViewCount(dbPointer, userId, moduleId);
            //var shouldFireEvent = true;
            //if (moduleType == ModuleTypes.SELFPACED || moduleType == ModuleTypes.CLASSROOM)
            //    shouldFireEvent = moduleActivityViewCount == 1;

            //if (data != null && shouldFireEvent)
            //{
            //    var moduleProgressEventRequest = new
            //    {
            //        UserId = userId,
            //        ModuleId = moduleId,
            //        StartedOn = data.StartedOn,
            //        ProgressPercentage = data.ProgressPercentage,
            //        TimeSpent = data.TimeSpent,
            //        ActualDuration = data.ActualDuration,
            //        ModuleName = data.ModuleName,
            //        SkillName = data.SkillName
            //    };
            //    try
            //    {
            //        var eventConfig = AppHelpers.getEventConfig();
            //        var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("skilltronApiUrl"), "EVENT", CloudEventTypes.MODULE_PROGRESS_EVENT_TYPE, null, moduleProgressEventRequest, new MessageContext(dbPointer.ToLower(), ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.EVENT_HANDLER));
            //        _ = await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            //    }
            //    catch (Exception e)
            //    {
            //        LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error publishing module progress event via event core framework ", e);
            //    }
            //}
        }
    }
}