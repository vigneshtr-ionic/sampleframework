using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class EndOfclassReportEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            return new EndOfClassEmailData()
            {
                courseName = "Physics",
                networkName = "Class A",
                firstName = "John",
                lastName = "Smith",
                lessonName = "Electrical Circuits",
                dateOfSession = "17 July, 2017",
                durationInMins = 60,
                durationInfo = "10:00 AM to 11:00 AM", 
                noOfParticipants = 50,
                noOfMessages = 100,
                avgParticipationTime = 55,

                activeParticipants = 40,
                mostlyActiveParticipants = 5,
                mostlyInActiveParticipants = 3,
                inActiveParticipants = 2,
                activeStyle = (((double)40 / 50) * 70),
                mostlyActiveStyle = (((double)5 / 50) * 70),
                mostlyInActiveStyle = (((double)3 / 50) * 70),
                inActiveStyle = (((double)2 / 50) * 70),
                showAverageParticipationTime = true
            }; ;
        }
    }
}