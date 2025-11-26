using System;
using System.Collections.Generic;
using System.Linq;
using JWT;
using Newtonsoft.Json;
using RestSharp;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Logger;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.SSO;
using WebApiService.Models.UserSession;
using WebApiService.AppClasses.Helpers;
using DisprzCommonLibrary.Models.Enums;

namespace WebApiService.AppClasses.Authentication
{
    public class GoogleAuthProvider : IOAuthProvider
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
            var o365AuthProvider = authProviders.FirstOrDefault(a => a.provider == OAuthProviders.GOOGLE);
            if (o365AuthProvider == null)
            {
                throw new Exception("Auth Provider config not found for Office 365");
            }
            var client = new RestClient("https://www.googleapis.com/");
            var restrequest = new RestRequest("oauth2/v4/token", Method.Post);
            restrequest.AddParameter("grant_type", "authorization_code");
            restrequest.AddParameter("redirect_uri", request.redirectUri);
            restrequest.AddParameter("client_id", o365AuthProvider.clientId);
            restrequest.AddParameter("client_secret", o365AuthProvider.secretKey);
            restrequest.AddParameter("code", request.authCode);
            restrequest.AddHeader("Content-Type", "application/x-www-form-urlencoded ");
            RestResponse response = client.Execute(restrequest);
            var content = response.Content;
            AADTokenFormat parsedToken = JsonConvert.DeserializeObject<AADTokenFormat>(content);

            var parsedString = JsonWebToken.Decode(parsedToken.id_token, "", false);
            var userObject = JsonConvert.DeserializeObject<GoogleUserInfo>(parsedString);
            LogHelper.logInfo("Token Received", userObject);
            LogHelper.logInfo("Upn is " + userObject.email);
            return new LoginRequestModel
            {
                UserName = userObject.email,
                SessionIdentifier = request.uniqueID,
                IsInternalAuthentication = true,
                deviceId = request.deviceId,
                deviceType = request.deviceType,
                clientIdentifier = request.clientIdentifier
            };
        }
    }


    public class GoogleUserInfo
    {
        public string azp { get; set; }
        public string aud { get; set; }
        public string sub { get; set; }
        public string email { get; set; }
        public bool email_verified { get; set; }
        public string at_hash { get; set; }
        public string iss { get; set; }
        public int iat { get; set; }
        public int exp { get; set; }
    }

}