using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Web;
using Microsoft.Ajax.Utilities;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.Models.UserSession;
using WebApiService.AppClasses.SMS;
using WebApiService.DTOs.SMS;
using System.Configuration;
using System.Reflection;
using WebApiService.AppClasses.Extensions;
using DisprzCommonLibrary.Models.Enums;
using System.Threading.Tasks;

namespace WebApiService.AppClasses.Authentication
{
    public class ForgotPasswordManager
    {
        public async Task<ForgotPasswordResponse> sendPasswordToUser(ForgotPasswordModel request)
        {
            ForgotPasswordResponse response = new ForgotPasswordResponse();
            string userName = request.userName;
            string userNameEncoded = request.userName.ToLower().Encode();
            string email = request.email;
            if (string.IsNullOrEmpty(userName) && string.IsNullOrEmpty(email))
            {
                //response.failureCode = (int)AuthFailureReasonCodes.INCORRECT_USERNAME_OR_EMAIL;
                return response;
            }
            int userId = 0;
            string clientIdentifier = request.clientIdentifier;
            if (string.IsNullOrEmpty(clientIdentifier))
            {
                using (var masterDb = new SkilltronMasterEntities())
                {
                    masterDb.Database.Log = s => Debug.WriteLine(s);
                    var users = (from userCollection in masterDb.User_Collection
                                 where !string.IsNullOrEmpty(userName) ? (userCollection.User_Name.Equals(userName, StringComparison.InvariantCultureIgnoreCase) || userCollection.User_Name.Equals(userNameEncoded, StringComparison.InvariantCultureIgnoreCase)) : userCollection.Email.Equals(email, StringComparison.InvariantCultureIgnoreCase)
                                 select new
                                 {
                                     userId = userCollection.User_Id,
                                     userName = userCollection.User_Name,
                                     password = userCollection.Password,
                                     dbPointer = userCollection.DB_Pointer,
                                     email = userCollection.Email
                                 }).ToList();
                    /*if (users.Count == 0)
                    {
                        response.failureCode = (int)AuthFailureReasonCodes.INCORRECT_USERNAME_OR_EMAIL;
                        // No users exists matching the credentials;
                    }*/
                    if (users.Count != 1)
                    {
                        return response;

                    }
                    /*else if (users.Count > 1)
                    {
                        response.failureCode = (int)AuthFailureReasonCodes.MULTIPLE_USERS_FOUND;
                        // More than one user with this credentials
                    }
                    else
                    {*/
                    var user = users.First();
                    userId = user.userId;
                    clientIdentifier = user.dbPointer;

                }
            }
            // If clientIdentifier is not assigned a value by now, something is not right, and authReason would haev been set.
            // Just return the response as-is.
            if (string.IsNullOrEmpty(clientIdentifier))
            {
                return response;
            }

            // Proceed to lookup user in CLient-Db, now that clientIdentifier will be set by above code-flow
            using (var clientDb = new Skilltron_ClientConnection(clientIdentifier))
            {
                var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(clientIdentifier);
                if (isUserNameEncoded)
                {
                    userName = userNameEncoded;
                }
                clientDb.Database.Log = s => Debug.WriteLine(s); 
                var userQuery = (from users in clientDb.Users
                                 select new ForgotUserDetail
                                 {
                                     userId = users.User_Id,
                                     userName = users.User_Name,
                                     password = users.Password,
                                     email = users.Email,
                                     firstName = users.First_Name,
                                     lastName = users.Last_Name,
                                     status = users.User_Status,
                                     mobileNumber = users.Mobile_Number,
                                     dbPointer = users.Organization_Identifier,
                                     userPreferredLanguage = users.User_Preferred_Language
                                        });
                //userQuery = userQuery.Where(
                //    user => !string.IsNullOrEmpty(userName) ? user.userName.Equals(userName, StringComparison.InvariantCultureIgnoreCase) : user.email.Equals(email, StringComparison.InvariantCultureIgnoreCase));


                if (!string.IsNullOrEmpty(userName))
                {
                    userQuery = userQuery.Where(user=> user.userName.Equals(userName, StringComparison.InvariantCultureIgnoreCase));
                }
                else
                {
                    userQuery = userQuery.Where(user => user.email.Equals(email, StringComparison.InvariantCultureIgnoreCase));

                }
                 var userFromClientDB = userQuery.FirstOrDefault();
                if (userFromClientDB == null || userFromClientDB.status == (int)UserStatus.GUEST || userFromClientDB.status == (int)UserStatus.INACTIVE) // User not available in client db;
                {
                    return response;
                }
                if(isUserNameEncoded)
                {
                    userFromClientDB.userName = userFromClientDB.userName.Decode();
                }

                var twoFactorConfig = AppHelpers.getMFAConfiguration(clientIdentifier);
                if (twoFactorConfig.forgotPasswordFlow.enabled)
                {
                    response.intermediateToken =
                        CryptoHelper.Encrypt(new AdditionalAuthAccessToken
                        {
                            dbPointer = clientIdentifier,
                            userId = userFromClientDB.userId,
                            currLanguage = "en",//This is not used so hardcoding the value
                            uniqueId = request.userName //using the username here as we may need to send the userName in forgotusername
                        });
                    response.availableAdditionalAuthSteps = twoFactorConfig.forgotPasswordFlow.availableAdditionalAuthSteps;
                    return response;
                }

                AccessToken accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    referrer = HttpContext.Current.Request.Headers["Referer"],
                    expiry = 5,
                    dbPointer = clientIdentifier,
                    userId = userFromClientDB.userId,
                    region = ConfigurationManager.AppSettings["DeploymentRegion"]
                };
                var accessTokenString = CryptoHelper.Encrypt(accessToken);

                await AppHelpers.sendForgotPasswordDetailsAsync(clientDb, userFromClientDB, string.IsNullOrEmpty(request.userName), accessTokenString);



                return response;

            }
        }


    }
}