using System;
using System.Web;
using Microsoft.AspNet.Identity;
using Newtonsoft.Json;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.Models.UserSession;
using WebApiService.App_Start;
using DisprzCommonLibrary.Models.Enums;
using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;

namespace WebApiService.AppClasses.Authentication
{
    public class AuthRepository
    {
        private readonly IDisprzMemoryCache _disprzMemoryCache = UnityConfig.GetService<IDisprzMemoryCache>();
        public int createUserIdentity(string sessionIdentifier, UserSessionIdentity u) //IdentityResult
        {
            int returnValue = 0;
            int allowedSessions = 0;
            Application_Settings applicationSetting = null;
            using (var db = new Skilltron_ClientConnection(u.User.dbPointer))
            {
                applicationSetting =
                    DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db);
            }
            if (!string.IsNullOrEmpty(applicationSetting?.Setting_Value))
            {
                SecuritySetting securitySetting =
                    JsonConvert.DeserializeObject<SecuritySetting>(applicationSetting.Setting_Value);
                allowedSessions = securitySetting.allowedConcurrentLogins;
            }
            RedisSessionHelper.createUserIdentity(u, $"{sessionIdentifier}-{u.User.UserId}-{u.User.dbPointer}", allowedSessions);
            return returnValue;
        }
        public UserSessionIdentity getUserIdentity(string sessionIdentifier)
        {
            return RedisSessionHelper.getUserIdentity(sessionIdentifier);
        }

        public void removeUserIdentity(string sessionIdentifier)
        {
            RedisSessionHelper.removeUserIdentity(sessionIdentifier);
        }

        public IdentityResult updateUserProfileFromUserSessionIdentity(UserSessionIdentity userSessionIdentity, string sessionIdentifier)
        {
            IdentityResult result = null;
            RedisSessionHelper.updateUserProfileFromUserSessionIdentity(userSessionIdentity, sessionIdentifier);
            return result;
        }

        public string getCurrentSessionIdentifier(HttpContext context)
        {
            string sessionIdentifier = "";
            string accessTokenString = AccessHelper.getAccessTokenString(context.Request);
            if (!string.IsNullOrEmpty(accessTokenString))
            {
                var accessToken = CryptoHelper.Decrpt<AccessToken>(accessTokenString);
                return $"{accessToken.uniqueId}-{accessToken.userId}-{accessToken.dbPointer}";
            }
            return "";
        }

    }
}