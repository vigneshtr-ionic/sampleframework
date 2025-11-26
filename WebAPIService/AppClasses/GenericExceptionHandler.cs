using System.Net.Http;
using System.Net;
using System.Text;
using System.Web;
using System.Web.Http.Filters;
using WebApiService.Models.UserSession;
using StackExchange.Redis;
using Newtonsoft.Json;
using System;
using WebApiService.AppClasses.Helpers;
using System.Web.Configuration;
using System.Configuration;

namespace WebApiService.AppClasses
{
    public class GenericExceptionHandler : ExceptionFilterAttribute
    {

        public override void OnException(HttpActionExecutedContext context)
        {
            if (context.Exception is RedisTimeoutException)
            {
                context.Response = new HttpResponseMessage(HttpStatusCode.ServiceUnavailable)
                {
                    Content = new StringContent("{ \"errorCode\": \"SERVICE_UNAVAILABLE\", \"message\": \"Service unavailable.\" }",
                        Encoding.UTF8, "application/json"),
                    Headers = { Server = { } }
                };
            }
            else
            {
                var requestUri = context.Request.RequestUri.ToString();
                var shouldSendErrorMessage = requestUri.Contains("localhost") || context.Request.RequestUri.ToString().Contains("qawaf");
                string correlationId = Guid.NewGuid().ToString();
                LogHelper.logUnHandledError(context.Exception.Message, context.Exception, new
                {
                    correlationId,
                    requestUri,
                    ErrorMessage = context.Exception.Message,
                    stacktrace = context.Exception.StackTrace
                });
                var responseObject = new
                {
                    errorCode = "INTERNAL_SERVER_ERROR",
                    message = shouldSendErrorMessage ? context.Exception.Message : "Some Error Occured",
                    correlationId,
                    stacktrace = shouldSendErrorMessage ? context.Exception.StackTrace : "Some Error Occured",
                };

                context.Response = new HttpResponseMessage(HttpStatusCode.InternalServerError)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(responseObject), Encoding.UTF8, "applicatiion/json"),
                    Headers = { Server = { } }
                };
            }
        }
    }
}