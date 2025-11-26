using System;
using System.Configuration;
using System.Net;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Common;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication.AuthManagers
{
    public class ClientAuthManager : IAuthManager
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
                    webClient.Headers.Add("Content-Type", "application/json");
                    apiResponse = webClient.UploadString(
                       $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.CLIENTAUTHAPIURL, authRequest.clientIdentifier)}api/clientAuth/Authenticate",
                       JsonConvert.SerializeObject(new
                       {
                           dbPointer = authRequest.clientIdentifier,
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
            //Certain customers uses disprz password for certain users, this is identified using the dbpointer
            authRequest.IsInternalAuthentication = clientAuthResponse.isUserNameOnlyAuthentication;

            return DBEntityHelper.validateUser(authRequest, response);
        }
    }

    public class ClientAuthResponse
    {
        public bool isUserNameOnlyAuthentication { get; set; } = true;
        public bool isClientAuthSuccess { get; set; }
        public string errorMessage { get; set; }
        public string modifiedUserName { get; set; } = "";
        public string dbPointer { get; set; } = "";
    }
}