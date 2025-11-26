using System;
using System.Collections.Generic;
using WebApiService.DTOs.Admin.EmailSettings;

namespace WebApiService.AppClasses.Notification
{
    public class DailyUsageReportEmailDTO
    {
        public DailyUsageReportEmailDTO()
        {
            classes = new List<TodaysClassDetails>();
        }
        public string emailDate { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string email { get; set; }

        public bool hasClasses { get; set; }
        public List<TodaysClassDetails> classes { get; set; }
    }

    public class TodaysClassDetails
    {
        public string teacherName { get; set; }
        public string courseName { get; set; }
        public string batchName { get; set; }
        public string lessonName { get; set; }
        public int participantCount { get; set; }
        public string durationAndTime { get; set; }

        public  string programName { get; set; }
    }
}