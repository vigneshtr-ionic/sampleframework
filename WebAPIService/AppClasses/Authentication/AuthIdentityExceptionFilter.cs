using System.Net;
using System.Net.Http;
using System.Text;
using System.Web.Http.Filters;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Authentication
{
    public class AuthIdentityExceptionFilter : ExceptionFilterAttribute
    {
        public override void OnException(HttpActionExecutedContext context)
        {
            if (context.Exception is AuthIdentityException)
            {
                context.Response = new HttpResponseMessage(HttpStatusCode.InternalServerError)
                                   {
                                       Content = new StringContent("{ \"message\": \"Exception in Auth Identity handling.\", \"exceptionDetails\": \"" + context.Exception.Message + "\" }", Encoding.UTF8, "application/json")                                       
                                   };
            }
        }
    }
}