using System;
using System.Configuration;
using System.Web; 
using Microsoft.ApplicationInsights.Channel;
using Microsoft.ApplicationInsights.Extensibility;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Helpers;


namespace WebApiService.AppClasses
{

    public class CustomDimensionsTelemetryInitializer : ITelemetryInitializer
    {
        public void Initialize(ITelemetry telemetry)
        {
            if (!telemetry.Context.GlobalProperties.ContainsKey("dbPointer"))
            {
                var accessToken = getAccessToken();
                if (accessToken != null)
                { 
                    telemetry.Context.GlobalProperties.Add("dbPointer", accessToken.dbPointer);
                    telemetry.Context.GlobalProperties.Add("region", accessToken.region);
                    telemetry.Context.GlobalProperties.Add("userId", accessToken.userId.ToString()); 
                }
            }

            // Retrieve action from HttpContext and add to telemetry
            if (HttpContext.Current?.Items["TelemetryAction"] is string action)
            {
                telemetry.Context.GlobalProperties["action"] = action;
            }
            // Retrieve action from HttpContext and add to telemetry
            if (!telemetry.Context.GlobalProperties.ContainsKey("dbPointer") && HttpContext.Current?.Items["TelemetryClientIdentifier"] is string clientIdentifier)
            {
                telemetry.Context.GlobalProperties["dbPointer"] = clientIdentifier;
                telemetry.Context.GlobalProperties.Add("region", ConfigurationManager.AppSettings["DeploymentRegion"]);
            }
            if (!telemetry.Context.GlobalProperties.ContainsKey("userAgent") && HttpContext.Current?.Request?.Headers["User-Agent"] is string userAgent)
            {
                telemetry.Context.GlobalProperties["userAgent"] = userAgent;
            }

        }
        protected AccessToken getAccessToken()
        {
            if (HttpContext.Current != null)
            {
                var accessTokenString = AccessHelper.getAccessTokenString(HttpContext.Current.Request);
                if (!string.IsNullOrEmpty(accessTokenString))
                {
                    AccessToken accessToken = CryptoHelper.Decrpt<AccessToken>(accessTokenString);
                    accessToken.currLanguage = accessToken.currLanguage ?? "en";
                    return accessToken;
                }
            } 
            return null;

        }
    }
}