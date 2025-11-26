using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Web;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.AppClasses
{
    public class AddCustomHeaderFilter : IHttpModule
    {
        public void Init(HttpApplication context)
        {
            context.PreSendRequestHeaders += OnPreSendRequestHeaders;
        }
        void OnPreSendRequestHeaders(object sender, EventArgs e)
        {
            var currContext = HttpContext.Current;
            if (currContext == null)
            {
                //HTTP Post will not have current context. Need to take from sender.
                Type myType = sender.GetType();
                IList<PropertyInfo> props = new List<PropertyInfo>(myType.GetProperties());

                foreach (PropertyInfo prop in props)
                {
                    currContext = (HttpContext)prop.GetValue(sender, null);
                    //Alway the first property would be current context
                    break;
                }
            }

            if (currContext == null)
            {
                return;
            }
            if (currContext.Request.Headers.AllKeys.ToList().FindIndex(x=> x.Equals("origin",StringComparison.InvariantCultureIgnoreCase))!=-1)
            {
                var origin = currContext.Request.Headers.GetValues("origin").FirstOrDefault();
                if (!string.IsNullOrEmpty(origin))
                {
                    currContext.Response.Headers.Remove("Access-Control-Allow-Origin");
                    origin = AppHelpers.checkandGetAllowedOrigin(origin);
                    currContext.Response.AddHeader("Access-Control-Allow-Origin", origin);
                }
                if (currContext.Request.Headers.AllKeys.ToList().FindIndex(x => x.Equals("Access-Control-Request-Headers", StringComparison.InvariantCultureIgnoreCase)) != -1)
                {
                    string requestedHeaders = HttpContext.Current.Request.Headers["Access-Control-Request-Headers"];
                    if (requestedHeaders != null)
                    {
                        HttpContext.Current.Response.AddHeader("Access-Control-Allow-Headers", requestedHeaders);
                    }
                }
            }
            if (!currContext.Request.Url.ToString().ToLowerInvariant().Contains("talentpepz"))
            {
                currContext.Response.Headers.Add("X-FRAME-OPTIONS", "DENY");

            }
            currContext.Response.Headers.Remove("Server");
            currContext.Response.Headers.Remove("X-AspNet-Version");
            currContext.Response.Headers.Remove("X-AspNetMvc-Version");
            currContext.Response.AddHeader("Strict-Transport-Security", "max-age=31536000");
            currContext.Response.Headers.Remove("Access-Control-Allow-Credentials");
            currContext.Response.AddHeader("Access-Control-Allow-Credentials", "true");

        }
        public void Dispose()
        {

        }
    }
}