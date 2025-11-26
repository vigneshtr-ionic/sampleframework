using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class EndOfClassEmailData
    {
        public string courseName { get; set; }
        public string networkName { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string lessonName { get; set; }
        public string dateOfSession { get; set; }
        public double durationInMins { get; set; }
        public string durationInfo { get; set; } 
        public int noOfParticipants { get; set; }

        public int noOfMessages { get; set; }

        public int avgParticipationTime { get; set; }

        public int activeParticipants { get; set; }
        public int mostlyActiveParticipants { get; set; }
        public int mostlyInActiveParticipants { get; set; }
        public int inActiveParticipants { get; set; }
        public double activeStyle { get; set; }
        public double mostlyActiveStyle { get; set; }
        public double mostlyInActiveStyle { get; set; }
        public double inActiveStyle { get; set; }
        public bool showAverageParticipationTime { get; set; }

        public string chatClassificationReportChartUrl { get; set; }

        public  bool hasChartClassification { get; set; }

        public bool isEmptyMessage { get; set; }

        public bool isSingleMessage { get; set; }

        public bool singleParticipant { get; set; }

        public bool noParticipant { get; set; }

        public string skillName { get; set; }
        public string moduleName { get; set; }

        public string skillTypeName { get; set; }
    }
}