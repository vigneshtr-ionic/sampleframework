using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Web;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.DTOs.Common
{
    [Serializable]
    public class ApplicationSetting
    {
        public int settingId { get; set; }
        public string settingName { get; set; }
        public string settingValue { get; set; }
    }

    public class SecuritySetting
    {
        public bool isPasswordSalted { get; set; } = false;
        public string passwordComplexityRegex { get; set; } = "";
        public string passwordComplexityDescription { get; set; } = "";
        public List<string> passwordComplexityRules { get; set; } = new List<string>();
        public bool allowPasswordSimilarityWithUserName { get; set; } = true;
        public string userNamePasswordSimilarityDescription { get; set; } = "";
        public int previousPasswordsToMatch { get; set; } = 0;
        public int allowedConcurrentLogins { get; set; } = -1;
        public bool emailLinksSecured { get; set; } = false;
        public Allowedfiletypes allowedFileTypes { get; set; } = new Allowedfiletypes();
        public int authRefExpiry { get; set; } = 0;
        public List<string> allowedIPsForReportDownloads { get; set; } = new List<string>();
        public int cookieExpiry { get; set; } = 2; // Default cookie expiry is 2 days
        public string weblinkWhitelist { get; set; } = "";
        public bool isWeblinkAllowedUnderWhitelist(string weblinkUrl)
        {
            if (!string.IsNullOrEmpty(weblinkWhitelist))
            {
                var ioHelper = AppHelpers.getIoHelper();
                var fileStream = ioHelper.getFileAsStream(weblinkWhitelist, "", false);
                if (fileStream.Length > 0)
                {
                    StreamReader reader = new StreamReader(fileStream);
                    string fileContent = reader.ReadToEnd();
                    var domainArr = fileContent.Split(new string[] { Environment.NewLine }, StringSplitOptions.RemoveEmptyEntries);
                    var uri = new Uri(weblinkUrl);
                    return Array.Exists(domainArr, x => x.Equals(uri.Host, StringComparison.InvariantCultureIgnoreCase));
                }
            }
            return true;
        }
        public bool disallowUserDefinedFieldsUpdate { get; set; } = false;
        public bool disallowUserFirstClassFieldsUpdate { get; set; } = false;
        public bool allowUserNameModification { get; set; } = true;
        public TwoFactorAuth twoFactorAuth { get; set; } = new TwoFactorAuth();
        public Mfaconfiguration mfaConfiguration { get; set; }
        public bool forceRelogin { get; set; } = false;
        public int passwordExpiryDays { get; set; } = 0;
        public bool enablePrivacyControl { get; set; } = false;
        public bool ipRestrictedForLogin { get; set; } = false;
    }


    public class Mfaconfiguration
    {
        public Loginflow loginFlow { get; set; } = new Loginflow();
        public Forgotpasswordflow forgotPasswordFlow { get; set; } = new Forgotpasswordflow();
        public bool enableDefaultPasswordResetFlow = false;
    }

    public class Loginflow
    {
        public bool enabled { get; set; }
        public bool onlyForFirstTime { get; set; }
        public int initialPasswordSetup { get; set; }
        public List<Availableadditionalauthstep> availableAdditionalAuthSteps { get; set; } = new List<Availableadditionalauthstep>();
    }

    public class Availableadditionalauthstep
    {
        public int authStepType { get; set; }
        public string authStepName { get; set; }
        public Additionalconfig additionalConfig { get; set; }
    }

    public class Additionalconfig
    {
        public bool isNumericOnly { get; set; }
        public int otpLength { get; set; }
        public int allowedResendCount { get; set; } = 3;
        public int allowedRetryCount { get; set; } = 3;
        public int resendOtpIntervalSecs { get; set; }
    }

    public class Forgotpasswordflow
    {
        public bool enabled { get; set; }
        public List<Availableadditionalauthstep> availableAdditionalAuthSteps { get; set; }
    }

    public class TwoFactorAuth
    {
        public bool isEnabled { get; set; } = false;
        public bool onlyFirstTime { get; set; } = false;
        public bool forgotPassword { get; set; } = false;
        public SMSProviderType smsProvider { get; set; }
    }
    public class Allowedfiletypes
    {
        public List<string> Buzz { get; set; } = new List<string>();
        public List<string> Activity { get; set; } = new List<string>();
        public List<string> UserProfile { get; set; } = new List<string>();
        public List<string> Flash { get; set; } = new List<string>();
        public List<string> Assignment { get; set; } = new List<string>();
        public List<string> Import { get; set; } = new List<string>();
    }

    public class LeaderboardSettingSaveRequest
    {
        public bool recomputeExistingPoints { get; set; }
        public string leaderboardSettingValue { get; set; }
    }

}