using System;
using System.Collections.Generic;
using WebApiService.DTOs.Admin.EmailSettings;

namespace WebApiService.AppClasses.Notification
{
    public class WeeklyUsageReportEmailDTO
    {
        public string emailDate { get; set; }
        public List<TeacherWeeklySummary> teacherSummaries { get; set; }
    }

    public class TeacherWeeklySummary
    {
        public string teacherName { get; set; }
        public int classesCount { get; set; }
        public int daysCount { get; set; }
        public int averageClassDuration { get; set; }
    }
}