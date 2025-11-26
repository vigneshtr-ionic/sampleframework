using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Web;
using System.Web.Security;
using System.Web.SessionState;

namespace Skilltron
{
    public class Global : HttpApplication
    {

        protected void Application_Start(object sender, EventArgs e)
        {
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;

        }

        protected void Session_Start(object sender, EventArgs e)
        {

        }

        protected void Application_BeginRequest(object sender, EventArgs e)
        {
            /*  var url = new UriBuilder(Context.Request.Url);
             if (!Context.Request.IsSecureConnection)
             {
                 url.Scheme = "https";
                 url.Port = -1;
                 System.Web.HttpContext.Current.Response.Redirect(url.Uri.ToString());
             }*/
        }

        protected void Application_PreSendRequestHeaders()
        {
            /*Response.Headers.Remove("Server");
            Response.Headers.Remove("X-AspNet-Version");
            Response.Headers.Remove("X-AspNetMvc-Version");
            Response.AddHeader("Strict-Transport-Security", "max-age=31536000");
            if (!Request.Url.Host.Contains("talentpepz"))
            {
                Response.AddHeader("X-Frame-Options", "DENY");
            }*/

        }
        protected void Application_AuthenticateRequest(object sender, EventArgs e)
        {

        }

        protected void Application_Error(object sender, EventArgs e)
        {

        }

        protected void Session_End(object sender, EventArgs e)
        {

        }

        protected void Application_End(object sender, EventArgs e)
        {

        }
    }
}