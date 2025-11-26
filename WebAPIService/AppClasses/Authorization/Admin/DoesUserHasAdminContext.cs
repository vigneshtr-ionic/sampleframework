using System.Net;
using System.Net.Http;
using System.Text;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;

namespace WebApiService.AppClasses.Authorization.Admin
{
    public class DoesUserHasAdminContext : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            if (!AccessHelper.doesUserHasAdminRights())
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"User doesn't have access to Admin Screens.\" }",
                        Encoding.UTF8, "application/json")
                };
                return;
            }

            base.OnActionExecuting(actionContext);
        }
    }
    public class IsUserSuperAdmin : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            if (!AccessHelper.isUserSuperAdmin())
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"User doesn't have access to Admin Screens.\" }",
                        Encoding.UTF8, "application/json")
                };
                return;
            }

            base.OnActionExecuting(actionContext);
        }
    }
}