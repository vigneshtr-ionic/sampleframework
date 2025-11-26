using WebApiService.DTOs.SSO;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication
{
    public interface IOAuthProvider
    {
         LoginRequestModel authenticate(AuthRequest request);
    }
}