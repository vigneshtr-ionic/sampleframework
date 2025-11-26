using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;

namespace WebApiService.AppClasses.Authorization.Buzz
{
    public class CanUserDeleteBuzzPost : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            var buzzPostId = 0;
            if (actionContext.ActionArguments.ContainsKey("buzzPostId"))
            {
                buzzPostId = Convert.ToInt32(actionContext.ActionArguments["buzzPostId"]);
            }
            else if (actionContext.ActionArguments.ContainsKey("buzzPostAttachmentId"))
            {
                buzzPostId = AccessHelper.getBuzzAttachmentContextId(Convert.ToInt32(actionContext.ActionArguments["buzzPostAttachmentId"]));
            }
            if (!AccessHelper.canUserDeleteBuzzPost(buzzPostId))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"errorCode\": \"BUZZ_DELETE_UNAUTHORIZED\", \"message\": \"This buzz delete request is not authorized.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }
            base.OnActionExecuting(actionContext);
        }
    }
}