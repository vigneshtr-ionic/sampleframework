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
using WebApiService.AppClasses.Enums;

namespace WebApiService.AppClasses.Authorization.Activity
{
    public class IsUserAllowedtoViewActivity : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            bool isHostedModule = Convert.ToBoolean(actionContext.Request.GetQueryString("isHostedModule", "false")); 
            if (!AccessHelper.isUserAllowedToAccessActivity(Convert.ToInt32(actionContext.ActionArguments.First().Value), false, 0, isHostedModule))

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