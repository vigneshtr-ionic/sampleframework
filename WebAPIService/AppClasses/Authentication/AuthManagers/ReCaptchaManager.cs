using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using Newtonsoft.Json;
using RestSharp;
using WebApiService.AppClasses.Helpers;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication.AuthManagers
{
    public class ReCaptchaManager : IAuthManager
    {
        public AuthResponse doAuthenticate(LoginRequestModel authRequest)
        {
            AuthResponse authResponse = new AuthResponse
            {
                authResult = false
            };
            if (string.IsNullOrEmpty(authRequest.recaptchaToken))
            {
                return authResponse;
            }

            string responseFromGoogle = "";
            try
            {
                var client = new RestClient("https://www.google.com");
                var restRequest = new RestRequest("recaptcha/api/siteverify", Method.Post);
                restRequest.AddParameter("secret", "6LefVagZAAAAAPUgJPE0ydesbFyfXIXiZfOfUG7c");
                restRequest.AddParameter("response", authRequest.recaptchaToken);
                RestResponse captchaResponse = client.Execute(restRequest);
                responseFromGoogle = captchaResponse.Content;
            }
            catch (Exception ex)
            {
                return authResponse;
            }

            if (string.IsNullOrEmpty(responseFromGoogle))
            {
                return authResponse;
            }
            var response = JsonConvert.DeserializeObject<GoogleCaptchaResponse>(responseFromGoogle);
            if (!response.success)
            {
                return authResponse;
            }
            return DBEntityHelper.validateUser(authRequest, authResponse);

        }
    }

    public class GoogleCaptchaResponse
    {
        public bool success { get; set; }
        public string challenge_ts { get; set; }
        public string hostname { get; set; }
    }
}