using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Authentication.AuthManagers;

namespace WebApiService.DTOs.SSO
{
    public class SafeHttpStringParameterWrapper
    {
        public string stringParameter { get; set; }
    }
    public class SearchInput
    {
        public string userName { get; set; }
        public string searchQuery { get; set; }
    }
    public class UserRefAuthRequestModel : SafeHttpStringParameterWrapper
    {
        public bool isFromMobile { get; set; } = false;
        public string uniqueID { get; set; }
        public string referrer { get; set; }
        public string deviceId { get; set; }
        public string deviceType { get; set; }
        public string deviceNotificationId { get; set; }
        public AuthManagers authManager { get; set; } = AuthManagers.DISPRZ;
    }
}