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

namespace WebApiService.AppClasses.Authorization.User
{
    public class DoesUserHasTrainerContext : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            var user = AccessHelper.getSessionIdentity().User;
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

    public class DoesUserHasTrainerOrAdminContext : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            var sessionIdentity = AccessHelper.getSessionIdentity();
            if (sessionIdentity == null)
            {
                return;
            }
            var user = sessionIdentity.User;
            if (!user.isSkillMaster() && !AccessHelper.doesUserHasAdminRights()) //!user.isK12Segment() && 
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