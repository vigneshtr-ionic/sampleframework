using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication.AuthManagers
{
    public class IPRestrictedAuthManager : IAuthManager
    {
        public AuthResponse doAuthenticate(LoginRequestModel authRequest)
        {
            AuthResponse response = new AuthResponse
            {
                //authFailureReasonCode = 0,
                authResult = false
            };
            if (string.IsNullOrEmpty(authRequest.clientIdentifier))
            {
                using (var masterDb = new SkilltronMasterEntities())
                {
                    masterDb.Database.Log = s => Debug.WriteLine(s);

                    var allUserswithSameName = (from userCollection in masterDb.User_Collection
                                                where
                                                    userCollection.User_Name.Equals(authRequest.UserName,
                                                        StringComparison.InvariantCultureIgnoreCase) /*&&
                                                      userCollection.Password.Equals(loginRequest.Password,
                                                          StringComparison.InvariantCulture)*/
                                                select new
                                                {
                                                    UserId = userCollection.User_Id,
                                                    userCollection.Password,
                                                    userCollection.Salt_String,
                                                    dbPointer = userCollection.DB_Pointer
                                                }).ToList();
                    var authenticatedUsers = allUserswithSameName.Where(u => u.UserId == -1).ToList(); // Just cloning an empty list

                    foreach (var user in allUserswithSameName)
                    {
                        var encryptedPassword = CryptoHelper.Encrypt(authRequest.Password, user.Salt_String);
                        if (encryptedPassword.Equals(user.Password))
                        {
                            authenticatedUsers.Add(user);
                        }
                    }
                    /*if (authenticatedUsers.Count == 0)
                    {
                        //response.authFailureReasonCode = (int)AuthFailureReasonCodes.INCORRECT_USER_CREDENTIALS;
                        // No users exists matching the credentials;
                    }
                    else if (authenticatedUsers.Count > 1)
                    {
                        //response.authFailureReasonCode = (int)AuthFailureReasonCodes.MULTIPLE_USERS_FOUND;
                        // More than one user with this credentials
                    }*/
                    if (authenticatedUsers.Count == 1)
                    {
                        var validatedUser = authenticatedUsers.First();
                        authRequest.clientIdentifier = validatedUser.dbPointer;
                    }
                }
            }
            if (string.IsNullOrEmpty(authRequest.clientIdentifier))
            {
                return response;
            }

            SecuritySetting securitySetting = null;
            using (var db = new Skilltron_ClientConnection(authRequest.clientIdentifier))
            {
                securitySetting = AppHelpers.getSecuritySetting(DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, db));
            }

            if (securitySetting != null && securitySetting.allowedIPsForReportDownloads.Count > 0)
            {
                var userIP = AppHelpers.GetClientIp(HttpContext.Current.Request);
                if (!NetworkUtils.isIPAllowedInRange(userIP, securitySetting.allowedIPsForReportDownloads))
                {
                    LogHelper.logInfo($"User tried logging in from {userIP} and restricted", null, authRequest.clientIdentifier);
                    response.authFailureReasonCode = (int)AuthFailureReasonCodes.IPADDESS_NOT_ALLOWED;
                    return response;
                }
            }
            return DBEntityHelper.validateUser(authRequest, response);
        }
    }
}