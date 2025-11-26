using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Configuration;
using System.Net;
using WebApiService.AppClasses.Helpers;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication.AuthManagers
{
    public class AIAAuthManager : IAuthManager
    {
        public AuthResponse doAuthenticate(LoginRequestModel authRequest)
        {
            AuthResponse response = new AuthResponse
            {
                //authFailureReasonCode = 0,
                authResult = false
            };
            string apiResponse = "";
            try
            {
                using (var webClient = new WebClient())
                {
                    var authUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.CLIENTAUTHAPIURL, authRequest.clientIdentifier);
                    //authUrl = "http://localhost/clientauthservice/";
                    webClient.Headers.Add("Content-Type", "application/json");
                    apiResponse = webClient.UploadString(
                       $"{authUrl}api/clientAuth/Authenticate",
                       JsonConvert.SerializeObject(new
                       {
                           dbPointer = "AIAAuth",
                           region = ConfigurationManager.AppSettings["DeploymentRegion"],
                           userName = authRequest.UserName,
                           password = authRequest.Password
                       }));
                }
            }
            catch (Exception)
            {
                return response;
            }

            if (string.IsNullOrEmpty(apiResponse))
            {
                return response;
            }

            var clientAuthResponse = JsonConvert.DeserializeObject<ClientAuthResponse>(apiResponse);
            if (!clientAuthResponse.isClientAuthSuccess)
            {
                return response;
            }

            if (!string.IsNullOrEmpty(clientAuthResponse.modifiedUserName))
            {
                authRequest.UserName = clientAuthResponse.modifiedUserName;
            }
            if (!string.IsNullOrEmpty(clientAuthResponse.dbPointer))
            {
                authRequest.clientIdentifier = clientAuthResponse.dbPointer;
            }
            //Certain customers uses disprz password for certain users, this is identified using the dbpointer
            authRequest.IsInternalAuthentication = clientAuthResponse.isUserNameOnlyAuthentication;

            return DBEntityHelper.validateUser(authRequest, response);
        }
    }
}