using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class LaunchDayNotification
    {
        public string learnerName { get; set; }
        public string journeyName { get; set; }
        public string startDate { get; set; }
        public string endDate { get; set; }
        public bool isSingleAssignedElement { get; set; }
        public bool isSingleUpcomingElement { get; set; }
        public bool isUpcomingNotExists { get; set; }
        public string ElementNames { get; set; }
        public string journeyTerminology { get; set; }
        public List<launchElementDetails> assignedList { get; set; }
        public List<launchElementDetails> upcomingList { get; set; }
        public string journeyUrl { get; set; }
    }
    public class launchElementDetails
    {
        public string elementName { get; set; }
        public string elementType { get; set; }
        public string startingOn { get; set; }
    }
}