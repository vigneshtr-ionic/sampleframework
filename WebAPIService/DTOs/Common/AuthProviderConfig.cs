using WebApiService.AppClasses.Enums;

namespace WebApiService.DTOs.Common
{
    public class AuthProviderConfig
    {
        public OAuthProviders provider { get; set; }
        public string secretKey { get; set; }
        public string clientId { get; set; }
        public string clientToken { get; set; }
    }
}