using System.Net;
using System.Net.Http;
using System.Text;
using System.Web.Http.Controllers;
using System.Web.Http.Filters;
using DisprzCommonLibrary.Models;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;

namespace WebApiService.AppClasses.Authorization.Buzz
{
    public class IsBuzzEnabledForClient : ActionFilterAttribute
    {
        public override void OnActionExecuting(HttpActionContext actionContext)
        {
            var dbPointer = AccessHelper.getSessionIdentity().User.dbPointer;
            string entitlementSetting = "";
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                entitlementSetting = DBEntityHelper
                    .getApplicationSetting((int)ApplicationSettingTypes.CLIENT_ENTITLEMENTS, db).Setting_Value;
            }
            var clientEntitlement = JsonConvert.DeserializeObject<ClientEntitlements>(entitlementSetting);
            if (!clientEntitlement.AppEntitlements.BuzzEnabled && !clientEntitlement.WebEntitlements.IsBuzzEnabled)
            {
                actionContext.Response = new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent("{ \"message\": \"Buzz is not enabled for the customer.\" }", Encoding.UTF8, "application/json")
                };
                return;
            }

            base.OnActionExecuting(actionContext);
        }
    }
}