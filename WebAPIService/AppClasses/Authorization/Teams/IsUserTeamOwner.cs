using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;
using WebApiService.DbModels;
using WebApiService.DTOs.Teams;

namespace WebApiService.AppClasses.Authorization.Teams
{
    public class IsUserTeamOwner : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {

            int teamId = Convert.ToInt32(Convert.ToInt32(actionContext.ActionArguments.First().Value));
            if (!AccessHelper.isUserTeamOwner(teamId) && !AccessHelper.isTeamApplicableForContentAssignment(teamId))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"User is not the owner for this team.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }



            base.OnActionExecuting(actionContext);
        }
    }
}