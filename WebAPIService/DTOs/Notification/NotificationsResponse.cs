using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Notification
{
    public class NotificationsResponse<T>
    {
        public List<T> Notifications { get; set; }
        public string token { get; set; }
    }
}