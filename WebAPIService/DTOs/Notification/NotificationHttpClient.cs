using System;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using System.Web;

namespace WebApiService.DTOs.Notification
{
    public sealed class NotificationHttpClient
    {
        private static HttpClient _notificationClient = null;

        public static HttpClient NotificationClient
        {
            get
            {
                if (_notificationClient == null)
                {
                    _notificationClient = new System.Net.Http.HttpClient();
                }
                return _notificationClient;
            }
        }
    }
}