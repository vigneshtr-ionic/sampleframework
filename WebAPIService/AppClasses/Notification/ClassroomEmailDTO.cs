using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class ClassroomEmailDTO
    {
        public string classroomModuleName { get; set; }
        public string learnerFirstName { get; set; }
        public string learnerLastName { get; set; }
        public string trainerFirstName { get; set; }
        public string trainerLastName { get; set; }
        public string learnerName { get; set; }
        public string courseTypeName { get; set; }
        public string skillName { get; set; }
        public string status { get; set; }
        public string description { get; set; }
        public string startDateAndTime { get; set; }
        public string endDateAndTime { get; set; }
        public string venue { get; set; }
        public string classroomModuleUrl { get; set; }
        public string moduleTypeName { get; set; }
        public string fromStatus { get; set; }
        public string toStatus { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string skillImageUrl { get; set; }

    }
}