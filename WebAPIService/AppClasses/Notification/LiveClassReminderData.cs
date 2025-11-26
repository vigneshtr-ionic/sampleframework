using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class LiveClassReminderData
    {
        public string courseName { get; set; }

        public string liveClassName { get; set; }

        public string commencementMessage { get; set; }

        public string joinUrl { get; set; }
    }
}