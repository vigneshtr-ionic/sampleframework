using System.Net.Http;
using System.Net;
using System.Text;
using System.Web.Http.Controllers;
using System.Web.Http;
using System.Web.Http.Filters;

namespace WebApiService.AppClasses.Authorization.User
{
    /// <summary>
    /// Auth filter to check if the user has access to view other user details
    /// </summary>
    public class CanUserAccessOtherUserDetails : ActionFilterAttribute
    {
        /// <summary>
        /// Action to be invoked
        /// </summary>
        /// <param name="actionContext"></param>
        /// <exception cref="HttpResponseException"></exception>
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            if (!AccessHelper.canUserAccessOtherUserDetails())
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"UNAUTHORIZED_ACTION\", \"message\": \"User doesn't have access to view other user details.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }
            base.OnActionExecuting(actionContext);
        }
    }
}