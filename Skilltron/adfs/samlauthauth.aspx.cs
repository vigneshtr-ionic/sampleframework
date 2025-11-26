using System;
using System.Linq;
using System.Web.UI;
using ComponentSpace.SAML2;
using ComponentSpace.SAML2.Assertions;

namespace Skilltron.adfs
{
    public partial class samlauthauth : Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            bool isInResponseTo;
            string partnerIdP;
            string authnContext;
            string userName;
            SAMLAttribute[] attributes;
            string relayState;
            try
            {

                SAMLServiceProvider.ReceiveSSO(
                    Request,
                    out isInResponseTo,
                    out partnerIdP,
                    out authnContext,
                    out userName,
                    out attributes,
                    out relayState);
            }
            catch (Exception ex)
            {
                Response.Write($"{ex.Message} - Please contact Administrator");
                return;
            }

            if (string.IsNullOrEmpty(userName))
            {
                Response.Write($"Not able to perform Single Signon - Please contact administrator");
                return;
            }

        }
    }
}