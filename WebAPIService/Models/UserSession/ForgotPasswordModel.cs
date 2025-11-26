using Newtonsoft.Json;
using System;
using System.Web;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Common;

namespace WebApiService.Models.UserSession
{
    public class ForgotPasswordModel
    {
        private string _email = string.Empty;
        private string _userName = string.Empty;

        public string clientIdentifier { get; set; }

        public string userName
        {
            get { return _userName; }
            set { _userName = value; }
        }

        public string email
        {
            get { return _email; }
            set { _email = value; }
        }
    }

    public class ForgotUserDetail
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public string password { get; set; }
        public string email { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public int status { get; set; }
        public string mobileNumber { get; set; }
        public string dbPointer { get; set; }
        public string userPreferredLanguage { get; set; }
    }

    public class FirstTimePasswordDTO
    {
        public string authRef { get; set; }
        public string newPassword { get; set; }
        public string uniqueId { get; set; }

        public string validate()
        {

            if (string.IsNullOrEmpty(authRef))
            {
                return "Invalid Link";
            }

            var welcomeData = getJsonOfWelcomeEmailData();
            if (welcomeData == null || welcomeData.userId == 0)
            {
                return "Invalid Link";
            }

            if (welcomeData.generatedOn.AddMinutes(welcomeData.expiry) < DateTime.UtcNow)
            {
                return "Link Expired";
            }

            return "";
            ;
        }

        public WelcomeEmailData getJsonOfWelcomeEmailData()
        {
            if (!String.IsNullOrEmpty(authRef))
            {
                return JsonConvert.DeserializeObject<WelcomeEmailData>(
                    CryptoHelper.Decrpt(HttpUtility.UrlDecode(authRef)));
            }
            else
            {
                return null;
            }

        }

    }
}