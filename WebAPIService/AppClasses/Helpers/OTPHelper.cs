using System;
using System.Configuration;
using System.Diagnostics;
using System.Net;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Constants;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Helpers
{
    public class OTPHelper
    {

        public static OTPResponse sendOTP(int userId, string dbPointer, bool retry = false)
        {
            var accessTokenString = prepareAccessToken(userId, dbPointer);
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.NOTIFICATIONSERVICEURL, dbPointer)}sms/otp?retry={retry}";
            string response = "";
            try
            {
                using (var webClient = new WebClient())
                {
                    webClient.Headers.Add("Access-Token", accessTokenString);
                    response = webClient.DownloadString(apiUrl);
                }
            }
            catch (Exception ex)
            {
                Debug.WriteLine(ex.Message);
            }
            Debug.WriteLine(response);
            var otpResponse = JsonConvert.DeserializeObject<OTPResponse>(response);
            return otpResponse;
        }
        public static bool verifyOTP(int userId, string dbPointer, string otp)
        {
            var accessTokenString = prepareAccessToken(userId, dbPointer);
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.NOTIFICATIONSERVICEURL, dbPointer)}sms/otp/verify/{otp}";
            string response = "";
            try
            {
                using (var webClient = new WebClient())
                {
                    webClient.Headers.Add("Access-Token", accessTokenString);
                    response = webClient.DownloadString(apiUrl);
                }
            }
            catch (Exception )
            {
                return false;
            }

            if (string.IsNullOrEmpty(response))
            {
                return false;
            }

            var verifyResponse = JsonConvert.DeserializeObject<OTPVerficationResponse>(response);
            return verifyResponse.type.Equals("success", StringComparison.InvariantCultureIgnoreCase);
        }

        private static string prepareAccessToken(int userId, string dbPointer)
        {
            AccessToken accessToken = new AccessToken
            {
                generatedOn = DateTime.UtcNow,
                referrer = "",
                expiry = 5,
                dbPointer = dbPointer,
                userId = userId,
                region = ConfigurationManager.AppSettings["DeploymentRegion"]
            };

            return CryptoHelper.Encrypt(accessToken);
        }

        public class OTPVerficationResponse
        {
            public string type { get; set; }
            public string message { get; set; }
        }

        public class OTPResponse
        {
            public string type { get; set; }
            public string message { get; set; }
            public string maskedMobileNumber { get; set; }
            public string maskedEmailAddress { get; set; }
            public int errorStatusCode { get; set; }
        }
    }
}