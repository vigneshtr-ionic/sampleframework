using System;
using System.Collections.Generic;

namespace WebApiService.AppClasses.Notification
{
    public class EmailRecipients
    {
        public String displayName { get; set; }
        public String emailAddress { get; set; }
        public String firstName { get; set; }
        public String lastName { get; set; }
        public List<string> ccAddresses { get; set; } = new List<string>();
    }
}