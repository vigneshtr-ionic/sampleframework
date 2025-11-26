using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using System;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;
using WebApiService.App_Start;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.Models.UserSession;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.ApplicationInsights.Extensibility;
using Microsoft.ApplicationInsights;
using Microsoft.ApplicationInsights.DataContracts;
using Microsoft.IdentityModel.Abstractions;
using WebApiService.Controllers.Common;
using WebApiService.Controllers;
using System.Data.Entity;

namespace WebApiService.AppClasses.Authentication
{
    public class SkilltronAuthFilter : AuthorizationFilterAttribute
    {
        private readonly IDisprzMemoryCache _disprzMemoryCache = UnityConfig.GetService<IDisprzMemoryCache>();

        public override void OnAuthorization(HttpActionContext actionContext)
        {

            string accessTokenString = AccessHelper.getAccessTokenString(HttpContext.Current.Request);
            if (string.IsNullOrEmpty(accessTokenString))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"USER_TOKEN_MISSING\", \"message\": \"User SessionIdentifier token is missing.\" }",
                        Encoding.UTF8, "application/json")
                };
                return;
            }

            var accessToken = CryptoHelper.Decrpt<AccessToken>(accessTokenString);
            if (accessToken == null)
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"USER_TOKEN_INVALID\", \"message\": \"User's SessionIdentifier token is invalid.\" }",
                        Encoding.UTF8, "application/json")
                };
                return;
            }
            //declaring this here since this might be set to null when there is error in retreriving 
            UserSessionIdentity sessionIdentity = null;

            try
            {

                sessionIdentity = AccessHelper.getSessionIdentity();

                if (accessToken.isSystemLogin)
                {
                    //We need to create a redis session as skilltronapi depends on it.
                    if (sessionIdentity == null)
                    {
                        MinimalisticUser user;
                        using (var db = new Skilltron_ClientConnection(accessToken.dbPointer))
                        {
                            user = DBEntityHelper.getLoggedInUser(accessToken.userId, db);
                        }

                        sessionIdentity = new UserSessionIdentity
                        {
                            User = user

                        };
                        new AuthRepository().createUserIdentity(accessToken.uniqueId, sessionIdentity);
                    }

                    //This token is generated internally, we can go ahead ignoring the below checks
                    return;
                }
            }
            catch (TimeoutException timeoutException)
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.ServiceUnavailable)
                {
                    Content = new StringContent("{ \"errorCode\": \"SERVICE_UNAVAILABLE\", \"message\": \"Service unavailable.\" }",
                        Encoding.UTF8, "application/json"),
                    Headers = { Server = { } }
                };
                return;
            }
            catch (Exception ex)
            {
                throw ex;
            }
            if (sessionIdentity == null)
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"USER_TOKEN_INVALID\", \"message\": \"Invalid session identifer.\" }",
                        Encoding.UTF8, "application/json"),
                    Headers = { Server = { } }
                };
                return;
            }

            bool isFromDevice = AppHelpers.isAPICallFromDevice(actionContext.Request);

            /*if (origin == null && !isFromDevice)
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"Invalid Request\" }", Encoding.UTF8, "application/json")
                };
                return;
            }*/
            string originString = AppHelpers.getOrigin(actionContext.Request);
            if (isFromDevice)
            {
                accessToken.referrer = "";
            }

            //If the web and API are both on same origin the origin header will be empty
            var requestHost = actionContext.Request.RequestUri.Host;
            string referrerHost = "";
            var referrerHeader = HttpContext.Current.Request.Headers["Referer"];
            if (!string.IsNullOrEmpty(referrerHeader))
            {
                referrerHost = new Uri(referrerHeader).Host;
            }
            if (string.IsNullOrEmpty(originString) && !isFromDevice && !requestHost.Equals(referrerHost, StringComparison.InvariantCultureIgnoreCase))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"INVALID_ORIGIN\", \"message\": \"Invalid Origin Found\" }",
                        Encoding.UTF8, "application/json")
                };
                return;
            }

            if (!string.IsNullOrEmpty(referrerHeader) && !isFromDevice && referrerHeader.Split(',').Length > 1)
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"INVALID_Referrer\", \"message\": \"Multiple Referrer Found\" }",
                        Encoding.UTF8, "application/json")
                };
                return;
            }
            if (AppHelpers.isMultipleOriginFound(originString, isFromDevice))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"INVALID_ORIGIN\", \"message\": \"Multiple Origin Found\" }",
                        Encoding.UTF8, "application/json")
                };
                return;
            }
            var sid = AccessHelper.getSidfromHeader(HttpContext.Current.Request);

            if (!string.IsNullOrEmpty(sid))
            {
                var currentSid = CryptoHelper.Encrypt($"{accessToken.userId}~{accessToken.dbPointer.ToLowerInvariant()}", "");
                if (sid != currentSid)
                {

                    actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                    {
                        Content = new StringContent("{ \"errorCode\": \"USER_TOKEN_INVALID\", \"message\": \"User's SID token is invalid.\" }",
                            Encoding.UTF8, "application/json")
                    };
                    return;
                }
            }

            var requestMethod = actionContext.Request.Method;
            //Commenting to make saml work ///TODO handle later
            if (!isFromDevice && requestMethod == HttpMethod.Post && !isOriginHostAllowed(originString, accessToken))
            {

                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"USER_TOKEN_INVALID\", \"message\": \"User's SessionIdentifier token is invalid.\" }",
                        Encoding.UTF8, "application/json")
                };
                return;
            }

            //This code has to be uncommented once we build the renewal workflow
            /*var expiryTime = accessToken.generatedOn.AddMinutes(accessToken.expiry);
            if (expiryTime < DateTime.UtcNow)
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"User's Session Expired.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }*/

            Skilltron_ClientConnection Db = null;
            if (actionContext.ControllerContext.Controller is AppApiController controller)
            {
                Db = controller.GetDbConnection();
            }
            else
            {
                Db = new Skilltron_ClientConnection(accessToken.dbPointer);
            }
            var currentUser = GetUser(Db, sessionIdentity);
            if (currentUser == null || currentUser.User_Status == (int)UserStatus.INACTIVE)
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"ACTION_UNAUTHORIZED\", \"message\": \"Unauthorized action.\" }", Encoding.UTF8,
                        "application/json")
                };
                return;
            }
            var history = GetPasswordHistory(Db, sessionIdentity);
            if (history != null && history.Updated_On > sessionIdentity.lastActive)
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"ACTION_PROFILE_UPDATE\", \"message\": \"Your profile information has been updated. Please login again to continue\" }", Encoding.UTF8,
                        "application/json")
                };
                return;
            }
            if (accessToken.expiry > 0)
            {
                if (!isSessionActive(sessionIdentity.lastActive, accessToken.expiry))
                {
                    actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                    {
                        Content = new StringContent("{ \"errorCode\": \"USER_TOKEN_EXPIRED\", \"message\": \"User's Session Expired.\" }", Encoding.UTF8,
                            "application/json")
                    };
                    return;
                }
                string controllerName = actionContext.ControllerContext.ControllerDescriptor.ControllerName;

                if (!controllerName.Equals("system", StringComparison.InvariantCultureIgnoreCase) && accessToken.impersonatedBy == 0)
                {
                    sessionIdentity.lastActive = DateTime.UtcNow;
                    if ((DateTime.UtcNow - sessionIdentity.lastUserSessionsUpdated).TotalMinutes >= Convert.ToInt32(CustomConfigurationProvider.AppSettings("UserSessionDbUpdateInterval")))
                    {
                        SessionUpdateRequest sessionUpdate = new SessionUpdateRequest()
                        {
                            isLoggedOut = false
                        };
                        sessionIdentity.lastUserSessionsUpdated = DateTime.UtcNow;
                        DBEntityHelper.updateUserSession(sessionUpdate, UnityConfig.GetService<IDapperHelper>(), false);
                    }
                    if ((DateTime.UtcNow - sessionIdentity.lastRedisStoreUpdate).TotalMinutes >= Convert.ToInt32(CustomConfigurationProvider.AppSettings("UserSessionRedisUpdateInterval")))
                    {
                        var authRepo = new AuthRepository();
                        var userSessionIdentifier = $"{accessToken.uniqueId}-{accessToken.userId}-{accessToken.dbPointer}";
                        sessionIdentity.lastRedisStoreUpdate = DateTime.UtcNow;
                        authRepo.updateUserProfileFromUserSessionIdentity(sessionIdentity, userSessionIdentifier);
                    }
                }
            }
        }
        private Users GetUser(Skilltron_ClientConnection db, UserSessionIdentity sessionIdentity)
        {
            return db.Users.Find(sessionIdentity.User.UserId);
        }
        private User_Password_History GetPasswordHistory(Skilltron_ClientConnection db, UserSessionIdentity sessionIdentity)
        {
            return db.User_Password_History.OrderByDescending(u => u.Updated_On).FirstOrDefault(f => f.User_Id == sessionIdentity.User.UserId);
        }
        private bool isOriginHostAllowed(string origin, AccessToken accessToken)
        {
            //Sometimes mobile app creates an access token with origin as null
            if (string.IsNullOrEmpty(accessToken.origin))
            {
                return true;
            }
            if (accessToken.origin.Equals(origin, StringComparison.InvariantCultureIgnoreCase))
            {
                return true;
            }
            var host = new Uri(origin).Host;
            var requestHost = AppHelpers.GetBaseDomain(host); // this will return the top level domain for any subdomain
            return requestHost.Equals("disprz.com", StringComparison.InvariantCultureIgnoreCase);
        }
        private bool isSessionActive(DateTime lastActiveTime, int expiry)
        {
            return lastActiveTime.AddMinutes(expiry) > DateTime.UtcNow;
        }
    }
}