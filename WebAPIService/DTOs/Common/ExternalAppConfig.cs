namespace WebApiService.DTOs.Common
{
    public class ExternalAppConfig
    {
        public ExternalAppConfig()
        {

        }
        public ExternalAppConfig(ExternalAppConfig defaultConfig)
        {
            gameinarApiUrl = defaultConfig.gameinarApiUrl;
            LiveMicroserviceUrl = defaultConfig.LiveMicroserviceUrl;
            videoserviceApiUrl = defaultConfig.videoserviceApiUrl;
            videoserviceApiKey = defaultConfig.videoserviceApiKey;
            NotificationServiceUrl = defaultConfig.NotificationServiceUrl;
            DisprzFunctionsApiUrl = defaultConfig.DisprzFunctionsApiUrl;
            WalletServiceUrl = defaultConfig.WalletServiceUrl;
            DisprzIntegrationUrl = defaultConfig.DisprzIntegrationUrl;
            EvaluationServiceUrl = defaultConfig.EvaluationServiceUrl;
            clientAuthAPIUrl = defaultConfig.clientAuthAPIUrl;
            lokaliseServiceUrl = defaultConfig.lokaliseServiceUrl;
            rateLimiterRedisConnectionString = defaultConfig.rateLimiterRedisConnectionString;
            telemetryConnectionString = defaultConfig.telemetryConnectionString;
            SkillOrientedLearningServiceUrl = defaultConfig.SkillOrientedLearningServiceUrl;
            LiveSessionEntityManagementServiceUrl = defaultConfig.LiveSessionEntityManagementServiceUrl;
            azureEventGridEndpointUrl = defaultConfig.azureEventGridEndpointUrl;
            moduleCompletionEventTopic = defaultConfig.moduleCompletionEventTopic;
            HostedModuleHelperServiceUrl = defaultConfig.HostedModuleHelperServiceUrl;
            ojtApiUrl = defaultConfig.ojtApiUrl;
            faceControllerApiUrl = defaultConfig.faceControllerApiUrl;
            MoocProviderConnectorsEndpoint = defaultConfig.MoocProviderConnectorsEndpoint;
            DisprzFunctionsDotNet5ApiUrl = defaultConfig.DisprzFunctionsDotNet5ApiUrl;
            searchServiceUrl = defaultConfig.searchServiceUrl;
            modularQuizMicroServiceAPIUrl = defaultConfig.modularQuizMicroServiceAPIUrl;
    }
        public string gameinarApiUrl { get; set; }
        public string LiveMicroserviceUrl { get; set; }
        public string videoserviceApiUrl { get; set; }
        public string videoserviceApiKey { get; set; }
        public string NotificationServiceUrl { get; set; }
        public string DisprzFunctionsApiUrl { get; set; }
        public string WalletServiceUrl { get; set; }
        public string DisprzIntegrationUrl { get; set; }
        public string EvaluationServiceUrl { get; set; }
        public string clientAuthAPIUrl { get; set; }
        public string lokaliseServiceUrl { get; set; }
        public string rateLimiterRedisConnectionString { get; set; }
        public string telemetryConnectionString { get; set; }

        public string SkillOrientedLearningServiceUrl { get; set; }
        public string LiveSessionEntityManagementServiceUrl { get; set; }
        public string azureEventGridEndpointUrl { get; set; }
        public string moduleCompletionEventTopic { get; set; }
        public string HostedModuleHelperServiceUrl { get; set; }
        public string ojtApiUrl { get; set; }
        public string faceControllerApiUrl { get; set; }
        public string MoocProviderConnectorsEndpoint { get; set; }
        public string DisprzFunctionsDotNet5ApiUrl { get; set; }
        public string searchServiceUrl { get; set; }
        public string modularQuizMicroServiceAPIUrl { get; set; }
    }

    public enum ExternalConfigs
    {
        GAMEINARAPIURL = 1,
        LIVEMICROSERVICEURL = 2,
        VIDEOSERVICEAPIURL = 3,
        VIDEOSERVICEAPIKEY = 4,
        NOTIFICATIONSERVICEURL = 5,
        DISPRZFUNCTIONSAPIURL = 6,
        WALLETSERVICEURL = 8,
        DISPRZINTEGRATIONURL = 9,
        EVALUATIONSERVICEURL = 10,
        CLIENTAUTHAPIURL = 11,
        LOKALISESERVICEURL = 12,
        RATELIMITERREDISCONNECTIONSTRING = 13,
        TELEMETRYCONNECTIONSTRING = 14,
        SKILLORIENTEDLEARNINGSERVICE = 15,
        LIVESESSIONENTITYMANAGEMENTSERVICEURL = 16,
        AZUREEVENTGRIDENDPOINTURL = 17,
        MODULECOMPLETIONEVENTTOPIC = 18,
        HOSTEDMODULEHELPERSERVICEURL = 19,
        OJTAPIURL = 20,
        FACECONTROLLERAPIURL = 21,
        MOOCPROVIDERCONNECTORSENDPOINT = 22,
        DISPRZFUNCTIONSDOTNET5APIURL = 23,
        MODULARQUIZSERVICEAPIURL = 24,
        SEARCHSERVICEURL = 25
    }
}
