using System;
using System.Web;
using System.Net.Http;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.ApplicationInsights;
using Microsoft.ApplicationInsights.Extensibility;
using WebApiService.AppClasses.Constants;

namespace WebApiService.AppClasses
{
    public class APIUsageLogger : DelegatingHandler
    {
        private static TelemetryClient _telemetryClient = null;
        private static string _telemetryConnectionString = string.Empty;
        /**
         * This is to ensure only one telemetry client is created per instance as 
         * creating multiple client instance will cause performance degradation
         */
        private static TelemetryClient GetTelemetryClient(string connectionString)
        {
            //we need to create new telemetry client when the connection string changes
            //which might happen when we modify in API_Config file and refresh cache
            if (_telemetryClient == null || !_telemetryConnectionString.Equals(connectionString, StringComparison.InvariantCultureIgnoreCase))
            {
                _telemetryClient = new TelemetryClient(new TelemetryConfiguration { ConnectionString = connectionString });
                _telemetryConnectionString = connectionString;
            }
            return _telemetryClient;
        }

        /// <inheritdoc/>
        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            var response = await base.SendAsync(request, cancellationToken);
            var dbPointer = HttpContext.Current.Response.Headers[CustomHeaders.CLIENT_IDENTIFIER];
            var action = request.GetRequestContext()?.RouteData?.Route?.RouteTemplate;
            if (string.IsNullOrEmpty(action))
            {
                action = "others";
            }
            if (dbPointer == null)
            {
                //if a webhook is called
                request.GetRequestContext().RouteData.Values.TryGetValue("dbPointer", out object dbPointerObj);
                dbPointer = dbPointerObj?.ToString();
            }
            // Store necessary details in HttpContext for retrieval later in TelemetryInitializer
            if (HttpContext.Current != null)
            {
                HttpContext.Current.Items["TelemetryClientIdentifier"] = dbPointer;
                HttpContext.Current.Items["TelemetryAction"] = action;
            }
            if (!response.IsSuccessStatusCode)
            {
                return response;
            }

            
            return response;
        }
    }
}