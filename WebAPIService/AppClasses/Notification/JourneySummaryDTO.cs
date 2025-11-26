using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification
{
    public class JourneySummaryDTO
    {
        public string learnerName { get; set; }
        public string statsFor { get; set; }
        public int journeysCompleted { get; set; }
        public int journeysEnrolled { get; set; }
        public double completionRatio { get; set; }
        public bool isMandatoryJourney { get; set; }
        public bool isSelfJourney { get; set; }
        public string emailDate { get; set; }
        public string journeyTerminology { get; set; }
        public string journeysTerminology { get; set; }
        public List<JourneySummary> mandatoryJourneyItems {get;set;}
        public List<JourneySummary> selfJourneyItems { get; set; }
        public string clientWebUrl { get; set; }
    }
    public class JourneySummary
    {
        public int journeyId { get; set; }
        public int enrollmentType { get; set; }
        public string journeyName { get; set; }
        public string journeyType { get; set; }
        public int elements { get; set; }
        public string enrolledOn { get; set; }
        public string completeBy { get; set; }
        public int daysLeft { get; set; }
        public bool isOverDue { get; set; }
        public string journeyUrl { get; set; }
    }
    public class JourneyMappedToModuleReport
    {
        public int journeyId { get; set; }
        public string journeyName { get; set; }
        public string createdByUserName { get; set; }
    }
}