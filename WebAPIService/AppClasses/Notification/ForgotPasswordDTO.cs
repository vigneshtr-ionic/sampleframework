using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class ForgotPasswordDTO
    {
        public int userId { get; set; }
        public string password { get; set; }
        public string userName { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string passwordResetLink { get; set; }
        public string mobileNumber { get; set; }
    }
}