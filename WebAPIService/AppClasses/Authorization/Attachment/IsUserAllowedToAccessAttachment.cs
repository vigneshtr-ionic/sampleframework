using DisprzCommonLibrary.Models.Enums;
using System;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;

namespace WebApiService.AppClasses.Authorization.Attachment
{
    public class IsUserAllowedToAccessAttachment : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            var attachmentId = Convert.ToInt32(actionContext.ActionArguments.First().Value);
            var contextId = AccessHelper.getAttachmentContextId(attachmentId);
            switch (AccessHelper.getAttachmentContext(attachmentId))
            {
                
                case (int)ContextTypes.ASSIGNMENT_QUESTION_RESPONSE:
                    if (!AccessHelper.isUserAllowedToAccessActivity(contextId,true,attachmentId))
                    {
                        actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                        {
                            Content = new StringContent("{ \"message\": \"User does not have access to the attachment.\" }", Encoding.UTF8, "application/json")
                        };
                        return;
                    }
                    break;
                case (int)ContextTypes.ASSIGNMENT_ATTACHMENT:
                case (int)ContextTypes.ASSIGNMENT_QUESTION:
                case (int)ContextTypes.ACTIVITY:
                    if (!AccessHelper.isUserAllowedToAccessActivity(contextId))
                    {
                        actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                        {
                            Content = new StringContent("{ \"message\": \"User does not have access to the Module of this activity.\" }", Encoding.UTF8, "application/json")
                        };
                        return;
                    }
                    break;
                case (int)ContextTypes.BUZZ:
                case (int)ContextTypes.BUZZ_COMMENT_ATTACHMENT:
                    
                    if (!AccessHelper.canUserViewBuzz(contextId))
                    {
                        actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                        {
                            Content = new StringContent("{ \"message\": \"User is not an audience for this Buzz.\" }", Encoding.UTF8, "application/json")
                        };
                        return;
                    }
                    break;
                case (int)ContextTypes.BATCH_ATTACHMENT:
                    if (!AccessHelper.canUserAccessModule(contextId))
                    {
                        actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                        {
                            Content = new StringContent("{ \"message\": \"User does not have access to this Module\" }", Encoding.UTF8, "application/json")
                        };
                        return;
                    }
                    break;
                default:
                    break;                    
            }
            base.OnActionExecuting(actionContext);
        }
    }
}