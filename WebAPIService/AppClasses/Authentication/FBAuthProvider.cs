using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Net;
using System.Web;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using WebApiService.AppClasses.Enums;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.SSO;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication
{
    public class FBAuthProvider : IOAuthProvider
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
                //need to throw exception here;
            }
            var authProviders = JsonConvert.DeserializeObject<List<AuthProviderConfig>>(providerConfig);
            var fbAuthProviderConfig = authProviders.FirstOrDefault(a => a.provider == OAuthProviders.FACEBOOK);
            string content = "";

            string url =
                $"https://graph.facebook.com/v3.1/oauth/access_token?client_id={fbAuthProviderConfig.clientId}&redirect_uri={request.redirectUri}&client_secret={fbAuthProviderConfig.secretKey}&code={request.authCode}";
            using (var webClient = new WebClient())
            {
                content = webClient.DownloadString(url);
            }
            dynamic authResponse = JObject.Parse(content);
            url = $"https://graph.facebook.com/v3.1/me?fields=id,name,email,first_name,last_name&access_token={authResponse.access_token}";
            content = "";
            using (var webClient = new WebClient())
            {
                content = webClient.DownloadString(url);
            }
            if (string.IsNullOrEmpty(content))
            {
                Debug.WriteLine("What to do");

            }
            throw new NotImplementedException();
        }
    }
}