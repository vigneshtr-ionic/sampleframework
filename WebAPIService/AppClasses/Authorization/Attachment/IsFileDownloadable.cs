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

namespace WebApiService.AppClasses.Authorization.Attachment
{
    public class IsFileDownloadable : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            var attachmentId = Convert.ToInt32(actionContext.ActionArguments.First().Value);
            bool isSkyDive = Convert.ToBoolean(actionContext.Request.GetQueryString("isSkyDive", "false"));
            if (!AccessHelper.isAttachmentDownloadable(attachmentId, isSkyDive))
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"The attatchment cannot be downloaded.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }
            base.OnActionExecuting(actionContext);
        }
    }
}