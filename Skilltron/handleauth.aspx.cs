using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

namespace Skilltron
{
    public partial class handleauth : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            string samlRequest = HttpUtility.UrlEncode(Request.Form["SAMLRequest"]);
            string relay = HttpUtility.UrlEncode(Request.Form["RelayState"]);
            var urltoredirect =
                $"https://{Request.Url.Host}/handleauth.html?SAMLRequest={samlRequest}&RelayState={relay}";
            Response.Redirect(urltoredirect);

        }
    }
}