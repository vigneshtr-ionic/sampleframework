using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Constants;
using WebApiService.Controllers;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication
{
    public class ApiKeyInspector : AuthorizationFilterAttribute
    {
        public override void OnAuthorization(HttpActionContext actionContext)
        {
            if (!actionContext.Request.Headers.Contains(LearntronController.API_KEY_HEADER))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"HTTP Header " + LearntronController.API_KEY_HEADER + " is missing in Request.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }

            var headerValues = actionContext.Request.Headers.GetValues(LearntronController.API_KEY_HEADER);
            var headerValueList = headerValues as IList<string> ?? headerValues.ToList();
            var apiKey = headerValueList.First();

            if (String.IsNullOrEmpty(apiKey))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"HTTP Header " + LearntronController.API_KEY_HEADER + " should have a non-empty value.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }

            if (!ApiAccessModerator.isApiKeyValid(apiKey))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"Sorry, " + apiKey + " is not a valid API Key.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }

            actionContext.Request.Properties.Add(LearntronController.API_KEY, apiKey);
            var dbPointer = ApiAccessModerator.getDBPointerFromApiKeyOrToken(apiKey);
            HttpContext.Current.Response.Headers.Set(CustomHeaders.CLIENT_IDENTIFIER, dbPointer);
            /*using (var masterDb = new SkilltronMasterEntities())
            {
                // Lookup apiKey in SkilltronMaster DB
                var dbPointerForApiKey = (from apiKeyInformation in masterDb.API_Access_Keys
                                        where apiKeyInformation.Api_Key.Equals(apiKey)
                                        select apiKeyInformation.DB_Pointer).FirstOrDefault();

                // If it does not exist, throw 401 exception
                if (dbPointerForApiKey == null)
                {
                    actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                    {
                        Content = new StringContent("{ \"message\": \"Sorry, " + apiKey + " is not a valid API Key.\" }", Encoding.UTF8, "application/json")
                    };
                    return;
                }

                // Set dbPointerForApiKey on HttpRequestMessage, in order to share it with WebApi method (to avoid querying 
                // for this value again) there.
                actionContext.Request.Properties.Add(LearntronController.DB_POINTER_KEY, dbPointerForApiKey);
            }*/

        }
    }
}
