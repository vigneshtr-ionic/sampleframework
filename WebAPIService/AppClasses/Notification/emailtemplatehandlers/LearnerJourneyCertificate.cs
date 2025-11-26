using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class LearnerJourneyCertificate : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            JourneyUserCertificate userCertificate = new JourneyUserCertificate()
            {
                journeyName = "On boarding Journey",
                journeyTerminology = "Journey",
                journeyCompletionDate = DateTime.UtcNow.ToString("dd-MMM-yyyy"),
                userFullName = "John"
            };
            return userCertificate;
        }
    }
        
}

