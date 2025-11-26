using System.Collections.Generic;
using System.Linq;
using System.Web;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using RestSharp;
using WebApiService.AppClasses.Enums;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.SSO;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication
{
    public class ShineAuthProvider : IOAuthProvider
    {
        public LoginRequestModel authenticate(AuthRequest request)
        {
            string providerConfig = "";
            using (var db = new Skilltron_ClientConnection(request.clientIdentifier))
            {
                providerConfig = (from appSettings in db.Application_Settings
                                  where appSettings.Setting_Id == (int)ApplicationSettingTypes.OAUTH_CONFIGURATION
                                  select appSettings.Setting_Value).FirstOrDefault();
            }
            if (string.IsNullOrEmpty(providerConfig))
            {
                return new LoginRequestModel();
            }
            var authProviders = JsonConvert.DeserializeObject<List<AuthProviderConfig>>(providerConfig);
            var shineconfig = authProviders.FirstOrDefault(a => a.provider == OAuthProviders.SHINE);
            if (shineconfig == null)
            {
                return new LoginRequestModel();
            }
            var client = new RestClient("https://sumosc1.shine.com/");
            var restRequest = new RestRequest("oauth/api/v1/generate-access-token/", Method.Post);
            restRequest.AddHeader("accept-encoding", "gzip, deflate");
            restRequest.AddHeader("Accept", "application/json");
            restRequest.AddHeader("Content-Type", "application/x-www-form-urlencoded");
            restRequest.AddParameter("application/x-www-form-urlencoded", $"app_id={shineconfig.clientId}&app_secret={shineconfig.secretKey}&grant_type=1&redirect_uri={HttpUtility.UrlEncode(request.redirectUri)}&code={request.authCode}", ParameterType.RequestBody);
            RestResponse response = client.Execute(restRequest);
            var content = response.Content;
            ShineAuthResponse parsedToken = JsonConvert.DeserializeObject<ShineAuthResponse>(content);

            if (parsedToken == null)
            {
                return new LoginRequestModel();
            }
            return new LoginRequestModel
            {
                UserName = parsedToken.user_data.email,
                SessionIdentifier = request.uniqueID,
                IsInternalAuthentication = true,
                deviceId = request.deviceId,
                deviceType = request.deviceType,
                clientIdentifier = request.clientIdentifier
            };
        }
    }


    public class ShineAuthResponse
    {
        public string access_token { get; set; }
        public ShineUser user_data { get; set; }
    }

    public class ShineUser
    {
        public string email { get; set; }
        public string first_name { get; set; }
        public string last_name { get; set; }
        public string cell_phone { get; set; }
        public string country_code { get; set; }
        public string gender_text { get; set; }
    }


}