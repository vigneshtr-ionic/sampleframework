using System.DirectoryServices.AccountManagement;
using WebApiService.AppClasses.Helpers;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication.AuthManagers
{
    public class LDAPAuthManager : IAuthManager
    {
        public AuthResponse doAuthenticate(LoginRequestModel loginRequest)
        {
            AuthResponse response = new AuthResponse
            {
               // authFailureReasonCode = 0,
                authResult = false
            };

            var principalContext = new PrincipalContext(ContextType.Domain, "192.168.1.2");
            using (principalContext)
            {
                var authenticated = principalContext.ValidateCredentials(loginRequest.UserName, loginRequest.Password);
                if (authenticated)
                {
                    loginRequest.IsInternalAuthentication = true;
                    response = DBEntityHelper.validateUser(loginRequest, response);
                }
            }
            return response;
        }
    }
}