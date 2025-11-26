using System;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;
using WebApiService.AppClasses.Enums;

namespace WebApiService.AppClasses.Authorization.Skill
{
    public class IsUserSkillMasterforSkill : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            if (!AccessHelper.isUserAllowedtoAccessSkill(Convert.ToInt32(actionContext.ActionArguments.First().Value), (int)SkillEngagementTypes.SKILLMASTER))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"User is not a skill master for this skill.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }
            base.OnActionExecuting(actionContext);
        }
    }
}