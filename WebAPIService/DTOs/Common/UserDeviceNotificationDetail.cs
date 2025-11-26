using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class UserDeviceNotificationDetail
    {
        public string DeviceNotificationIdentifier { get; set; }
        public string DeviceType { get; set; }
        public int UserId { get; set; }
    }
}