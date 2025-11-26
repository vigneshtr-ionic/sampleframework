using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class ActivityLaunchDetailedData
    {
        public int activityId { get; set; }
        public string activityName { get; set; }
        public int activityType { get; set; }
        public string lessonName { get; set; }
        public int lessonId { get; set; }
        public string courseName { get; set; }
        public int courseId { get; set; }
        public string batchName { get; set; }
        public string dueBy { get; set; }

        public DateTime? dueByUTC { get; set; }
        public string url { get; set; }

        public List<EmailRecipients> learners { get; set; } = new List<EmailRecipients>();
    }

   
}