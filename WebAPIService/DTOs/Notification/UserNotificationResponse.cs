using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Notification
{
    public class UserNotificationResponse
    {
        public string notificationText { get; set; }
        public string actionUrl { get; set; }
    }
}