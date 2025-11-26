using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using RestSharp;
using WebApiService.AppClasses.Enums;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.SSO;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication
{
    public class LinkedInAuthProvider :IOAuthProvider
    {
        public LoginRequestModel authenticate(AuthRequest request)
        {
            string providerConfig = "";
            using (var db = new Skilltron_ClientConnection(request.clientIdentifier))
            {
                providerConfig = (from appSettings in db.Application_Settings
                    where appSettings.Setting_Id == (int) ApplicationSettingTypes.OAUTH_CONFIGURATION
                    select appSettings.Setting_Value).FirstOrDefault();
            }
            if (string.IsNullOrEmpty(providerConfig))
            {
                //need to throw exception here;
            }
            var authProviders = JsonConvert.DeserializeObject<List<AuthProviderConfig>>(providerConfig);
            var linkedInAuthProvider = authProviders.FirstOrDefault(a => a.provider == OAuthProviders.LINKEDIN);
            var restClient = new RestClient("https://www.linkedin.com");
            var restRequest = new RestRequest("/oauth/v2/accessToken");
            restRequest.AddParameter("grant_type", "authorization_code");
            restRequest.AddParameter("code", request.authCode);
            restRequest.AddParameter("redirect_uri", request.redirectUri);
            restRequest.AddParameter("client_id", linkedInAuthProvider.clientId);
            restRequest.AddParameter("client_secret", linkedInAuthProvider.secretKey);
            RestResponse response = restClient.Execute(restRequest);
            var content = response.Content;

            dynamic authResponse = JObject.Parse(content);

            string emailAddress = "";
            using (WebClient client = new WebClient())
            {
                emailAddress =
                    client.DownloadString(
                        $"https://api.linkedin.com//v1/people/~:(email-address)?oauth2_access_token={authResponse.access_token}&format=json");
            }
            dynamic emailObject = JObject.Parse(emailAddress);

            return new LoginRequestModel
            {
                UserName = emailObject.emailAddress,
                SessionIdentifier = request.uniqueID,
                IsInternalAuthentication = true,
                deviceId = request.deviceId,
                deviceType = request.deviceType,
                clientIdentifier = request.clientIdentifier
            };

        }
    }

    public class LinkedInAuthResponse
    {
        public string access_token { get; set; }
        public int expires_in { get; set; }
    }

    public class LinkedInEmailResponse
    {
        public string emailAddress { get; set; }
    }
}