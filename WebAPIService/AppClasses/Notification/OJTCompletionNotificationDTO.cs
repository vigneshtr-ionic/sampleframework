using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class OJTCompletionNotificationDTO
    {
        public string skydiveTerminology { get; set; }
        public string skydiveName { get; set; }
        public string evaluatorName { get; set; }
        public string evaluatorId { get; set; }
        public string learnerName { get; set; }
        public string completionDate { get; set; }
        public string skydiveDescription { get; set; }
        public string trainingObjective { get; set; }
        public string venue { get; set; }
        public string geolocation { get; set; }
        public string startDate { get; set; }
        public string endDate { get; set; }
        public string dueDate { get; set; }
        public string assignedOn { get; set; }
        public string attemptCount { get; set; }
        public string result { get; set; }
        public string totalScore { get; set; }
        public string redirectionLink { get; set; }
    }
}