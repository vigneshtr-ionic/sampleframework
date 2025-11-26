using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Admin.EmailSettings;

namespace WebApiService.AppClasses.Notification.EmailTemplateHandlers
{
    public class UpcomingClassesEmail : IEmailTemplateHandler
    {
        public Object getSampleDataForPreviewGeneration()
        {
            UpcomingClassesEmailDTO sampleData = new UpcomingClassesEmailDTO
            {
                firstName = "Roger",
                lastName = "Moore",
                tomorrowDate = "July 27, 2016 (Wednesday)",
                classes = new List<TomorrowsClass>() { new TomorrowsClass()
                {
                     courseName = "Chemistry",
                     lessonName = "Acids and Bases",
                     endTime = "12:40 PM",
                     startTime = "11:40 AM"
                },new TomorrowsClass()
                {
                     courseName = "Maths",
                     lessonName = "Calculas - Part 1",
                     endTime = "16:00 PM",
                     startTime = "17:00 PM"
                } }
            };
            return sampleData; // object of type DailyUsageReportEmailDTO
        }
    }
}