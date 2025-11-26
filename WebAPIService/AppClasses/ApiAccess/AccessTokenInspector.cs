using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web;
using System.Web.Http;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Constants;
using WebApiService.Controllers;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication
{
    public class AccessTokenInspector : AuthorizationFilterAttribute
    {
        public override void OnAuthorization(HttpActionContext actionContext)
        {
            if (!actionContext.Request.Headers.Contains(LearntronController.API_TOKEN_HEADER))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"HTTP Header " + LearntronController.API_TOKEN_HEADER + " is missing in Request.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }

            var headerValues = actionContext.Request.Headers.GetValues(LearntronController.API_TOKEN_HEADER);
            var headerValueList = headerValues as IList<string> ?? headerValues.ToList();
            var apiAccessToken = headerValueList.First();

            if (String.IsNullOrEmpty(apiAccessToken))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"HTTP Header " + LearntronController.API_TOKEN_HEADER + " should have a non-empty value.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }

            if (!ApiAccessModerator.isApiAccessTokenValid(apiAccessToken))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"Sorry, " + apiAccessToken + " is not a valid API Access Token.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }

            var dbPointer = ApiAccessModerator.getDBPointerFromApiKeyOrToken(apiAccessToken);
            if (!isCustomerActive(dbPointer))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"Sorry, " + apiAccessToken + " is not a valid API Access Token.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }
            HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, dbPointer);
            actionContext.Request.Properties.Add(LearntronController.API_TOKEN, apiAccessToken);
        }

        private bool isCustomerActive(string dbPointer)
        {
            string clientNames = "";
            try
            {
                using (var webClient = new WebClient())
                {
                    clientNames = webClient.DownloadString(
                        "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/DevOps/InActiveCustomers.txt");
                }
            }
            catch (Exception)
            {
                //Do Nothing
            }

            if (string.IsNullOrEmpty(clientNames))
            {
                return true;
            }

            var inactiveClients = clientNames.Split(',').ToList();
            if (inactiveClients.Contains(dbPointer.ToLowerInvariant()))
            {
                return false;
            }
            return true;
        }

    }
}
