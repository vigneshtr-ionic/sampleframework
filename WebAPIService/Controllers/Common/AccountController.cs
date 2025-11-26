using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Extensions;
using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Models;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Newtonsoft.Json;
using OfficeOpenXml;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authentication.AuthManagers;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.LiveAPI;
using WebApiService.DTOs.SSO;
using WebApiService.Errors;
using WebApiService.Models.UserSession;
using WebApiService.SQLFiles;
using MinimalisticUser = WebApiService.DTOs.Common.MinimalisticUser;
using UserRefRequest = WebApiService.DTOs.Common.UserRefRequest;

namespace WebApiService.Controllers.Common
{

    [System.Web.Mvc.AllowAnonymous]
    [AuthIdentityExceptionFilter]
    public class AccountController : ApiController
    {
        string accessTokenString = "";
        [HttpPost, Route("api/account/signin")]
        public async Task<AuthResponse> signin(LoginRequestModel loginRrequest)
        {
            var authManager = AppHelpers.getAuthManager(loginRrequest.authManager);
            AuthResponse authResponse = authManager.doAuthenticate(loginRrequest);
            if (authResponse.authResult)
            {
                await AppHelpers.performPostAuthSuccess(authResponse, loginRrequest, Request);
            }
            return authResponse;
        }

        [HttpPost, Route("api/account/secureSignin")]
        public async Task<dynamic> secureSignin(LoginRequestModel loginRequest)
        {
            var origin = AppHelpers.getOrigin(Request);
            var isFromDevice = AppHelpers.isAPICallFromDevice(Request);
            if (AppHelpers.isMultipleOriginFound(origin, isFromDevice))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "INVALID_ORIGIN", "Multiple Origin Found");
            }
            if (!isFromDevice && AppHelpers.checkandGetAllowedOrigin(origin).Equals("https://disprzorigin.disprz.com"))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "INVALID_ORIGIN", "Origin Not Found");
            }
            var authManager = AppHelpers.getAuthManager(loginRequest.authManager);
            AuthResponse authResponse = authManager.doAuthenticate(loginRequest);
            var configHelper = UnityConfig.GetService<IConfigHelper>();
            if (authResponse.authResult)
            {
                if (DBEntityHelper.isUserNameEncoded(authResponse.authenticatedUser.DBPointer) || DBEntityHelper.isColumnEncryptionEnabled(new Skilltron_ClientConnection(authResponse.authenticatedUser.DBPointer)))
                {
                    authResponse.authenticatedUser.FirstName = AppHelpers.toTitleCase(authResponse.authenticatedUser.FirstName);
                    authResponse.authenticatedUser.LastName = AppHelpers.toTitleCase(authResponse.authenticatedUser.LastName);
                }
                authResponse.dbConfigValue = configHelper.GetDBConfig(DisprzCommonLibrary.Models.Constants.CacheKeyContants.Database_Config(), authResponse.authenticatedUser.DBPointer);
                var isPasswordExpired = AppHelpers.isPasswordExpired(authResponse.authenticatedUser);
                if (isPasswordExpired)
                {
                    AccessToken accessToken = new AccessToken
                    {
                        generatedOn = DateTime.UtcNow,
                        referrer = HttpContext.Current.Request.Headers["Referer"],
                        expiry = 5,
                        dbPointer = authResponse.authenticatedUser.DBPointer,
                        userId = authResponse.authenticatedUser.UserId,
                        region = ConfigurationManager.AppSettings["DeploymentRegion"]
                    };
                    using (var db = new Skilltron_ClientConnection(authResponse.authenticatedUser.DBPointer))
                    {
                        AppHelpers.sendPasswordExpiredNotificationAsync(db, new ForgotUserDetail
                        {
                            dbPointer = authResponse.authenticatedUser.DBPointer,
                            email = authResponse.authenticatedUser.Email,
                            firstName = authResponse.authenticatedUser.FirstName,
                            lastName = authResponse.authenticatedUser.LastName,
                            mobileNumber = authResponse.authenticatedUser.mobileNumber,
                            password = authResponse.authenticatedUser.Password,
                            status = authResponse.authenticatedUser.userStatus,
                            userId = authResponse.authenticatedUser.UserId,
                            userPreferredLanguage = authResponse.authenticatedUser.userPreferredLanguage,
                            userName = authResponse.authenticatedUser.UserName
                        }, CryptoHelper.Encrypt(accessToken));
                    }

                    return new AuthResponse
                    {
                        authResult = false,
                        authFailureReasonCode = (int)AuthFailureReasonCodes.USER_PASSWORD_EXPIRED
                    };
                }
                Mfaconfiguration mfaConfig = AppHelpers.getMFAConfiguration(authResponse.authenticatedUser.DBPointer);

                bool shouldPerformAdditionalAuth = mfaConfig.loginFlow.enabled;
                bool isPasswordBasedLogin = new[] { AuthManagers.DISPRZ, AuthManagers.PASSWORDENCRYPTED, AuthManagers.RECAPTCHA, AuthManagers.IPRESTRICTED }.Contains(loginRequest.authManager);
                bool isFirstLogin = DBEntityHelper.isFirstLogin(authResponse);

                if (mfaConfig.loginFlow.enabled && mfaConfig.loginFlow.onlyForFirstTime)
                {
                    shouldPerformAdditionalAuth = isFirstLogin;
                }

                if (shouldPerformAdditionalAuth || (mfaConfig.enableDefaultPasswordResetFlow && isFirstLogin && isPasswordBasedLogin))
                {
                    // validate user method would have created a user session.
                    // On a user's first login, we need to delete any unwanted user sessions to reset the login count to force the user to change the default password.
                    // Or if the user has any additional authentication steps, we also need to remove them since an unnecessary record may have been created.
                    var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                    var _dapperHelper = UnityConfig.GetService<IDapperHelper>();
                    sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.DeleteUserSessionFileName), queries =>
                    {
                        return _dapperHelper.Execute(queries, new { userId = authResponse.authenticatedUser.UserId, sessionIdentifier = loginRequest.SessionIdentifier }, authResponse.authenticatedUser.DBPointer);
                    });

                    if (shouldPerformAdditionalAuth)
                    {
                        return new
                        {
                            authResult = true,
                            intermediateToken = CryptoHelper.Encrypt(new AdditionalAuthAccessToken
                            {
                                dbPointer = authResponse.authenticatedUser.DBPointer,
                                userId = authResponse.authenticatedUser.UserId,
                                currLanguage = loginRequest.Language,
                                uniqueId = loginRequest.SessionIdentifier
                            }),
                            onlyForFirstTime = mfaConfig.loginFlow.onlyForFirstTime,
                            availableAdditionalAuthSteps = mfaConfig.loginFlow.availableAdditionalAuthSteps,
                            initialPasswordSetup = mfaConfig.loginFlow.initialPasswordSetup
                        };
                    }
                    else
                    {
                        var intermediateToken = new AdditionalAuthAccessToken
                        {
                            dbPointer = authResponse.authenticatedUser.DBPointer,
                            userId = authResponse.authenticatedUser.UserId,
                            currLanguage = loginRequest.Language,
                            uniqueId = loginRequest.SessionIdentifier
                        };
                        var passwordResetData = new PasswordResetData
                        {
                            dbPointer = authResponse.authenticatedUser.DBPointer,
                            userId = authResponse.authenticatedUser.UserId,
                            generatedOn = DateTime.UtcNow
                        };
                        var securitySetting = new SecuritySetting();
                        return new
                        {
                            authResult = true,
                            isDefaultPasswordChangeFlow = true,
                            intermediateToken = CryptoHelper.Encrypt(intermediateToken),
                            passwordResetData = CryptoHelper.Encrypt(passwordResetData),
                            passwordRegex = securitySetting.passwordComplexityRegex,
                            passwordComplexityRules = securitySetting.passwordComplexityRules
                        };
                    }
                }
                await AppHelpers.performPostAuthSuccess(authResponse, loginRequest, Request);
                return authResponse;
            }

            return authResponse;
        }

        [HttpGet, Route("api/account/finalizeAuthentication")]
        public async Task<IHttpActionResult> finalizeAuthentication()
        {
            var authResponse = new AuthResponse();
            var token = HttpContext.Current.Request.Headers["intermediateaccesstoken"];
            if (string.IsNullOrEmpty(token))
            {
                return Unauthorized();
            }
            var intermediateToken = CryptoHelper.Decrpt<AdditionalAuthAccessToken>(token);
            var expiryTime = intermediateToken.generatedOn.AddMinutes(30);
            if (expiryTime < DateTime.UtcNow)
            {
                return Unauthorized();
            }

            var db = new Skilltron_ClientConnection(intermediateToken.dbPointer);
            MinimalisticUser user = DBEntityHelper.getLoggedInUser(intermediateToken.userId, db);
            var loginRequest = new LoginRequestModel
            {
                UserName = user.UserName,
                clientIdentifier = user.dbPointer,
                authManager = AuthManagers.INTERNALAUTENTICATION,
                IsInternalAuthentication = true,
                Language = intermediateToken.currLanguage,
                Password = "",
                SessionIdentifier = intermediateToken.uniqueId
            };

            if (DBEntityHelper.isUserNameEncoded(user.dbPointer))
            {
                loginRequest.UserName = loginRequest.UserName.Decode();
            }
            authResponse = DBEntityHelper.validateUser(loginRequest, authResponse);
            if (authResponse.authResult)
            {
                await AppHelpers.performPostAuthSuccess(authResponse, loginRequest, Request);
            }
            return Ok(authResponse);
        }

        [HttpGet, Route("api/account/resendOTP")]

        public IHttpActionResult resendOTP()
        {
            var token = HttpContext.Current.Request.Headers["intermediateaccesstoken"];
            if (string.IsNullOrEmpty(token))
            {
                return Unauthorized();
            }
            var intermediateToken = CryptoHelper.Decrpt<AdditionalAuthAccessToken>(token);
            var expiryTime = intermediateToken.generatedOn.AddMinutes(30);
            if (expiryTime < DateTime.UtcNow)
            {
                return Unauthorized();
            }
            var response = OTPHelper.sendOTP(intermediateToken.userId, intermediateToken.dbPointer, true);
            return Ok(response);
        }

        [HttpGet, Route("api/account/sendOTP")]

        public IHttpActionResult sendOTP()
        {
            var token = HttpContext.Current.Request.Headers["intermediateaccesstoken"];
            if (string.IsNullOrEmpty(token))
            {
                return Unauthorized();
            }
            var intermediateToken = CryptoHelper.Decrpt<AdditionalAuthAccessToken>(token);
            var expiryTime = intermediateToken.generatedOn.AddMinutes(30);
            if (expiryTime < DateTime.UtcNow)
            {
                return Unauthorized();
            }
            var response = OTPHelper.sendOTP(intermediateToken.userId, intermediateToken.dbPointer);

            return Ok(response);
        }

        [HttpGet, Route("api/account/validateOTP/{OTP}")]
        public IHttpActionResult validateOTP(string OTP)
        {
            var token = HttpContext.Current.Request.Headers["intermediateaccesstoken"];
            if (string.IsNullOrEmpty(token))
            {
                return Unauthorized();
            }
            var intermediateToken = CryptoHelper.Decrpt<AdditionalAuthAccessToken>(token);
            if (intermediateToken.userId == 0)
            {
                return Unauthorized();
            }

            bool isOTPVerified = OTPHelper.verifyOTP(intermediateToken.userId, intermediateToken.dbPointer, OTP);
            if (!isOTPVerified)
            {
                return Ok(new { error = "OTP incorrect" });
            }

            var response = new PasswordResetData
            {
                dbPointer = intermediateToken.dbPointer,
                userId = intermediateToken.userId,
                generatedOn = DateTime.UtcNow
            };
            bool hasSession = false;
            var securitySetting = new SecuritySetting();
            using (var Db = new Skilltron_ClientConnection(intermediateToken.dbPointer))
            {
                var dbSecuritySetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, Db);
                securitySetting = AppHelpers.getSecuritySetting(dbSecuritySetting);
                hasSession = Db.User_Sessions.Any(u => u.User_Id == intermediateToken.userId);
            }

            return Ok(new { data = CryptoHelper.Encrypt(response), passwordRegex = securitySetting.passwordComplexityRegex, passwordComplexityRules = securitySetting.passwordComplexityRules, hasSession });
        }

        [HttpPost, Route("api/account/resetPasswordfortheFirstTime")]
        public async Task<AuthResponse> resetPasswordfortheFirstTime(FirstTimePasswordDTO request)
        {
            string requestErrorMessage = request.validate();
            if (!String.IsNullOrEmpty(requestErrorMessage))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.ExpectationFailed, "", requestErrorMessage);
            }
            var welcomeData = request.getJsonOfWelcomeEmailData();
            string saltString = "";
            string encryptedPassword = "";
            Users dbUser = null;
            using (var db = new Skilltron_ClientConnection(welcomeData.dbPointer))
            {
                dbUser = db.Users.Find(welcomeData.userId);
                if (dbUser == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User not found with id {welcomeData.userId}");
                }
                var dbSecuritySetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db);
                var securitySetting = AppHelpers.getSecuritySetting(dbSecuritySetting);

                var message = DBEntityHelper.validateNewPassword(request.newPassword, dbUser, securitySetting, db);
                if (!string.IsNullOrEmpty(message))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.ExpectationFailed, "", message);
                }

                if (securitySetting.isPasswordSalted)
                {
                    saltString = Guid.NewGuid().ToString();
                }
                encryptedPassword = CryptoHelper.Encrypt(request.newPassword, saltString);
                dbUser.Password = encryptedPassword;
                dbUser.Salt_String = saltString;
                setResetLinkToConsumed(welcomeData, db);
                db.SaveChanges();
            }

            using (var masterDb = new SkilltronMasterEntities())
            {
                var masterUser = (from dbUsers in masterDb.User_Collection
                                  where dbUsers.User_Id == welcomeData.userId
                                        && dbUsers.DB_Pointer.Equals(welcomeData.dbPointer)
                                  select dbUsers).FirstOrDefault();
                if (masterUser != null)
                {
                    masterUser.Password = encryptedPassword;
                    masterUser.Salt_String = saltString;
                    masterDb.SaveChanges();
                }
            }
            var loginRequest = new LoginRequestModel
            {
                UserName = dbUser.User_Name,
                SessionIdentifier = request.uniqueId,
                clientIdentifier = welcomeData.dbPointer,
                IsInternalAuthentication = true,
                deviceId = "",
                deviceType = ""
            };
            var authResponse = AppHelpers.attemptUserAuthWithoutPassword(loginRequest);
            if (authResponse.authResult)
            {
                await AppHelpers.performPostAuthSuccess(authResponse, loginRequest, Request);
            }
            return authResponse;
        }
        private void setResetLinkToConsumed(WelcomeEmailData welcomeData, Skilltron_ClientConnection db)
        {
            var passwordLog = (from dbLog in db.Password_Reset_Link_Audit_Log
                               where dbLog.User_Id == welcomeData.userId
                                     && dbLog.Link_Token_Id == welcomeData.identifier
                               select dbLog).FirstOrDefault();
            if (passwordLog != null)
            {
                passwordLog.Is_Consumed = true;
            }
        }


        [HttpPost, Route("api/account/validateWelcomeEmailLink")]
        public IHttpActionResult validateWelcomeEmailLink(FirstTimePasswordDTO request)
        {
            string requestErrorMessage = request.validate();
            if (!String.IsNullOrEmpty(requestErrorMessage))
            {
                return BadRequest(requestErrorMessage);
            }
            var welcomeData = request.getJsonOfWelcomeEmailData();
            var db = new Skilltron_ClientConnection(welcomeData.dbPointer);
            var passwordLog = (from dbLog in db.Password_Reset_Link_Audit_Log
                               where dbLog.User_Id == welcomeData.userId
                                     && dbLog.Link_Token_Id == welcomeData.identifier
                               select dbLog).FirstOrDefault();
            if (passwordLog == null)
            {
                db.Dispose();
                return BadRequest("Invalid Link");
            }

            if (passwordLog.Is_Consumed)
            {
                db.Dispose();
                return BadRequest("Link already consumed");
            }
            return Ok(new { isValid = true });
        }
        [HttpPost, Route("api/account/registerGameinarSession")]
        public IHttpActionResult registerGameinarSession(guestUserRequest userDetail)
        {
            string gameinarToken = "";
            var moduleMetaData = "";
            string terminologyJSON = "";
            var participant = new LiveSessionParticipant
            {
                participantDisplayName = userDetail.FirstName,
                participantUniqueName = userDetail.UserName
            };
            using (var Db = new Skilltron_ClientConnection(userDetail.dbPointer))
            {
                var partnerMetaData = (from moocPartners in Db.MOOC_Partners
                                       where moocPartners.Partner_Id == (int)MoocPartners.DISPRZ_LIVE_V2
                                       select moocPartners.Meta_Data).FirstOrDefault();
                if (partnerMetaData != null)
                {
                    var providerConfig = JsonConvert.DeserializeObject<LiveProviderConfig>(partnerMetaData);
                    gameinarToken = GameinarHelper.addGuestAndGetTokenToGameinarSession(participant, userDetail.gameinarSessionId, Db, userDetail.dbPointer);
                }

                if (userDetail.moduleId > 0)
                {
                    if (userDetail.batchId > 0)
                    {
                        moduleMetaData = (from modules in Db.Module_Batches
                                          where modules.Module_Id == userDetail.moduleId && modules.Batch_Id == userDetail.batchId
                                          select modules.Batch_MetaData).FirstOrDefault();
                    }
                    else
                    {
                        moduleMetaData = (from modules in Db.Modules
                                          where modules.Module_ID == userDetail.moduleId
                                          select modules.Module_Metadata).FirstOrDefault();
                    }

                }
                terminologyJSON = Db.Organization_Information.FirstOrDefault().Terminology_Information;
            }
            HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, userDetail.dbPointer);
            return Ok(new { status = "success", token = gameinarToken, terminologyJSON, moduleMetaData });
        }

        [HttpPost, Route("api/account/registerAndGetGuestUrl")]
        public guestUserResponse registerAndGetGuestUrl(guestUserRequest userDetail)
        {
            userDetail.Password = "disprz@123";// Setting the default password here as removed from the javascript
            UserInfo user = null;
            var response = new guestUserResponse();
            var authenticatedUrl = "";
            var dbPointer = userDetail.dbPointer;
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var moduleRecord = Db.Modules.Find(userDetail.moduleId);
                if (moduleRecord == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "No module exists with Module Id: " + userDetail.moduleId);
                }
                if (!string.IsNullOrEmpty(moduleRecord.Module_Metadata))
                {
                    var metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(moduleRecord.Module_Metadata);
                    if (metaInfoObject.allowGuest)
                    {
                        user = (from dbUsers in Db.Users
                                where dbUsers.User_Name.Equals(userDetail.UserName, StringComparison.InvariantCultureIgnoreCase)
                                select new UserInfo
                                {
                                    UserId = dbUsers.User_Id,
                                    FirstName = dbUsers.First_Name,
                                    LastName = dbUsers.Last_Name,
                                    UserName = dbUsers.User_Name,
                                    Email = dbUsers.Email,
                                    userStatus = dbUsers.User_Status

                                }).FirstOrDefault();
                        bool shouldHash = AppHelpers.shouldHashPassword(Db);
                        if (user == null)
                        {
                            user = DBEntityHelper.saveUserInfo(userDetail, dbPointer, shouldHash);
                        }
                        else if (user.userStatus == (int)UserStatus.GUEST && user.FirstName != userDetail.FirstName)
                        {
                            userDetail.UserId = user.UserId;
                            user = DBEntityHelper.saveUserInfo(userDetail, dbPointer, shouldHash);
                        }

                        var options = "";
                        accessTokenString = GenerateAccessTokenString(dbPointer);

                        if (user.userStatus == (int)UserStatus.GUEST || user.userStatus == (int)UserStatus.ACTIVE)
                        {
                            var moduleAudienceForUser = (from moduleAudience in Db.Module_Audiences
                                                         where moduleAudience.Module_ID == userDetail.moduleId && moduleAudience.User_Id == user.UserId
                                                         select moduleAudience.Module_ID).Any();
                            if (!moduleAudienceForUser)
                            {
                                var module = Db.Modules.Find(userDetail.moduleId);
                                var newAudience = Db.Module_Audiences.Create();
                                newAudience.Module_ID = userDetail.moduleId;
                                newAudience.User_Id = user.UserId;
                                newAudience.Updated_On = DateTime.UtcNow;
                                newAudience.Published_On = DateTime.UtcNow;
                                newAudience.Completion_Due_Date = module.Module_Due_Date ?? DateTime.UtcNow;
                                newAudience.Enrollment_Type = (int)ModuleEnrollmentTypes.SELF_ENROLLED;
                                Db.Module_Audiences.Add(newAudience);
                                Db.SaveChanges();
                                if (user.userStatus == (int)UserStatus.ACTIVE)
                                {
                                    DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, new List<int> { user.UserId }, module.Skill_ID, accessTokenString, false);
                                }
                            }


                            var participant = new LiveSessionParticipant
                            {
                                participantDisplayName = user.FirstName + " " + user.LastName,
                                participantEmail = user.Email,
                                userId = user.UserId,
                                participantUniqueName = user.UserName

                            };
                            LiveMicroServiceHelper.addParticipantstoSession(new List<LiveSessionParticipant> { participant }, userDetail.moduleId, dbPointer, accessTokenString);

                            var clientInfo = Db.Organization_Information.First();

                            var hostName = clientInfo.Client_Url;
                            hostName = (hostName.EndsWith("/")) ? hostName : hostName + "/";
                            var userRef = new UserRefRequest
                            {
                                dbPointer = dbPointer,
                                userId = user.UserId
                            };
                            var userRefEncrypted = userRef.getEncryptedForm();
                            var userRefValue = HttpUtility.UrlEncode(userRefEncrypted);
                            var landingUrl = HttpUtility.UrlEncode($"/l/module/join/livesession/{userDetail.moduleId}");
                            if (metaInfoObject.isLiveV2())
                            {
                                landingUrl = HttpUtility.UrlEncode($"/module/disprzlive/join/{userDetail.moduleId}");
                            }
                            authenticatedUrl = $"{hostName}#!/auth/{userRefValue}/{landingUrl}/0";
                            var customUrl = "";
                            if (!string.IsNullOrEmpty(clientInfo.Native_Apps))
                            {
                                var nativeAppIds = JsonConvert.DeserializeObject<NativeApps>(clientInfo.Native_Apps);
                                nativeAppIds.AppConfig.ForEach(nativeApp =>
                                {
                                    if (nativeApp.AppType.ToLower() == "android")
                                    {
                                        options += "&apn=" + nativeApp.PackageId;
                                        response.playStoreUrl = nativeApp.AppStoreUrl;
                                        response.androidPackageName = nativeApp.PackageId;
                                    }
                                    else if (nativeApp.AppType.ToLower() == "ios")
                                    {
                                        options += "&ibi=" + nativeApp.PackageId;
                                        if (!string.IsNullOrEmpty(nativeApp.CustomUrlScheme))
                                        {
                                            options += "&ius=" + nativeApp.CustomUrlScheme;
                                            customUrl = nativeApp.CustomUrlScheme + userRefEncrypted;
                                        }
                                        if (!string.IsNullOrEmpty(nativeApp.AppStoreId))
                                        {
                                            options += "&isi=" + nativeApp.AppStoreId;
                                        }
                                        response.appStoreUrl = nativeApp.AppStoreUrl;
                                    }
                                });
                                response.guestUrl = (userDetail.isMobileDevice || userDetail.isIOS) ? $"{nativeAppIds.LinkName}://auth/{userRefEncrypted}" : authenticatedUrl;
                            }
                        }
                        else
                        {
                            response.failureCode = (int)GuestSignUpFailureCodes.USER_EXIST_IN_SYSTEM;
                        }
                        response.userStatus = user.userStatus;
                    }
                    else
                    {
                        response.failureCode = (int)GuestSignUpFailureCodes.GUEST_NOT_ALLOWED;
                    }
                }
                HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, dbPointer);
                return response;
            }
        }

        [HttpPost, Route("api/account/secureRecoverPassword")]
        public async Task<ForgotPasswordResponse> secureRecoverPassword(ForgotPasswordModel request)
        {
            ForgotPasswordManager authManager = new ForgotPasswordManager();
            var response = await authManager.sendPasswordToUser(request);
            HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, request.clientIdentifier);
            return response;
        }
        [HttpPost, Route("api/account/forgotPassword")]
        public async Task<IHttpActionResult> forgotPassword(ForgotPasswordModel request)
        {
            ForgotPasswordManager authManager = new ForgotPasswordManager();
            await authManager.sendPasswordToUser(request);
            HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, request.clientIdentifier);
            return Ok();
        }

        [HttpGet, Route("api/account/getFile/{*encodedPath}")]
        public HttpResponseMessage getFile(string encodedPath)
        {
            string originalPath = AppHelpers.DecodeFrom64(encodedPath);
            var iohelper = AppHelpers.getIoHelper();
            var fileName = Path.GetFileName(originalPath);
            var stream = iohelper.getFileAsStream(originalPath, "");
            var response = new HttpResponseMessage { Content = new StreamContent(stream) };
            // this file stream will be closed by lower layers of web api for you once the response is completed.
            // ReSharper disable once AssignNullToNotNullAttribute
            response.Content.Headers.ContentType = new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            return response;
        }

        [HttpPost, Route("api/account/checkWhetherUserisLoggedin")]
        public async Task<AuthResponse> checkWhetherUserisLoggedin(ReloginRequestModel reloginRequest)
        {
            var origin = AppHelpers.getOrigin(Request);
            var isFromDevice = AppHelpers.isAPICallFromDevice(Request);
            if (AppHelpers.isMultipleOriginFound(origin, isFromDevice))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "INVALID_ORIGIN", "Multiple Origin Found");
            }
            if (!isFromDevice && AppHelpers.checkandGetAllowedOrigin(origin).Equals("https://disprzorigin.disprz.com"))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "INVALID_ORIGIN", "Origin Not Found");
            }
            AuthResponse authResponse = new AuthResponse
            {
                authResult = false,
                authFailureReasonCode = 0
            };
            if (!HttpContext.Current.Request.Cookies.AllKeys.Contains("accessToken"))
            {
                return authResponse;
            }

            var cookie = HttpContext.Current.Request.Cookies["accessToken"];
            if (cookie == null)
            {
                return authResponse;
            }
            var accesstokenString = cookie.Value;
            AccessToken accessToken = CryptoHelper.Decrpt<AccessToken>(accesstokenString);
            if (accessToken == null)
            {
                return authResponse;
            }
            if (!isFromDevice && !origin.Equals(accessToken.origin))
            {
                return authResponse;
            }

            var accessTokenHelper = UnityConfig.GetService<IAccessTokenHelper>();
            string sessionIdentifier = $"{accessToken.uniqueId}-{accessToken.userId}-{accessToken.dbPointer}";//accessToken.uniqueId;
            var authRepo = new AuthRepository();
            //var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
            var userIdentity = authRepo.getUserIdentity(sessionIdentifier);
            if (userIdentity == null)
            {
                return authResponse;
            }
            var authUser = userIdentity.User;
            if (authUser == null)
            {
                return authResponse;
            }
            if (accessToken.expiry > 0 && userIdentity.lastActive.AddMinutes(accessToken.expiry) < DateTime.UtcNow)
            {
                return authResponse;
            }

            if (!string.IsNullOrEmpty(reloginRequest.dbPointer) &&
                !reloginRequest.dbPointer.Equals(accessToken.dbPointer, StringComparison.InvariantCultureIgnoreCase))
            {
                //If the url is not open url like corporate.disprz.com and the url's dbpointer is not matched with the cookie dbpointer, we should not allow to login automatically.
                return authResponse;
            }
            //To prevent automatic user login after updating the password
            if (!string.IsNullOrEmpty(accessToken.dbPointer))
            {
                var passwordLastUpdatedOn = DBEntityHelper.GetUserPasswordLastUpdatedTime(accessToken.dbPointer, authUser.UserId);
                if (passwordLastUpdatedOn != null && passwordLastUpdatedOn > userIdentity.lastActive)
                {
                    return authResponse;
                }
            }
            var loginRequest = new LoginRequestModel
            {
                UserName = authUser.UserName,
                SessionIdentifier = accessToken.uniqueId,
                Language = accessToken.currLanguage,
                clientIdentifier = authUser.dbPointer,
                IsInternalAuthentication = true,
                deviceId = "",
                deviceType = ""
            };
            //If the user refreshes the browser lastlogintime will have a value, so we should retain the same session idetifier
            SecuritySetting securitySetting = null;
            using (var db = new Skilltron_ClientConnection(accessToken.dbPointer))
            {
                securitySetting = AppHelpers.getSecuritySetting(DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db));
            }
            if (!reloginRequest.IsPageRefreshed())
            {
                loginRequest.SessionIdentifier = reloginRequest.sessionIdentifier;
                //We need to check whether force relogin is required.


                if (securitySetting != null && securitySetting.forceRelogin)
                {
                    return authResponse;
                }
            }
            if (securitySetting != null && securitySetting.ipRestrictedForLogin && securitySetting.allowedIPsForReportDownloads.Count > 0)
            {
                var ipAddress = AppHelpers.GetClientIp(HttpContext.Current.Request);
                if (!NetworkUtils.isIPAllowedInRange(ipAddress, securitySetting.allowedIPsForReportDownloads))
                {
                    return authResponse;
                }
            }
            authResponse = AppHelpers.attemptUserAuthWithoutPassword(loginRequest);
            if (authResponse.authResult && !reloginRequest.IsPageRefreshed())
            {
                await AppHelpers.performPostAuthSuccess(authResponse, loginRequest, Request, accessToken.impersonatedBy, accessToken.generatedOn);
            }
            else if (authResponse.authResult)
            {
                var _configHelper = UnityConfig.GetService<IConfigHelper>();
                authResponse.productFruitsWorkspaceId = CustomConfigurationProvider.AppSettings("productFruitsWorkspaceId");
                authResponse.msvcConfig = _configHelper.GetMsvcConfig(authResponse.authenticatedUser.DBPointer, "CLIENT");
                authResponse.msvcConfig.ttlForApiResponseCaching = Convert.ToInt64(CustomConfigurationProvider.AppSettings("TTLForApiResponseCaching"));
                authResponse.sid =
                    CryptoHelper.Encrypt($"{authResponse.authenticatedUser.UserId}~{authResponse.authenticatedUser.DBPointer.ToLowerInvariant()}", "");
                authResponse.refreshToken = RedisHelper.getItem($"{authResponse.authenticatedUser.UserId}~{authResponse.authenticatedUser.DBPointer}-refreshToken");
                if (accessToken.impersonatedBy != 0)
                {
                    authResponse.impersonationDetail = await AppHelpers.GetImpersonatedDetailsAsync(accessToken);
                    authResponse.isImpersonated = true;
                }
                authResponse.userLoginESignature = await DBEntityHelper.GetLoginESignatureForUserId(authResponse.authenticatedUser.contexts, authResponse.authenticatedUser.UserId, authResponse.authenticatedUser.DBPointer);
            }
            if (DBEntityHelper.isUserNameEncoded(authResponse.authenticatedUser.DBPointer) || DBEntityHelper.isColumnEncryptionEnabled(new Skilltron_ClientConnection(authResponse.authenticatedUser.DBPointer)))
            {
                authResponse.authenticatedUser.FirstName = AppHelpers.toTitleCase(authResponse.authenticatedUser.FirstName);
                authResponse.authenticatedUser.LastName = AppHelpers.toTitleCase(authResponse.authenticatedUser.LastName);
            }
            authResponse.deploymentRegion = ConfigurationManager.AppSettings["DeploymentRegion"];
            return authResponse;
        }

        [HttpPost, Route("api/account/retrieveUser")]
        public AuthResponse retrieveUser(RetrieveSessionRequest request)
        {
            AuthResponse authResponse = new AuthResponse
            {
                authResult = false,
                //authFailureReasonCode = 0
            };
            AccessToken accessToken = CryptoHelper.Decrpt<AccessToken>(request.accessToken);
            if (accessToken == null)
            {
                throw new HttpResponseException(HttpStatusCode.Unauthorized);
            }

            string sessionIdentifier = $"{accessToken.uniqueId}-{accessToken.userId}-{accessToken.dbPointer}";//accessToken.uniqueId;
            var authRepo = new AuthRepository();
            //var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
            var userIdentity = authRepo.getUserIdentity(sessionIdentifier);
            if (userIdentity == null)
            {
                throw new HttpResponseException(HttpStatusCode.Unauthorized);
            }
            var authUser = userIdentity.User;
            if (authUser == null)
            {
                throw new HttpResponseException(HttpStatusCode.Unauthorized);
            }
            if (accessToken.expiry > 0 && userIdentity.lastActive.AddMinutes(accessToken.expiry) < DateTime.UtcNow)
            {
                throw new HttpResponseException(HttpStatusCode.Unauthorized);
            }
            var loginRequest = new LoginRequestModel
            {
                UserName = authUser.UserName,
                SessionIdentifier = accessToken.uniqueId,
                clientIdentifier = authUser.dbPointer,
                IsInternalAuthentication = true,
                deviceId = "",
                deviceType = ""
            };
            authResponse = AppHelpers.attemptUserAuthWithoutPassword(loginRequest);
            /*/* authResponse.authenticatedUser = authUser;
             authResponse.terminologyInfoString = userIdentity.Terminology.terminologyJSON;
             authResponse.userSearchWidgetConfigString = userIdentity.UserSearchWidgetConfigString;
             authResponse.authResult = true;
             authResponse.userIdentity = sessionIdentifier;#1#
             using (var clientDb = new Skilltron_ClientConnection(authUser.dbPointer))
             {
                 var userMeta = (from userMetaInformation in clientDb.User_Meta_Data
                                 where userMetaInformation.User_Id.Equals(authUser.UserId)
                                 select new OrganizationMetaFieldWithValuesSummary
                                 {
                                     fieldType = userMetaInformation.Organisation_Meta_Data_Definitions.Field_Type,
                                     fieldId = userMetaInformation.Organisation_Meta_Data_Definitions.Field_ID,
                                     fieldName = userMetaInformation.Organisation_Meta_Data_Definitions.Field_Name,
                                     fieldValue = userMetaInformation.Field_Value
                                 }).ToList();
                 authResponse.organizationalMetaDataFields = userMeta;
                 authResponse.metaInformation = userMeta.ToDictionary(
                     meta => DBEntityHelper.getMetaFieldName(userMeta, meta.fieldId), meta => meta.fieldValue);
             }
             authResponse.applicationSettings = AppHelpers.getApplicationSettings();
             accessToken.generatedOn = DateTime.UtcNow;
             authResponse.accessToken = CryptoHelper.Encrypt(accessToken);
             if (authUser.isK12Segment())
             {
                 authResponse.authenticatedUser.pendingSurveys = DBEntityHelper.getPendingSurveys(authResponse.authenticatedUser.UserId, accessToken.dbPointer);
             }
             else
             {
                 authResponse.authenticatedUser.pendingSurveys = DBEntityHelper.getLearnerPendingSurveys(authResponse.authenticatedUser.UserId, accessToken.dbPointer);
             }*/
            return authResponse;
        }


        [SkilltronAuthFilter]
        [HttpPost, Route("api/account/updateUserSession")]
        public bool updateUserSession(SessionUpdateRequest request)
        {
            return true;
            // Commenting for now to check the mobile usecase of this api - seems not ustilzing judiciously
            //This method will be removed once the disprz app implements the system controller
            //return DBEntityHelper.updateUserSession(request, UnityConfig.GetService<IDapperHelper>());
        }

        [HttpGet, Route("api/account/getUsersImportTemplate/{dbPointer}")]
        public HttpResponseMessage getUsersImportTemplate(string dbPointer)
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            ExcelPackage package = new ExcelPackage();
            package.Workbook.Worksheets.Add("Users");
            var sheet = package.Workbook.Worksheets[1];
            sheet.Cells[1, 1].Value = "User ID";
            sheet.Cells[1, 2].Value = "Password";
            sheet.Cells[1, 3].Value = "First Name";
            sheet.Cells[1, 4].Value = "Last Name";
            sheet.Cells[1, 5].Value = "Email";
            sheet.Cells[1, 6].Value = "Mobile Number";

            //Add comment
            var comment = "Mandatory Field";
            sheet.Cells[1, 1].AddComment(comment, "System");
            sheet.Cells[1, 2].AddComment(comment, "System");
            sheet.Cells[1, 3].AddComment(comment, "System");

            if (AppHelpers.IsCreatorEconomyEnabled(dbPointer))
            {
                sheet.Cells[1, 7].Value = "Headline";
                sheet.Cells[1, 8].Value = "Profile Description";
            }
            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var metaFields = (from orgMetafields in clientDb.Organisation_Meta_Data_Definitions
                                  select new { orgMetafields.Field_Name, orgMetafields.Is_Mandatory }).ToList();
                int incrementer = sheet.Cells.Count() + 1;
                foreach (var metaField in metaFields)
                {
                    sheet.Cells[1, incrementer].Value = metaField.Field_Name;
                    if (metaField.Is_Mandatory)
                    {
                        sheet.Cells[1, incrementer].AddComment(comment, "System");
                    }
                    incrementer++;
                }

                /*var userRoles = (from roles in clientDb.User_Roles
                                 select roles.User_Role_Name).Distinct();
                incrementer = 2;
                foreach (var role in userRoles)
                {
                    sheet.Cells[incrementer, 5].Value = role;
                    incrementer++;
                }*/
            }
            sheet.Row(1).Style.Font.Bold = true; // Make first row BOLD

            package.Save();
            package.Stream.Seek(0, SeekOrigin.Begin);
            string fileName = "Excel-Template-For-User-Import-Administration.xlsx";

            response.Content = new StreamContent(package.Stream);
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };
            return response;
        }

        [HttpGet, Route("api/account/getManagerMappingImportTemplate/{dbPointer}")]
        public HttpResponseMessage getManagerMappingImportTemplate(string dbPointer)
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            ExcelPackage package = new ExcelPackage();
            package.Workbook.Worksheets.Add("users");
            var sheet = package.Workbook.Worksheets[1];
            sheet.Cells[1, 1].Value = "User ID";
            sheet.Cells[1, 2].Value = "User Email";

            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var managerTypes = (from managerType in clientDb.Manager_Type_Definitions
                                    select managerType.Manager_Type_Name).ToList();
                int incrementer = 3;
                foreach (var managerType in managerTypes)
                {
                    sheet.Cells[1, incrementer].Value = managerType;
                    incrementer++;
                }
            }
            sheet.Row(1).Style.Font.Bold = true;

            package.Save();
            package.Stream.Seek(0, SeekOrigin.Begin);
            string fileName = "Excel-Template-For-Bulk-Manager-Mapping.xlsx";

            response.Content = new StreamContent(package.Stream);
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };

            return response;
        }

        [HttpPost, Route("api/account/getManagerMappingImportTemplateForUsers/{dbPointer}")]
        public HttpResponseMessage getManagerMappingImportTemplateForUsers(string dbPointer, [FromBody] List<int> userIds)
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            ExcelPackage package = new ExcelPackage();
            package.Workbook.Worksheets.Add("users");
            var sheet = package.Workbook.Worksheets[1];
            sheet.Cells[1, 1].Value = "User ID";
            sheet.Cells[1, 2].Value = "User Email";
            var usersWithReportees = DBEntityHelper.GetUsersWithReportees(new Skilltron_ClientConnection(dbPointer), userIds);
            List<int> reporteeUserIds = new List<int>();
            foreach (var userWithReportees in usersWithReportees)
            {
                reporteeUserIds.AddRange(userWithReportees.ReporteesWithOnlyThisManagerOrIncomingManager.Split(',').Select(int.Parse).ToList());
            }
            var reportees = DBEntityHelper.GetUserNamesFromUserIds(new Skilltron_ClientConnection(dbPointer), reporteeUserIds);
            if (DBEntityHelper.isUserNameEncoded(dbPointer))
            {
                reportees.Decode(obj => obj.UserName).ToList();
            }

            int columnNumber = 2;
            foreach (var reportee in reportees)
            {
                sheet.Cells[columnNumber, 1].Value = reportee.UserName;
                columnNumber++;
            }

            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var managerTypes = (from managerType in clientDb.Manager_Type_Definitions
                                    select managerType.Manager_Type_Name).ToList();
                int incrementer = 3;
                foreach (var managerType in managerTypes)
                {
                    sheet.Cells[1, incrementer].Value = managerType;
                    incrementer++;
                }
            }
            sheet.Row(1).Style.Font.Bold = true;

            package.Save();
            package.Stream.Seek(0, SeekOrigin.Begin);
            string fileName = "Excel-Template-For-Bulk-Manager-Mapping.xlsx";

            response.Content = new StreamContent(package.Stream);
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };

            return response;
        }

        [HttpGet, Route("api/account/getModuleUserImportTemplate")]
        public HttpResponseMessage getModuleUserImportTemplate()
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            ExcelPackage package = new ExcelPackage();
            package.Workbook.Worksheets.Add("Users");
            var sheet = package.Workbook.Worksheets[1];
            sheet.Cells[1, 1].Value = "User ID";
            sheet.Cells[1, 2].Value = "User Email";
            sheet.Cells[1, 2].AddComment("This column will be used to look users up, when User ID column is not specified.", "Administrator");
            sheet.Comments[0].Visible = true;
            sheet.Row(1).Style.Font.Bold = true; // Make first row BOLD

            package.Save();
            package.Stream.Seek(0, SeekOrigin.Begin);

            string fileName = "Excel-Template-For-User-Import-Learning.xlsx";

            response.Content = new StreamContent(package.Stream);
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };
            return response;
        }

        [HttpGet, Route("api/account/getUserCertificatesImportTemplate")]
        public HttpResponseMessage getUserCertificatesImportTemplate()
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            ExcelPackage package = new ExcelPackage();
            package.Workbook.Worksheets.Add("User Certificates");
            var sheet = package.Workbook.Worksheets[1];
            sheet.ConditionalFormatting.RemoveAll();
            sheet.Column(5).Style.Numberformat.Format = "@";
            sheet.Column(6).Style.Numberformat.Format = "@";
            sheet.Cells[1, 1].Value = UserCertificateExcelColumns.UserName;
            sheet.Cells[1, 2].Value = UserCertificateExcelColumns.Email;
            sheet.Cells[1, 3].Value = UserCertificateExcelColumns.Accreditation;
            sheet.Cells[1, 4].Value = UserCertificateExcelColumns.AccreditationAuthority;
            sheet.Cells[1, 5].Value = UserCertificateExcelColumns.IssuedOn;
            sheet.Cells[1, 6].Value = UserCertificateExcelColumns.ValidTill;
            sheet.Cells[1, 7].Value = UserCertificateExcelColumns.FilePath;
            sheet.Row(1).Style.Font.Bold = true; // Make first row BOLD
            sheet.Cells[1, 5].AddComment("Date column should be of format Plain Text in MM-dd-yyyy format", "Administrator");
            sheet.Cells[1, 6].AddComment("Date column should be of format Plain Text in MM-dd-yyyy format", "Administrator");
            package.Save();
            package.Stream.Seek(0, SeekOrigin.Begin);

            string fileName = "Excel-Template-For-User-Certificates-Import.xlsx";

            response.Content = new StreamContent(package.Stream);
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };
            return response;
        }



        [HttpGet, Route("api/account/getBatchesAndUsersImportTemplate")]
        public HttpResponseMessage getBatchesAndUsersImportTemplate()
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            ExcelPackage package = new ExcelPackage();
            package.Workbook.Worksheets.Add("Batches And Users");
            var sheet = package.Workbook.Worksheets[1];
            sheet.Cells[1, 1].Value = "Batch Number";
            sheet.Cells[1, 2].Value = "Start Date";
            sheet.Cells[1, 2].AddComment("Date Field should be in the following format: \"MM-dd-yyyy\"", "Date Format");
            sheet.Cells[1, 3].Value = "Start Time";
            sheet.Cells[1, 3].AddComment("Time Field should be in the following format: \"HH:mm\"", "Time Format");
            sheet.Cells[1, 4].Value = "End Date";
            sheet.Cells[1, 5].Value = "End Time";
            sheet.Cells[1, 6].Value = "Venue";
            sheet.Cells[1, 7].Value = "Cost per Learner";
            sheet.Cells[1, 8].Value = "Capacity (0 for no limit)";
            sheet.Cells[1, 9].Value = "Instructor Email";
            sheet.Cells[1, 10].Value = "Learner Email";
            //sheet.Comments[0].Visible = true;
            //sheet.Comments[1].Visible = true;
            sheet.Row(1).Style.Font.Bold = true; // Make first row BOLD
            package.Save();
            package.Stream.Seek(0, SeekOrigin.Begin);
            string fileName = "Excel-Template-For-Multi-Batches-Users-Import.xlsx";

            response.Content = new StreamContent(package.Stream);
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };
            return response;
        }

        [HttpGet, Route("api/account/getProgramImportTemplate/{dbPointer}/{userLanguage}")]
        public HttpResponseMessage getProgramImportTemplate(string dbPointer, string userLanguage)
        {

            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            ExcelPackage package = new ExcelPackage();
            userLanguage = userLanguage ?? "en";
            var uniCodeRTLChar = userLanguage == "ar" ? "\u200f" : "";
            var dir = userLanguage == "ar" ? OfficeOpenXml.Style.ExcelHorizontalAlignment.Right : OfficeOpenXml.Style.ExcelHorizontalAlignment.Left;
            var localizeTextMaster = LocalizeTextHelper.GetLocalizedJsonDataAsync(userLanguage, dbPointer).Result;
            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var programCategories = DBEntityHelper.getAvailableProgramCategories(clientDb);
                package.Workbook.Worksheets.Add("Programs");
                var sheet = package.Workbook.Worksheets[1];
                var isArabicUser = userLanguage == "ar";
                var programNameColumn = isArabicUser ? 3 : 1;
                var skillNameColumn = isArabicUser ? 1 : 3;
                sheet.Cells[1, programNameColumn].Value = (uniCodeRTLChar + localizeTextMaster.GetLocaleText("admin.liveClassDashboard.dashboardView.programNameColumnHeading")).Trim();
                sheet.Cells[1, 2].Value = (uniCodeRTLChar + localizeTextMaster.GetLocaleText("programsView.creation.programCategoryFieldName")).Trim();
                if (programCategories.Count() > 0)
                {
                    string[] categories = programCategories.Select(a => "-" + a.categoryName).ToArray();

                    string categoriesAvailable = string.Join("\n", categories);
                    string categoryLabel = localizeTextMaster.GetLocaleText("programsView.creation.programCategoriesSelectionLabel");
                    if (isArabicUser)
                    {
                        categoryLabel = string.Join(" ", categoryLabel.Split(' ').Reverse());
                    }
                    categoryLabel = categoryLabel + categoriesAvailable;
                    ExcelComment comment = sheet.Cells[1, 2].AddComment(categoryLabel, localizeTextMaster.GetLocaleText("common.administrator"));
                    if (isArabicUser)
                    {
                        comment.HorizontalAlignment = OfficeOpenXml.Drawing.Vml.eTextAlignHorizontalVml.Right;
                        comment.From.Row = 1;        // Starting row of the comment box
                        comment.From.Column = 2;     // Starting column of the comment box
                        comment.To.Row = 5;          // Ending row of the comment box
                        comment.To.Column = 5;
                    }
                    //sheet.Comments[0].Visible = false;
                }
                sheet.Cells[1, skillNameColumn].Value = (uniCodeRTLChar + localizeTextMaster.GetLocaleText("skillsView.creation.skillNameField")).Trim();

                int startColumn = 1;
                int endColumn = 3;
                int row = 1;

                for (int column = startColumn; column <= endColumn; column++)
                {
                    sheet.Cells[row, column].Style.HorizontalAlignment = dir;
                }

                sheet.Row(1).Style.Font.Bold = true; // Make first row BOLD

                package.Save();
                package.Stream.Seek(0, SeekOrigin.Begin);
                string fileName = "Excel-Template-For-Program-Import.xlsx";

                response.Content = new StreamContent(package.Stream);
                response.Content.Headers.ContentType =
                    new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
                response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
                {
                    FileName = fileName
                };
            }
            return response;
        }

        [HttpGet, Route("api/account/getSkillUserImportTemplate/{dbPointer}")]
        public HttpResponseMessage getSkillUserImportTemplate(string dbPointer)
        {

            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            ExcelPackage package = new ExcelPackage();
            var availableRoles = new List<UserRoleDetail>();

            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                availableRoles = DBEntityHelper.getAvailableRoles(clientDb);
            }
            package.Workbook.Worksheets.Add("Users");
            ExcelWorksheet sheet = package.Workbook.Worksheets[1];
            sheet.Cells[1, 1].Value = "User Id";
            sheet.Cells[1, 2].Value = "User Email";
            sheet.Cells[1, 3].Value = "RoleName";

            if (availableRoles.Count() > 0)
            {
                string[] roles = availableRoles.Select(a => "-" + a.roleName).ToArray();

                string rolesAvailable = string.Join("\n", roles);
                sheet.Cells[1, 3].AddComment($"Only the following Roles are allowed:\n{rolesAvailable}\n Note: Use comma to specify multpile roles", "Administrator");
                // sheet.Comments[0].Visible = false;
            }

            sheet.Row(1).Style.Font.Bold = true; // Make first row BOLD

            byte[] fileBytes = package.GetAsByteArray();
            response.Content = new ByteArrayContent(fileBytes);

            string fileName = "Excel-Template-For-Skill-User-Management.xlsx";
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };

            return response;
        }

        [HttpGet, Route("api/account/getParentUsersImportTemplate/{dbPointer}")]
        public HttpResponseMessage getParentUsersImportTemplate(string dbPointer)
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            ExcelPackage package = new ExcelPackage();
            package.Workbook.Worksheets.Add("Users");
            var sheet = package.Workbook.Worksheets[1];
            sheet.Cells[1, 1].Value = "studentUserName";
            sheet.Cells[1, 2].Value = "Parent1 UserName";
            sheet.Cells[1, 3].Value = "Parent1 Password";
            sheet.Cells[1, 4].Value = "Parent1 First Name";
            sheet.Cells[1, 5].Value = "Parent1 Last Name";
            sheet.Cells[1, 6].Value = "Parent1 Email";
            sheet.Cells[1, 7].Value = "Parent2 UserName";
            sheet.Cells[1, 8].Value = "Parent2 Password";
            sheet.Cells[1, 9].Value = "Parent2 First Name";
            sheet.Cells[1, 10].Value = "Parent2 Last Name";
            sheet.Cells[1, 11].Value = "Parent2 Email";

            sheet.Row(1).Style.Font.Bold = true; // Make first row BOLD

            package.Save();
            package.Stream.Seek(0, SeekOrigin.Begin);
            string fileName = "Excel-Template-For-User-Import-Administration.xlsx";

            response.Content = new StreamContent(package.Stream);
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };
            return response;
        }

        [HttpGet, Route("api/activity/downloadActivity/{activityId}/{dbPointer}/{userid}")]
        public HttpResponseMessage downloadActivity(int activityId, string dbPointer, int userId)
        {
            if (!AppHelpers.validateAuthorizationForDownload(Request))
            {
                return new HttpResponseMessage(HttpStatusCode.Unauthorized);
            }
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            int userContext = (int)UserContexts.LEARNER;
            var userContextStr = Request.GetQueryString("userContext");
            List<int> allowedUserContexts = new List<int>() { (int)UserContexts.LEARNER, (int)UserContexts.SKILLMASTER };
            if (int.TryParse(userContextStr, out int parsedUserContext))
            {
                userContext = parsedUserContext;
            }
            if (!allowedUserContexts.Contains(userContext))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Invalid Login");
            }
            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var documentActivityRecord = DBModuleEntityHelper.getActivityInfo(clientDb, activityId, userId, userContext);

                DBEntityHelper.saveDownloadLog(clientDb, new UserResourceDownloadLogEntity
                {
                    userId = userId,
                    downloadContextId = activityId,
                    downloadContextType = documentActivityRecord.activityTypeId == (int)ActivityTypes.DIGITALWHITEBOARD ?
                        (int)DownloadContextTypes.DOCUMENT : (int)DownloadContextTypes.VIDEO
                });

                // Get the document URL
                var fileUrl = documentActivityRecord.sharedAccessUrl;
                //Downlaod file as stream and set as response content
                response.Content = new StreamContent(AppHelpers.getIoHelper().getFileAsStream(fileUrl, dbPointer));

                // Extract the filename to se on the header
                var fileName = fileUrl.Substring(fileUrl.LastIndexOf("/", StringComparison.Ordinal) + 1);
                response.Content.Headers.ContentType =
                    new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
                response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
                {
                    FileName = fileName
                };
            }

            return response;
        }


        [HttpGet, Route("api/buzz/downloadAttachment/{attachmentId}/{dbPointer}/{userId}")]
        public HttpResponseMessage downloadAttachment(int attachmentId, string dbPointer, int userId)
        {
            if (!AppHelpers.validateAuthorizationForDownload(Request))
            {
                return new HttpResponseMessage(HttpStatusCode.Unauthorized);
            }
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);

            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var attachmentRecord = (from attachment in clientDb.BuzzPost_Attachments
                                        where attachment.Attachment_Id.Equals(attachmentId)
                                        select attachment).FirstOrDefault();
                if (attachmentRecord == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No Document_Activity exists with Activity Id: {attachmentId}");
                }

                DBEntityHelper.saveDownloadLog(clientDb, new UserResourceDownloadLogEntity
                {
                    userId = userId,
                    downloadContextId = attachmentRecord.BuzzPost_Id,
                    downloadContextType = (int)DownloadContextTypes.BUZZ
                });

                // Get the document URL
                var fileUrl = attachmentRecord.Orginal_File_Url;

                //Downlaod file as stream and set as response content
                response.Content = new StreamContent(AppHelpers.getIoHelper().getFileAsStream(fileUrl, dbPointer));

                // Extract the filename to se on the header
                var fileName = fileUrl.Substring(fileUrl.LastIndexOf("/", StringComparison.Ordinal) + 1);
                response.Content.Headers.ContentType =
                    new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
                response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
                {
                    FileName = fileName
                };
            }

            return response;
        }


        [HttpGet, Route("api/fileattachment/downloadAttachment/{attachmentId}/{dbPointer}/{userId}")]
        public HttpResponseMessage downloadFileAttachment(int attachmentId, string dbPointer, int userId)
        {
            if (!AppHelpers.validateAuthorizationForDownload(Request))
            {
                return new HttpResponseMessage(HttpStatusCode.Unauthorized);
            }
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);

            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var attachmentRecord = (from attachment in clientDb.File_Attachments
                                        where attachment.Attachment_Id.Equals(attachmentId)
                                        select attachment).FirstOrDefault();
                if (attachmentRecord == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No Document_Activity exists with Activity Id: {attachmentId}");
                }
                DBEntityHelper.saveDownloadLog(clientDb, new UserResourceDownloadLogEntity
                {
                    userId = userId,
                    downloadContextId = attachmentRecord.Attachment_Context_Id,
                    downloadContextType = (int)DownloadContextTypes.ASSIGNMENT
                });

                // Get the document URL
                var fileUrl = attachmentRecord.Orginal_File_Url;

                //Downlaod file as stream and set as response content
                response.Content = new StreamContent(AppHelpers.getIoHelper().getFileAsStream(fileUrl, dbPointer));

                // Extract the filename to se on the header
                var fileName = fileUrl.Substring(fileUrl.LastIndexOf("/", StringComparison.Ordinal) + 1);
                response.Content.Headers.ContentType =
                    new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
                response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
                {
                    FileName = fileName
                };
            }

            return response;
        }




        [HttpPost, Route("api/account/performOAuth")]
        public async Task<AuthResponse> performOAuth(AuthRequest authRequest)
        {
            IOAuthProvider authProvider = AppHelpers.getOAuthProvider(authRequest.authProvider); // Later we will determine the provider authRequest.authProvider
            LoginRequestModel loginRequest = authProvider.authenticate(authRequest);
            var authResponse = AppHelpers.attemptUserAuthWithoutPassword(loginRequest);
            if (authResponse.authResult)
            {
                await AppHelpers.performPostAuthSuccess(authResponse, loginRequest, Request);
            }
            return authResponse;
        }

        [HttpPost, Route("api/account/resetPassword")]
        public bool resetPassword(ResetPasswordRequest request)
        {
            PasswordResetData resetData =
                JsonConvert.DeserializeObject<PasswordResetData>(CryptoHelper.Decrpt(request.userInfo));
            if (resetData.userId == 0)
            {
                var message = "User Id cannot be 0";
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", message);
            }
            else if (DateTime.UtcNow > resetData.generatedOn.AddMinutes(30))
            {
                var message = "Link Expired";
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", message);
            }
            string saltString = "";
            string encryptedPassword = "";
            using (var db = new Skilltron_ClientConnection(resetData.dbPointer))
            {
                var dbUser = db.Users.Find(resetData.userId);
                if (dbUser == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $" User not found with id {resetData.userId}");
                }

                var passwordHistory = (from dbhistory in db.User_Password_History
                                       where dbhistory.User_Id == dbUser.User_Id
                                       select dbhistory).FirstOrDefault();
                if (passwordHistory != null && passwordHistory.Updated_On > resetData.generatedOn)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Link used already");
                }
                string newEncryptedPassword = CryptoHelper.Encrypt(request.password, dbUser.Salt_String);
                bool isFirstLogin = !db.User_Sessions.Any(u => u.User_Id == resetData.userId);
                if (isFirstLogin && newEncryptedPassword == dbUser.Password)
                {
                    throw APIResponseErrors.DIS_PasswordReset_001.CustomException(HttpStatusCode.BadRequest);
                }
                var dbSecuritySetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db);
                var securitySetting = AppHelpers.getSecuritySetting(dbSecuritySetting);
                var message = DBEntityHelper.validateNewPassword(request.password, dbUser, securitySetting, db);
                if (!string.IsNullOrEmpty(message))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.ExpectationFailed, "", message);
                }

                if (securitySetting.isPasswordSalted)
                {
                    saltString = Guid.NewGuid().ToString();
                }
                encryptedPassword = CryptoHelper.Encrypt(request.password, saltString);
                dbUser.Password = encryptedPassword;
                dbUser.Salt_String = saltString;
                DBEntityHelper.updateHistoryTable(resetData.userId, "Password", db);
                db.SaveChanges();

            }

            using (var masterDb = new SkilltronMasterEntities())
            {
                var masterUser = (from dbUsers in masterDb.User_Collection
                                  where dbUsers.User_Id == resetData.userId
                                        && dbUsers.DB_Pointer.Equals(resetData.dbPointer)
                                  select dbUsers).FirstOrDefault();
                if (masterUser != null)
                {
                    masterUser.Password = encryptedPassword;
                    masterUser.Salt_String = saltString;
                    masterDb.SaveChanges();
                }
            }
            HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, resetData.dbPointer);
            return true;
        }

        [HttpPost, Route("api/account/validatePasswordResetLink")]
        public PasswordResetResponse validatePasswordResetLink(UserRefAuthRequestModel request)
        {
            PasswordResetResponse response = new PasswordResetResponse();
            PasswordResetData resetData =
                JsonConvert.DeserializeObject<PasswordResetData>(CryptoHelper.Decrpt(request.stringParameter));
            if (resetData.userId == 0)
            {
                response.errorResponse = "Invalid Link";
            }
            else if (DateTime.UtcNow > resetData.generatedOn.AddMinutes(30))
            {
                response.errorResponse = "Link Expired";
            }
            else
            {
                using (var db = new Skilltron_ClientConnection(resetData.dbPointer))
                {
                    var user = db.Users.Find(resetData.userId);
                    if (user != null)
                    {
                        response.userId = user.User_Id;
                        response.FirstName = user.First_Name;
                        response.LastName = user.Last_Name;
                        response.userName = user.User_Name;
                        response.dbPointer = user.Organization_Identifier;
                        var dbSecuritySetting =
                            DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db);
                        var securitySetting = AppHelpers.getSecuritySetting(dbSecuritySetting);
                        response.passwordComplexity = securitySetting != null
                            ? securitySetting.passwordComplexityRegex
                            : "";
                    }
                    else
                    {
                        response.errorResponse = "User Not Found";
                    }
                }
            }
            HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, resetData.dbPointer);
            return response;
        }

        //This method is used to validate the temporary authtoken issued as part of the SSO Url Generator.
        //The authtoken will be valid for five minutes and onetime use only.
        [HttpPost, Route("api/account/fetchAuthTypeInfoFromUserRef")]
        public async Task<UserRefResponse> fetchAuthTypeInfoFromUserRef(UserRefAuthRequestModel request)
        {
            string encryptedUserRefString = request.stringParameter;
            var response = UserRefRequest.getUserRefObject(encryptedUserRefString);
            var generatedBefore = response.generatedOn.AddMinutes(5); // The link should expire within five minutes;
            if (DateTime.UtcNow > generatedBefore)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "Authentication-Link-Expired", "Authentication Link Expired");
            }
            //Check the authtoken is avaialble in redis, if not the link is already consumed
            var alreadyUsed = string.IsNullOrEmpty(RedisHelper.getItem(encryptedUserRefString));
            if (alreadyUsed)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "Authentication-Link-Consumed", "Authentication Link already Consumed");
            }
            //remove the key from redis, so that it cannot be used further
            RedisHelper.removeItem(encryptedUserRefString);

            return await prepareAuthResponse(request, response.dbPointer, response.userId, response.impersonatedBy);
        }



        // Utility method on this anonymous controller to create an additional terminology itemm
        [HttpGet, Route("api/account/addNewTerminologyEntries/{dbPointer}")]
        public bool addNewTerminologyEntries(string dbPointer)
        {
            var newTerminologyEntries = new List<TerminologyItem>
            {
                new TerminologyItem
                {
                    itemIdentifier = "term_mooc_module",
                    itemName = "MOOC Module",
                    singularForm = "MOOC Module",
                    pluralForm = "MOOC Modules",
                    examples = new List<string> {"Online Course", "External Module"}
                }
            };

            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var orgInfo = (from orgRecord in clientDb.Organization_Information
                               select orgRecord).FirstOrDefault();
                if (orgInfo == null || String.IsNullOrEmpty(orgInfo.Terminology_Information))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No Terminology Information exists for client {dbPointer}");
                }

                var terminologyInfo = orgInfo.Terminology_Information;
                var terminologies =
                    JsonConvert.DeserializeObject<Dictionary<string, List<TerminologyItem>>>(terminologyInfo);

                foreach (KeyValuePair<string, List<TerminologyItem>> localeTerminology in terminologies)
                {
                    var terminologyItems = localeTerminology.Value;
                    terminologyItems.InsertRange(6, newTerminologyEntries);
                }

                orgInfo.Terminology_Information = JsonConvert.SerializeObject(terminologies);
                clientDb.SaveChanges();
            }

            return true;
        }

        [HttpGet, Route("api/account/getAccessManagementConfiguration/{dbPointer}")]
        public string getAccessManagementConfiguration(string dbPointer)
        {
            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var accessManagementSetting =
                    DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.ACCESS_MANAGEMENT_CONFIGURATION,
                        clientDb);
                if (accessManagementSetting == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "No Access Management Setting defined for client dbPointer");
                }
                return accessManagementSetting.Setting_Value;
            }
        }

        [HttpGet, Route("api/account/generateModuleCertificatePreview/{moduleCertificateString}")]
        public HttpResponseMessage generateModuleCertificatePreview(string moduleCertificateString)
        {
            string moduleString = AppHelpers.DecodeFrom64(moduleCertificateString);
            var moduleObject = JsonConvert.DeserializeObject<dynamic>(moduleString);
            string dbPointer = moduleObject.dbPointer;
            string moduleName = moduleObject.moduleName;
            int moduleType = moduleObject.moduleType;
            int templateId = moduleObject.templateId;
            return generateCertificatePreview(dbPointer, templateId, moduleName);
        }


        [HttpGet, Route("api/account/generateCertificatePreview/{dbPointer}/{templateId}")]
        public HttpResponseMessage generateCertificatePreview(string dbPointer, int templateId, string moduleName)
        {
            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var certificateConfig = (from certificateDesign in clientDb.Certificate_Designs
                                         where certificateDesign.Template_Id == templateId
                                         select new CertificateDesign
                                         {
                                             templateId = certificateDesign.Template_Id,
                                             designConfiguration = certificateDesign.Design_Configuration,
                                             name = certificateDesign.Template_Name,
                                             templateUrl = certificateDesign.Template_Url,
                                             thumbnailImageUrl = certificateDesign.Thumbnail_Image_Url
                                         }).FirstOrDefault();

                var designConfig = JsonConvert.DeserializeObject<CertificateDesignConfiguration>(certificateConfig.designConfiguration);
                string moduleToShow = "";

                if (moduleName != null)
                {
                    moduleToShow = moduleName;
                }
                else
                {
                    moduleToShow = "Advanced Concepts";
                }

                var bodyText = designConfig.body;
                bodyText = bodyText.Replace("{userName}", "John Doe").Replace("{moduleName}", moduleToShow).Replace("{completionDate}", DateTime.UtcNow.ToString(designConfig.GetDateFormat()));
                designConfig.body = bodyText;
                if(designConfig.isCertificateExpiryEnabled)
                {
                    var certificateExpiryValue = 100; // This value is in days and is used for previewing purpose in module/journey config page
                    var expiryDate = DateTime.Now.AddDays(certificateExpiryValue);
                    var certificateExpiryText = designConfig.certificateExpiry.Replace(
                        "{certificateExpiry}",
                        expiryDate.ToString(designConfig.GetDateFormat())
                    );
                    designConfig.certificateExpiry = certificateExpiryText;
                }
                var responseStream = DBEntityHelper.getCertificate(designConfig, certificateConfig, dbPointer);
                HttpResponseMessage resp = new HttpResponseMessage(HttpStatusCode.OK);
                resp.Content = new ByteArrayContent(AppHelpers.ReadFully(responseStream));
                resp.Content.Headers.ContentType = new MediaTypeHeaderValue("application/pdf");
                String fileName = "Certificate.pdf";
                resp.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("inline")
                {
                    FileName = fileName
                };
                return resp;
            }
        }

        [HttpGet, Route("api/admin/generateUserModuleCertificate/{userId}/{moduleId}/{dbPointer}")]
        public HttpResponseMessage generateUserModuleCertificate(int userId, int moduleId, string dbPointer)
        {
            using (Skilltron_ClientConnection clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                var templateSetting =
                    DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.MODULE_CERTIFICATE_PREFERENCES,
                        clientDb);
                if (templateSetting != null)
                {
                    var userModuleDetails = (from moduleAudience in clientDb.Module_Audiences
                                             where moduleAudience.User_Id == userId && moduleAudience.Module_ID == moduleId
                                             select new
                                             {
                                                 moduleType = moduleAudience.Modules.Module_Type,
                                                 userFirstName = moduleAudience.Users.First_Name,
                                                 userLastName = moduleAudience.Users.Last_Name,
                                                 moduleName = moduleAudience.Modules.Module_Name,
                                                 completedOn = moduleAudience.Completed_On,
                                                 moduleMetaData = moduleAudience.Modules.Module_Metadata
                                             }).FirstOrDefault();

                    var templateObject = JsonConvert.DeserializeObject<List<ModuleTemplatesMapping>>(templateSetting.Setting_Value);
                    var spTemplate = templateObject.Where(a => a.moduleType == userModuleDetails.moduleType).FirstOrDefault();
                    var templateId = 0;
                    var metaData = JsonConvert.DeserializeObject<ClassRoomMetaData>(userModuleDetails.moduleMetaData);
                    if (!string.IsNullOrEmpty(userModuleDetails.moduleMetaData))
                    {
                        if (metaData.selectedCertificateDesign != 0)
                        {
                            templateId = metaData.selectedCertificateDesign;
                        }
                        else
                        {
                            templateId = spTemplate.preferredCertificateDesignIds[0];
                        }
                    }
                    else
                    {
                        templateId = spTemplate.preferredCertificateDesignIds[0];
                    }
                    var certificateConfig = (from certificateDesign in clientDb.Certificate_Designs
                                             where certificateDesign.Template_Id == templateId
                                             select new CertificateDesign
                                             {
                                                 templateId = certificateDesign.Template_Id,
                                                 designConfiguration = certificateDesign.Design_Configuration,
                                                 name = certificateDesign.Template_Name,
                                                 templateUrl = certificateDesign.Template_Url,
                                                 thumbnailImageUrl = certificateDesign.Thumbnail_Image_Url
                                             }).FirstOrDefault();

                    var designConfig = JsonConvert.DeserializeObject<CertificateDesignConfiguration>(certificateConfig.designConfiguration);
                    var bodyText = designConfig.body;
                    string userName = $"{userModuleDetails.userFirstName} {userModuleDetails.userLastName}".Replace("/n", "").Trim();
                    string moduleName = userModuleDetails.moduleName.Replace("/n", "").Trim();
                    bodyText = bodyText
                        .Replace("{userName}", userName)
                        .Replace("{moduleName}", moduleName)
                        .Replace("{completionDate}", userModuleDetails.completedOn?.ToString(designConfig.GetDateFormat()));
                    designConfig.body = bodyText;
                    if(designConfig.isCertificateExpiryEnabled)
                    {
                        if (metaData?.certificateExpiry is int expiryValue && expiryValue > 0)
                        {
                            var expiryDate = userModuleDetails.completedOn?.AddDays(expiryValue);
                            var certificateExpiryText = designConfig.certificateExpiry.Replace(
                                "{certificateExpiry}",
                                expiryDate?.ToString(designConfig.GetDateFormat())
                            );
                            designConfig.certificateExpiry = certificateExpiryText;
                        }
                        else
                        {
                            designConfig.certificateExpiry = null;
                            designConfig.certificateExpiryConfiguration = null;
                            designConfig.isCertificateExpiryEnabled = false;
                        }
                    }
                    var responseStream = DBEntityHelper.getCertificate(designConfig, certificateConfig, dbPointer);
                    responseStream.Seek(0, SeekOrigin.Begin);
                    String fileName = "Certificate.pdf";
                    HttpResponseMessage resp = new HttpResponseMessage(HttpStatusCode.OK);
                    resp.Content = new ByteArrayContent(AppHelpers.ReadFully(responseStream));
                    resp.Content.Headers.ContentType = new MediaTypeHeaderValue("application/pdf");
                    resp.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
                    {
                        FileName = fileName
                    };
                    return resp;
                }
            }
            return null;
        }

        [HttpGet, Route("api/account/refreshCache/{accessKey}")]
        public IHttpActionResult refreshCache(string accessKey)
        {
            if (string.IsNullOrEmpty(accessKey) || !accessKey.Equals("DP@Cache@2025"))
            {
                return Unauthorized();
            }
            try
            {
                //This will get the latest microservices url
                //AppHelpers.getAppConfigFromBlob();
                //This wil delete the whitelabelled urls
                AppHelpers.deleteFilesfromTempDirectory("", "whitelistedurls.json");
                //this will delete the multilingual cached files.
                AppHelpers.deleteFilesfromTempDirectory($"{DateTime.Today.Day:D2}-{DateTime.Today.Month:D2}-{DateTime.Today.Year}");
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }

            return Ok();
        }

        [HttpPost, Route("api/account/refreshToken")]
        public async Task<UserRefResponse> refreshToken(UserRefAuthRequestModel request)
        {
            var response = new AuthResponse
            {
                authResult = false,
                authFailureReasonCode = (int)AuthFailureReasonCodes.TOKEN_EXPIRED
            };
            if (string.IsNullOrEmpty(request.stringParameter))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "INVALID_TOKEN", "Token is empty");
            }
            var token = CryptoHelper.Decrpt<RefreshToken>(request.stringParameter);
            if (token == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "INVALID_TOKEN", "Refresh token is incorrect");
            }
            var existingToken = RedisHelper.getItem($"{token.userId}~{token.dbPointer}-refreshToken");
            if (string.IsNullOrEmpty(existingToken))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "TOKEN_EXPIRED", "Provided Token has already expired");
            }
            var generatedBefore = token.generatedOn.AddDays(15); // The token should expire in 15 days
            if (DateTime.UtcNow > generatedBefore)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "Authentication-Link-Expired", "Authentication Link Expired");
            }
            User dbUser = null;
            using (var db = new Skilltron_ClientConnection(token.dbPointer, true))
            {
                dbUser = (from dbUsers in db.Users
                          where dbUsers.User_Id == token.userId
                          select new User
                          {
                              UserName = dbUsers.User_Name,
                              userStatus = dbUsers.User_Status
                          }).FirstOrDefault();
            }
            if (dbUser == null || dbUser.userStatus != 1)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "TOKEN_EXPIRED", "User not avaialble in the system");
            }
            User_Password_History userPasswordHistory = null;
            using (var db = new Skilltron_ClientConnection(token.dbPointer, true))
            {
                userPasswordHistory = (from dbPasswordHistory in db.User_Password_History
                                       where dbPasswordHistory.User_Id == token.userId
                                       && dbPasswordHistory.Attribute_Updated.Equals("Password")
                                       select dbPasswordHistory).OrderByDescending(f => f.Updated_On).FirstOrDefault();
            }
            if (userPasswordHistory != null && userPasswordHistory.Updated_On > token.generatedOn)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "TOKEN_EXPIRED", "User password chagned after the token generation");
            }

            return await prepareAuthResponse(request, token.dbPointer, token.userId);

        }

        private string GenerateAccessTokenString(string dbPointer)
        {
            AccessToken accessToken = new AccessToken
            {
                generatedOn = DateTime.UtcNow,
                referrer = HttpContext.Current.Request.Headers["Referer"],
                expiry = 5,
                dbPointer = dbPointer,
                userId = 0,
                region = ConfigurationManager.AppSettings["DeploymentRegion"]
            };
            accessTokenString = CryptoHelper.Encrypt(accessToken);

            return accessTokenString;
        }

        private async Task<UserRefResponse> prepareAuthResponse(UserRefAuthRequestModel request, string dbPointer, int userId, int impersonatedBy = 0)
        {
            SecuritySetting securitySetting = null;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                securitySetting = AppHelpers.getSecuritySetting(
                    DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db));
            }
            if (request.authManager == AuthManagers.IPRESTRICTED && securitySetting.allowedIPsForReportDownloads.Count > 0)
            {
                var userIP = AppHelpers.GetClientIp(HttpContext.Current.Request);
                if (!NetworkUtils.isIPAllowedInRange(userIP, securitySetting.allowedIPsForReportDownloads))
                {
                    LogHelper.logInfo($"User tried logging in from {userIP} and restricted", null, dbPointer);
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Sorry! You are allowed to login from your corporate network only");
                }
            }
            UserInfo authenticatedUser = null;
            if (string.IsNullOrEmpty(dbPointer))
            {
                using (var masterDb = new SkilltronMasterEntities())
                {
                    authenticatedUser = (from masterUsers in masterDb.User_Collection
                                         where masterUsers.User_Id == userId
                                               && masterUsers.DB_Pointer.Equals(dbPointer,
                                                   StringComparison.InvariantCultureIgnoreCase)
                                         select new UserInfo
                                         {
                                             UserId = masterUsers.User_Id,
                                             UserName = masterUsers.User_Name,
                                             authType = masterUsers.Auth_Type,
                                             DBPointer = masterUsers.DB_Pointer
                                         }).FirstOrDefault();
                }
            }
            else
            {
                using (var db = new Skilltron_ClientConnection(dbPointer))
                {
                    authenticatedUser = (from dbUser in db.Users
                                         where dbUser.User_Id == userId
                                         select new UserInfo
                                         {
                                             UserId = dbUser.User_Id,
                                             UserName = dbUser.User_Name,
                                             authType = 3,
                                             DBPointer = dbUser.Organization_Identifier
                                         }).FirstOrDefault();
                }
            }
            if (authenticatedUser == null)
            {
                return new UserRefResponse
                {
                    authType = 3,
                    authResponse = new AuthResponse { authFailureReasonCode = (int)AuthFailureReasonCodes.USER_NOT_FOUND }
                };


            }
            if (DBEntityHelper.isUserNameEncoded(dbPointer))
            {
                authenticatedUser.UserName = authenticatedUser.UserName.Decode();
            }
            UserRefResponse responseToSend = new UserRefResponse
            {
                userId = userId,
                dbPointer = dbPointer,
                authType = authenticatedUser.authType
            };
            if (request.isFromMobile && responseToSend.authType == (int)UserAuthenticationTypes.ADFS)
            {
                responseToSend.authType = (int)UserAuthenticationTypes.LEARNTRON;
            }

            LoginRequestModel loginRequest = null;
            // If authType is URLBASED, attempt authentication here itself
            if (responseToSend.authType == (int)UserAuthenticationTypes.URLBASED ||
                responseToSend.authType == (int)UserAuthenticationTypes.LEARNTRON)
            {
                loginRequest = new LoginRequestModel
                {
                    UserName = authenticatedUser.UserName,
                    SessionIdentifier = request.uniqueID,
                    clientIdentifier = dbPointer,
                    IsInternalAuthentication = true,
                    deviceId = request.deviceId,
                    deviceType = request.deviceType
                };
                /*var permittedReferrers = new List<string> // TODO: Get this from DB
                {
                    "https://www.mahindrarise.com/flp/",
                    "http://localhost"
                };*/
                var permittedReferrers = new List<string>();
                // check if the referrer URL (from where the user came into Learntron with link) is permitted for access
                var accessAllowed = true;
                if (permittedReferrers.Count > 0)
                {
                    accessAllowed = permittedReferrers.Any(r => request.referrer.Contains(r));
                }
                if (accessAllowed)
                {
                    responseToSend.authResponse = AppHelpers.attemptUserAuthWithoutPassword(loginRequest);
                }
                else
                {
                    responseToSend.authResponse = new AuthResponse
                    {
                        authResult = false,
                        //authFailureReasonCode = (int)AuthFailureReasonCodes.UNKNOWN_SOURCE_FOR_URLBASED_AUTH
                    };
                }
            }
            else if (responseToSend.authType == (int)UserAuthenticationTypes.ADFS)
            {
                string clientId = "skilltronoauth";
                string resource = "skilltronmflp";
                if (authenticatedUser.DBPointer.ToLowerInvariant() == "mnm") //MNM has a different client id and resource on their ADFC Server
                {
                    clientId = "mahindradwauth";
                    resource = "mahindradw";

                }
                // TODO: Get this from DB
                responseToSend.oAuthUrl = "https://sts.mahindra.com/adfs/oauth2/authorize?" +
                                          $"response_type=code&client_id={clientId}&resource={resource}&state=oAuthSignIn&redirect_uri=";
            }
            if (responseToSend.authResponse.authResult && !String.IsNullOrEmpty(request.deviceId) &&
                        !String.IsNullOrEmpty(request.deviceNotificationId))
            {
                using (var clientDb = new Skilltron_ClientConnection(authenticatedUser.DBPointer))
                {
                    var userFromClientDB = clientDb.Users.FirstOrDefault(
                     user => user.User_Name == authenticatedUser.UserName);

                    if (userFromClientDB != null)
                    {
                        DBEntityHelper.RegisterDeviceDetailsForUser(clientDb, userFromClientDB.User_Id, request.deviceId, request.deviceNotificationId, request.deviceType);
                    }

                }
            }

            if (responseToSend.authResponse.authResult && loginRequest != null)
            {
                await AppHelpers.performPostAuthSuccess(responseToSend.authResponse, loginRequest, Request, impersonatedBy);
            }
            if (responseToSend.authResponse.authResult && (DBEntityHelper.isUserNameEncoded(responseToSend.authResponse.authenticatedUser.DBPointer) || DBEntityHelper.isColumnEncryptionEnabled(new Skilltron_ClientConnection(responseToSend.authResponse.authenticatedUser.DBPointer))))
            {
                responseToSend.authResponse.authenticatedUser.FirstName = AppHelpers.toTitleCase(responseToSend.authResponse.authenticatedUser.FirstName);
                responseToSend.authResponse.authenticatedUser.LastName = AppHelpers.toTitleCase(responseToSend.authResponse.authenticatedUser.LastName);
            }
            return responseToSend;
        }
    }
}
