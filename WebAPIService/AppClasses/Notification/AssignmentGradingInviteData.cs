using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class AssignmentGradingInviteData:LearnerPublishedModuleData
    {
        public string trainerName { get; set; }
        public string assignmentName { get; set; }
    }
}