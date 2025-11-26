using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class OJTCompletionNotification : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new OJTCompletionNotificationDTO()
            {
                skydiveTerminology = "Skydive",
                skydiveName = "Advanced Freefall Formation",
                evaluatorName = "Sarah Mitchell",
                evaluatorId = "sarahMit12",
                learnerName = "John Anderson",
                completionDate = "September 04, 2025",
                skydiveDescription = "Multi-person formation skydiving with emphasis on controlled descent and precision landing techniques",
                trainingObjective = "Demonstrate proficiency in 4-way formation flying, maintain stable body position, and execute safe landing procedures",
                venue = "Clear Sky Dropzone",
                geolocation = "Phoenix, Arizona, USA",
                startDate = "August 15, 2025",
                endDate = "September 04, 2025",
                dueDate = "September 30, 2025",
                assignedOn = "August 10, 2025",
                attemptCount = "3",
                result = "<span style='color:#41f04c'>PASSED</span>",
                totalScore = "87%",
                redirectionLink = "#"
            };
        }
    }
}