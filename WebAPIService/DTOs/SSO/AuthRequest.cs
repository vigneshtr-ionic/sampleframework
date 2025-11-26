using WebApiService.AppClasses.Enums;

namespace WebApiService.DTOs.SSO
{
    public class AuthRequest
    {
        public string authCode { get; set; }
        public string redirectUri { get; set; }
        public string uniqueID { get; set; }
        public string deviceId { get; set; }
        public string deviceType { get; set; }
        public string clientIdentifier { get; set; }
        public OAuthProviders authProvider { get; set; }
    }
}