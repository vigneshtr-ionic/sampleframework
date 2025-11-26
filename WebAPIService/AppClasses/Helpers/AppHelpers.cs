using Aspose.Pdf;
using Aspose.Pdf.Devices;
using Azure.Messaging.ServiceBus;
using Azure.Messaging.ServiceBus.Administration;
using DeviceDetectorNET;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.DbHelper.Interfaces;
using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Models;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.WindowsAzure.ServiceRuntime;
using Newtonsoft.Json;
using OfficeOpenXml;
using OfficeOpenXml.Style;
using Polly;
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.ComponentModel;
using System.ComponentModel.DataAnnotations;
using System.Configuration;
using System.Data;
using System.Data.Entity;
using System.Data.Entity.Infrastructure;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Dynamic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using System.Web.UI.WebControls;
using WebApiService.App_Start;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authentication.AuthManagers;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Notification;
using WebApiService.AppClasses.Observables;
using WebApiService.AppClasses.SMS;
using WebApiService.AppClasses.WhatsApp;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.LiveAPI;
using WebApiService.DTOs.SMS;
using WebApiService.Errors;
using WebApiService.Models;
using WebApiService.Models.UserSession;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using AccessToken = WebApiService.AppClasses.Authentication.AccessToken;
using EmailTypePreference = DisprzCommonLibrary.Models.EmailTypePreference;
using MinimalisticUser = WebApiService.DTOs.Common.MinimalisticUser;
using NativeApps = DisprzCommonLibrary.Models.NativeApps;
using SMSType = DisprzCommonLibrary.Models.Enums.SMSType;
using UserSessionIdentity = WebApiService.Models.UserSession.UserSessionIdentity;
using System.Text.Json;
using Microsoft.Azure.KeyVault.Models;
using Aspose.Pdf.Operators;
using System.Web.UI.WebControls;
using Newtonsoft.Json.Linq;

namespace WebApiService.AppClasses.Helpers
{
    public static class AppHelpers
    {
        private static bool _isCloud = true;
        public static string baseUrl;

        public const string GUID_REGEX_PATTERN = "[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}";
        public static readonly Regex formulaInjectionPattern = new Regex("^(=|@|\\+|-)*");
        private const int ImpersonateTime = 15;
        public static IIoHelper getIoHelper()
        {
            return _isCloud ? (IIoHelper)new CloudHelper() : new OnPremiseHelper();
        }
        public static void CopyValues<T>(T target, T source)
        {
            Type t = typeof(T);

            var properties = t.GetProperties().Where(prop => prop.CanRead && prop.CanWrite);

            foreach (var prop in properties)
            {
                var value = prop.GetValue(source, null);
                if (value != null)
                    prop.SetValue(target, value, null);
            }
        }

        public static string doHiveAESCBCEncryption(string plainText, string encryption_key, string stringiv)
        {
            string encryptedText;
            try
            {
                SHA256 mySHA256 = SHA256Managed.Create();
                byte[] key = mySHA256.ComputeHash(Encoding.ASCII.GetBytes(encryption_key));
                byte[] iv = Encoding.UTF8.GetBytes(stringiv);

                Aes encryptor = Aes.Create();
                encryptor.Mode = CipherMode.CBC;
                //encryptor.KeySize = 256;
                //encryptor.BlockSize = 128;
                //encryptor.Padding = PaddingMode.Zeros;

                // Set key and IV
                encryptor.Key = key;
                encryptor.IV = iv;

                // Instantiate a new MemoryStream object to contain the encrypted bytes
                MemoryStream memoryStream = new MemoryStream();

                // Instantiate a new encryptor from our Aes object
                ICryptoTransform aesEncryptor = encryptor.CreateEncryptor();

                // Instantiate a new CryptoStream object to process the data and write it to the 
                // memory stream
                CryptoStream cryptoStream = new CryptoStream(memoryStream, aesEncryptor, CryptoStreamMode.Write);

                // Convert the plainText string into a byte array
                byte[] plainBytes = Encoding.ASCII.GetBytes(plainText);

                // Encrypt the input plaintext string
                cryptoStream.Write(plainBytes, 0, plainBytes.Length);

                // Complete the encryption process
                cryptoStream.FlushFinalBlock();

                // Convert the encrypted data from a MemoryStream to a byte array
                byte[] cipherBytes = memoryStream.ToArray();

                // Close both the MemoryStream and the CryptoStream
                memoryStream.Close();
                cryptoStream.Close();

                encryptedText = Convert.ToBase64String(cipherBytes, 0, cipherBytes.Length);
            }
            catch (CryptographicException e)
            {
                encryptedText = "";
            }
            return encryptedText;
        }

        public static string doAESCBCEncryption(string toEncrypt, string key, string iv)
        {
            try
            {
                using (AesManaged aes = new AesManaged())
                {
                    aes.Key = Encoding.UTF8.GetBytes(key);
                    aes.IV = Encoding.UTF8.GetBytes(iv);
                    // Encrypt string    
                    byte[] encrypted = Encrypt(toEncrypt, aes.Key, aes.IV);
                    return Convert.ToBase64String(encrypted, 0, encrypted.Length);
                }
            }
            catch (Exception)
            {
                return "";
            }
        }
        public static byte[] Encrypt(string plainText, byte[] Key, byte[] IV)
        {
            byte[] encrypted;
            // Create a new AesManaged.    
            using (AesManaged aes = new AesManaged())
            {
                // Create encryptor    
                ICryptoTransform encryptor = aes.CreateEncryptor(Key, IV);
                // Create MemoryStream    
                using (MemoryStream ms = new MemoryStream())
                {
                    // Create crypto stream using the CryptoStream class. This class is the key to encryption    
                    // and encrypts and decrypts data from any given stream. In this case, we will pass a memory stream    
                    // to encrypt    
                    using (CryptoStream cs = new CryptoStream(ms, encryptor, CryptoStreamMode.Write))
                    {
                        // Create StreamWriter and write data to a stream    
                        using (StreamWriter sw = new StreamWriter(cs))
                            sw.Write(plainText);
                        encrypted = ms.ToArray();
                    }
                }
            }
            // Return encrypted data    
            return encrypted;
        }

        public static string doAESEncryption(string toEncrypt, string Encryptionkey)
        {

            SHA256 mySHA256 = SHA256Managed.Create();
            byte[] key = mySHA256.ComputeHash(Encoding.UTF8.GetBytes(Encryptionkey));

            // Create secret IV
            byte[] iv = new byte[16];
            var randomByteArrayGen = new RNGCryptoServiceProvider();
            randomByteArrayGen.GetBytes(iv);
            byte[] encrypted = EncryptStringToBytes(toEncrypt, key, iv);
            var hmac = new HMACSHA256(key);
            var hash = hmac.ComputeHash(encrypted);
            return Convert.ToBase64String(iv.Concat(hash).Concat(encrypted).ToArray());
            /* string response = "";
             using (var webClient = new WebClient())
             {
                 response = webClient.DownloadString($"https://aesencrypt.azurewebsites.net/letusencrypt.php?q={toEncrypt}");
             }
             return response;*/
        }

        private static byte[] EncryptStringToBytes(string plainText, byte[] Key, byte[] iv)
        {
            // Check arguments.
            if (plainText == null || plainText.Length <= 0)
                throw new ArgumentNullException("plainText");
            if (Key == null || Key.Length <= 0)
                throw new ArgumentNullException("Key");
            byte[] encrypted;
            // Create an Rijndael object
            // with the specified key and IV.
            using (Rijndael rijAlg = Rijndael.Create())
            {
                rijAlg.Key = Key;
                rijAlg.IV = iv;

                // Create an encryptor to perform the stream transform.
                ICryptoTransform encryptor = rijAlg.CreateEncryptor(rijAlg.Key, rijAlg.IV);

                // Create the streams used for encryption.
                using (MemoryStream msEncrypt = new MemoryStream())
                {
                    using (CryptoStream csEncrypt = new CryptoStream(msEncrypt, encryptor, CryptoStreamMode.Write))
                    {
                        using (StreamWriter swEncrypt = new StreamWriter(csEncrypt))
                        {

                            //Write all data to the stream.
                            swEncrypt.Write(plainText);
                        }
                        encrypted = msEncrypt.ToArray();
                    }
                }
            }


            // Return the encrypted bytes from the memory stream.
            return encrypted;

        }
        public static string encodeUrlComponent(string toEncode)
        {
            return HttpUtility.UrlEncode(toEncode);
        }
        public static IAuthManager getAuthManager(AuthManagers authManager)
        {
            switch (authManager)
            {
                case AuthManagers.DISPRZ:
                    return new DBAuthManager();
                case AuthManagers.LDAP:
                    return new LDAPAuthManager();
                case AuthManagers.IPRESTRICTED:
                    return new IPRestrictedAuthManager();
                case AuthManagers.PASSWORDENCRYPTED:
                    return new PasswordEncryptedAuthManager();
                case AuthManagers.RECAPTCHA:
                    return new ReCaptchaManager();
                case AuthManagers.CLIENTAUTHENTICATION:
                    return new ClientAuthManager();
                case AuthManagers.INTERNALAUTENTICATION:
                    return new InternalAuthmanager();
                case AuthManagers.AIAAUTHMANAGER:
                    return new AIAAuthManager();
                default:
                    return new DBAuthManager();
            }
        }

        public static bool isNumeric(string input)
        {
            return int.TryParse(input, out int n);
        }

        public static bool isInteger(string input) // Need to fix Decimal points in detail
        {
            return int.TryParse(input, out int n);
        }

        public static bool isDateTime(string input)
        {
            return DateTime.TryParse(input, out DateTime n);
        }
        public static AuthResponse attemptUserAuthWithoutPassword(LoginRequestModel loginRequest)
        {
            LogHelper.logInfo(
                $"Attempting to authenticate username {loginRequest.UserName} against clientIdentifier {loginRequest.clientIdentifier}");

            IAuthManager authManager = new DBAuthManager();
            AuthResponse authResponse = authManager.doAuthenticate(loginRequest);
            var isK12 = false;
            if (authResponse.authResult)
            {
                var userSessionIdentity = new UserSessionIdentity
                {
                    User = new MinimalisticUser
                    {
                        dbPointer = authResponse.authenticatedUser.DBPointer,
                        UserId = authResponse.authenticatedUser.UserId,
                        UserName = authResponse.authenticatedUser.UserName,
                        contexts = authResponse.authenticatedUser.contexts,
                        UserImage = authResponse.authenticatedUser.ProfilePic,
                        LastName = authResponse.authenticatedUser.LastName,
                        FirstName = authResponse.authenticatedUser.FirstName,
                        Email = authResponse.authenticatedUser.Email
                    },
                    /* Terminology = new TerminologyMaster { terminologyJSON = authResponse.terminologyInfoString },
                     UserSearchWidgetConfigString = authResponse.userSearchWidgetConfigString*/
                };
                var authRepo = new AuthRepository();
                authRepo.createUserIdentity(loginRequest.SessionIdentifier, userSessionIdentity);
                authResponse.userIdentity = loginRequest.SessionIdentifier;
                authResponse.applicationSettings = getApplicationSettings();

                // Commenting out the below log statement as it logs a whole lot of data unnecessarily
                // LogHelper.logInfo("Auth Response is", authResponse);
                LogHelper.logInfo(
                    $"username {loginRequest.UserName} against clientIdentifier {loginRequest.clientIdentifier} - AUTHENTICATED");
                AccessToken accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    referrer = HttpContext.Current.Request.Headers["Referer"],
                    origin = HttpContext.Current.Request.Headers["Origin"],
                    uniqueId = loginRequest.SessionIdentifier,
                    expiry = Convert.ToInt32(authResponse.authenticatedUser.getApplicationSettingsValue(ApplicationSettingTypes.TOKEN_EXPIRY_DURATION)),
                    dbPointer = authResponse.authenticatedUser.DBPointer,
                    userId = authResponse.authenticatedUser.UserId,
                    isK12Segment = false,
                    region = ConfigurationManager.AppSettings["DeploymentRegion"]
                };
                authResponse.accessToken = CryptoHelper.Encrypt(accessToken);
                HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, authResponse.authenticatedUser.DBPointer);

