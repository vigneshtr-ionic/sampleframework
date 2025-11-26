using WebApiService.Models.UserSession;

namespace WebApiService.DTOs.SSO
{
    public class AADTokenFormat
    {
        public string token_type { get; set; }
        public string access_token { get; set; }
        public string expires_in { get; set; }
        public string expires_on { get; set; }
        public string not_before { get; set; }
        public string resource { get; set; }
        public string refresh_token { get; set; }
        public string pwd_exp { get; set; }
        public string pwd_url { get; set; }
        public string familyName { get; set; }
        public string givenName { get; set; }
        public string unique_name { get; set; }
        public string upn { get; set; }
        public string id_token { get; set; }

        public AuthResponse authResponse { get; set; }

    }
}