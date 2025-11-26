using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Chats;
using WebApiService.DTOs.Notification;

namespace WebApiService.DTOs.Admin.UserDeviceNotification
{
    public class UserDeviceNotificationToken
    {
        public int userId { get; set; }
        public string deviceId { get; set; }
        public string notificationToken { get; set; }
        public string deviceType { get; set; }
        public string userAgentString { get; set; }
    }

    public class UserDeviceNotificationDisplay
    {
        public string title { get; set; }
        public string message { get; set; }
        public NotificationDTO notificationDTO { get; set; }

        public UserDeviceNotificationDisplay()
        {
            notificationDTO = new NotificationDTO();
        }
    }

    public class UserDeviceChatNotificationDisplay
    {
        public string title { get; set; }
        public string message { get; set; }
        public ChatNotificationPushData notificationDTO { get; set; }

        public UserDeviceChatNotificationDisplay()
        {

        }
    }


    public class ChatNotificationData
    {

        public int contextIdentifier { get; set; }
        public List<int> userIds { get; set; }
        public bool isTeam { get; set; }

        public int senderId { get; set; }

        public string messageText { get; set; }

        public string conversationId { get; set; }
        public int eventType { get; set; }
    }

    public class ChatNotificationPushData
    {
        public ChatItems chatItemData { get; set; }

        public int eventType { get; set; }

    }
}