                var systemConfigSetting = authResponse.authenticatedUser.getApplicationSettingsValue(ApplicationSettingTypes.SYSTEM_CONFIGURATION);
                var parsedConfig = JsonConvert.DeserializeObject<SystemConfiguration>(systemConfigSetting);
                if (parsedConfig.LxpOnboardingConfiguration != null)
                {
                    var isLxpOnboardingEnabled = parsedConfig.LxpOnboardingConfiguration.Enabled;
                    var userLicenceUdfValues = parsedConfig.ClientDefaults?.UserLicenseConfig?.UserLicenceUdfValues;
                    if (isLxpOnboardingEnabled)
                    {
                        var growthLicenceUdfId = 0;
                        var growthLicenceUdfIdString = string.Empty;
                        if (userLicenceUdfValues?.TryGetValue("lxpgrowth", out growthLicenceUdfIdString) ?? false)
                        {
                            int.TryParse(growthLicenceUdfIdString, out growthLicenceUdfId);
                        }
                        else if (userLicenceUdfValues?.TryGetValue("lxp", out growthLicenceUdfIdString) ?? false)
                        {
                            int.TryParse(growthLicenceUdfIdString, out growthLicenceUdfId);
                        }
                        var userLicenceUdfId = parsedConfig.ClientDefaults?.UserLicenseConfig?.UserLicenceUdfId;
                        authResponse.isUserOnboarded = DBEntityHelper.isUserOnboarded(authResponse.authenticatedUser.UserId, growthLicenceUdfId, userLicenceUdfId, new Skilltron_ClientConnection(authResponse.authenticatedUser.DBPointer));
                    }
                }
                
            }
            return authResponse;
        }

        /// <summary>
        /// Helper function for getting the security setting deserilized from config.
        /// One of the parameter is mandatory
        /// </summary>
        /// <param name="allsettings">All application setting from the db</param>
        /// <param name="securitySetting">Setting id 41</param>
        /// <returns></returns>
        public static SecuritySetting getSecuritySetting(Application_Settings securitySetting)
        {
            string securityString = "";
            securityString = securitySetting.Setting_Value;
            if (string.IsNullOrEmpty(securityString))
            {
                return new SecuritySetting();
            }

            return JsonConvert.DeserializeObject<SecuritySetting>(securityString);
        }

        public static PostgreSQLConfiguration getSystemConfigurationPostgreSQL(string dbPointer)
        {
            PostgreSQLConfiguration sysConfigPostgres = new PostgreSQLConfiguration();
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                var appSettings = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SYSTEM_CONFIGURATION, db);

                string systemConfigPostgres = "";
                systemConfigPostgres = appSettings.Setting_Value;
                if (string.IsNullOrEmpty(systemConfigPostgres))
                {
                    return new PostgreSQLConfiguration();
                }
                var sysConfig = JsonConvert.DeserializeObject<SystemConfiguration>(systemConfigPostgres);
                sysConfigPostgres = sysConfig.PostgreSQLConfiguration;
            }

            return sysConfigPostgres;
        }

        public static Mfaconfiguration getMFAConfiguration(string dbPointer)
        {
            Mfaconfiguration mfaConfig = new Mfaconfiguration();
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                var dbSecuritySetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db);
                var securitySetting = AppHelpers.getSecuritySetting(dbSecuritySetting);
                mfaConfig = securitySetting.mfaConfiguration;
            }

            return mfaConfig;
        }
        public static TwoFactorAuth getTwoFactorAuthSetting(string dbPointer)
        {
            TwoFactorAuth twoFactorConfig = new TwoFactorAuth();
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                var dbSecuritySetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db);
                var securitySetting = AppHelpers.getSecuritySetting(dbSecuritySetting);
                twoFactorConfig = securitySetting.twoFactorAuth;
            }

            return twoFactorConfig;
        }

        public static bool shouldHashPassword(Skilltron_ClientConnection db)
        {
            var hashSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db);
            var securitySetting = getSecuritySetting(securitySetting: hashSetting);
            return securitySetting != null && securitySetting.isPasswordSalted;
        }

        public static bool canChangeUserName(Skilltron_ClientConnection db)
        {
            var securitySettingValue = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db);
            var securitySetting = getSecuritySetting(securitySetting: securitySettingValue);
            return securitySetting != null && securitySetting.allowUserNameModification;
        }

        public static Dictionary<string, string> getApplicationSettings()
        {
            var applicationSettings = new Dictionary<string, string>
            {
                {"SocketServerUrl", CustomConfigurationProvider.AppSettings("ChatSocketServerUrl")},
                {"ContentVaultWebUrl", CustomConfigurationProvider.AppSettings("ContentVaultWebUrl")}
            };
            return applicationSettings;
        }
        public static bool isUrlAccessible(string url)
        {
            HttpWebRequest request = (HttpWebRequest)WebRequest.Create(url);
            request.Method = "HEAD";
            try
            {
                request.GetResponse();
                return true;
            }
            catch
            {
                return false;
            }
        }

        private static string generateResetToken(int userId, string dbPointer)
        {
            var resetTokenObject = new PasswordResetData
            {
                dbPointer = dbPointer,
                generatedOn = DateTime.UtcNow,
                userId = userId
            };
            string passwordResetTokenString = JsonConvert.SerializeObject(resetTokenObject);
            return HttpUtility.UrlEncode(CryptoHelper.Encrypt(passwordResetTokenString, ""));
        }

        public static async Task sendPasswordExpiredNotificationAsync(Skilltron_ClientConnection clientDb, ForgotUserDetail userFromClientDB, string accessTokenString)
        {
            ForgotPasswordDTO pwdToSendUser = new ForgotPasswordDTO
            {
                userId = userFromClientDB.userId,
                password = CryptoHelper.Decrpt(userFromClientDB.password),
                userName = userFromClientDB.userName,
                firstName = userFromClientDB.firstName,
                lastName = userFromClientDB.lastName,
                mobileNumber = userFromClientDB.mobileNumber
            };
            var userOrgInfo = (from orgInfo in clientDb.Organization_Information
                               select orgInfo).First();
            var passwordResetUrl = $"/passwordreset/{generateResetToken(userFromClientDB.userId, userOrgInfo.Organization_Identifier)}";
            var shortenUrl = AppHelpers.GetDynamicLinkHelper().GetDeviceNeutralUrl(passwordResetUrl, userOrgInfo.Client_Url, clientDb.DbPointer);
            pwdToSendUser.passwordResetLink = shortenUrl;
            if (!String.IsNullOrEmpty(userFromClientDB.email))
            {
                var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.PASSWORD_EXPIRED_NOTIFICATION, clientDb, userFromClientDB.userPreferredLanguage);
                var emailHelper = new EmailHelper(emailTypePref, userOrgInfo.Email_Title, userOrgInfo.Email_From_Address);
                emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients
                                {
                                    emailAddress = userFromClientDB.email
                                }}, pwdToSendUser, userFromClientDB.dbPointer);
            }

            try
            {
                bool IsSmsEnabled = AppHelpers.isSMSNotificationsEnabled(clientDb);

                if (!String.IsNullOrEmpty(userFromClientDB.mobileNumber))
                {
                    var forgotPasswordSmsList = new List<ForgotPasswordSmsInfo>();

                    var mobileAppInfo = JsonConvert.DeserializeObject<NativeApps>(userOrgInfo.Native_Apps);

                    forgotPasswordSmsList.Add(new ForgotPasswordSmsInfo
                    {
                        userId = pwdToSendUser.userId,
                        firstName = pwdToSendUser.firstName,
                        lastName = pwdToSendUser.lastName,
                        mobileNumber = pwdToSendUser.mobileNumber,
                        passwordResetLink = shortenUrl,
                        appName = mobileAppInfo.AppName
                    });

                    await WhatsAppHelper.SendWhatsApp(forgotPasswordSmsList, WhatsAppType.WA_FORGOT_PASSWORD, userFromClientDB.dbPointer);
                    if (IsSmsEnabled)
                        await SmsHelper.sendSmsAsync(userFromClientDB.dbPointer, forgotPasswordSmsList.Cast<dynamic>().ToList(), SMSType.FORGOT_PASSWORD);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logInfo($"Error in sending sms/whatsApp - {ex.Message}");
            }
        }
        /// <summary>
        /// Sends an email to the impersonated user stating that the administrator has logged in to your account 
        /// </summary>
        public static async Task SendImpersonateUserEmailAsync(MinimalisticUser superAdmin, MinimalisticUser impersonatedUser, string dbPointer)
        {
            using (var clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var userOrgInfo = (from orgInfo in clientDb.Organization_Information
                                   select orgInfo).First();
                ImpersonateUserDTO impersonateUserDTO = new ImpersonateUserDTO()
                {
                    DisplayName = impersonatedUser.DisplayName,
                    SuperAdminName = superAdmin.DisplayName,
                    SuperAdminEmail = superAdmin.Email,
                    OrganisationName = userOrgInfo.Organization_Name
                };
                var emailTypePrefs = DBEntityHelper.getEmailTypePreferenceVariants((int)EmailTemplateTypes.IMPERSONATE_USER, clientDb, impersonatedUser.userPreferredLanguage);
                var emailTypePref = emailTypePrefs.FirstOrDefault();
                var userLangVariant = emailTypePrefs.Where(a => a.LanguageCode == impersonatedUser.userPreferredLanguage).FirstOrDefault();
                if (userLangVariant != null)
                {
                    emailTypePref.TemplateFilePath = userLangVariant.TemplateFilePath;
                    emailTypePref.EmailHeaderText = userLangVariant.EmailHeaderText;
                    emailTypePref.EmailSubject = userLangVariant.EmailSubject;
                    emailTypePref.EmailFooterText = userLangVariant.EmailFooterText;
                }
                var emailHelper = new EmailHelper(emailTypePref, userOrgInfo.Email_Title, userOrgInfo.Email_From_Address);
                emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients
                                {
                                    emailAddress = impersonatedUser.Email
                                }}, impersonateUserDTO, dbPointer);
            }
        }
        public static async Task sendForgotPasswordDetailsAsync(Skilltron_ClientConnection clientDb, ForgotUserDetail userFromClientDB, bool isForForgotUserName, string accessTokenString)
        {
            ForgotPasswordDTO pwdToSendUser = new ForgotPasswordDTO
            {
                userId = userFromClientDB.userId,
                password = CryptoHelper.Decrpt(userFromClientDB.password),
                userName = userFromClientDB.userName,
                firstName = userFromClientDB.firstName,
                lastName = userFromClientDB.lastName,
                mobileNumber = userFromClientDB.mobileNumber
            };
            var userOrgInfo = (from orgInfo in clientDb.Organization_Information
                               select orgInfo).First();
            var passwordResetLink = $"/passwordreset/{generateResetToken(userFromClientDB.userId, userOrgInfo.Organization_Identifier)}";
            var shortenUrl = AppHelpers.GetDynamicLinkHelper().GetDeviceNeutralUrl(passwordResetLink, userOrgInfo.Client_Url, clientDb.DbPointer);
            pwdToSendUser.passwordResetLink = shortenUrl;

            if (!String.IsNullOrEmpty(userFromClientDB.email))
            {
                if (isForForgotUserName)
                {
                    var typePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.FORGOT_USERNAME_EMAIL, clientDb, userFromClientDB.userPreferredLanguage);
                    var emailSendingHelper = new EmailHelper(typePref, userOrgInfo.Email_Title, userOrgInfo.Email_From_Address);
                    emailSendingHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients
                                    {
                                        emailAddress = userFromClientDB.email
                                    }}, pwdToSendUser, userFromClientDB.dbPointer);
                }
                var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.PASSWORD_RESET_LINK_EMAIL, clientDb, userFromClientDB.userPreferredLanguage);
                var emailHelper = new EmailHelper(emailTypePref, userOrgInfo.Email_Title, userOrgInfo.Email_From_Address);
                emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients
                                {
                                    emailAddress = userFromClientDB.email
                                }}, pwdToSendUser, userFromClientDB.dbPointer);
            }

            try
            {
                bool IsSmsEnabled = AppHelpers.isSMSNotificationsEnabled(clientDb);

                if (!String.IsNullOrEmpty(userFromClientDB.mobileNumber))
                {
                    if (isForForgotUserName)
                    {
                        var forgotUserNameSmsList = new List<ForgotUserNameSmsInfo>();
                        forgotUserNameSmsList.Add(new ForgotUserNameSmsInfo
                        {
                            userId = pwdToSendUser.userId,
                            userName = pwdToSendUser.userName,
                            firstName = pwdToSendUser.firstName,
                            lastName = pwdToSendUser.lastName,
                            mobileNumber = pwdToSendUser.mobileNumber
                        });
                        if (IsSmsEnabled)
                            await SmsHelper.sendSmsAsync(userFromClientDB.dbPointer, forgotUserNameSmsList.Cast<dynamic>().ToList(), SMSType.FORGOT_USERNAME);
                    }

                    var forgotPasswordSmsList = new List<ForgotPasswordSmsInfo>();

                    var mobileAppInfo = JsonConvert.DeserializeObject<NativeApps>(userOrgInfo.Native_Apps);

                    forgotPasswordSmsList.Add(new ForgotPasswordSmsInfo
                    {
                        userId = pwdToSendUser.userId,
                        firstName = pwdToSendUser.firstName,
                        lastName = pwdToSendUser.lastName,
                        mobileNumber = pwdToSendUser.mobileNumber,
                        passwordResetLink = shortenUrl,
                        appName = mobileAppInfo.AppName
                    });

                    await WhatsAppHelper.SendWhatsApp(forgotPasswordSmsList, WhatsAppType.WA_FORGOT_PASSWORD, userFromClientDB.dbPointer);
                    if (IsSmsEnabled)
                        await SmsHelper.sendSmsAsync(userFromClientDB.dbPointer, forgotPasswordSmsList.Cast<dynamic>().ToList(), SMSType.FORGOT_PASSWORD);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logInfo($"Error in sending sms/whatsApp - {ex.Message}");
            }
        }

        /// <summary>
        /// Gets the impersonated user details.
        /// </summary>
        public static async Task<ImpersonationDetail> GetImpersonatedDetailsAsync(AccessToken accessToken)
        {
            ImpersonationDetail impersonationDetail = new ImpersonationDetail();
            using (var clientDb = new Skilltron_ClientConnection(accessToken.dbPointer))
            {
                var loggedInUser = DBEntityHelper.getLoggedInUser(accessToken.impersonatedBy, clientDb);
                if (loggedInUser != null)
                {
                    impersonationDetail.DisplayName = loggedInUser.DisplayName;
                    impersonationDetail.AccessTokenGeneratedOn = accessToken.generatedOn;
                    impersonationDetail.AccessTokenExpiry = ImpersonateTime;
                    return impersonationDetail;
                }
            }
            return impersonationDetail;
        }
        public static async Task performPostAuthSuccess(AuthResponse authResponse, LoginRequestModel loginRequest, HttpRequestMessage httpRequest, int impersonatedBy = 0, DateTime? accessTokenGeneratedOn = null)
        {
            authResponse.deploymentRegion = ConfigurationManager.AppSettings["DeploymentRegion"];
            var SessionIdentifier = loginRequest.SessionIdentifier;
            var currLanguage = loginRequest.Language ?? "en";

            var userSessionIdentity = new UserSessionIdentity
            {
                User = new MinimalisticUser
                {
                    dbPointer = authResponse.authenticatedUser.DBPointer,
                    UserId = authResponse.authenticatedUser.UserId,
                    UserName = authResponse.authenticatedUser.UserName,
                    contexts = authResponse.authenticatedUser.contexts,
                    UserImage = authResponse.authenticatedUser.ProfilePic,
                    LastName = authResponse.authenticatedUser.LastName,
                    FirstName = authResponse.authenticatedUser.FirstName,
                    Email = authResponse.authenticatedUser.Email
                },
                /* Terminology = new TerminologyMaster { terminologyJSON = authResponse.terminologyInfoString },
                 UserSearchWidgetConfigString = authResponse.userSearchWidgetConfigString*/
            };
            var authRepo = new AuthRepository();
            authRepo.createUserIdentity(SessionIdentifier, userSessionIdentity);
            authResponse.userIdentity = SessionIdentifier;
            authResponse.applicationSettings = AppHelpers.getApplicationSettings();
            authResponse.sid =
                CryptoHelper.Encrypt($"{userSessionIdentity.User.UserId}~{userSessionIdentity.User.dbPointer.ToLowerInvariant()}", "");
            AccessToken accessToken = new AccessToken
            {
                generatedOn = accessTokenGeneratedOn == null ? DateTime.UtcNow : accessTokenGeneratedOn.Value,
                referrer = HttpContext.Current.Request.Headers["Referer"],
                origin = HttpContext.Current.Request.Headers["Origin"],
                uniqueId = SessionIdentifier,
                expiry = Convert.ToInt32(authResponse.authenticatedUser.getApplicationSettingsValue(ApplicationSettingTypes.TOKEN_EXPIRY_DURATION)),
                dbPointer = authResponse.authenticatedUser.DBPointer,
                userId = authResponse.authenticatedUser.UserId,
                isK12Segment = false,
                currLanguage = currLanguage,
                region = ConfigurationManager.AppSettings["DeploymentRegion"],
                impersonatedBy = impersonatedBy
            };
            if (impersonatedBy != 0)
            {
                authResponse.impersonationDetail = await GetImpersonatedDetailsAsync(accessToken);
                authResponse.isImpersonated = true;
                accessToken.expiry = ImpersonateTime;
            }
            authResponse.refreshToken = new RefreshToken
            {
                dbPointer = authResponse.authenticatedUser.DBPointer,
                generatedOn = DateTime.UtcNow,
                origin = HttpContext.Current.Request.Headers["Origin"],
                uniqueId = SessionIdentifier,
                userId = authResponse.authenticatedUser.UserId
            }.getEncryptedString();
            //setting the refreshtoken in redis for 15 days,so that this can be reused. 
            RedisHelper.saveItem($"{authResponse.authenticatedUser.UserId}~{authResponse.authenticatedUser.DBPointer}-refreshToken", authResponse.refreshToken, new TimeSpan(15, 0, 0, 0));
            authResponse.accessToken = CryptoHelper.Encrypt(accessToken);
            authResponse.msvcConfig = UnityConfig.GetService<IConfigHelper>().GetMsvcConfig(authResponse.authenticatedUser.DBPointer, "CLIENT");
            authResponse.msvcConfig.ttlForApiResponseCaching = Convert.ToInt64(CustomConfigurationProvider.AppSettings("TTLForApiResponseCaching"));
            var systemConfigSetting = authResponse.authenticatedUser.getApplicationSettingsValue(ApplicationSettingTypes.SYSTEM_CONFIGURATION);
            var parsedConfig = JsonConvert.DeserializeObject<SystemConfiguration>(systemConfigSetting);
            if (parsedConfig.LxpOnboardingConfiguration != null)
            {
                var isLxpOnboardingEnabled = parsedConfig.LxpOnboardingConfiguration.Enabled;
                var userLicenceUdfValues = parsedConfig.ClientDefaults?.UserLicenseConfig?.UserLicenceUdfValues;
                if (isLxpOnboardingEnabled)
                {
                    var growthLicenceUdfId = 0;
                    var growthLicenceUdfIdString = string.Empty;
                    if (userLicenceUdfValues?.TryGetValue("lxpgrowth", out growthLicenceUdfIdString) ?? false)
                    {
                        int.TryParse(growthLicenceUdfIdString, out growthLicenceUdfId);
                    }
                    else if (userLicenceUdfValues?.TryGetValue("lxp", out growthLicenceUdfIdString) ?? false)
                    {
                        int.TryParse(growthLicenceUdfIdString, out growthLicenceUdfId);
                    }
                    var userLicenceUdfId = parsedConfig.ClientDefaults?.UserLicenseConfig?.UserLicenceUdfId;
                    authResponse.isUserOnboarded = DBEntityHelper.isUserOnboarded(authResponse.authenticatedUser.UserId, growthLicenceUdfId, userLicenceUdfId, new Skilltron_ClientConnection(authResponse.authenticatedUser.DBPointer));
                }
            }
            var isFirstLogin = DBEntityHelper.isFirstLogin(authResponse);
            authResponse.productFruitsWorkspaceId= CustomConfigurationProvider.AppSettings("productFruitsWorkspaceId");
            authResponse.userLoginESignature= await DBEntityHelper.GetLoginESignatureForUserId(authResponse.authenticatedUser.contexts, authResponse.authenticatedUser.UserId, authResponse.authenticatedUser.DBPointer);
            foreach (var s in IOCContainer.getAll<IApplicationEvents>())
            {
                await s.onUserLogin(new MinimalisticUser()
                {
                    dbPointer = authResponse.authenticatedUser.DBPointer,
                    UserId = authResponse.authenticatedUser.UserId,
                    Email = authResponse.authenticatedUser.Email,
                    UserName = authResponse.authenticatedUser.UserName,
                    UserImage = authResponse.authenticatedUser.UserImage,
                    LastName = authResponse.authenticatedUser.LastName,
                    FirstName = authResponse.authenticatedUser.FirstName
                }, isFirstLogin);
            }
            var httpCookie = authResponse.prepareAuthCookie(httpRequest);
            HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, authResponse.authenticatedUser.DBPointer);
            HttpContext.Current.Response.SetCookie(httpCookie);
        }

        public static bool validateAuthorizationForDownload(HttpRequestMessage request)
        {
            bool isFromDevice = isAPICallFromDevice(request);
            if (!isFromDevice)
            {
                var referer = request.Headers.Contains("Referer") ? request.Headers.GetValues("Referer") : null;
                if (referer == null)
                {
                    return false;
                }
                string refererUrl = referer.First();
                if (!isUrlAccessible($"{refererUrl}/Images/404_img.png"))
                {
                    return false;
                }
            }
            return true;
        }
        public static string curateSearchStringForAzureSearch(string searchInput)
        {
            MatchCollection col = Regex.Matches(searchInput, "\"(.*?)\"");
            string[] fields = new string[col.Count];
            for (int i = 0; i < fields.Length; i++)
            {
                fields[i] = col[i].Groups[1].Value;
            }

            /* MatchCollection col1 = Regex.Matches(searchInput, @"'(.*?)'");
             string[] fields1 = new string[col1.Count];
             for (int i = 0; i < fields1.Length; i++)
             {
                 fields1[i] = col1[i].Groups[1].Value;
             }*/


            StringBuilder sb = new StringBuilder("");
            sb.Append(searchInput + " ");
            string curatedString = searchInput.Replace("\"", "");
            curatedString = curatedString.Replace("'", "");
            var searchSplits = curatedString.Split(' ');
            for (int i = 0, iLen = searchSplits.Length - 1; i < iLen; i++)
            {
                if (i + 1 > iLen)
                {
                    continue;
                }
                sb.Append($"\"{searchSplits[i]} {searchSplits[i + 1]}\" ");
            }


            for (int i = 0, iLen = searchSplits.Length - 1; i < iLen; i++)
            {
                if (i + 2 > iLen)
                {
                    continue;
                }
                sb.Append($"\"{searchSplits[i]} {searchSplits[i + 1]} {searchSplits[i + 2]}\" ");
            }
            return sb.ToString();
        }

        public static DataSet readExcel(Stream inputStream, bool hasHeader = true, bool excludeEmptyHeader = false)
        {
            DataSet ds = new DataSet();
            DataTable dt = new DataTable();

            // TODO: currently we are using depricated version of EPPlus.  uncomment below line when we use latest version.            
            //ExcelPackage.LicenseContext = LicenseContext.NonCommercial;
            using (var pck = new ExcelPackage())
            {
                pck.Load(inputStream);

                var ws = pck.Workbook.Worksheets.First();

                for (int i = 0; i < ws.Dimension.Columns; i++)
                {
                    if (excludeEmptyHeader && string.IsNullOrEmpty(ws.Cells[1, i + 1].Text))
                    {
                        break;
                    }
                    dt.Columns.Add((hasHeader && !string.IsNullOrEmpty(ws.Cells[1, i + 1].Text)) ? ws.Cells[1, i + 1].Text : string.Format("Column {0}", i + 1));
                }
                var startRow = hasHeader ? 2 : 1;
                for (int rowNum = startRow; rowNum <= ws.Dimension.Rows; rowNum++)
                {
                    var wsRow = excludeEmptyHeader ? ws.Cells[rowNum, 1, rowNum, dt.Columns.Count] : ws.Cells[rowNum, 1, rowNum, ws.Dimension.Columns];
                    DataRow row = dt.Rows.Add();

                    foreach (var cell in wsRow)
                    {
                        row[cell.Start.Column - 1] = formulaInjectionPattern.Replace(cell.Text, "");
                    }
                }
            }

            ds.Tables.Add(dt);

            return ds;
        }

        public static string EncodeTo64(string toEncode)
        {
            byte[] toEncodeAsBytes = Encoding.UTF8.GetBytes(toEncode);
            string returnValue = Convert.ToBase64String(toEncodeAsBytes);
            return returnValue;
        }

        public static string DecodeFrom64(string encodedData)
        {
            byte[] encodedDataAsBytes = Convert.FromBase64String(encodedData);
            string returnValue = Encoding.UTF8.GetString(encodedDataAsBytes);
            return returnValue;
        }

        public static bool isBase64String(string base64String)
        {
            try
            {
                string rawData = base64String.Substring(base64String.IndexOf(',') + 1);
                Convert.FromBase64String(rawData);
                return true;
            }
            catch (Exception ex)
            {
                return false;
            }
        }

        public static string getBase64DataForImageUrl(string url)
        {
            byte[] imageBytes = null;
            try
            {
                var request = (HttpWebRequest)WebRequest.Create(url);
                var response = (HttpWebResponse)request.GetResponse();

                if (request.HaveResponse)
                {
                    if (response.StatusCode == HttpStatusCode.OK)
                    {
                        var stream = response.GetResponseStream();
                        using (var streamReader = new MemoryStream())
                        {
                            stream.CopyTo(streamReader);
                            imageBytes = streamReader.ToArray();
                        }
                    }
                }
                if (imageBytes != null)
                {
                    return Convert.ToBase64String(imageBytes);
                }
            }
            catch
            {
                LogHelper.logInfo($"Error in downloading user image {url}");
            }
            return null;
        }
        public static bool isHttpOrHttpsUrl(string uriName)
        {
            Uri uriResult;
            return Uri.TryCreate(uriName, UriKind.Absolute, out uriResult) && (uriResult.Scheme == Uri.UriSchemeHttp || uriResult.Scheme == Uri.UriSchemeHttps);
        }

        // This utility method assumes that file will saved in public container.
        public static string saveDataUriToFile(string dataUri, string folder, Size imageSize, string imageFileName = "", bool isPrivate = false)
        {
            string rawImageData = dataUri.Substring(dataUri.IndexOf(',') + 1);
            var fileExtension = ".png";

            var imgData = Convert.FromBase64String(rawImageData);
            Stream ms = new MemoryStream(imgData);
            System.Drawing.Image img = new Bitmap(ms);
            //Convert only if the width is greater than 0. Else save the original file
            if (imageSize.Width > 0)
            {
                img = GetThumbNail(ms, new Size(imageSize.Width, imageSize.Height));
            }

            ms = ToStream(img, ImageFormat.Png);

            imageFileName = String.IsNullOrEmpty(imageFileName) ? Guid.NewGuid() + fileExtension : imageFileName;
            var ioHelper = getIoHelper();

            var savedFilePath = ioHelper.saveFile($@"{folder}/{imageFileName}", ms, MimeMapping.GetMimeMapping(imageFileName), isPrivate);
            return savedFilePath;
        }

        public static object populateValues(object inputObject, Type type, DbPropertyValues inputValues)
        {
            foreach (var name in inputValues.PropertyNames)
            {
                var propname = name;
                if (propname == "User_Preference1")
                {
                    propname = "User_Preference";
                }
                var property = type.GetProperty(propname);
                property.SetValue(inputObject, inputValues.GetValue<object>(name));
            }
            var updatedOn = type.GetProperty("Updated_On");
            updatedOn.SetValue(inputObject, DateTime.UtcNow);
            return inputObject;
        }

        /// <summary>
        /// Method to populate Db object property values with respect to the input object properties
        /// </summary>
        /// <param name="inputObject"></param>
        /// <param name="type"></param>
        /// <param name="inputValues"></param>
        /// <returns></returns>
        public static object PopulateDbPropertyValues(object inputObject, Type type, DbPropertyValues inputValues)
        {
            foreach (var name in inputValues.PropertyNames)
            {
                var propname = name;
                var property = type.GetProperty(propname);
                property.SetValue(inputObject, inputValues.GetValue<object>(name));
            }
            var updatedOnProperty = type.GetProperty("Updated_On");
            updatedOnProperty?.SetValue(inputObject, DateTime.UtcNow);
            return inputObject;
        }

        public static string convertFilesToSupportedFormats(string inputFilePath, string outputFormat)
        {
            string outputFileName = Path.GetFileName(inputFilePath);
            outputFileName = outputFileName.Replace(Path.GetExtension(outputFileName), $".{outputFormat}");
            var convertedPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "FFmpegTemp/");
            if (!Directory.Exists(convertedPath))
            {
                Directory.CreateDirectory(convertedPath);
            }
            var ffMpeg = new NReco.VideoConverter.FFMpegConverter();
            ffMpeg.ConvertMedia(inputFilePath, $"{convertedPath}{outputFileName}", outputFormat);
            deleteTemporaryFileInThread(inputFilePath);
            return $"{convertedPath}{outputFileName}";
        }

        public static string getVideoThumbnail(string inputFilePath, float frameTime = 1.0f)
        {
            var ffMpeg = new NReco.VideoConverter.FFMpegConverter();
            string fileName = Path.GetFileNameWithoutExtension(inputFilePath);
            var convertedPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "FFmpegTemp/");
            if (!Directory.Exists(convertedPath))
            {
                Directory.CreateDirectory(convertedPath);
            }
            ffMpeg.GetVideoThumbnail(inputFilePath, $"{convertedPath}{fileName}.jpeg", 1.0f);
            return $"{convertedPath}{fileName}.jpeg";
        }


        public static string saveTempFile(string fileName, Stream fileContent, string contentType)
        {
            string tempPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Temp/");
            if (tempPath != "" && !Directory.Exists(tempPath))
            {
                Directory.CreateDirectory(tempPath);
            }
            using (FileStream fileStream = File.Create(tempPath + fileName, (int)fileContent.Length))
            {
                byte[] bytesInStream = new byte[fileContent.Length];
                fileContent.Read(bytesInStream, 0, bytesInStream.Length);
                fileStream.Write(bytesInStream, 0, bytesInStream.Length);
            }

            return tempPath + fileName;
        }

        public static void deleteTemporaryFileInThread(string fileToDelete)
        {
            if (File.Exists(fileToDelete))
            {
                Thread thread = new Thread(() =>
                {
                    Thread.Sleep(50000);
                    deleteTempFile(fileToDelete);
                });
                thread.Start();
            }
        }
        public static string getOtherDisprzAccountSkillUrl(string userName, string dbPointer, string apiUrl, int skillId)
        {
            string apiKey = ApiAccessModerator.generateApiKey(dbPointer);
            var accessToken = ApiAccessModerator.generateAccessToken(apiKey).accessToken;
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["Learntron-Api-Token"] =accessToken
                },
                Encoding = Encoding.UTF8
            };
            string response = "";
            using (webClient)
            {
                try
                {
                    response = webClient.UploadString(
                        $"{apiUrl}api/learntron/getSkillUrlForLearner", "POST",
                        JsonConvert.SerializeObject(new { userName = userName, skillId }));
                    response = JsonConvert.DeserializeObject<string>(response);
                }
                catch (Exception e)
                {
                    response = "";
                }
            }

            return response;
        }


        public static string getLearntronAccessToken(string dbPointer)
        {
            var apiKey = ApiAccessModerator.generateApiKey(dbPointer);
            var accessTokenObject = ApiAccessModerator.generateAccessToken(apiKey);
            return accessTokenObject.accessToken;
        }


        private static void deleteTempFile(string fileToDelete)
        {
            try
            {
                waitTillFileIsAccessible(fileToDelete);
                File.Delete(fileToDelete);
            }
            catch
            {
                LogHelper.logInfo($"Error with Deleting file {fileToDelete}");
            }
        }

        private static void waitTillFileIsAccessible(string filePath)
        {
            int i = 0;
            while (IsFileLocked(filePath))
            {
                i++;
                Thread.Sleep(2000);
                if (i > 10)
                    break;
            }
        }

        private static bool IsFileLocked(string filePath)
        {
            FileStream stream = null;

            try
            {
                stream = File.Open(filePath, FileMode.Open, FileAccess.ReadWrite);
            }
            catch (IOException)
            {
                //the file is unavailable because it is:
                //still being written to
                //or being processed by another thread
                //or does not exist (has already been processed)
                return true;
            }
            finally
            {
                if (stream != null)
                    stream.Close();
            }

            //file is not locked
            return false;
        }

        public static List<TProp> GetProperties<T, TProp>(this IEnumerable<T> seq, Func<T, TProp> selector)
        {
            return seq.Select(selector).ToList();
        }

        public static WebClient getWebClientForTypeForm()
        {
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["Authorization"] = string.Format("bearer {0}",  CustomConfigurationProvider.AppSettings("TypeFormToken"))
                },
                Encoding = Encoding.UTF8
            };
            return webClient;
        }
        /// <summary>
        /// Webclient to be used with access token header with encoding 
        /// </summary>
        /// <param name="accessTokenString"></param>
        /// <returns></returns>
        public static WebClient getAccessTokenClient(string accessTokenString)
        {
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["Access-Token"] = accessTokenString
                },
                Encoding = Encoding.UTF8
            };
            return webClient;
        }


        public static string formatVolumeToTime(int volume)
        {
            TimeSpan timeSpan = TimeSpan.FromSeconds(volume);
            return timeSpan.ToString(@"hh\:mm\:ss");
        }
        private static System.Drawing.Image GetThumbNail(Stream stream, Size imageSize)
        {
            try
            {
                byte[] result;
                System.Drawing.Image thumbnail = new Bitmap(imageSize.Width, imageSize.Height);

                using (Bitmap source = new Bitmap(stream))
                {
                    using (Graphics g = Graphics.FromImage(thumbnail))
                    {
                        g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
                        g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
                        g.DrawImage(source, 0, 0, imageSize.Width, imageSize.Height);
                    }
                }
                /*using (MemoryStream ms = new MemoryStream())
                {
                    thumbnail.Save(ms, ImageFormat.Png);
                    thumbnail.Save("test.png", ImageFormat.Png);
                    result = ms.ToArray();
                }*/
                return thumbnail;
            }
            catch (Exception)
            {
                throw;
            }
        }

        private static Bitmap ResizeImage(System.Drawing.Image image, int width, int height)
        {
            var destRect = new System.Drawing.Rectangle(0, 0, width, height);
            var destImage = new Bitmap(width, height);

            destImage.SetResolution(image.HorizontalResolution, image.VerticalResolution);

            using (var graphics = Graphics.FromImage(destImage))
            {
                graphics.CompositingMode = CompositingMode.SourceCopy;
                graphics.CompositingQuality = CompositingQuality.HighQuality;
                graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
                graphics.SmoothingMode = SmoothingMode.HighQuality;
                graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;

                using (var wrapMode = new ImageAttributes())
                {
                    wrapMode.SetWrapMode(WrapMode.TileFlipXY);
                    graphics.DrawImage(image, destRect, 0, 0, image.Width, image.Height, GraphicsUnit.Pixel, wrapMode);
                }
            }

            return destImage;
        }
        private static Stream ToStream(System.Drawing.Image image, ImageFormat format)
        {
            var stream = new MemoryStream();
            image.Save(stream, format);
            stream.Seek(0, SeekOrigin.Begin);
            return stream;
        }

        public static string getHashedPassword(string passwordtoHash, string salt)
        {
            byte[] passwordBytes = Encoding.UTF8.GetBytes(passwordtoHash);
            byte[] saltBytes = Encoding.UTF8.GetBytes(salt);
            byte[] plainTextWithSaltBytes =
                new byte[passwordBytes.Length + saltBytes.Length];

            for (int i = 0; i < passwordBytes.Length; i++)
            {
                plainTextWithSaltBytes[i] = passwordBytes[i];
            }
            for (int i = 0; i < saltBytes.Length; i++)
            {
                plainTextWithSaltBytes[passwordBytes.Length + i] = saltBytes[i];
            }
            HashAlgorithm algorithm = new SHA256Managed();

            byte[] hashBytes = algorithm.ComputeHash(plainTextWithSaltBytes);
            string hash = Convert.ToBase64String(hashBytes);
            return hash;
        }
        public static DateTime? getDateInUTCFormatForClient(DateTime? date)
        {
            return date != null ? DateTime.SpecifyKind((DateTime)date, DateTimeKind.Utc) : date;
        }
        public static string getUserStatus(int userStatus)
        {
            var curUserStatus = "";
            switch (userStatus)
            {
                case (int)UserStatus.ACTIVE:
                default:
                    curUserStatus = "Active";
                    break;
                case (int)UserStatus.INACTIVE:
                    curUserStatus = "Inactive";
                    break;
                case (int)UserStatus.LOCKED:
                    curUserStatus = "Locked";
                    break;
                case (int)UserStatus.GUEST:
                    curUserStatus = "Guest";
                    break;
            }
            return curUserStatus;
        }

        public static DataTable ToDataTable(List<Dictionary<string, string>> items)
        {
            DataTable dt = new DataTable();
            foreach (string columns in items[0].Keys)
            {
                dt.Columns.Add(columns);
            }

            foreach (Dictionary<string, string> item in items)
            {
                DataRow dataRow = dt.NewRow();

                foreach (string column in item.Keys)
                {
                    dataRow[column] = item[column];
                }

                dt.Rows.Add(dataRow);
            }

            return dt;
        }

        public static byte[] ReadFully(Stream input)
        {
            byte[] buffer = new byte[16 * 1024];
            using (MemoryStream ms = new MemoryStream())
            {
                int read;
                while ((read = input.Read(buffer, 0, buffer.Length)) > 0)
                {
                    ms.Write(buffer, 0, read);
                }
                return ms.ToArray();
            }
        }

        public static dynamic ToExpandoObject(object value)
        {
            IDictionary<string, object> dapperRowProperties = value as IDictionary<string, object>;

            IDictionary<string, object> expando = new ExpandoObject();

            foreach (KeyValuePair<string, object> property in dapperRowProperties)
                expando.Add(property.Key, property.Value);

            return expando as ExpandoObject;
        }

        public static FileUploadTypes getFileUploadType(ContextTypes contextype)
        {
            switch (contextype)
            {
                case ContextTypes.ACTIVITY:
                    return FileUploadTypes.Activity;
                case ContextTypes.BUZZ_COMMENT_ATTACHMENT:
                case ContextTypes.BUZZ:
                    return FileUploadTypes.Buzz;
                case ContextTypes.ASSIGNMENT_QUESTION:
                case ContextTypes.ASSIGNMENT_QUESTION_RESPONSE:
                case ContextTypes.ASSIGNMENT_RESPONSE_FEEDBACK:
                case ContextTypes.ASSIGNMENT_ATTACHMENT:
                    return FileUploadTypes.Assignment;
            }
            return FileUploadTypes.Activity;
        }
        public static bool validWithSignature(string fileType, Stream inputStream, Skilltron_ClientConnection db, FileUploadTypes fileUploadType)
        {
            //List<string> dbPointerForRestrictions = new List<string> { "centum", "airtelretail", "airtel", "appknox", "dev" };
            /*if (dbPointerForRestrictions.Contains(dbPointer.ToLowerInvariant()))
            {*/
            // new List<string> { "exe", "com", "bat", "dll", "php", "aspx" };
            List<string> filesSupported = getAllowedFileTypes(fileUploadType, db);
            if (filesSupported.Count > 0 && !filesSupported.Contains(fileType))
            {
                return false;
            }
            /*}*/

            List<String> fileTypesToCheck = new List<string> { "pdf", "ppt", "pptx", "xls", "doc", "docx", "xlsx", "zip", "png", "bmp", "jpg", "jpeg", "heic", "mp3", "aac" };
            if (fileTypesToCheck.Contains(fileType))
            {
                BinaryReader binary = new BinaryReader(inputStream);
                Byte[] bytes = binary.ReadBytes(0x10);

                string hexValue = BitConverter.ToString(bytes);

                switch (fileType.ToLower())
                {
                    case "pdf":
                        if (!hexValue.StartsWith(FileSignatures.PDF))
                        {
                            return false;
                        }
                        break;
                    case "ppt":
                    case "doc":
                    case "xls":
                        if (!hexValue.StartsWith(FileSignatures.DOCUMENT))
                        {
                            return false;
                        }
                        break;
                    case "pptx":
                    case "docx":
                    case "xlsx":
                    case "zip":
                        if (!hexValue.StartsWith(FileSignatures.COMPRESSEDDOCUMENT))
                        {
                            return false;
                        }
                        break;
                    case "bmp":
                    case "png":
                    case "jpg":
                    case "jpeg":
                    case "heic":
                        if (!hexValue.StartsWith(FileSignatures.IMAGE_BMP) && !hexValue.StartsWith(FileSignatures.IMAGE_PNG) && !hexValue.StartsWith(FileSignatures.IMAGE_JPG)
                            && !hexValue.StartsWith(FileSignatures.IMAGE_JPEG))
                        {  //not of any image file types then returning false
                            return false;
                        }
                        break;

                    case "mp3":
                    case "aac":
                        // Including WAV format since the Azure speech service Text-to-speech response is in WAV format only
                        if (!hexValue.StartsWith(FileSignatures.AUDIO_HTML5)
                            && !hexValue.StartsWith(FileSignatures.AUDIO_WAV_HTML5)
                            && !Regex.IsMatch(hexValue, FileSignatures.AUDIO_MPEG)
                            && !Regex.IsMatch(hexValue, FileSignatures.VIDEO_WEBM)
                        )
                        {
                            return false;
                        }
                        break;
                    default:
                        return true;
                }
                inputStream.Position = 0;
            }
            return true;
        }

        public async static Task<List<string>> uploadFileStreamAndGetContentPath(HttpRequestMessage requestMessage,
            string dbPointer, FileUploadTypes uploadType, string subpath = "")
        {
            if (!requestMessage.Content.IsMimeMultipartContent())
            {
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            }
            var provider = new MultipartMemoryStreamProvider();
            var ioHelper = AppHelpers.getIoHelper();
            List<string> savedFilePaths = new List<string>();
            await requestMessage.Content.ReadAsMultipartAsync(provider);
            bool isGuid = string.IsNullOrEmpty(subpath);
            foreach (var file in provider.Contents)
            {
                var buffer = await file.ReadAsStreamAsync();
                if (buffer == null)
                {
                    throw new HttpResponseException(HttpStatusCode.BadRequest);
                }
                string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
                fileName = fileName.Replace(" ", "");
                validateMultiExtension(fileName);
                string[] fileDetails = fileName.Split('.');
                if (fileDetails.Length > 2)
                {
                    throw new Exception("File is suspected as it has multiple extensions");
                }
                var fileType = fileDetails.Last().ToLower();
                if (!validWithSignature(fileType, buffer, new Skilltron_ClientConnection(dbPointer), uploadType))
                {
                    throw new HttpResponseException(new HttpResponseMessage
                    {
                        Content = new StringContent(JsonConvert.SerializeObject(new
                        {
                            error = "Malicious file found"
                        })),
                        StatusCode = HttpStatusCode.BadRequest
                    });
                }
                string[] contentPaths = ioHelper.getContentFolderPath(subpath, isGuid, dbPointer, false);
                var folderPath = contentPaths[0];

                var savedFilePath = $"{folderPath}/{fileName}";
                ioHelper.saveFile(savedFilePath, buffer, MimeMapping.GetMimeMapping(fileName), true);
                savedFilePaths.Add(savedFilePath);
            }

            return savedFilePaths;
        }

        public static void validateMultiExtension(string fileName)
        {
            if (fileName.Split('.').Length > 2)
            {
                throw new HttpResponseException(new HttpResponseMessage
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new
                    {
                        errorMessage = $"File {fileName} is suspected as it has multiple extensions",
                        filename = fileName,
                        errorCode = FileUploadErrorCodes.MultipleExtension,
                        isSuspiciousFile = true
                    })),
                    StatusCode = HttpStatusCode.BadRequest
                });
            }
        }

        public static void IsUriEncoded(string text)
        {
            if (HttpUtility.UrlDecode(text) != text)
            {
                throw new HttpResponseException(new HttpResponseMessage
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new
                    {
                        errorMessage = "Malicious file found",
                        errorCode = FileUploadErrorCodes.MaliciousFile
                    })),
                    StatusCode = HttpStatusCode.BadRequest
                });
            }
        }

        private static List<string> getAllowedFileTypes(FileUploadTypes uploadType, Skilltron_ClientConnection db)
        {
            var dbSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db);
            var securitySetting = getSecuritySetting(dbSetting);
            if (securitySetting?.allowedFileTypes == null)
            {
                return new List<string>();
            }
            switch (uploadType)
            {
                case FileUploadTypes.UserProfile:
                    return securitySetting.allowedFileTypes.UserProfile;
                case FileUploadTypes.Buzz:
                    return securitySetting.allowedFileTypes.Buzz;
                case FileUploadTypes.Activity:
                    return securitySetting.allowedFileTypes.Activity;
                case FileUploadTypes.Assignment:
                    return securitySetting.allowedFileTypes.Assignment;
                case FileUploadTypes.Flash:
                    return securitySetting.allowedFileTypes.Flash;
                case FileUploadTypes.Import:
                    return securitySetting.allowedFileTypes.Import;
            }
            return new List<string>();
        }
        public static string saveFileAndGetContentPath(Stream buffer, string dbPointer, string fileName, string subpath = "")
        {
            var ioHelper = AppHelpers.getIoHelper();
            bool isGuid = string.IsNullOrEmpty(subpath);
            string[] contentPaths = ioHelper.getContentFolderPath(subpath, isGuid, dbPointer, false);
            var folderPath = contentPaths[0];
            fileName = fileName.Replace(" ", "");
            var savedFilePath = $"{folderPath}/{fileName}";
            ioHelper.saveFile(savedFilePath, buffer, MimeMapping.GetMimeMapping(fileName), true);
            return savedFilePath;
        }

        public static IOAuthProvider getOAuthProvider(OAuthProviders provider)
        {
            switch (provider)
            {
                case OAuthProviders.LINKEDIN:
                    return new LinkedInAuthProvider();
                case OAuthProviders.OFFICE365:
                    return new O365AuthProvider();
                case OAuthProviders.FACEBOOK:
                    return new FBAuthProvider();
                case OAuthProviders.GOOGLE:
                    return new GoogleAuthProvider();
                case OAuthProviders.SHINE:
                    return new ShineAuthProvider();
            }
            return null;
        }

        public static void sendEmailNotification(Skilltron_ClientConnection Db, EmailTypePreference emailTypePref, dynamic data, List<EmailRecipients> recipients, bool checkEnabled = true)
        {
            if (data != null && recipients.Count > 0 && ((emailTypePref.IsEnabled != null && (bool)emailTypePref.IsEnabled) || (!checkEnabled)))
            {
                var orgInfo = (from dborgInfo in Db.Organization_Information
                               select new
                               {
                                   dborgInfo.Email_Title,
                                   dborgInfo.Email_From_Address
                               }).First();
                EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);

                var bccRecipients = new List<EmailRecipients>();
                var result = emailHelper.sendEmail(recipients, data, Db.DbPointer, null, bccRecipients);

                if (result)
                {
                    LogHelper.logInfo($"Email type {emailTypePref.EmailTypeId} send");
                }
            }
        }

        public static bool isAPICallFromDevice(HttpRequestMessage request, string userAgentHeaderValue = "")
        {
            string userAgentString = "";
            if (request != null)
            {
                var userAgent = request.Headers.GetValues("User-Agent");
                userAgentString = string.Join(",", userAgent);
            }
            else
            {
                userAgentString = userAgentHeaderValue;
            }

            bool isDevice = false;
            //Our web view

            //isDevice = userAgentString.IndexOf("LearntronWebView", StringComparison.InvariantCultureIgnoreCase) != -1;
            //Android
            isDevice = userAgentString.IndexOf("(linux;", StringComparison.InvariantCultureIgnoreCase) != -1;
            if (!isDevice)
            {
                //iPhone
                isDevice = userAgentString.IndexOf("iphone;", StringComparison.InvariantCultureIgnoreCase) != -1;
            }

            if (!isDevice)
            {
                //iPad
                isDevice = userAgentString.IndexOf("ipad;", StringComparison.InvariantCultureIgnoreCase) != -1;
            }
            if (!isDevice)
            {
                isDevice = userAgentString.IndexOf("DisprzApp", StringComparison.InvariantCultureIgnoreCase) != -1;
            }
            return isDevice;
        }

        public static List<UserFieldFilter> getUdfFiltersFromQueryString(IEnumerable<KeyValuePair<string, string>> filters)
        {
            return filters.Select(f => new UserFieldFilter
            {
                fieldId = int.Parse(f.Key.Split('_').Last()),
                fieldType = f.Key.Split('_')[1],
                fieldValueSearchString = f.Value,
                listItemIds = f.Value.Split(',').ToList()
            }).ToList();
        }

        public static bool checkProductPermissionChange(List<UserPermission> sessionPermission, List<UserPermission> clientPermission)
        {
            var clientPermissionIds = clientPermission.Select(a => a.permissionId);
            var sessionPermissionIds = sessionPermission.Select(a => a.permissionId);
            return clientPermissionIds.SequenceEqual(sessionPermissionIds);
        }

        public static Func<object, string> formatDateTimeForExport(int offsetInMinutes = 0, string dateFormat = "", bool convertToInvariantCulture = false)
        {
            Func<object, string> formatter = timeString =>
            {
                try
                {
                    if (timeString == null)
                    {
                        return null;
                    }
                    if (string.IsNullOrEmpty(dateFormat))
                    {
                        dateFormat = DateTimeFormatInfo.CurrentInfo.FullDateTimePattern;
                    }
                    var dt = Convert.ToDateTime(timeString);
                    var offset = new TimeSpan(offsetInMinutes / 60, offsetInMinutes % 60, 0);
                    dt = dt - offset;
                    if (convertToInvariantCulture)
                    {
                        return dt.ToString(dateFormat, CultureInfo.InvariantCulture);
                    }
                    return dt.ToString(dateFormat);
                }
                catch
                {
                    return null;
                }
            };
            return formatter;
        }
        public static Func<object, string> formatDateForExport(int offsetInMinutes = 0, string dateFormat = "")
        {
            Func<object, string> formatter = timeString =>
            {
                try
                {
                    if (timeString == null)
                    {
                        return null;
                    }
                    if (string.IsNullOrEmpty(dateFormat))
                    {
                        dateFormat = DateTimeFormatInfo.CurrentInfo.ShortDatePattern;
                    }
                    var dt = Convert.ToDateTime(timeString);
                    var offset = new TimeSpan(offsetInMinutes / 60, offsetInMinutes % 60, 0);
                    dt = dt - offset;
                    return dt.ToString(dateFormat);
                }
                catch
                {
                    return null;
                }
            };
            return formatter;
        }
        public static Dictionary<string, string> ToDictionaryObject(object value)
        {
            IDictionary<string, object> dapperRowProperties = value as IDictionary<string, object>;

            Dictionary<string, string> obj = new Dictionary<string, string>();

            foreach (KeyValuePair<string, object> property in dapperRowProperties)
                obj.Add(property.Key, Convert.ToString(property.Value));

            return obj;
        }

        public static Dictionary<string, object> ToDictionaryObj(object value)
        {
            IDictionary<string, object> dapperRowProperties = value as IDictionary<string, object>;

            Dictionary<string, object> obj = new Dictionary<string, object>();

            foreach (KeyValuePair<string, object> property in dapperRowProperties)
                obj.Add(property.Key, property.Value);

            return obj;
        }

        public static Dictionary<string, string> ToExportDictonaryObject(object data, Func<object, string> formatTimeToLocalTimeZone)
        {

            Dictionary<string, string> obj = new Dictionary<string, string>();

            foreach (PropertyDescriptor property in TypeDescriptor.GetProperties(data))
            {
                var value = property.GetValue(data);
                if (value == null)
                {
                    value = "-";
                }
                if (property.GetType() == typeof(DateTime) || property.GetType() == typeof(DateTime?))
                {
                    value = formatTimeToLocalTimeZone(value);
                }
                obj.Add(property.Name, value.ToString());
            }


            return obj;
        }

        public static double getAggregatedViewedDuration(List<RecordingViewMetaData> metaDatas)
        {
            var totalViewedDuration = 0;
            var aggregatedAnalyticsItem = new List<RecordingViewMetaData>();
            // First, Arrange in increasing order of each item's start property
            metaDatas.Sort(delegate (RecordingViewMetaData x, RecordingViewMetaData y)
            {
                return (int)x.start - (int)y.start;
            });
            // Push the first item from allAnalyticsItems into the result collection
            aggregatedAnalyticsItem.Add(metaDatas[0]);
            // Removing first item since added to the result collection
            metaDatas.RemoveAt(0);
            // Iterate over all remaining items from allAnalyticsItems, and merge with result collection
            metaDatas.ForEach((item) =>
            {
                checkAndMergeIntoResultCollection(aggregatedAnalyticsItem, item);
            });
            for (var i = 0; i < aggregatedAnalyticsItem.Count; i++)
            {
                totalViewedDuration += (int)(aggregatedAnalyticsItem[i].end - aggregatedAnalyticsItem[i].start) / 1000;

            }

            return totalViewedDuration;
        }


        public static string RemoveAccent(this string txt)
        {
            byte[] bytes = Encoding.GetEncoding("Cyrillic").GetBytes(txt);
            return Encoding.ASCII.GetString(bytes);
        }

        // REF: https://coderwall.com/p/vshjwq/how-to-generate-clean-url-slug-in-c
        public static string Slugify(this string phrase)
        {
            string str = phrase.RemoveAccent().ToLower();
            str = Regex.Replace(str, @"[^a-z0-9\s-]", ""); // Remove all non valid chars          
            str = Regex.Replace(str, @"\s+", " ").Trim(); // convert multiple spaces into one space  
            str = Regex.Replace(str, @"\s", "_"); // //Replace spaces by underscore
            return str;
        }


        private static void checkAndMergeIntoResultCollection(List<RecordingViewMetaData> aggregatedAnalyticsItem, RecordingViewMetaData analyticsItem)
        {
            var merged = false;
            var currentItem = new RecordingViewMetaData();
            for (var i = 0; i < aggregatedAnalyticsItem.Count; i++)
            {
                currentItem = aggregatedAnalyticsItem[i];
                if (currentItem.start <= analyticsItem.start && analyticsItem.start <= currentItem.end)
                {
                    currentItem.start = Math.Min(currentItem.start, analyticsItem.start);
                    currentItem.end = Math.Max(currentItem.end, analyticsItem.end);
                    merged = true;
                    break;
                }
            }
            if (!merged)
            {
                aggregatedAnalyticsItem.Add(analyticsItem);
            }
        }
        public static HttpResponseMessage GenerateExcel(ExportToExcelRequest exportRequest, bool displayTime = true)
        {

            DataTable table = AppHelpers.ToDataTable(exportRequest.data);
            int startRow = 1;
            using (ExcelPackage pck = new ExcelPackage())
            {
                ExcelWorksheet ws = pck.Workbook.Worksheets.Add(exportRequest.workSheetName);
                ws.DefaultColWidth = 25; // Defining specific width for excel columns
                if (exportRequest.summary.Count > 0)
                {
                    foreach (var key in exportRequest.summary.Keys)
                    {
                        if (key.Equals("empty", StringComparison.InvariantCultureIgnoreCase))
                        {
                            startRow++;
                            continue;
                        }
                        ws.Cells[startRow, 1].Style.Font.Bold = true;
                        ws.Cells[startRow, 1].Value = key;
                        ws.Cells[startRow, 1].Style.Numberformat.Format = "@";
                        ws.Cells[startRow, 3].Value = exportRequest.summary[key];
                        ws.Cells[startRow, 3].Style.Numberformat.Format = "@";

                        startRow++;
                    }
                    startRow++;
                }
                ws.Cells[$"A{startRow}"].LoadFromDataTable(table, true);
                for (int col = 1; col <= exportRequest.data[0].Count; col++)
                {
                    if (ws.Cells[startRow, col].Value.ToString().Trim() == "userName")
                    {
                        ws.Cells[startRow, col].Value = "User Id";
                    }
                    if (ws.Cells[startRow, col].Value.ToString().Trim() == "userFullName")
                    {
                        ws.Cells[startRow, col].Value = "User Name";
                    }
                    ws.Cells[startRow, col].Style.Fill.PatternType = ExcelFillStyle.Solid;
                    ws.Cells[startRow, col].Style.Fill.BackgroundColor.SetColor(ColorTranslator.FromHtml("#5aa0d0"));
                    ws.Cells[startRow, col].Style.Font.Color.SetColor(ColorTranslator.FromHtml("#FFF"));
                    ws.Cells[startRow, col].Style.Numberformat.Format = "@";
                    ws.Cells[startRow, col].Value = AppHelpers.toTitleCase(ws.Cells[startRow, col].Value.ToString());
                }

                var start = ws.Dimension.Start;
                var end = ws.Dimension.End;
                for (int row = start.Row; row <= end.Row; row++)
                { // Row by row...
                    for (int col = start.Column; col <= end.Column; col++)
                    { // ... Cell by cell...
                        string cellValue = ws.Cells[row, col].Text;
                        DateTime cellDateTimeValue;
                        if (!string.IsNullOrEmpty(cellValue) && DateTime.TryParseExact(cellValue, DateTimeFormatInfo.CurrentInfo.FullDateTimePattern, CultureInfo.InvariantCulture, DateTimeStyles.None, out cellDateTimeValue))
                        {
                            ws.Cells[row, col].Value = cellDateTimeValue;
                            ws.Cells[row, col].Style.Numberformat.Format = displayTime ? AppHelpers.getExportDateFormat() : AppHelpers.getExportDateFormatWithoutTime(); ;
                        }
                        else
                        {
                            ws.Cells[row, col].Style.Numberformat.Format = "@";
                        }

                        /* ws.Cells[row, col].Style.Numberformat.Format =
							 AppHelpers.isNumeric(cellValue) ? "0" : "@";*/
                    }
                }
                /*ws.Row(startRow).Style.Fill.PatternType = ExcelFillStyle.Solid;
                ws.Row(startRow).Style.Fill.BackgroundColor.SetColor(ColorTranslator.FromHtml("#5aa0d0"));
                ws.Row(startRow).Style.Font.Color.SetColor(ColorTranslator.FromHtml("#FFF"));*/
                byte[] fileBytes = pck.GetAsByteArray();
                HttpResponseMessage response =
                    new HttpResponseMessage(HttpStatusCode.OK) { Content = new ByteArrayContent(fileBytes) };
                response.Content.Headers.ContentType =
                    new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(exportRequest.fileName));
                response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
                {
                    FileName = Regex.Replace(exportRequest.fileName, @"[^0-9a-zA-Z]+", "-")
                };
                /*HttpContext.Current.Response.BinaryWrite(fileBytes);
                HttpContext.Current.Response.End();*/
                return response;
            }

        }

        public static HttpResponseMessage generateExcelWithCustomFields(ExportToExcelRequest exportRequest, bool displayTime = true)
        {
            var excelFields = exportRequest.excelFields;
            var dataRowsToExport = new List<Dictionary<string, string>>();

            if (exportRequest.data.Count > 0)
            {
                foreach (var row in exportRequest.data)
                {
                    var newRow = new Dictionary<string, string>();
                    foreach (var excelField in excelFields)
                    {
                        newRow.Add(excelField.fieldDisplayName,
                            row.ContainsKey(excelField.fieldName) ? row[excelField.fieldName] : "");
                    }
                    dataRowsToExport.Add(newRow);
                }
            }
            else
            {
                var newRow = new Dictionary<string, string>();
                foreach (var excelField in excelFields)
                {
                    newRow.Add(excelField.fieldDisplayName, "");
                }
                dataRowsToExport.Add(newRow);

            }
            DataTable table = AppHelpers.ToDataTable(dataRowsToExport);
            int startRow = 1;
            using (ExcelPackage pck = new ExcelPackage())
            {
                ExcelWorksheet ws = pck.Workbook.Worksheets.Add(exportRequest.workSheetName);
                ws.DefaultColWidth = 25; // Defining specific width for excel columns
                if (exportRequest.summary.Count > 0)
                {
                    foreach (var key in exportRequest.summary.Keys)
                    {
                        if (key.Equals("empty", StringComparison.InvariantCultureIgnoreCase))
                        {
                            startRow++;
                            continue;
                        }
                        ws.Cells[startRow, 1].Style.Font.Bold = true;
                        ws.Cells[startRow, 1].Value = key;
                        ws.Cells[startRow, 1].Style.Numberformat.Format = "@";
                        ws.Cells[startRow, 3].Value = exportRequest.summary[key];
                        ws.Cells[startRow, 3].Style.Numberformat.Format =
                            AppHelpers.isNumeric(exportRequest.summary[key]) ? "0" : "@";

                        startRow++;
                    }
                    startRow++;
                }
                ws.Cells[$"A{startRow}"].LoadFromDataTable(table, true);

                for (int col = 1; col <= excelFields.Count; col++)
                {
                    ws.Cells[startRow, col].Style.Fill.PatternType = ExcelFillStyle.Solid;
                    ws.Cells[startRow, col].Style.Fill.BackgroundColor.SetColor(ColorTranslator.FromHtml("#5aa0d0"));
                    ws.Cells[startRow, col].Style.Font.Color.SetColor(ColorTranslator.FromHtml("#FFF"));
                    // ws.Cells[startRow, col].Style.Numberformat.Format = "@";
                }

                var start = ws.Dimension.Start;
                var end = ws.Dimension.End;
                for (int row = start.Row; row <= end.Row; row++)
                { // Row by row...
                    for (int col = start.Column; col <= end.Column; col++)
                    { // ... Cell by cell...
                        string cellValue = ws.Cells[row, col].Text;
                        double celldoubleValue;
                        DateTime cellDateTimeValue;

                        if (excelFields[col - 1].isStringType())
                        {
                            continue;
                        }

                        if (!string.IsNullOrEmpty(cellValue) && Double.TryParse(cellValue, out celldoubleValue))
                        {
                            ws.Cells[row, col].Value = celldoubleValue;
                            ws.Cells[row, col].Style.Numberformat.Format = AppHelpers.isInteger(cellValue) ? "0" : "0.0";
                        }
                        else if (!string.IsNullOrEmpty(cellValue) && DateTime.TryParse(cellValue, out cellDateTimeValue))
                        {
                            ws.Cells[row, col].Value = cellDateTimeValue;
                            ws.Cells[row, col].Style.Numberformat.Format = displayTime ? AppHelpers.getExportDateFormat() : AppHelpers.getExportDateFormatWithoutTime();
                        }
                        else
                        {
                            ws.Cells[row, col].Style.Numberformat.Format = "@";
                        }

                        /* ws.Cells[row, col].Style.Numberformat.Format =
							 AppHelpers.isNumeric(cellValue) ? "0" : "@";*/
                    }
                }
                byte[] fileBytes = pck.GetAsByteArray();
                HttpResponseMessage response =
                    new HttpResponseMessage(HttpStatusCode.OK) { Content = new ByteArrayContent(fileBytes) };
                string fileName = String.IsNullOrWhiteSpace(exportRequest.fileName) ? "ExportData.xlsx" : exportRequest.fileName;
                response.Content.Headers.ContentType =
                    new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
                response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
                {
                    FileName = fileName
                };
                return response;
            }
        }

        public static string convertPdfToImage(Stream pdfStream, string fileName, string dbPointer, string subFolder = "", IIoHelper pIoHelper = null)
        {
            var imageFileName = getImageFileName(fileName, dbPointer, subFolder, pIoHelper);

            TaskWithContext.Run(() =>
            {
                convertPdfPageToImage(pdfStream, imageFileName, pIoHelper);
            });

            return imageFileName;
        }

        public static string convertPdfToImageSync(Stream pdfStream, string fileName, string dbPointer, string subFolder = "", IIoHelper pIoHelper = null)
        {
            var imageFileName = getImageFileName(fileName, dbPointer, subFolder, pIoHelper, true);
            convertPdfPageToImage(pdfStream, imageFileName, pIoHelper);
            return imageFileName;
        }

        private static string getImageFileName(string fileName, string dbPointer, string subFolder, IIoHelper pIoHelper = null, bool toIncludeDbPointer = false)
        {
            var ioHelper = pIoHelper ?? getIoHelper();
            string folderPath;

            if (!string.IsNullOrEmpty(subFolder))
            {
                folderPath = $"{subFolder}certificate_images/";
            }
            else
            {
                string[] contentPaths = ioHelper.getContentFolderPath(subFolder, false, dbPointer, false);
                folderPath = contentPaths[0];
            }

            if (toIncludeDbPointer)
            {
                folderPath = $"{dbPointer}/{folderPath}";
            }

            return $"{folderPath}{fileName.Replace(" ", "")}.jpg";
        }

        private static void convertPdfPageToImage(Stream pdfStream, string imageFileName, IIoHelper pIoHelper = null)
        {
            var ioHelper = pIoHelper ?? getIoHelper();
            Document pdfDocument = new Document(pdfStream);
            var resolution = new Resolution(300);
            var jpgDevice = new JpegDevice(resolution, 100);
            Stream ms = new MemoryStream();

            jpgDevice.Process(pdfDocument.Pages[1], ms);
            ms.Seek(0, SeekOrigin.Begin);

            ioHelper.saveFile(imageFileName, ms, MimeMapping.GetMimeMapping(imageFileName), false);
        }

        public static bool isMultipleOriginFound(string originString, bool isFromDevice)
        {
            if (!string.IsNullOrEmpty(originString) && !isFromDevice && originString.Split(',').Length > 1)
            {
                return true;
            }

            return false;
        }

        public static HttpResponseException getHttpException(HttpStatusCode statusCode, string errorCode, string message)
        {
            return new HttpResponseException(new HttpResponseMessage(statusCode)
            {
                Content = new StringContent(JsonConvert.SerializeObject(new { errorCode, message }))
            });
        }
        public static string getOrigin(HttpRequestMessage request)
        {
            return request.Headers.Contains("Origin")
                ? request.Headers.GetValues("Origin").First()
                : null;
        }
        public static List<List<string>> curateSearchString(string searchText)
        {
            if (String.IsNullOrWhiteSpace(searchText)) return null;

            //get all string with double quotes
            MatchCollection matches = Regex.Matches(searchText, "\"(.*?)\"");
            var startIndex = 0;
            var words = new List<string>();
            var searchCombinations = new List<List<string>>();

            //split words without doble quotes by spaces
            for (int i = 0; i < matches.Count; i++)
            {
                var match = matches[0];
                //check if startIndex != match.index
                if (startIndex != match.Index)
                {
                    words.AddRange(searchText.Substring(startIndex, match.Index - 1).Split(' ').Where(s => !String.IsNullOrWhiteSpace(s)));
                }
                startIndex = match.Index + match.Length;
                words.Add(match.Value.Replace("\"", ""));
            }
            words.AddRange(searchText.Substring(startIndex).Split(' ').Where(s => !String.IsNullOrWhiteSpace(s)));

            //generate combination of strings
            for (int i = words.Count - 1; i >= 0; i--)
            {
                var combination = new List<string>();
                for (int j = 0; j < words.Count - i; j++)
                {
                    combination.Add(String.Join(" ", words.Skip(j).Take(i + 1)));
                }
                searchCombinations.Add(combination);
            }

            return searchCombinations;
        }
        public static string GetClientIp(HttpRequest request)
        {
            string ipAddress = "";
            try
            {
                var headers = request.Headers;
                //Adding the logs to get the IP address received behind the gateway
                if (headers.AllKeys.Contains("X-Forwarded-For"))
                {
                    string ipAddressLists = string.Join(",", headers.GetValues("X-Forwarded-For").ToList());
                    LogHelper.logInfo($"IP address received from X-Forwarded-For {ipAddressLists}");
                    var forwaredFor = headers.GetValues("X-Forwarded-For").ToList();
                    if (forwaredFor.Any())
                    {
                        ipAddress = forwaredFor[0];
                    }
                }
                else
                {
                    LogHelper.logInfo($"IP address received from User host Address {request.UserHostAddress}");
                    ipAddress = request.UserHostAddress;
                }

            }
            catch (Exception ex)
            {
                return "";
            }
            if (ipAddress.Contains(","))
            {
                var ipAddressList = ipAddress.Split(',').ToList();
                ipAddress = ipAddressList.Last().Trim();
            }
            if (string.IsNullOrEmpty(ipAddress))
            {
                return "";
            }
            return ipAddress.Split(':')[0];
        }
        public static bool isApp(string userAgent)
        {
            if (String.IsNullOrEmpty(userAgent)) { return false; }
            if (userAgent.ToLower().Equals("disprzapp") || userAgent.ToLower().Contains("okhttp"))
            {
                return true;
            }
            DeviceDetectorSettings.RegexesDirectory = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "bin/");
            var dd = new DeviceDetector(userAgent);
            dd.SkipBotDetection();
            return dd.IsMobile();
        }

        public static bool canDownloaadFromIPAddress(Skilltron_ClientConnection db, string ipAddress)
        {
            var securirySettings =
                AppHelpers.getSecuritySetting(DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db));
            if (securirySettings.allowedIPsForReportDownloads.Count == 0)
            {
                return true;
            }
            return NetworkUtils.isIPAllowedInRange(ipAddress, securirySettings.allowedIPsForReportDownloads);
        }
        public static List<T> DataTableToList<T>(this DataTable table) where T : class, new()
        {
            try
            {
                List<T> list = new List<T>();

                foreach (var row in table.AsEnumerable())
                {
                    T obj = new T();

                    foreach (var prop in obj.GetType().GetProperties())
                    {
                        try
                        {
                            PropertyInfo propertyInfo = obj.GetType().GetProperty(prop.Name);
                            propertyInfo.SetValue(obj, row[prop.Name], null);
                        }
                        catch
                        {
                            continue;
                        }
                    }

                    list.Add(obj);
                }

                return list;
            }
            catch
            {
                return null;
            }
        }

        public static string getExportDateFormat()
        {
            string format = "MMM D, YYYY h:mm AM/PM";

            return format;
        }

        public static string getExportDateFormatWithoutTime()
        {
            string format = "MMM D, YYYY";

            return format;
        }

        public static string getILTExportDateFormat()
        {
            string format = "dd/MM/yyyy hh:mm tt";

            return format;
        }

        public static string toTitleCase(string example)
        {
            var fromSnakeCase = example.Replace("_", " ");
            var lowerToUpper = Regex.Replace(fromSnakeCase, @"(\p{Ll})(\p{Lu})", "$1 $2");
            var sentenceCase = Regex.Replace(lowerToUpper, @"(\p{Lu}+)(\p{Lu}\p{Ll})", "$1 $2");
            return new CultureInfo("en-US", false).TextInfo.ToTitleCase(sentenceCase);
        }

        public static PlatformModuleConfiguration getPlatformModuleConfiguration(Skilltron_ClientConnection Db)
        {
            var cfg = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.MODULES_CONFIGURATION, Db);
            PlatformModuleConfiguration clientModuleCfg = null;
            if (cfg != null && !string.IsNullOrEmpty(cfg.Setting_Value))
            {
                clientModuleCfg = JsonConvert.DeserializeObject<PlatformModuleConfiguration>(cfg.Setting_Value);
            }
            return clientModuleCfg;
        }

        public static bool IsAutoResetFeatureAllowed(Skilltron_ClientConnection db)
        {
            //check if the auto-reset feature is allowed for client
            var platformConfig = getPlatformModuleConfiguration(db);
            if (platformConfig == null || platformConfig.SelfpacedModuleConfig == null || platformConfig.SelfpacedModuleConfig.AllowAutoReset == false)
            {
                return false;
            }
            return true;
        }
        public static bool isSMSNotificationsEnabled(Skilltron_ClientConnection Db)
        {
            bool isSMSNotificationsEnabled = false;
            var appEntitlements = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.CLIENT_ENTITLEMENTS, Db);

            if (appEntitlements != null)
            {
                var entitlements =
                    JsonConvert.DeserializeObject<ClientEntitlements>(appEntitlements.Setting_Value);
                isSMSNotificationsEnabled = entitlements.WebEntitlements.IsSMSNotificationsEnabled;
            }
            return isSMSNotificationsEnabled;
        }

        public static bool excludeMissedModules(Skilltron_ClientConnection Db)
        {
            bool excludeMissedModules = false;
            var systemConfiguration = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SYSTEM_CONFIGURATION, Db);

            if (systemConfiguration != null)
            {
                var entitlements =
                    JsonConvert.DeserializeObject<SystemConfiguration>(systemConfiguration.Setting_Value);
                excludeMissedModules = entitlements.ClientDefaults.ExcludePastDueModulesInTodo;
            }
            return excludeMissedModules;
        }

        public static List<string> GetClientProducts(Skilltron_ClientConnection Db)
        {
            var systemConfiguration = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SYSTEM_CONFIGURATION, Db);
            return JsonConvert.DeserializeObject<SystemConfiguration>(systemConfiguration.Setting_Value).ClientProducts;
        }

        public static LXPConfigurations GetLXPConfigurations(Skilltron_ClientConnection Db)
        {
            var systemConfiguration = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SYSTEM_CONFIGURATION, Db);
            return JsonConvert.DeserializeObject<SystemConfiguration>(systemConfiguration.Setting_Value).LXPConfigurations;
        }

        public static bool IsLxpGrowthClient(Skilltron_ClientConnection Db)
        {
            var systemConfiguration = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SYSTEM_CONFIGURATION, Db);

            if (systemConfiguration == null)
            {
                return false;
            }

            var systemConfig = JsonConvert.DeserializeObject<SystemConfiguration>(systemConfiguration.Setting_Value);

            return systemConfig.ClientProducts.Any(cp => cp.Equals(ClientProductsConstants.LXP_GROWTH, StringComparison.OrdinalIgnoreCase));
        }

        public static bool IsMultiSkillTaggingEnabled(Skilltron_ClientConnection Db)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.IsMultiSkillTaggingEnabled), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { settingId = (int)ApplicationSettingTypes.SYSTEM_CONFIGURATION }, Db.DbPointer);
            });
        }

        public static bool IsContentRetirementEnabled(Skilltron_ClientConnection Db)
        {
            var clientEntitlements = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.CLIENT_ENTITLEMENTS, Db);

            if (clientEntitlements == null)
            {
                return false;
            }

            var clientEntitlementsConfig = JsonConvert.DeserializeObject<ClientEntitlements>(clientEntitlements.Setting_Value);

            return clientEntitlementsConfig.WebEntitlements.EnableContentRetirementView;
        }

        public static bool isGameinarWidgetEnabled(Skilltron_ClientConnection Db)
        {
            bool isGameinarWidgetEnabled = false;
            var systemConfiguration = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SYSTEM_CONFIGURATION, Db);

            if (systemConfiguration != null)
            {
                var entitlements =
                    JsonConvert.DeserializeObject<SystemConfiguration>(systemConfiguration.Setting_Value);
                isGameinarWidgetEnabled = entitlements.ClientDefaults.EnableGameinarWidget;
            }
            return isGameinarWidgetEnabled;
        }

        public static bool isHybridClassroomEnabled(Skilltron_ClientConnection Db)
        {
            bool isHybridClassroomEnabled = false;
            var systemConfiguration = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SYSTEM_CONFIGURATION, Db);

            if (systemConfiguration != null)
            {
                var entitlements =
                    JsonConvert.DeserializeObject<SystemConfiguration>(systemConfiguration.Setting_Value);
                isHybridClassroomEnabled = entitlements.ClientDefaults.EnableHybridClassroom;
            }
            return isHybridClassroomEnabled;
        }

        public static bool isDisprzLiveEnabled(Skilltron_ClientConnection Db)
        {
            var platformConfig = getPlatformModuleConfiguration(Db);
            return platformConfig.LiveModuleConfig.Enabled;
        }

        /// <summary>
        /// Checks whether the application setting "toShowUserDetails" is enabled in the instance
        /// </summary>
        /// <returns>True if the setting "toShowUserDetails" is enabled, else false</returns>
        public static bool isShowUserDetailsEnabled(string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.IsShowUserDetailsEnabled), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, dbPointer: dbPointer);
            });
        }
        /// <summary>
        /// Is Creator Economy enabled in the instance
        /// </summary>
        /// <param name="dbPointer"></param>
        public static bool IsCreatorEconomyEnabled(string dbPointer)
        {

            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.IsCreatorEconomyEnabledFileName), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { settingId = (int)ApplicationSettingTypes.CLIENT_ENTITLEMENTS }, dbPointer);
            });
        }

        public static bool IsValidEmail(string email)
        {
            if (email.Length > 150){
                return false;
            }
            Regex emailRegex = new Regex(@"^(?!-)(?!\.)[a-z0-9!#$%&'*+/=?^_`{|}~.-]+(?<!-)(?<!\.)@(?!-)[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*(?<!\.)$", RegexOptions.IgnoreCase);
            Regex consecutiveCheckRegex = new Regex(@"(\.{2,})|(-{2,})");

            bool hasConsecutive = consecutiveCheckRegex.IsMatch(email);
            return emailRegex.IsMatch(email) && !hasConsecutive;
        }

        public static bool IsValidPhoneNumber(string phoneNumber)
        {
            return Regex.IsMatch(phoneNumber, @"^\+?[1-9]\d{3,16}$");
        }

        public static bool IsValidName (string name)
        {
            return !name.Contains("<") && !name.Contains(">");
        }

        public static string CreateOrUpdateScheduledJob(ScheduleJobDTO job)
        {
            using (var webclient = new WebClient())
            {
                webclient.Headers.Add("Content-Type", "application/json");
                var response = webclient.UploadString($"{CustomConfigurationProvider.AppSettings("DisprzJob")}api/InsertOrUpdateJob", "POST", JsonConvert.SerializeObject(job));
                dynamic jobDetail = JsonConvert.DeserializeObject<dynamic>(response);
                return jobDetail != null ? jobDetail.Value.jobId.ToString() : "";
            }
        }

        public static void ValidateRequestforFormulaInjection(object request)
        {
            List<ValidationResult> validationResults = new
                List<ValidationResult>();
            /*ValidationContext context = new ValidationContext
                (request, null, null);
            
            bool valid = Validator.TryValidateObjectRecursive
                (request, context, validationResults, true);*/
            var validator = new DataAnnotationsValidator();
            bool valid = validator.TryValidateObjectRecursive(request, validationResults);
            //            string validationMessage = request.validate();
            if (!valid)
            {
                string validationMessage = "Some of the text starts with unsafe characters, e.g.(@,-,+,=). Please remove these.";
                /*foreach (ValidationResult validationResult in
                    validationResults)
                {
                    validationMessage = validationResult.ErrorMessage;
                }*/
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.ExpectationFailed)
                {
                    Content = new StringContent("{ \"message\": \"" + validationMessage + " \" }", Encoding.UTF8, "application/json")
                });
            }
        }

        public static void ValidateDisprzSkillAtSkillCreation(Skilltron_ClientConnection Db, SkillEntity skillentity, bool excludeCurrentSkill = false)
        {
            if (skillentity.disprzSkillId.HasValue && skillentity.disprzSkillId > 0)
            {
                var skill = (from s in Db.Skills
                             where s.Disprz_Skill_Id == skillentity.disprzSkillId && (!excludeCurrentSkill || s.Skill_ID != skillentity.skillId)
                             select s).FirstOrDefault();
                if (skill != null && skill.Skill_ID > 0)
                {
                    throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.ExpectationFailed)
                    {
                        Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Cannot perform the mapping as \"{skill.Skill_Name}\" is already mapped to this Disprz Skill." }), Encoding.UTF8, "application/json")
                    });
                }
            }
        }

        public static ScheduleJobDTO getScheduledJob(string dbPointer, string jobId)
        {
            using (var webclient = new WebClient())
            {
                try
                {
                    webclient.Headers.Add("Content-Type", "application/json");
                    var response = webclient.DownloadString($"{CustomConfigurationProvider.AppSettings("DisprzJob")}api/GetJob?dbPointer={dbPointer}&jobId={jobId}");
                    JobValues JobValues = JsonConvert.DeserializeObject<JobValues>(response);
                    return JsonConvert.DeserializeObject<ScheduleJobDTO>(JobValues.Value);
                }
                catch (Exception e)
                {
                    return null;
                }
            }
        }

        public static List<RecommendationCategories> getLearnerRecommendationCategories(string dbPointer)
        {
            dynamic learnerLandingPageConfig;
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                learnerLandingPageConfig = (from setting in Db.Application_Settings
                                            where setting.Setting_Id == (int)ApplicationSettingTypes.LANDING_PAGE_WIDGET_CONFIGURATION
                                            select setting).FirstOrDefault();
            }

            dynamic learnerLandingConfig = JsonConvert.DeserializeObject(learnerLandingPageConfig.Setting_Value);

            var recommendationCategories = learnerLandingConfig["learnerLandingPage"]["default"]["recommendationCategories"].ToString();

            List<RecommendationCategories> recommendationCategoryList = JsonConvert.DeserializeObject<List<RecommendationCategories>>(recommendationCategories);
            return recommendationCategoryList;
        }

        public static List<TextTranslation> getTranslationsForSkilltronDBObjects(string dbObjectName, string desiredLanguage, string dbPointer)
        {
            string translations = getFileContentFromTempDirectory($"{dbObjectName}-{desiredLanguage}.json",
                $"{DateTime.Today.Day:D2}-{DateTime.Today.Month:D2}-{DateTime.Today.Year}");
            List<TextTranslation> translationsInfo = new List<TextTranslation>();
            if (!string.IsNullOrEmpty(translations))
            {
                translationsInfo = JsonConvert.DeserializeObject<List<TextTranslation>>(translations);
                return translationsInfo;
            }

            var TRANSLATION_SVC_URL = AppHelpers.getExternalConfigUrl(ExternalConfigs.LOKALISESERVICEURL, dbPointer);
            using (WebClient webClient = new WebClient
            {
                Encoding = Encoding.UTF8
            })
            {
                string url = $"{TRANSLATION_SVC_URL}/api/dbobjects/read?objectName={dbObjectName}&language={desiredLanguage}";
                string response = "";
                try
                {
                    response = webClient.DownloadString(url);
                    if (!String.IsNullOrEmpty(response))
                    {
                        translationsInfo = JsonConvert.DeserializeObject<List<TextTranslation>>(response);
                        writeFileContentToTempDirectory($"{dbObjectName}-{desiredLanguage}.json", response, $"{DateTime.Today.Day:D2}-{DateTime.Today.Month:D2}-{DateTime.Today.Year}");
                    }
                }
                catch { }

            }
            return translationsInfo;
        }

        public static AdminReportsConfiguration getReportConfiguration(Skilltron_ClientConnection db)
        {
            var reportConfig = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.REPORT_CONFIGURATION, db);
            if (reportConfig == null || string.IsNullOrEmpty(reportConfig.Setting_Value))
            {
                return new AdminReportsConfiguration();
            }
            else
            {
                var parsedConfig = JsonConvert.DeserializeObject<AdminReportsConfiguration>(reportConfig.Setting_Value);
                return parsedConfig;
            }

        }
        public static string getVideoAssetIdFromVideoId(string videoId, string dbPointer)
        {
            if (!string.IsNullOrEmpty(AppHelpers.getExternalConfigUrl(ExternalConfigs.REGIONALVIDEOSERVICEURL, dbPointer)))
            {
                return $"bs:vid:UUID:{videoId}";
            }
            return $"vs:vid:UUID:{videoId}";

        }

        public static string getVideoIdFromVideoAssetId(string assetId)
        {
            return assetId.Replace("vs:vid:UUID:", "").Replace("bs:vid:UUID:", "").Trim();
        }

        public static bool isVideoServiceAsset(string url)
        {
            return url.StartsWith("vs:vid", StringComparison.InvariantCultureIgnoreCase) || url.StartsWith("bs:vid", StringComparison.InvariantCultureIgnoreCase);
        }

        public static string checkandGetAllowedOrigin(string origin)
        {
            //there are chances that Origin header may be empty. This can happen during the ping request from application gateway
            if (string.IsNullOrEmpty(origin))
            {
                return "";
            }
            var allowedhosts = new List<string>() { @"^(http|https)://(?:localhost\.disprz\.com(:\d+)?|([^\.]+)\.disprz\.com)$", @"^https://([^\.]+)\.azurewebsites\.net", @"^https://([^\.]+)\.centumlearnpro\.in" };
            foreach (var host in allowedhosts)
            {
                if (Regex.IsMatch(origin, host))
                {
                    return origin;
                }
            }
            string whitelistedurls = getFileContentFromTempDirectory("whitelistedurls.json");
            List<ClientUrl> allowedClientUrls;
            if (string.IsNullOrEmpty(whitelistedurls))
            {
                allowedClientUrls = DBEntityHelper.getClientUrls();
                if (allowedClientUrls.Count == 0) // this can happen when there is a database connectivity issue.
                {
                    return origin;
                }
                writeFileContentToTempDirectory("whitelistedurls.json", JsonConvert.SerializeObject(allowedClientUrls));
            }
            else
            {
                allowedClientUrls = JsonConvert.DeserializeObject<List<ClientUrl>>(whitelistedurls);
            }

            return allowedClientUrls.Any(f => f.isSameAs(origin)) ? origin : "https://disprzorigin.disprz.com";
        }
        public static bool dbExists(string dbPointer)
        {
            string allDbPointers = getFileContentFromTempDirectory("dbPointers.json");
            List<string> dbPointers = new List<string>();
            if (string.IsNullOrEmpty(allDbPointers))
            {
                dbPointers = DBEntityHelper.getDbPointers(dbPointer);
                if (dbPointers.Count == 0)
                {
                    return true;
                }
                writeFileContentToTempDirectory("dbPointers.json", JsonConvert.SerializeObject(dbPointers));
            }
            else
            {
                dbPointers = JsonConvert.DeserializeObject<List<string>>(allDbPointers);
            }
            return dbPointers.Any(f => f.Equals(dbPointer, StringComparison.InvariantCultureIgnoreCase));
        }
        /// <summary>
        /// Get Email Region for a given dbPointer
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <returns>Email region as string</returns>
        public static async Task TriggerServiceBusListener()
        {
            var eventConfig = AppHelpers.getEventConfig();
            var serviceBusDetails = eventConfig.ServiceBusDetails;
            var connectionString = serviceBusDetails.FirstOrDefault().ConnectionString;
            string topicName = CustomConfigurationProvider.AppSettings("devopAsyncTopicName");
            string subscriptionName = $"Listener-{Guid.NewGuid()}";

            var adminClient = new ServiceBusAdministrationClient(connectionString);
            if (!await adminClient.SubscriptionExistsAsync(topicName, subscriptionName))
            {
                await adminClient.CreateSubscriptionAsync(new CreateSubscriptionOptions(topicName, subscriptionName)
                {
                    AutoDeleteOnIdle = TimeSpan.FromMinutes(5),
                    MaxDeliveryCount = 3
                });
            }

            var client = new ServiceBusClient(connectionString);
            var processor = client.CreateProcessor(topicName, subscriptionName, new ServiceBusProcessorOptions
            {
                AutoCompleteMessages = false,
                MaxConcurrentCalls = 1
            });

            processor.ProcessMessageAsync += async args =>
            {
                await ProcessIncomingAction(args);               
            };


            processor.ProcessErrorAsync += args =>
            {

                LogHelper.logError($"Error: {args.Exception.Message}", args.Exception);
                throw new Exception();
            };

            await processor.StartProcessingAsync();
        }

        private static async Task ProcessIncomingAction(ProcessMessageEventArgs args)
        {
            string body = args.Message.Body.ToString();

            WebAPIService.Models.WebhookRequest doc = JsonConvert.DeserializeObject<WebAPIService.Models.WebhookRequest>(body);
            string action = doc?.Action;

            LogHelper.logInfo($"[DEBUG] Received message with action: {action}");
                if (Enum.TryParse<WebAPIService.Models.ActionType>(action, ignoreCase: true, out var actionType))
                {
                    switch (actionType)
                    {
                        case WebAPIService.Models.ActionType.DeleteWhitelabel:
                            DeleteWhitelabelJson();
                            break;

                        case WebAPIService.Models.ActionType.Clearcache:
                            Clearcache();
                            break;
                }
                }

                                else
                {
                    LogHelper.logInfo($"[WARN] Invalid action received: {action}");
                }

                await args.CompleteMessageAsync(args.Message);
        }
        private static void DeleteWhitelabelJson()
        {
            try
            {
                //string tempPaths = @"C:\Disprz-Jawed"; // Hardcoded for testing
                //string filePath = Path.Combine(tempPaths, "whitelistedurls.json"); // Hardcoded for testing
                string filePath = Path.Combine(getTempPath(), "whitelistedurls.json");

                if (File.Exists(filePath))
                {
                    File.Delete(filePath);
                }
                else
                {
                    LogHelper.logInfo("File not found: " + filePath);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error while deleting whitelistedurls.json", ex, null, "");
            }
        }
        private static void Clearcache()
        {
            var disprzCache = UnityConfig.GetService<IDisprzMemoryCache>();
            disprzCache.ClearAllCache();
            LogHelper.logInfo("Completed clearing MemoryCache.");
        }

        public static string GetEmailRegion(string dbPointer)
        {
            if (dbPointer == null)
                return default;
            return GetEmailConfig(dbPointer)?.Region;
        }
        /// <summary>
        /// Get Smtp Credentials for a given dbPointer
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static SmtpCredential GetSmtpCredential(string dbPointer)
        {
            if (dbPointer == null) return default;
            var smtpCredentials = GetEmailConfig(dbPointer)?.SmtpCredentials;
            if (smtpCredentials != null)
            {
                return JsonConvert.DeserializeObject<SmtpCredential>(smtpCredentials);
            }
            return default;
        }
        /// <summary>
        /// Get Email Configuration for a given dbPointer
        /// </summary>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static EmailConfig GetEmailConfig(string dbPointer)
        {
            IDisprzMemoryCache memoryCache = UnityConfig.GetService<IDisprzMemoryCache>();
            if (dbPointer == null)
                return default;
            EmailConfig emailConfig = null;
            var emailRegionKey = $"allEmailConfigs";
            List<EmailConfig> allEmailConfig = memoryCache.GetCacheObject<List<EmailConfig>>(emailRegionKey);
            if (allEmailConfig is null)
            {
                allEmailConfig = DBEntityHelper.getEmailConfigs();
                if (allEmailConfig != null && allEmailConfig.Count > 0)
                {
                    memoryCache.SaveCacheObject(emailRegionKey, allEmailConfig, Convert.ToInt32(CustomConfigurationProvider.AppSettings("TTLForEmailConfigCache")));
                }
            }
            if (allEmailConfig != null)
            {
                emailConfig = allEmailConfig.FirstOrDefault((a) => a.DbPointer?.ToLower() == dbPointer?.ToLower());
            }
            return emailConfig;
        }
        public static string GetBaseDomain(string domainName)
        {
            var tokens = domainName.Split('.');
            if (tokens.Length < 2)
                return domainName;
            var len = tokens.Length;
            return $"{tokens[len - 2]}.{tokens[len - 1]}";
        }


        public static bool isCloudServiceDeployment()
        {
            var isOnCloudServiceDeployment = false;
            try
            {
                isOnCloudServiceDeployment = RoleEnvironment.IsAvailable;
            }
            catch (Exception ex)
            {
                // Do nothing
            }
            return isOnCloudServiceDeployment;
        }

        public static HttpResponseMessage exportDataToExcel(ExportToExcelRequest exportRequest, bool exportAsFile, string dbPointer)
        {
            var excelFields = exportRequest.excelFields;
            var dataRowsToExport = new List<Dictionary<string, string>>();

            if (!exportRequest.data.Any())
            {
                exportRequest.data.Add(new Dictionary<string, string>());
            }

            foreach (var row in exportRequest.data)
            {
                var newRow = new Dictionary<string, string>();
                foreach (var excelField in excelFields)
                {
                    newRow.Add(excelField.fieldDisplayName,
                        row.ContainsKey(excelField.fieldName) ? row[excelField.fieldName] : "");
                }
                dataRowsToExport.Add(newRow);
            }

            DataTable table = AppHelpers.ToDataTable(dataRowsToExport);
            int startRow = 1;
            using (ExcelPackage pck = new ExcelPackage())
            {
                ExcelWorksheet ws = pck.Workbook.Worksheets.Add(exportRequest.workSheetName);
                ws.DefaultColWidth = 25; // Defining specific width for excel columns
                if (exportRequest.summary.Count > 0)
                {
                    foreach (var key in exportRequest.summary.Keys)
                    {
                        if (key.Equals("empty", StringComparison.InvariantCultureIgnoreCase))
                        {
                            startRow++;
                            continue;
                        }
                        ws.Cells[startRow, 1].Style.Font.Bold = true;
                        ws.Cells[startRow, 1].Value = key;
                        ws.Cells[startRow, 1].Style.Numberformat.Format = "@";
                        ws.Cells[startRow, 3].Value = exportRequest.summary[key];
                        ws.Cells[startRow, 3].Style.Numberformat.Format =
                            AppHelpers.isNumeric(exportRequest.summary[key]) ? "0" : "@";

                        startRow++;
                    }
                    startRow++;
                }
                ws.Cells[$"A{startRow}"].LoadFromDataTable(table, true);
                int firstValueRow = startRow + 1;
                for (int col = 1; col <= excelFields.Count; col++)
                {
                    ws.Cells[startRow, col].Style.Fill.PatternType = ExcelFillStyle.Solid;
                    ws.Cells[startRow, col].Style.Fill.BackgroundColor.SetColor(ColorTranslator.FromHtml("#5aa0d0"));
                    ws.Cells[startRow, col].Style.Font.Color.SetColor(ColorTranslator.FromHtml("#FFF"));
                    // ws.Cells[startRow, col].Style.Numberformat.Format = "@";
                }

                var start = ws.Dimension.Start;
                var end = ws.Dimension.End;
                for (int row = start.Row; row <= end.Row; row++)
                { // Row by row...
                    for (int col = start.Column; col <= end.Column; col++)
                    { // ... Cell by cell...
                        string cellValue = ws.Cells[row, col].Text;
                        double celldoubleValue;
                        DateTime cellDateTimeValue;
                        if (!string.IsNullOrEmpty(cellValue) && Double.TryParse(cellValue, out celldoubleValue))
                        {
                            ws.Cells[row, col].Value = celldoubleValue;
                            ws.Cells[row, col].Style.Numberformat.Format = AppHelpers.isInteger(cellValue) ? "0" : "0.0";
                        }
                        else if (!string.IsNullOrEmpty(cellValue) && DateTime.TryParseExact(cellValue, AppHelpers.getExportDateFormat(), CultureInfo.InvariantCulture, DateTimeStyles.None, out cellDateTimeValue))
                        {
                            ws.Cells[row, col].Value = cellDateTimeValue;
                            ws.Cells[row, col].Style.Numberformat.Format = AppHelpers.getExportDateFormat();
                        }
                        else
                        {
                            ws.Cells[row, col].Style.Numberformat.Format = "@";
                        }

                        /* ws.Cells[row, col].Style.Numberformat.Format =
                             AppHelpers.isNumeric(cellValue) ? "0" : "@";*/
                    }
                }
                byte[] fileBytes = pck.GetAsByteArray();
                string fileName = "ExportData.xlsx";

                if (exportAsFile)
                {
                    Stream excelStream = new MemoryStream(fileBytes);
                    var ioHelper = AppHelpers.getIoHelper();

                    var outPutFolderPath = ioHelper.getContentFolderPath($"ExcelExport/{AppHelpers.Slugify(Guid.NewGuid().ToString())}/{exportRequest.workSheetName}", false, dbPointer, false)[0];

                    var exportedFileUrl = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", outPutFolderPath, fileName), excelStream, MimeMapping.GetMimeMapping(fileName), false), false);
                    return new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent("{ \"fileUrl\": \"" + exportedFileUrl + "\"}", Encoding.UTF8, "application/json") };
                }

                HttpResponseMessage response =
                    new HttpResponseMessage(HttpStatusCode.OK) { Content = new ByteArrayContent(fileBytes) };

                response.Content.Headers.ContentType =
                    new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
                response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
                {
                    FileName = fileName
                };
                /*HttpContext.Current.Response.BinaryWrite(fileBytes);
                HttpContext.Current.Response.End();*/
                return response;
            }
        }

        public static void LogRecommendationDetails(string dbPointer, int userId, ModuleActionLoggerRequest moduleActionLoggerRequest)
        {
            try
            {
                DisprzFeature.Logger.LogRecommendationAction(dbPointer, moduleActionLoggerRequest.action, userId, moduleActionLoggerRequest.viewSource, moduleActionLoggerRequest.category, moduleActionLoggerRequest.itemId, moduleActionLoggerRequest.itemType, moduleActionLoggerRequest.sessionDuration);
            }
            catch (Exception e)
            {
                LogHelper.logError($"Error while logging Recommendation for action = {moduleActionLoggerRequest.action} ", e, null, dbPointer);
            }

        }

        public static T deepCloneObject<T>(T classObj) where T : new()
        {
            if (classObj != null)
            {
                return JsonConvert.DeserializeObject<T>(JsonConvert.SerializeObject(classObj));
            }

            return classObj;
        }

        #region Temp directory

        public static string getTempPath()
        {
            var storagePath = "";
            if (isCloudServiceDeployment())
            {
                try
                {
                    LocalResource localResource = RoleEnvironment.GetLocalResource("CustomTempPath");
                    storagePath = localResource.RootPath;
                }
                catch (Exception ex)
                {

                    LogHelper.logError("Error happened while retreiving CustomTempPath", ex, null, "");
                }
            }
            if (string.IsNullOrEmpty(storagePath))
            {
                // If the application is not running under worker role RoleEnvironment.GetLocalResource will throw exception. In that case we can use the temp folder
                storagePath = Path.GetTempPath();
            }

            return storagePath;
        }

        public static void deleteFilesfromTempDirectory(string subDirectory, string fileName = "")
        {
            string tempPath = getTempPath();
            if (!string.IsNullOrEmpty(fileName))
            {
                try
                {
                    File.Delete(Path.Combine(tempPath, subDirectory, fileName));
                }
                catch
                {
                }
            }
            else
            {
                tempPath = Path.Combine(tempPath, subDirectory);
                try
                {
                    Directory.Delete(tempPath, true);
                }
                catch
                {
                }
            }
        }
        public static string getFileContentFromTempDirectory(string fileName, string subDirectory = "")
        {
            string tempPath = getTempPath();
            var filePath = Path.Combine(tempPath, subDirectory, fileName);
            if (!File.Exists(filePath))
            {
                return "";
            }

            try
            {
                return File.ReadAllText(filePath);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error happened while reading from  CustomTempPath", ex, null, "");
                return "";
            }
        }
        public static void writeFileContentToTempDirectory(string fileName, string fileContent, string subDirectory = "")
        {
            try
            {
                string tempPath = getTempPath();
                tempPath = Path.Combine(tempPath, subDirectory);
                if (!Directory.Exists(tempPath))
                {
                    Directory.CreateDirectory(tempPath);
                }
                File.WriteAllText(Path.Combine(tempPath, fileName), fileContent);
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error happened while writing into CustomTempPath", ex, null, "");
            }
        }
        public static string getEventConfigFromBlob()
        {
            string response = "";
            string configs = null;

            try
            {
                using (var webclient = new WebClient())
                {
                    response = webclient.DownloadString(CustomConfigurationProvider.AppSettings("EventConfigUrl"));
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Unable to load Event Config", ex);
            }
            if (!string.IsNullOrEmpty(response))
            {
                string fileName = Path.GetFileName(CustomConfigurationProvider.AppSettings("EventConfigUrl"));
                writeFileContentToTempDirectory(fileName, response, "EventConfig");
                AppDomain.CurrentDomain.SetData("EventConfig", response);
            }

            return response;
        }
        public static DTOs.Common.EventConfig getEventConfig()
        {
            string configs = null;
            var eventConfig = AppDomain.CurrentDomain.GetData("eventConfig");
            if (eventConfig != null)
            {
                configs = eventConfig.ToString();
            }
            else
            {
                string fileName = Path.GetFileName(CustomConfigurationProvider.AppSettings("EventConfigUrl"));
                string eventConfigContent = getFileContentFromTempDirectory(fileName, "EventConfig");
                if (!string.IsNullOrEmpty(eventConfigContent))
                {
                    configs = eventConfigContent;
                    AppDomain.CurrentDomain.SetData("eventConfig", eventConfigContent);
                }
                else
                {
                    configs = getEventConfigFromBlob();
                }
            }
            return JsonConvert.DeserializeObject<DTOs.Common.EventConfig>(configs);
        }

        /// Used to get UDFSummary cache from blob
        public static UdfSummaryCache GetUDFSummaryCacheFromBlob(string fileName)
        {
            var ioHelper = getIoHelper();
            var disprzMemoryCache = UnityConfig.GetService<IDisprzMemoryCache>();
            try
            {
                string cachedUdfSummaryInBlob = "";
                cachedUdfSummaryInBlob = disprzMemoryCache.GetCacheObject<string>(fileName);
                if (string.IsNullOrEmpty(cachedUdfSummaryInBlob))
                {
                    using (var webclient = new WebClient())
                    {
                        string blobUrl = CustomConfigurationProvider.AppSettings("blobURL");
                        string url = ioHelper.getSharedAccessUrl($"UdfSummary/{fileName}.json");
                        cachedUdfSummaryInBlob = webclient.DownloadString(url);
                    }
                }
                var decompressedCache = ioHelper.GetDecompressedArray(JsonConvert.DeserializeObject<byte[]>(cachedUdfSummaryInBlob));
                string decompressedString = Encoding.UTF8.GetString(decompressedCache);
                var cachedUdfSummary = JsonConvert.DeserializeObject<UdfSummaryCache>(decompressedString);
                return cachedUdfSummary;
            }
            catch (Exception ex)
            {
                LogHelper.logError("Unable to load UDFSummaryCacheFromBlob", ex);
                return null;
            }
        }

        // This function is deprecated
        public static Dictionary<string, ClientMSVCUrls> getMicroServicesUrlfromBlob()
        {
            string fileResponse = "";
            try
            {
                using (var webclient = new WebClient())
                {
                    fileResponse = webclient.DownloadString(CustomConfigurationProvider.AppSettings("MSVCConfigUrl"));
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Unable to load MSVC Config", ex);
            }
            string fileName = $"{ConfigurationManager.AppSettings["DeploymentRegion"]}_MSVC_Config.json";
            if (!string.IsNullOrEmpty(fileResponse))
            {
                writeFileContentToTempDirectory(fileName, fileResponse, "MSVCConfig");
                var configs = JsonConvert.DeserializeObject<Dictionary<string, ClientMSVCUrls>>(fileResponse);
                AppDomain.CurrentDomain.SetData("msvcconfig", configs);
                return configs;
            }
            return null;
        }
        // This function is deprecated
        public static Dictionary<string, ExternalAppConfig> getAppConfigFromBlob()
        {
            string fileResponse = "";
            Dictionary<string, ExternalAppConfig> configs = null;
            try
            {
                using (var webclient = new WebClient())
                {
                    fileResponse = webclient.DownloadString(CustomConfigurationProvider.AppSettings("AppConfigUrl"));
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Unable to load API Config", ex);
            }
            //
            string fileName = $"{ConfigurationManager.AppSettings["DeploymentRegion"]}_API_Config.json";
            if (!string.IsNullOrEmpty(fileResponse))
            {
                writeFileContentToTempDirectory(fileName, fileResponse, "APIConfig");
                configs = JsonConvert.DeserializeObject<Dictionary<string, ExternalAppConfig>>(fileResponse);
                AppDomain.CurrentDomain.SetData("externalConfig", configs);
            }

            return configs;
        }
        // This function is deprecated
        public static ClientMSVCUrls getMSVCConfig(string dbPointer)
        {
            Dictionary<string, ClientMSVCUrls> allConfig = null;
            var msvcConfig = AppDomain.CurrentDomain.GetData("msvcconfig");
            if (msvcConfig != null)
            {
                allConfig = (Dictionary<string, ClientMSVCUrls>)msvcConfig;
            }
            else
            {
                string fileName = $"{ConfigurationManager.AppSettings["DeploymentRegion"]}_MSVC_Config.json";
                string msvcConfigContent = getFileContentFromTempDirectory(fileName, "MSVCConfig");
                if (!string.IsNullOrEmpty(msvcConfigContent))
                {
                    var configs = JsonConvert.DeserializeObject<Dictionary<string, ClientMSVCUrls>>(msvcConfigContent);
                    AppDomain.CurrentDomain.SetData("msvcconfig", configs);
                    allConfig = configs;
                }
                else
                {
                    allConfig = getMicroServicesUrlfromBlob();
                }
            }

            if (allConfig == null)
            {
                return null;
            }
            ClientMSVCUrls configtoUse = null;
            ClientMSVCUrls dbpointerConfig = null;
            var defaultConfig = allConfig["default"];
            configtoUse = JsonConvert.DeserializeObject<ClientMSVCUrls>(JsonConvert.SerializeObject(defaultConfig));
            if (allConfig.ContainsKey(dbPointer.ToLowerInvariant()))
            {
                dbpointerConfig = allConfig[dbPointer.ToLowerInvariant()];
                if (dbpointerConfig != null)
                {
                    CopyValues(configtoUse, dbpointerConfig);
                }
            }
            return configtoUse;
        }

        public static string getExternalConfigUrl(ExternalConfigs config, string dbPointer)
        {
            return UnityConfig.GetService<IConfigHelper>().GetExternalConfigUrl(config, dbPointer);
        }
        #endregion


        public static HttpResponseException generateHttpException(HttpStatusCode statusCode, string message)
        {
            return new HttpResponseException(new HttpResponseMessage(statusCode)
            {
                Content = new StringContent(JsonConvert.SerializeObject(new { message = message }), Encoding.UTF8, "application/json")
            });
        }
        public static bool isPasswordExpired(AuthenticatedUser authenticatedUser)
        {
            using (var db = new Skilltron_ClientConnection(authenticatedUser.DBPointer))
            {
                var securitySetting = AppHelpers.getSecuritySetting(DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db));
                if (securitySetting.passwordExpiryDays <= 0)
                {
                    return false;
                }

                var userPasswordHistory = db.User_Password_History.OrderByDescending(u => u.Updated_On).FirstOrDefault(f =>
                    f.User_Id == authenticatedUser.UserId &&
                    f.Attribute_Updated.Equals("Password", StringComparison.InvariantCultureIgnoreCase));
                if (userPasswordHistory == null) //This cannot be null if the setting is turned on
                {
                    return false;
                }

                var passwordAge = (DateTime.UtcNow - userPasswordHistory.Updated_On).TotalDays;
                if (passwordAge >= securitySetting.passwordExpiryDays)
                {
                    return true;
                }
            }
            return false;
        }
        public static UserChangeVerification compareUserData(string userName, UserInfo dbUserInfo, UserInfo newUserInfo, Skilltron_ClientConnection db)
        {
            var userChangeVerification = new UserChangeVerification();
            foreach (var udf in newUserInfo.organizationalMetaDataFields)
            {
                var dbUdf = dbUserInfo.organizationalMetaDataFields.FirstOrDefault(f => f.fieldName.Equals(udf.fieldName, StringComparison.InvariantCultureIgnoreCase));
                if (dbUdf == null)
                {
                    userChangeVerification.IsUdfChanged = true;
                }
                if (!dbUdf.fieldText.Equals(udf.fieldValue, StringComparison.InvariantCultureIgnoreCase))
                {
                    userChangeVerification.IsUdfChanged = true;
                }
            }
            if (!userChangeVerification.IsUdfChanged)
            {
                if (!newUserInfo.FirstName.Equals(dbUserInfo.FirstName, StringComparison.InvariantCultureIgnoreCase))
                {
                    userChangeVerification.IsUserInfoChanged = true;
                }
                if (!newUserInfo.LastName.Equals(dbUserInfo.LastName, StringComparison.InvariantCultureIgnoreCase))
                {
                    userChangeVerification.IsUserInfoChanged = true;
                }
                if (!newUserInfo.Email.Equals(dbUserInfo.Email, StringComparison.InvariantCultureIgnoreCase))
                {
                    userChangeVerification.IsUserInfoChanged = true;
                }
                if (!newUserInfo.mobileNumber.Equals(dbUserInfo.mobileNumber, StringComparison.InvariantCultureIgnoreCase))
                {
                    userChangeVerification.IsUserInfoChanged = true;
                }
                if (newUserInfo.userStatus != dbUserInfo.userStatus)
                {
                    userChangeVerification.IsUserInfoChanged = true;
                }
                if (!string.IsNullOrEmpty(newUserInfo.Password))
                {
                    var existingCred = (from dbUser in db.Users
                                        where dbUser.User_Name == userName
                                        select new
                                        {
                                            dbUser.Password,
                                            dbUser.Salt_String
                                        }).FirstOrDefault();
                    var encryptedPassword = CryptoHelper.Encrypt(existingCred.Password, existingCred.Salt_String);
                    if (encryptedPassword != newUserInfo.Password)
                    {
                        userChangeVerification.IsUserInfoChanged = true;
                    }
                }
            }

            return userChangeVerification;
        }
        public static void DecodeEncryptedColumns<T>(List<Dictionary<string, T>> dictionaryList, List<string> keysToDecode)
        {
            if (dictionaryList != null && dictionaryList.Count > 0 && keysToDecode != null && keysToDecode.Count > 0)
            {
                var headersHash = dictionaryList.First().Keys.ToHashSet();
                var encodedValues = keysToDecode
                    .Where(key => headersHash.Contains(key))
                    .SelectMany(key => dictionaryList.Select(obj => Convert.ToString(obj[key])))
                    .Distinct()
                    .ToList();

                var decodedValues = EncodingHelper.DecodeList(encodedValues);
                if (decodedValues != null && decodedValues.Count > 0)
                {
                    foreach (var dictionary in dictionaryList)
                    {
                        foreach (var keyToDecode in keysToDecode)
                        {
                            if (!dictionary.ContainsKey(keyToDecode))
                                continue;
                            var encodedValue = Convert.ToString(dictionary[keyToDecode]);
                            if (decodedValues.ContainsKey(encodedValue))
                            {
                                dictionary[keyToDecode] = (T)(object)decodedValues[encodedValue];
                            }
                        }
                    }
                }

            }
        }
        public static List<List<T>> ListPartitionToChunks<T>(List<T> listItem, int chunkSize)
        {
            if (listItem == null)
            {
                return null;
            }
            return listItem.Select((x, i) => new { Index = i, Value = x })
                .GroupBy(x => x.Index / chunkSize)
                .Select(x => x.Select(v => v.Value).ToList())
                .ToList();
        }
        public static async Task pushtoAuditLogAsync(dynamic auditRequest, string dbPointer)
        {
            var eventConfig = AppHelpers.getEventConfig();
            try
            {

                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.add.auditlog", null, auditRequest, new MessageContext(
                                                dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], 0, AgentType.WEB_UI
                                            )
                                        );
                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while pushing data to auditlog ", e, auditRequest, dbPointer);
                throw e;
            }
        }

        /// <summary>
        /// Publish user import event message with retry
        /// </summary>
        /// <param name="usersDetails"></param>
        /// <param name="toAddInAllSkills"></param>
        /// <param name="canUpdateSkillMapping"></param>
        /// <param name="isDeltaUpdate"></param>
        /// <param name="isPermissionsUpdate"></param>
        /// <param name="dbPointer"></param>
        /// <param name="performedByUserId"></param>
        /// <param name="currLanguage"></param>
        /// <param name="processToken"></param>
        /// <param name="shouldHash"></param>
        /// <returns></returns>
        public static async Task PublishUserImportEventAsync(
            List<UserInfo> usersDetails,
            bool toAddInAllSkills,
            bool canUpdateSkillMapping,
            bool isDeltaUpdate,
            bool isPermissionsUpdate,
            string dbPointer,
            int performedByUserId,
            string currLanguage,
            string processToken,
            bool shouldHash)
        {
            var userImportData = new
            {
                usersDetails,
                toAddInAllSkills,
                canUpdateSkillMapping,
                isDeltaUpdate,
                isPermissionsUpdate,
                currLanguage,
                processToken,
                shouldHash,
                task = "import-users"
            };

            var eventConfig = getEventConfig();

            try
            {
                var retryPolicy = Policy
                    .Handle<Exception>(ex => ex.Message.Contains("429"))
                    .WaitAndRetryAsync(
                        retryCount: 3,
                        sleepDurationProvider: retryAttempt => TimeSpan.FromSeconds(retryAttempt),
                        onRetry: (exception, timespan, retryCount, context) =>
                        {
                            LogHelper.logInfo(
                                $"429 received. Retrying attempt {retryCount} after {timespan.TotalMilliseconds}ms..."
                            );
                        }
                    );

                await retryPolicy.ExecuteAsync(async () =>
                {
                    var disprzMessageBase = new DisprzMessage(
                        null,
                        CustomConfigurationProvider.AppSettings("ApiUrl"),
                        "EVENT",
                        "com.skilltronapi.users.import",
                        null,
                        userImportData,
                        new MessageContext(
                            dbPointer,
                            ConfigurationManager.AppSettings["DeploymentRegion"],
                            performedByUserId,
                            AgentType.BACKEND_PROCESS
                        )
                    );

                    await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(
                        eventConfig.EventGridEndpoint,
                        eventConfig.EventGridKey,
                        disprzMessageBase
                    );
                });
            }
            catch (Exception e)
            {
                LogHelper.logError(
                    EventCoreConstants.EventHandlerCode + " - Error while publishing import users event",
                    e,
                    userImportData,
                    dbPointer
                );
                throw;
            }
        }


        public static Task ParallelForEachAsync<T>(
        IEnumerable<T> source,
        int maxDegreeOfParallelism,
        Func<T, Task> body)
        {
            async Task AwaitPartition(IEnumerator<T> partition)
            {
                using (partition)
                {
                    while (partition.MoveNext())
                    {
                        await body(partition.Current);
                    }
                }
            }

            return Task.WhenAll
            (
                Partitioner
                .Create(source)
                .GetPartitions(maxDegreeOfParallelism)
                .AsParallel()
                .Select(AwaitPartition)
            );
        }

        public static void MarkUnmappedUsersWithSkill(Skilltron_ClientConnection db, List<UserWithMetaData> users, int skillId)
        {
            var userIdsMappedToSkill = DBEntityHelper.GetLearnersForSkill(db, skillId);
            /* mark user status with something other than active (1) so that the frontend can handle warnings. 
             * 2 does not represent an inactive user here, but is used to flag users that are not mapped to the skill */
            users.Where(user => !userIdsMappedToSkill.Contains(user.UserId)).ToList().ForEach(user => user.userStatus = 2);
        }

        public static EmailTypePreference GetUserLanguageEmailTypePreference(List<EmailTypePreference> emailTypePreferences, string languageCode)
        {
            var defaultEmailTypePreference = emailTypePreferences
                .Where(w => string.IsNullOrWhiteSpace(w.LanguageCode))
                .FirstOrDefault();
            var userLanguageEmailTypePreference = emailTypePreferences
                .Where(w => w.LanguageCode == languageCode)
                .FirstOrDefault();

            var emailTypeReference = defaultEmailTypePreference.Clone();
            if (userLanguageEmailTypePreference != null)
            {
                emailTypeReference.LanguageCode = userLanguageEmailTypePreference.LanguageCode;
                emailTypeReference.TemplateFilePath = userLanguageEmailTypePreference.TemplateFilePath;
                emailTypeReference.EmailHeaderText = userLanguageEmailTypePreference.EmailHeaderText;
                emailTypeReference.EmailFooterText = userLanguageEmailTypePreference.EmailFooterText;
                emailTypeReference.EmailSubject = userLanguageEmailTypePreference.EmailSubject;
            }

            return emailTypeReference;
        }

        public static async Task<DataSet> ValidateAndReadExcelFileFromHttpContentAsync(Skilltron_ClientConnection db, HttpContent content)
        {
            if (!content.IsMimeMultipartContent())
                throw APIResponseErrors.DIS_Common_004.CustomException(HttpStatusCode.BadRequest);
            var provider = new MultipartMemoryStreamProvider();
            await content.ReadAsMultipartAsync(provider);
            var file = provider.Contents.FirstOrDefault(); // Taking the first file
            var fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            if (buffer == null)
            {
                throw APIResponseErrors.DIS_Common_001.CustomException(HttpStatusCode.BadRequest);
                // The file might be corrupt or empty so return empty users list
            }
            AppHelpers.validateMultiExtension(fileName);
            var fileDetails = fileName.Split('.');
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, db, FileUploadTypes.Import))
            {
                throw APIResponseErrors.DIS_Common_002.CustomException(HttpStatusCode.BadRequest);
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                throw APIResponseErrors.DIS_Common_003.CustomException(HttpStatusCode.BadRequest);
                // The file might be corrupt or empty so return empty users list
            }
            return dataset;
        }

        public static string getCertificateTypeText(int certificateType, TerminologyMaster terminologyMaster)
        {
            string certificateTypeString = "";
            switch (certificateType)
            {
                case (int)UserCertificateTypes.INTERNAL_MODULE:
                    certificateTypeString = "Internal";
                    break;
                case (int)UserCertificateTypes.JOURNEY:
                    certificateTypeString = terminologyMaster.curateText("{term_journey_1}", "en");
                    break;
                case (int)UserCertificateTypes.OJT:
                    certificateTypeString = terminologyMaster.curateText("{term_ojt_1}", "en");
                    break;
                default:
                    certificateTypeString = "External";
                    break;
            }
            return certificateTypeString;
        }

        /// <summary>
        /// used to get the text for usercontext terminology
        /// </summary>
        /// <param name="userContextType"></param>
        /// <param name="terminologyMaster"></param>
        /// <param name="preferedLanguage"></param>
        /// <returns></returns>
        public static string GetUserContextTypeText(int userContextType, TerminologyMaster terminologyMaster, string preferedLanguage = "en")
        {
            string userContextTypeString;
            switch (userContextType)
            {
                case (int)UserContexts.SKILLMASTER:
                    userContextTypeString = terminologyMaster.curateText("{term_skillmaster_1}", preferedLanguage);
                    break;
                case (int)UserContexts.LEARNER:
                    userContextTypeString = terminologyMaster.curateText("{term_learner_1}", preferedLanguage);
                    break;
                case (int)UserContexts.ADMIN:
                    userContextTypeString = terminologyMaster.curateText("{term_administrator_1}", preferedLanguage);
                    break;
                default:
                    userContextTypeString = userContextType.ToString();
                    break;
            }
            return userContextTypeString;
        }

        public static bool isCustomTranslationAvailable(Skilltron_ClientConnection Db)
        {
            bool isCustomTranslationAvailable = false;
            var systemConfiguration = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SYSTEM_CONFIGURATION, Db);

            if (systemConfiguration != null)
            {
                var entitlements =
                    JsonConvert.DeserializeObject<SystemConfiguration>(systemConfiguration.Setting_Value);
                isCustomTranslationAvailable = entitlements.ClientDefaults.IsCustomTranslationAvailable;
            }
            return isCustomTranslationAvailable;
        }
        /// <summary>
        /// Gets the authenticated url for a user
        /// </summary>
        public static object GetAuthenticatedUrlForUser(string userName, string dbPointer, int impersonatedBy = 0)
        {
            var mobileAuthenticatedUrl = "";
            if (String.IsNullOrEmpty(userName))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "The userName parameter cannot be empty for this service call.");
            }

            var result = new { status = false, url = "", mobileUrl = "", userName = "", firstName = "", lastName = "", email = "" };
            bool isUserNameEncoded = false;
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                isUserNameEncoded = DBEntityHelper.isUserNameEncoded(Db);
                if (isUserNameEncoded)
                {
                    userName = userName.ToLower().Encode();
                }
                var user = (from userRecord in Db.Users
                            where userRecord.User_Name == userName
                            select userRecord).FirstOrDefault();

                if (user == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User with userName '{userName}' does not exist.");
                }
                // Get the learntron URL for client
                var clientInfo = Db.Organization_Information.First(); // This will have 1 record with client info.           
                var hostName = clientInfo.Client_Url;
                var uaString = HttpContext.Current.Request.UserAgent;
                if (uaString != null && uaString.ToLower().IndexOf("learntronwebview", StringComparison.InvariantCultureIgnoreCase) != -1) // Android App
                {
                    hostName = "http://learntron.net/index.html";
                }
                else
                {
                    hostName = (hostName.EndsWith("/")) ? hostName : hostName + "/";
                }
                var userRef = new DTOs.Common.UserRefRequest
                {
                    dbPointer = dbPointer,
                    userId = user.User_Id,
                    impersonatedBy = impersonatedBy
                };
                var userRefData = userRef.getEncryptedForm();

                var userRefValue = HttpUtility.UrlEncode(userRefData);
                var authenticatedUrl = $"{hostName}#!/auth/{userRefValue}/0/0";
                if (!string.IsNullOrEmpty(clientInfo.Native_Apps))
                {
                    var nativeAppConfig = JsonConvert.DeserializeObject<NativeApps>(clientInfo.Native_Apps);
                    if (nativeAppConfig != null)
                    {
                        mobileAuthenticatedUrl = $"{nativeAppConfig.LinkName}://auth/{userRef.getEncryptedForm()}";
                    }
                }
                if (isUserNameEncoded)
                {
                    user.User_Name = user.User_Name.Decode();
                }
                result = new
                {
                    status = true,
                    url = authenticatedUrl,
                    mobileUrl = mobileAuthenticatedUrl,
                    userName = user.User_Name,
                    firstName = user.First_Name,
                    lastName = user.Last_Name,
                    email = ""
                };
            }
            return result;
        }
        /// <summary>
        /// checks if the user is only a learner
        /// </summary>
        public static bool IsOnlyLearner(string userContext)
        {
            return userContext.Equals("[2]");
        }

        public static bool IsVersionEnabled(string dbPointer)
        {
            return UnityConfig.GetService<IModuleDbHelper>().CheckModuleVersionEnabled(dbPointer);
        }

        public static bool isInstantAppEnabled(Skilltron_ClientConnection Db)
        {
            var clientEntitlements = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.CLIENT_ENTITLEMENTS, Db);

            if (clientEntitlements == null)
            {
                return false;
            }

            var clientEntitlementsConfig = JsonConvert.DeserializeObject<ClientEntitlements>(clientEntitlements.Setting_Value);

            return clientEntitlementsConfig.AppEntitlements.IsInstantAppEnabled;
        }

        /// <summary>
        /// Make Http request using HTTP client
        /// </summary>
        /// <param name="method"></param>
        /// <param name="apiUrl"></param>
        /// <param name="accessToken"></param>
        /// <param name="payload"></param>
        /// <returns></returns>
        public static async Task makeHttpRequestAsync(HttpMethod method, string apiUrl, string accessToken = null, string payload = null)
        {
            using (var client = new HttpClient())
            {
                using (var request = new HttpRequestMessage(method, new Uri(apiUrl)))
                {
                    if (!string.IsNullOrEmpty(accessToken))
                        request.Headers.Add("Access-Token", accessToken);

                    if (payload != null)
                        request.Content = new StringContent(payload, Encoding.UTF8, "application/json");

                    using (var response = await client.SendAsync(request))
                    {
                        response.EnsureSuccessStatusCode();
                    }
                }
            }
        }

        /// <summary>
        /// Returns IDynamicLinkHelper service
        /// </summary>
        /// <returns></returns>
        public static IDynamicLinkHelper GetDynamicLinkHelper()
        {
            return UnityConfig.GetService<IDynamicLinkHelper>();
        }
    }

    public static class ThreadSafeRandom
    {
        [ThreadStatic] private static Random Local;

        public static Random ThisThreadsRandom
        {
            get { return Local ?? (Local = new Random(unchecked(Environment.TickCount * 31 + Thread.CurrentThread.ManagedThreadId))); }
        }
    }

    static class MyExtensions
    {
        //https://stackoverflow.com/questions/273313/randomize-a-listt
        public static void Shuffle<T>(this IList<T> list)
        {
            int n = list.Count;
            while (n > 1)
            {
                n--;
                int k = ThreadSafeRandom.ThisThreadsRandom.Next(n + 1);
                T value = list[k];
                list[k] = list[n];
                list[n] = value;
            }
        }
    }

}
