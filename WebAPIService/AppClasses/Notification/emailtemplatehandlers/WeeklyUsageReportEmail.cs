using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Admin.EmailSettings;

namespace WebApiService.AppClasses.Notification.EmailTemplateHandlers
{
    public class WeeklyUsageReportEmail : IEmailTemplateHandler
    {
        public Object getSampleDataForPreviewGeneration()
        {
            WeeklyUsageReportEmailDTO sampleData = new WeeklyUsageReportEmailDTO
            {
                emailDate = "July 27, 2016 (Wednesday)",
                teacherSummaries = new List<TeacherWeeklySummary> ()
            };
            return sampleData; // object of type DailyUsageReportEmailDTO
        }
    }
}