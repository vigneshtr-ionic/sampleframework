using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Net.Http;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.ESignature;
using ConnectionSettings = DisprzCommonLibrary.Models.ConnectionSettings;
namespace WebApiService.Models.UserSession
{
    [Serializable]
    public class AuthResponse
    {
        public bool authResult { get; set; }
        public int authFailureReasonCode { get; set; } = 1; //This value will be set only by customer generated error messages
        public AuthenticatedUser authenticatedUser { get; set; }
        public Dictionary<string, string> metaInformation { get; set; }
        public List<OrganizationMetaFieldWithValuesSummary> organizationalMetaDataFields { get; set; }
        public string userIdentity { get; set; }
        public Dictionary<string, string> applicationSettings { get; set; }
        public string terminologyInfoString { get; set; }
        public string userSearchWidgetConfigString { get; set; }
        public string sid { get; set; }
        public string accessToken { get; set; }
        public string deploymentRegion { get; set; }
        public AddionalAuth additionalAuthStep { get; set; } = 0;
        public string intermediateToken { get; set; }
        public bool isUserOnboarded { get; set; } = true;
        public string refreshToken { get; set; } = "";
        public dynamic msvcConfig { get; set; }
        public string featureFeedbackEventUrl { get; set; } = CustomConfigurationProvider.AppSettings("FeatureFeedbackEventUrls");
        public string cdnUrl { get; set; } = CustomConfigurationProvider.AppSettings("cdnUrl");
        public ImpersonationDetail impersonationDetail { get; set; }
        public bool isImpersonated { get; set; } = false;
        public int maxAttempts { get; set; } = -1;
        public int failedAttempts { get; set; } = 0;
        public List<LoginESignatureResponse> userLoginESignature { get; set; }
        public HttpCookie prepareAuthCookie(HttpRequestMessage request)
        {
            SecuritySetting securitySetting = null;
            using (var db = new Skilltron_ClientConnection(authenticatedUser.DBPointer))
            {
                var dbSecuritySetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db);
                securitySetting = AppHelpers.getSecuritySetting(dbSecuritySetting);
            }
            int cookieExpiry = securitySetting?.cookieExpiry ?? 2; //Default value is 2 Days, this can be overriden in database at client level.
            var httpCookie = new HttpCookie("accessToken")
            {
                Expires = DateTime.UtcNow.AddDays(cookieExpiry),
                Domain = request.RequestUri.Host,
                Path = "/",
                HttpOnly = true,
                Secure = Convert.ToBoolean(CustomConfigurationProvider.AppSettings("isCookieSecured")),
                Value = accessToken
            };
            return httpCookie;
        }
        /// <summary>
        /// Need to remove after postgres testing complete
        /// </summary>
        public ConnectionSettings dbConfigValue { get; set; }
        public string productFruitsWorkspaceId { get; set; }
    }

    public enum AddionalAuth
    {
        OTP = 1
    }

}