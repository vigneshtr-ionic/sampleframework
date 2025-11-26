using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Notification
{
    public class NotificationDTO
    {
        public string notificationId { get; set; }
        public int eventType { get; set; }
        public object eventData { get; set; }
        public string skillImageUrl { get; set; }
        public int entityId { get; set; }
        public DateTime UpdatedOn { get; set; }
        public string id { get; set; }
        public int userId { get; set; }
        public string notificationText { get; set; }
        public string actionUrl { get; set; }
        public int expectedUsercontext { get; set; }
    }
}