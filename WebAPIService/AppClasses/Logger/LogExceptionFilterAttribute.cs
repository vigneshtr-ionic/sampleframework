using System.Collections.Generic;
using System.Linq;
using System.Web.Http.Filters;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.AppClasses.Logger
{
    public class LogExceptionFilterAttribute : ExceptionFilterAttribute
    {
        public override void OnException(HttpActionExecutedContext context)
        {
            IEnumerable<string> headerValues;
            context.Request.Headers.TryGetValues("Access-Token", out headerValues);
            string dbPointer = "";
            var headerValue = headerValues?.FirstOrDefault();
            if (headerValue != null)
            {
                var accesToken = CryptoHelper.Decrpt<AccessToken>(headerValue);
                if (accesToken != null)
                {
                    dbPointer = accesToken.dbPointer;
                }
            }

            LogHelper.logError("", context.Exception, null, dbPointer);
        }
    }
}