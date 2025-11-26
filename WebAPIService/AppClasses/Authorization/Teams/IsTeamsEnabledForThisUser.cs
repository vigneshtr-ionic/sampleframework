using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;
using Newtonsoft.Json;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
namespace WebApiService.AppClasses.Authorization.Teams
{
    /// <summary>
    /// Checks if Teams is Enabled for this user
    /// </summary>
    public class IsTeamsEnabledForThisUser : ActionFilterAttribute
    {
        /// <summary>
        /// Checks if Teams is Enabled for this user
        /// </summary>
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            if (!AccessHelper.isManageTeamsAccessEnabled())
            {
                string errorCode = "ACCESS_DENIED_MANAGE_TEAMS";
                var message = JsonConvert.SerializeObject(new { message = "User does not have manage teams access" });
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