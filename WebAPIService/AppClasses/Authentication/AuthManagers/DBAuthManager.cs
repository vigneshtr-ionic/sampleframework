using WebApiService.AppClasses.Helpers;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication.AuthManagers
{
    public class DBAuthManager : IAuthManager
    {

        public AuthResponse doAuthenticate(LoginRequestModel loginRequest)
        {
            AuthResponse response = new AuthResponse
            {
                //authFailureReasonCode = 0,
                authResult = false
            };
            return DBEntityHelper.validateUser(loginRequest, response);
        }
    }
}