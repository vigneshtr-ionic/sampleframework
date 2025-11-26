using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication.AuthManagers
{
    public interface IAuthManager
    {
        AuthResponse doAuthenticate(LoginRequestModel authRequest);
    }

    public enum AuthManagers
    {
        DISPRZ = 1,
        LDAP = 3,
        IPRESTRICTED = 4,
        PASSWORDENCRYPTED = 5,
        RECAPTCHA = 6,
        CLIENTAUTHENTICATION = 7,
        AIAAUTHMANAGER = 8,
        INTERNALAUTENTICATION = 10000
    }
}