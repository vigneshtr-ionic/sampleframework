using Aspose.Pdf;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Diagnostics;
using System.Linq;
using System.Net;
using System.Runtime.Remoting.Messaging;
using System.Text;
using System.Threading.Tasks;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Recommendations;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.Utils;
using DisprzCommonLibrary.Models.Enums;

namespace WebApiService.AppClasses.Observables
{
    public class UserEventLogger : IUserEvents
    {
        public readonly string LOGGER_API_URL = CustomConfigurationProvider.AppSettings("UserEventLoggerEndPoint");
        public readonly string LOGGER_API_KEY = CustomConfigurationProvider.AppSettings("UserEventLoggerApiKey");

        public readonly string RECO_GEN_TRIGGER_URL = CustomConfigurationProvider.AppSettings("ArtifactRecoTriggerEndpoint");
        public readonly string RECO_GEN_API_KEY = CustomConfigurationProvider.AppSettings("ArtifactRecoTriggerApiKey");

        private sealed class ArtifactUserEvents
        {
            private ArtifactUserEvents() { }
            public static readonly string ARTIFACT_COMPLETE = "artifact_complete";
            public static readonly string ARTIFACT_VIEW = "artifact_view";
        }

        private sealed class ModuleUserEventsTypes
        {
            private ModuleUserEventsTypes() { }
            public static readonly string MODULE_ENROLL = "module_enroll";
            public static readonly string MODULE_COMPLETE = "module_complete";
            public static readonly string MODULE_VIEW = "module_view";
        }

        internal void logUserEvent(int userId, string dbPointer, object eventData, string eventType)
        {
            var context = HttpContext.Current;
            TaskWithContext.Run(() => {
                CallContext.HostContext = context;
                var loggerWebClient = getWebClientWithHeaders(LOGGER_API_KEY);
                loggerWebClient.UploadString(LOGGER_API_URL, JsonConvert.SerializeObject(new UserEventLog
                {
                    userId = userId,
                    dbPointer = dbPointer,
                    eventType = eventType,
                    time = DateTime.UtcNow,
                    eventData = eventData
                }));

                if(eventType == ArtifactUserEvents.ARTIFACT_VIEW || eventType == ArtifactUserEvents.ARTIFACT_COMPLETE)
                {
                    var recoWebClient = getWebClientWithHeaders(RECO_GEN_API_KEY);
                    var excludedArtifactIds = new List<string>();
                    var excludes = new Dictionary<string, dynamic>();
                    var includes = new Dictionary<string, dynamic>();
                    var scoringProfile = new Dictionary<string, dynamic>();
                    var skillFramework = 1;
                    using (var db = new Skilltron_ClientConnection(dbPointer))
                    {
                        excludedArtifactIds = db.Artifact_Audiences
                            .Where(a => a.User_Id == userId)
                            .Select(a => a.Artifact_Id).ToList();

                        var clientModuleCfg = AppHelpers.getPlatformModuleConfiguration(db);
                        if (clientModuleCfg != null && clientModuleCfg.ArtifactModuleConfig != null)
                        {
                            if(excludedArtifactIds.Count > 0)
                            {
                                excludes.Add("id", excludedArtifactIds);
                            }
                            foreach (var filter in ArtifactEntityHelper.getAdditionalFilters(db, userId, out bool returnEmptyResults, clientModuleCfg))
                            {
                                (filter.FilterMode == "excludes" ? excludes : includes).Add(filter.FieldName, filter.Values);
                            }
                            foreach (var profile in clientModuleCfg.ArtifactModuleConfig.ScoringProfiles)
                            {
                                scoringProfile.Add(profile.FieldName, profile.Score);
                            }
                            skillFramework = clientModuleCfg.ArtifactModuleConfig.SkillFramework;
                        }
                    }
                    recoWebClient.UploadString(RECO_GEN_TRIGGER_URL, JsonConvert.SerializeObject(new
                    {
                        userId,
                        dbPointer,
                        excludedArtifactIds,
                        excludes,
                        includes,
                        scoringProfile,
                        skillFramework
                    }));
                }

                if(eventType == ModuleUserEventsTypes.MODULE_COMPLETE 
                    || eventType == ModuleUserEventsTypes.MODULE_ENROLL
                    || eventType == ModuleUserEventsTypes.MODULE_VIEW)
                {
                    DBModuleEntityHelper.triggerModuleRecommendationGenerationForUser(userId, dbPointer);
                }
            });
        }

        internal WebClient getWebClientWithHeaders(string apiKey)
        {
            return new WebClient
            {
                Headers =
                    {
                        ["Content-type"] = "application/json",
                        ["x-api-key"] = apiKey
                    },
                Encoding = Encoding.UTF8
            };
        }

        public async Task onArtifactComplete(int userId, string dbPointer, string artifactId, object eventData)
        {
            try
            {
                this.logUserEvent(userId, dbPointer, eventData, ArtifactUserEvents.ARTIFACT_COMPLETE);
                RecommendationsProfileBuilder.checkAndLogArtefactRecommendationData(artifactId, userId, dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in UserEventLogger.onArtifactComplete", ex, new { userId, artifactId, eventData }, dbPointer);
            }
        }

        public void onArtifactView(int userId, string dbPointer, object eventData)
        {
            try
            {
                this.logUserEvent(userId, dbPointer, eventData, ArtifactUserEvents.ARTIFACT_VIEW);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in UserEventLogger.onArtifactView", ex, new { userId, eventData }, dbPointer);
            }
        }

        public async Task onModuleUnEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {

        }

        public void onModuleView(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            try 
            { 
                if(moduleType == ModuleTypes.MOOC || moduleType == ModuleTypes.SELFPACED)
                {
                    this.logUserEvent(userId, dbPointer, eventData, ModuleUserEventsTypes.MODULE_VIEW);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in UserEventLogger.onModuleView", ex, new { userId, moduleId,moduleType, eventData }, dbPointer);
            }
        }

        public Task onModuleEnroll(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            try 
            {
                if (moduleType == ModuleTypes.MOOC || moduleType == ModuleTypes.SELFPACED)
                {
                    this.logUserEvent(userId, dbPointer, eventData, ModuleUserEventsTypes.MODULE_ENROLL);
                }
                return Task.CompletedTask;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in UserEventLogger.onModuleView", ex, new { userId, moduleId, moduleType, eventData }, dbPointer);
                return Task.CompletedTask;
            }
        }

        public async Task onModuleComplete(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            try
            {
                if (moduleType == ModuleTypes.MOOC || moduleType == ModuleTypes.SELFPACED)
                {
                    this.logUserEvent(userId, dbPointer, eventData, ModuleUserEventsTypes.MODULE_COMPLETE);
                }

                RecommendationsProfileBuilder.checkAndLogModuleRecommendationData(moduleId, userId, dbPointer);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Exception in UserEventLogger.onModuleComplete", ex, new { userId, moduleId, moduleType, eventData }, dbPointer);
            }
        }
        public Task onModuleProgress(int userId, string dbPointer, int moduleId, ModuleTypes moduleType, object eventData)
        {
            return Task.CompletedTask;
        }
    }
}