using System;
using log4net;
using WebApiService.DTOs.Common;
using System.Collections.Generic;
using System.Web;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System.Linq;
using Serilog;
using System.Configuration;

namespace WebApiService.AppClasses.Helpers
{
    public static class LogHelper
    {
        public static void logTrace(string logText, object logObject = null, string dbPointer = "")
        {
            var logTraceClients = CustomConfigurationProvider.AppSettings("logtraceclientidentifiers");
            var allowedClients = new List<string>();
            if (!string.IsNullOrEmpty(logTraceClients))
            {
                allowedClients = logTraceClients.Split(',').Select(p => p.Trim()).ToList().ToList();
            }
            if (allowedClients.Contains(dbPointer.ToLower()))
            {
                var logger = getLogger();
                /* logger.Debug(new LogItem
                 {
                     logText = logText,
                     additionalInfo = logObject,
                     dbPointer = dbPointer
                 });*/
                var logItem = new
                {
                    logText = logText,
                    additionalInfo = logObject,
                    dbPointer = dbPointer
                };
                logger.Debug(logItem); 
            }
        }

        public static void logInfo(string logText, object logObject = null, string dbPointer = "")
        {
            var logger = getLogger();
           var logItem = new LogItem
            {
                logText = logText,
                additionalInfo = logObject,
                dbPointer = dbPointer
            };
            logger.Info(logItem);
        }
        public static void logDebug(string logText, object logObject = null, string dbPointer = "")
        {
            var logger = getLogger();
            var logItem = new LogItem
            {
                logText = logText,
                additionalInfo = logObject,
                dbPointer = dbPointer
            };
            logger.Debug(logItem);
        }

        public static void logError(string logText, Exception ex, object logObject = null, string dbPointer = "", bool forceLog = false)
        {
            var logger = getLogger();
                var logItem = new LogItem
                {
                    logText = logText,
                    additionalInfo = logObject,
                    dbPointer = dbPointer
                };
                logger.Error(logItem, ex);


        }

        public static void logUnHandledError(string exceptionMessage, Exception ex, dynamic additionalInfo)
        {
            var logger = getLogger();
            logger.Error(additionalInfo, ex);
        }

        private static ILog getLogger()
        {
            return LogManager.GetLogger(typeof(LogHelper));
        }

        //private static Serilog.Core.Logger getHighLightLogger()
        //{
        //    return new LoggerConfiguration()
        //     .Enrich.WithHighlight()
        //     //.MinimumLevel try this later
        //     .WriteTo.HighlightOpenTelemetry(options =>
        //     {
        //         options.ProjectId = CustomConfigurationProvider.AppSettings("HighlightProjectId");
        //         options.ServiceName = $"DisprzMonolith-Log-{ConfigurationManager.AppSettings["DeploymentRegion"]}";
        //     })
        //     .CreateLogger();
        //}
    }
}