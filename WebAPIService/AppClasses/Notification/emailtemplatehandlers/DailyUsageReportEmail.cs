using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Admin.EmailSettings;

namespace WebApiService.AppClasses.Notification.EmailTemplateHandlers
{
    public class DailyUsageReportEmail : IEmailTemplateHandler
    {
        public Object getSampleDataForPreviewGeneration()
        {
            DailyUsageReportEmailDTO dailyUsageReportEmailDto = new DailyUsageReportEmailDTO
            {
                emailDate = "July 27, 2016 (Wednesday)",
                firstName = "Roger",
                lastName = "Moore",
                email = "Rogermoore@company.com",
                classes = new List<TodaysClassDetails>() { new TodaysClassDetails()
                {
                     batchName = "Class A",
                     courseName = "Maths",
                     durationAndTime = "11:40 AM - 12:40 PM"+ Environment.NewLine+ "60 min(s)",
                     lessonName = "Linear Equations",
                     participantCount = 10,
                     teacherName = "Mike Desourza"
                }, new TodaysClassDetails()
                 {
                     batchName = "Class B",
                     courseName = "Chemistry",
                     durationAndTime = "13:50 PM - 14:40 PM"+ Environment.NewLine+ "50 min(s)",
                     lessonName = "Metals",
                     participantCount = 10,
                     teacherName = "Rakesh Kumar"
                }}
            };
            return dailyUsageReportEmailDto; // object of type DailyUsageReportEmailDTO
        }
    }
}