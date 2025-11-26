using System;
using WebApiService.AppClasses.Authentication.AuthManagers;

namespace WebApiService.Models.UserSession
{

    public class LoginRequestModel
    {
        public string UserName { get; set; }
        public string Password { get; set; }
        public string Language { get; set; }
        public string clientIdentifier { get; set; }
        public string SessionIdentifier { get; set; }
        public bool IsInternalAuthentication { get; set; }
        public string deviceId { get; set; }
        public string deviceType { get; set; }
        public string deviceNotificationId { get; set; }
        public bool isLDAP { get; set; }
        public string recaptchaToken { get; set; } = "";
        public AuthManagers authManager { get; set; } = AuthManagers.DISPRZ;
    }

    public class UpdateLanguageModel
    {
        public string language { get; set; }
    }

    public class ReloginRequestModel
    {
        public string sessionIdentifier { get; set; }
        public string language { get; set; }
        public string lastLoginTime { get; set; }
        public string dbPointer { get; set; }

        public bool IsPageRefreshed()
        {
            return !string.IsNullOrEmpty(lastLoginTime);
        }
    }
    public class UserAuthInformationPacket
    {
        public int User_Id { get; set; }
        public string User_Name { get; set; }
        public string First_Name { get; set; }
        public string Last_Name { get; set; }
        public string Password { get; set; }
        public string Email { get; set; }
        public string Profile_Pic { get; set; }
        public string userPreferencestring { get; set; }
        public string Organization_Name { get; set; }
        public string Logo { get; set; }
        public int? Meta_Identifier { get; set; }
        public string Client_Segment { get; set; }
        public string Terminology_Information { get; set; }
        public string User_Search_Widget_Configuration { get; set; }
        public string Role_Name { get; set; }
        public string User_Contexts { get; set; }
        public string User_Restricted_Devices { get; set; }
        public string clientIdentifier { get; set; }
        public string sessionIdentifier { get; set; }
        public int userStatus { get; set; }
        public DateTime createdOn { get; set; }
        public string userPreferredLanguage { get; set; }
    }

    public enum EncryptionKey
    {
        DisprzKeyBytes20,
        DisprzIVBytes201
    }

}