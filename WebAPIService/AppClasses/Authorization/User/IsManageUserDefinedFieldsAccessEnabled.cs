using Newtonsoft.Json;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;

namespace WebApiService.AppClasses.Authorization.User
{
    /// <summary>
    /// Checks if the user has manage user defined fields access
    /// </summary>
    public class IsManageUserDefinedFieldsAccessEnabled : ActionFilterAttribute
    {
        /// <summary>
        /// Checks if the user has manage user defined fields access
        /// </summary>
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            if (!AccessHelper.isManageUserDefinedFieldsAccessEnabled())
            {
                string errorCode = "ACCESS_DENIED_MANAGE_USER_DEFINED_FIELDS";
                var message = JsonConvert.SerializeObject(new { message = "User does not have manage user defined fields access" });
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