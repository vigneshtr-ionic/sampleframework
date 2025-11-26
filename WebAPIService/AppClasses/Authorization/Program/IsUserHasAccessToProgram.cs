using System;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web.Http;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.AppClasses.Authorization.Program
{
    public class IsUserHasAccessToProgram : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {


            /*string actionName = actionContext.ActionDescriptor.ActionName;*/

            /*foreach (var parameter in actionContext.ActionArguments)
            {
                Debug.WriteLine(parameter);
            }*/
            if (!AccessHelper.isUserHasAccesstoProgram(Convert.ToInt32(actionContext.ActionArguments.First().Value)))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"User doesn't have access to program.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }
            base.OnActionExecuting(actionContext);
        }
    }

    public class CanUserCreateActivity : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            var user = AccessHelper.getSessionIdentity().User;
           /* if (user.isK12Segment() && !user.isTeacher())
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"Unauthorized action.\" }", Encoding.UTF8, "application/json")
                });
            }*/
            if (!user.isSkillMaster()) //!user.isK12Segment() && 
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"Unauthorized action.\" }", Encoding.UTF8, "application/json")
                });
            }
            base.OnActionExecuting(actionContext);
        }
    }
}