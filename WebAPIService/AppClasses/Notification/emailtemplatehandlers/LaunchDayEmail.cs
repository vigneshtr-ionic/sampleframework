using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class LaunchDayEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new LaunchDayNotification()
            {
                isSingleAssignedElement = true,
                isSingleUpcomingElement = true,
                isUpcomingNotExists = false,
                ElementNames = "Introduction to Sales",
                journeyTerminology = "Journey",
                journeyName = "Sales Approach",
                startDate = DateTime.UtcNow.ToString("dd MMM yyyy"),
                endDate = DateTime.UtcNow.AddDays(2).ToString("dd MMM yyyy"),
                assignedList = new List<launchElementDetails>() { new launchElementDetails { elementName = "Introduction to Sales - 1.0", elementType = "Self paced module"}},
                upcomingList = new List<launchElementDetails>() { new launchElementDetails { elementName = "Introduction to Sales 2 - 2.0", elementType = "Self paced module", startingOn = DateTime.UtcNow.AddDays(1).ToString("dd MMM yyyy")}},
                learnerName = "John Brayn",
                journeyUrl = "#"
            };
        }
    }
}