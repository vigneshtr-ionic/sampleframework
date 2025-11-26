using System;
using System.Collections.Generic;
using System.Linq;
using Aspose.Words.Lists;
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
    public class O365AuthProvider : IOAuthProvider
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
            var o365AuthProvider = authProviders.FirstOrDefault(a => a.provider == OAuthProviders.OFFICE365);
            if (o365AuthProvider == null)
            {
                throw new Exception("Auth Provider config not found for Office 365");
            }
            var client = new RestClient("https://login.windows.net");
            var restrequest = new RestRequest("common/oauth2/token", Method.Post);
            restrequest.AddParameter("grant_type", "authorization_code");
            restrequest.AddParameter("redirect_uri", request.redirectUri);
            restrequest.AddParameter("client_id", o365AuthProvider.clientId);
            restrequest.AddParameter("client_secret", o365AuthProvider.secretKey);
            restrequest.AddParameter("code", request.authCode);
            restrequest.AddHeader("Content-Type", "application/x-www-form-urlencoded ");
            RestResponse response = client.Execute(restrequest);
            var content = response.Content;
            AADTokenFormat parsedToken = JsonConvert.DeserializeObject<AADTokenFormat>(content);
            if (string.IsNullOrEmpty(parsedToken.access_token))
            {
                var ex = new Exception("Unable to reterive Access code. ");
                LogHelper.logError("Unable to reterive Access code.", ex);
                throw ex;
            }
            var parsedString = JsonWebToken.Decode(parsedToken.access_token, "", false);
            ParsedToken token = JsonConvert.DeserializeObject<ParsedToken>(parsedString);
            parsedToken.unique_name = token.unique_name;
            parsedToken.familyName = token.family_name;
            parsedToken.givenName = token.given_name;
            parsedToken.upn = token.upn;
            LogHelper.logInfo("Token Received", parsedToken);
            LogHelper.logInfo("Upn is " + parsedToken.upn);
            return new LoginRequestModel
            {
                UserName = parsedToken.upn,
                SessionIdentifier = request.uniqueID,
                IsInternalAuthentication = true,
                deviceId = request.deviceId,
                deviceType = request.deviceType,
                clientIdentifier = request.clientIdentifier
            };

        }
    }
}