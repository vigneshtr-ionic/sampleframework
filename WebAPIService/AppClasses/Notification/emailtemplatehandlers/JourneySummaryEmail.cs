using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class JourneySummaryEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            JourneySummaryDTO journeySummaryDTO = new JourneySummaryDTO
            {
                learnerName = "John",
                statsFor = "You",
                journeyTerminology = "Journey",
                journeysTerminology = "Journeys",
                journeysCompleted = 7,
                journeysEnrolled = 12,
                completionRatio = 58,
                isMandatoryJourney = true,
                isSelfJourney = false,
                emailDate = DateTime.Now.ToString("dd MMM yyyy"),
                mandatoryJourneyItems = getSampleMandatoryJourney(),
                clientWebUrl = "https://corporate.disprz.com"
            };
            return journeySummaryDTO;
        }
        public List<JourneySummary> getSampleMandatoryJourney()
        {
            var sampleJourneySummary = new List<JourneySummary>();
            sampleJourneySummary.Add(new JourneySummary
            {
                journeyName = "Onboarding",
                journeyType = "Assign all together",
                elements = 87,
                enrolledOn = "20 Feb 2022",
                completeBy = "25 Feb 2022",
                daysLeft = 2,
                isOverDue = false,
                journeyUrl = ""
            });
            sampleJourneySummary.Add(new JourneySummary
            {
                journeyName = "Fuel Safety",
                journeyType = "Flexible",
                elements = 20,
                enrolledOn = "10 Feb 2022",
                completeBy = "25 Feb 2022",
                daysLeft = 2,
                isOverDue = false,
                journeyUrl = ""
            });
            sampleJourneySummary.Add(new JourneySummary
            {
                journeyName = "Cash Counting",
                journeyType = "Rigid",
                elements = 14,
                enrolledOn = "2 Feb 2022",
                completeBy = "10 Feb 2022",
                daysLeft = -13,
                isOverDue = true,
                journeyUrl = ""
            });
            sampleJourneySummary.Add(new JourneySummary
            {
                journeyName = "Customer ",
                journeyType = "Rigid",
                elements = 14,
                enrolledOn = "2 Feb 2022",
                completeBy = "10 Feb 2022",
                daysLeft = -13,
                isOverDue = true,
                journeyUrl = ""
            });
            sampleJourneySummary.Add(new JourneySummary
            {
                journeyName = "Customer Satisfaction ",
                journeyType = "Drip",
                elements = 25,
                enrolledOn = "1 Feb 2022",
                completeBy = "28 Feb 2022",
                daysLeft = 5,
                isOverDue = false,
                journeyUrl = ""
            });
            return sampleJourneySummary;
        }
    }
    
}