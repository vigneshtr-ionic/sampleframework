using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;
using WebApiService.AppClasses.Enums;

namespace WebApiService.AppClasses.Authorization.Skill
{
    public class IsUserMappedforSkill : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            if (!AccessHelper.isUserAllowedtoAccessSkill(Convert.ToInt32(actionContext.ActionArguments["skillId"]),Convert.ToInt32(actionContext.ActionArguments["userContext"])))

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