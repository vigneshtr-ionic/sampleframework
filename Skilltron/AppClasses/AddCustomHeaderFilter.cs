using System;
using System.Net;
using System.Web;

namespace Skilltron.AppClasses
{
    public class AddCustomHeaderFilter : IHttpModule
    {
        public void Init(HttpApplication context)
        {
            context.PreRequestHandlerExecute += Context_PreRequestHandlerExecute;
            context.PreSendRequestHeaders += OnPreSendRequestHeaders;
        }

        private void Context_PreRequestHandlerExecute(object sender, EventArgs e)
        {
            if (HttpContext.Current.Request.HttpMethod.Equals("trace", StringComparison.InvariantCultureIgnoreCase))
            {
                HttpContext context = HttpContext.Current;
                context.Response.StatusCode = (int)HttpStatusCode.MethodNotAllowed;
                context.Response.End();
            }
        }

        void OnPreSendRequestHeaders(object sender, EventArgs e)
        {
            if (!HttpContext.Current.Request.Url.ToString().ToLowerInvariant().Contains("elearnhub.navigatetax.pwc.co.in"))
            {
                HttpContext.Current.Response.Headers.Add("X-FRAME-OPTIONS", "DENY");
            }

            DateTime expiryDate = DateTime.Today;
            string url = HttpContext.Current.Request.Url.AbsoluteUri;
            //Max Age and Expiry has to be set based on the resource we serve. Our html page should be cached for 4 hours and all other scripts will be shared for 90 days. 
            //Since the javascript file hashing changes on each build even if cache it for longer period it will not create an problem.
            if (url.IndexOf(".html", StringComparison.InvariantCultureIgnoreCase) != -1)
            {
                HttpContext.Current.Response.AddHeader("cache-control", "no-store");

            }
            else if (url.IndexOf("output", StringComparison.InvariantCultureIgnoreCase) != -1 || url.IndexOf(".ttf", StringComparison.InvariantCultureIgnoreCase) != -1)
            {
                string maxAge = "";
                expiryDate = expiryDate.AddDays(90);
                maxAge = getMaxAge(false);
                HttpContext.Current.Response.AddHeader("cache-control", $"max-age={maxAge}");

            }
            HttpContext.Current.Response.AddHeader("Expires", expiryDate.ToLongDateString());
            HttpContext.Current.Response.Headers.Remove("Allow");
            HttpContext.Current.Response.Headers.Add("Allow", "GET, HEAD"); //Only Get and Head is required as the web layer doesn't require an options method.
            HttpContext.Current.Response.Headers.Remove("Server");
            HttpContext.Current.Response.Headers.Remove("X-AspNet-Version");
            HttpContext.Current.Response.Headers.Remove("X-AspNetMvc-Version");
            HttpContext.Current.Response.AddHeader("Strict-Transport-Security", "max-age=31536000");
            HttpContext.Current.Response.AddHeader("Referrer-Policy", "strict-origin-when-cross-origin");
        }
        public void Dispose()
        {

        }

        private string getMaxAge(bool isHtmlPage)
        {
            string maxAge = new TimeSpan(7, 0, 0, 0).TotalMilliseconds.ToString();
            return isHtmlPage ? maxAge = new TimeSpan(0, 4, 0, 0).TotalMilliseconds.ToString() : new TimeSpan(90, 0, 0, 0).TotalMilliseconds.ToString();
        }
    }
}