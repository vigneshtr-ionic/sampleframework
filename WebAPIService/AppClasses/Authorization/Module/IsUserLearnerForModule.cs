using System;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;

namespace WebApiService.AppClasses.Authorization.Module
{
    public class IsValidUserForModule : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            if (!AccessHelper.canUserAccessModule(Convert.ToInt32(actionContext.ActionArguments.First().Value)))

            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"User is not a Learner for this skill.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }
            base.OnActionExecuting(actionContext);
        }
    }
}