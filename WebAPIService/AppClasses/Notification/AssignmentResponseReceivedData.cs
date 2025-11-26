using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class AssignmentResponseReceivedData
    {
        public string trainerName { get; set; }
        public string assignmentName { get; set; }
        public string courseTypeName { get; set; }
        public string selfpacedModuleName { get; set; }
        public string learnerName { get; set; }
        public string moduleUrl { get; set; }
    }
}