using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Notification
{
    public class NotificationServiceModel
    {
        public string id { get; set; }
        public int entityId { get; set; }
        public int eventType { get; set; }
        public dynamic eventData { get; set; }        
        public DateTime updatedOn { get; set; }
        public bool isDismissed { get; set; }
        public DateTime? dismissedOn { get; set; }
        public bool? isRead { get; set; }
        public int userId { get; set; }
        public string notificationText { get; set; }
        public string actionUrl { get; set; }
        public int expectedUsercontext { get; set; }
        public Dictionary<string,object> GetDictionary()
        {
            var model = new Dictionary<string, object>();

            model.Add("id", this.id);
            model.Add("entityId", this.entityId);
            model.Add("eventType", this.eventType);
            model.Add("eventData", this.eventData);
            model.Add("updatedOn", this.updatedOn);
            model.Add("isDismissed", this.isDismissed);
            model.Add("dismissedOn", this.dismissedOn);
            model.Add("isRead", this.isRead);
            model.Add("userId", this.userId);
            model.Add("notificationText", this.notificationText);
            model.Add("actionUrl", this.actionUrl);
            model.Add("expectedUsercontext", this.expectedUsercontext);

            return model;
        }
    }
    public class DismissNotficationRequest
    {
        public string dbPointer { get; set; }
        
        public List <int> userIds { get; set; }
    }

    public class UserPrefLanguage
    {
        public int userId { get; set; }
        public string token { get; set; }
        public string userPrefLang { get; set; }
    }
}