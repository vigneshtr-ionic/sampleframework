using DisprzEventCore.Helpers;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.ApplicationInsights;
using Microsoft.ApplicationInsights.WorkerService;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using System;

namespace WebApiService.AppClasses
{
    public static class DisprzAIBackgroundServiceProvider
    {
        private static IServiceProvider _disprzAIBackgroundServiceProvider;
        private static TelemetryClient _aiEventHelper;
        public static IServiceProvider AIServiceProvider
        {
            get
            {
                if (_disprzAIBackgroundServiceProvider == null)
                {
                    IServiceCollection services = new ServiceCollection();
                    // Being a regular console app, there is no appsettings.json or configuration providers enabled by default.
                    // Hence instrumentation key/ connection string and any changes to default logging level must be specified here.
                    services.AddLogging(loggingBuilder => loggingBuilder.AddFilter<Microsoft.Extensions.Logging.ApplicationInsights.ApplicationInsightsLoggerProvider>("Category", LogLevel.Information));
                    var instrumentationKey = CustomConfigurationProvider.AppSettings("AIListenerKey")?? "cd730d79-bf4e-4ebe-b86c-34f0311dc725";
                    services.AddApplicationInsightsTelemetryWorkerService((ApplicationInsightsServiceOptions options) => options.ConnectionString = $"InstrumentationKey={instrumentationKey}");

                    // To pass a connection string
                    // - aiserviceoptions must be created
                    // - set connectionstring on it
                    // - pass it to AddApplicationInsightsTelemetryWorkerService()

                    // Build ServiceProvider.
                    IServiceProvider serviceProvider = services.BuildServiceProvider();
                     
                     _disprzAIBackgroundServiceProvider = serviceProvider;
                }
                return _disprzAIBackgroundServiceProvider;
            }
        }
        public static TelemetryClient AIBGTelemetryClient
        {
            get
            {
                if (_aiEventHelper == null)
                {
                    _aiEventHelper = AIServiceProvider.GetRequiredService<TelemetryClient>();
                }
                return _aiEventHelper;
            }
        }
    }
}