using System;
using System.Collections.Generic;
using WebApiService.DTOs.Admin.EmailSettings;

namespace WebApiService.AppClasses.Notification
{
    public class UpcomingClassesEmailDTO
    {
        public UpcomingClassesEmailDTO()
        {
            classes = new List<TomorrowsClass>();
        }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string email { get; set; }
        public string tomorrowDate { get; set; }
        public List<TomorrowsClass> classes { get; set; }
    }

    public class TomorrowsClass
    {
        public string courseName { get; set; }
        public string lessonName { get; set; }
        public string startTime { get; set; }
        public string endTime { get; set; }
    }
}