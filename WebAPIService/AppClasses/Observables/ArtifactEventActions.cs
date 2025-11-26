using Azure.Messaging.EventGrid;
using Azure.Messaging;
using Azure;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using System.Reflection;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Constants;
using System.Threading.Tasks;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Models;
using System.Configuration;
using DisprzEventCore.Enums;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;

namespace WebApiService.AppClasses.Observables
{
    public class ArtifactEventActions : IUserEvents
    {
        public async Task onArtifactComplete(int userId, string dbPointer, string artifactId, object eventData)
        {
            var metaData = eventData.GetPropertyValue("meta");
            var topicKey = AppHelpers.getExternalConfigUrl(ExternalConfigs.MODULECOMPLETIONEVENTTOPIC, dbPointer);
            var artifactCompletionEventPayload = new EventPayload()
            {
                UserId = userId,
                DbPointer = dbPointer,
                ContentId = artifactId,
                ContentType = UserEventLoggerItemType.ARTIFACT,
                Region = metaData.GetPropertyValue("Region").ToString()
            };
            var artifactCompletionCloudEvent = new CloudEventPayload()
            {
                cloudEventSource = $"/{UserEventLoggerItemType.ARTIFACT}",
                cloudEventType = CloudEventTypes.MODULE_COMPLETION_EVENT_TYPE,
                cloudEventSubject = CloudEventSubjects.ARTIFACT_COMPLETED,
                eventPayload = artifactCompletionEventPayload
            };

            try
            {
                var eventConfig = AppHelpers.getEventConfig();
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("skilltronApiUrl"), "EVENT", CloudEventTypes.ARTIFACT_COMPLETION_EVENT_TYPE, null, artifactCompletionEventPayload, new MessageContext(dbPointer.ToLower(), ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.EVENT_HANDLER));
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

        public Task onModuleEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return Task.CompletedTask;
        }

        public async Task onModuleUnEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return;
        }

        public void onModuleView(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return;
        }

        public async Task onModuleComplete(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return;
        }

        public Task onModuleProgress(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return Task.CompletedTask;
        }
    }
}