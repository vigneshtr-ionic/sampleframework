using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;

namespace WebApiService.AppClasses.Authorization.User
{
    /// <summary>
    /// Checks if the user has create or edit access
    /// </summary>
    public class IsCreateOrEditUserAccessEnabled : ActionFilterAttribute
    {
        /// <summary>
        /// Checks if the user has create or edit access
        /// </summary>
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            if (!AccessHelper.isCreateUserAccessEnabled() && !AccessHelper.isEditUserAccessEnabled())
            {
                string errorCode = "ACCESS_DENIED_CREATE_OR_EDIT_USER";
                var message = JsonConvert.SerializeObject(new { message = "User does not have delete access" });
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Forbidden)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message, errorCode }), Encoding.UTF8, "application/json")
                };
                return;
            }
            base.OnActionExecuting(actionContext);
        }
    }
}