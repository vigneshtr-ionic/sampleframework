using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.ApplicationInsights.Extensibility;
using Newtonsoft.Json.Serialization;
using System;
using System.Configuration;
using System.Web.Http;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authorization.RequestFlooding;
using WebApiService.AppClasses.Helpers;
using WebApiThrottle;

namespace WebApiService
{
    public static class WebApiConfig
    {
        public static void Register(HttpConfiguration config)
        {
            // if isInteractiveMode is true only then we enable all the controllers
            // if isInteractiveMode is false then all the controllers are disabled and Service bus listener is enabled
         
            bool isInteractiveMode = Convert.ToBoolean(ConfigurationManager.AppSettings["isInteractiveMode"]);
            if (isInteractiveMode)
            {
                // Use camel case for JSON data.
                config.Formatters.JsonFormatter.SerializerSettings.ContractResolver = new CamelCasePropertyNamesContractResolver();
                config.MapHttpAttributeRoutes();

                config.Routes.MapHttpRoute(
                    name: "DefaultApi",
                    routeTemplate: "api/{controller}/{action}/{id}",
                    defaults: new { id = RouteParameter.Optional }
                );
                if (CustomConfigurationProvider.AppSettings("throttlingEnabled") == "true")
                {
                    config.MessageHandlers.Add(new ThrottlingHandler(
                      policy: ThrottlePolicy.FromStore(new PolicyConfigurationProvider()),
                      policyRepository: new RedisPolicyCacheRepository(),
                      repository: new RedisCacheRepository(),
                      logger: new ThrottleRequestLogger(),
                      ipAddressParser: new CustomIpAddressParser()));
                }


                config.Filters.Add(new GenericExceptionHandler()); 
                TelemetryConfiguration.Active.TelemetryInitializers.Add(new CustomDimensionsTelemetryInitializer());
                config.MessageHandlers.Add(new APIUsageLogger());
                //This is required to handle the task cancelled exception as per 
                //https://stackoverflow.com/questions/22157596/asp-net-web-api-operationcanceledexception-when-browser-cancels-the-request/22621596#22621596
                config.MessageHandlers.Add(new CancelledTaskBugWorkaroundMessageHandler());
            }
            else
            {
                // Use camel case for JSON data.
                config.Formatters.JsonFormatter.SerializerSettings.ContractResolver = new CamelCasePropertyNamesContractResolver();

                config.Routes.MapHttpRoute(
                    name: "HealthCheck",
                    routeTemplate: "api/{action}",
                    defaults: new { controller = "HealthCheck" }
                );
            }
        }
    }
}
