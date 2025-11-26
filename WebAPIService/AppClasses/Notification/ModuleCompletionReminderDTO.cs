using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Notification
{
    public class ModuleCompletionReminderDTO
    {
        public string learnerName { get; set; }
        public List<dynamic> moduleList { get; set; }
        public string moduleTerminology { get; set; }
        public string clientWebUrl { get; set; }
        public string UserName { get; set; }
        public string Password { get; set; }
    }
}