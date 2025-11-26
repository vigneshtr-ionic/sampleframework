using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.ApplicationInsights.Extensibility;
using Microsoft.IdentityModel.Clients.ActiveDirectory;
using Microsoft.SqlServer.Management.AlwaysEncrypted.AzureKeyVaultProvider;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data.SqlClient;
using System.Linq;
using System.Net;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using WebApiService.App_Start;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Logger;

namespace WebApiService
{
    public class WebApiApplication : HttpApplication
    {
        protected void Application_Start(object sender, EventArgs e)
        {
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
            UnityConfig.RegisterComponents();
            CustomConfigurationProvider.Configure();
            GlobalConfiguration.Configure(WebApiConfig.Register);
            // Get all app setting values and set in the configuration
            GlobalConfiguration.Configuration.Formatters.XmlFormatter.SupportedMediaTypes.Clear();
            TelemetryConfiguration.Active.ConnectionString = CustomConfigurationProvider.AppSettings("MonolithTelemetryConnectionString");
            GlobalConfiguration.Configuration.Filters.Add(new LogExceptionFilterAttribute());
            InitializeAzureKeyVaultProvider();
            //Disabling this as we store configurations based on the dbPointer, here the dbPointer is unavailable.
            //AppHelpers.getAppConfigFromBlob();
            //AppHelpers.GetMicroServicesUrlfromBlob();
            bool isInteractiveMode = Convert.ToBoolean(ConfigurationManager.AppSettings["isInteractiveMode"]);
            string serviceName = "DisprzMonolith-Interactive";
            if (!isInteractiveMode)
            {
                serviceName = "DisprzMonolith-NonInteractive";

                UnityConfig.SetContainerCache();
                var serviceBusReceiver = new ServiceBusReceiver();
                serviceBusReceiver.ReceiveTopicEvents();
            }
            //Highlight.OpenTelemetry.Register(options =>
            //{
            //    options.ProjectId = CustomConfigurationProvider.AppSettings("HighlightProjectId");
            //    options.ServiceName = serviceName;
            //});
            #if !DEBUG
            try
            {
                AppHelpers.TriggerServiceBusListener().GetAwaiter().GetResult();
            }
            catch (Exception ex)
            {
                LogHelper.logError("Failed to initialize Service Bus listener", ex, null, "", false);
            }
            #endif
        }

        protected void Session_Start(object sender, EventArgs e)
        {

        }

        protected void Application_BeginRequest(object sender, EventArgs e)
        {
            string origin = "";
            if (HttpContext.Current.Request.Headers.GetValues("Origin") != null)
            {
                origin = HttpContext.Current.Request.Headers.GetValues("Origin").First();

            }
            origin = AppHelpers.checkandGetAllowedOrigin(origin);
            if (origin.Equals("https://disprzorigin.disprz.com"))
            {
                throw new HttpException(400, "INVALID_ORIGIN");
            }
            string requestedHeaders = HttpContext.Current.Request.Headers["Access-Control-Request-Headers"];
            HttpContext.Current.Response.AddHeader("Access-Control-Allow-Origin", origin);
            HttpContext.Current.Response.AddHeader("Access-Control-Allow-Credentials", "true");
            HttpContext.Current.Response.AddHeader("Access-Control-Allow-Methods", "GET, POST, DELETE, PUT");//, PUT
            if (requestedHeaders != null)
            {
                HttpContext.Current.Response.AddHeader("Access-Control-Allow-Headers", requestedHeaders);
            }
            HttpContext.Current.Response.AddHeader("Access-Control-Max-Age", "1728000");
            HttpContext.Current.Response.Headers["Server"] = "";
            if (HttpContext.Current.Request.HttpMethod == "OPTIONS")
            {
                HttpContext.Current.Response.End();
            }
        }   
        protected void Application_PreSendRequestHeaders()
        {
            Response.Headers.Remove("Server");
            Response.Headers.Remove("X-AspNet-Version");
            Response.Headers.Remove("X-AspNetMvc-Version");
        }
        protected void Application_AuthenticateRequest(object sender, EventArgs e)
        {

        }

        protected void Application_Error(object sender, EventArgs e)
        {

        }

        protected void Session_End(object sender, EventArgs e)
        {

        }

        protected void Application_End(object sender, EventArgs e)
        {

        }
        private ClientCredential _clientCredential;

        private void InitializeAzureKeyVaultProvider()
        {
            string clientId = CustomConfigurationProvider.AppSettings("EncryptionAppClientID") != null ? CustomConfigurationProvider.AppSettings("EncryptionAppClientID") : "714ab4b6-cc9c-4a1c-b15a-aa909bfd8b00";
            string clientSecret = CustomConfigurationProvider.AppSettings("EncryptionAppClientSecret") != null ?
            CustomConfigurationProvider.AppSettings("EncryptionAppClientSecret") : "lNN8Q~KUhIeG78.IsSRzJDQiFpV-yucWuzuXecI8";
            _clientCredential = new ClientCredential(clientId, clientSecret);

            SqlColumnEncryptionAzureKeyVaultProvider azureKeyVaultProvider =
              new SqlColumnEncryptionAzureKeyVaultProvider(GetToken);

            Dictionary<string, SqlColumnEncryptionKeyStoreProvider> providers =
              new Dictionary<string, SqlColumnEncryptionKeyStoreProvider>();

            providers.Add(SqlColumnEncryptionAzureKeyVaultProvider.ProviderName, azureKeyVaultProvider);
            SqlConnection.RegisterColumnEncryptionKeyStoreProviders(providers);
        }

        public async Task<string> GetToken(string authority, string resource, string scope)
        {
            var authContext = new AuthenticationContext(authority);
            AuthenticationResult result = await authContext.AcquireTokenAsync(resource, _clientCredential);

            if (result == null)
                throw new InvalidOperationException("Failed to obtain the access token");
            return result.AccessToken;
        }
    }
}
