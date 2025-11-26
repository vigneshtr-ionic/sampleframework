using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Admin.UserDeviceManagement
{
    public class RestrictedDevice
    {
        public int userId { get; set; }
        public int deviceRestrictionId { get; set; }
        public string deviceId { get; set; }
        public string deviceType { get; set; }
        public string userAgent { get; set; }
        public DateTime updateOn { get; set; }
    }

    public class UserDeviceConfiguration
    {
        public int userId { get; set; }
        public List<RestrictedDevice> restrictedDevices { get; set; }
        public string userName { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string email { get; set; }
        public string userFullName { get; set; }
        public UserDeviceConfiguration()
        {
            restrictedDevices = new List<RestrictedDevice>();
        }
    }
}