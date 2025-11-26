using Microsoft.AspNet.Identity.EntityFramework;

namespace WebApiService.Models.UserSession
{
    public class AppUser : IdentityUser
    {
        public string userSessionIdentityString { get; set; }
        public string UserIdentifier { get; set; }
    }
}