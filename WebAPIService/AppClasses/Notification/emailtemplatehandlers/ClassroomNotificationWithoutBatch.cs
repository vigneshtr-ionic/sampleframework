using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Notification.emailtemplatehandlers
{
    public class ClassroomNotificationWithoutBatch : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            ClassroomEmailNotifications genericTemplateEmail = new ClassroomEmailNotifications
            {
                classroomModuleName = "React JS Basics",
                classroomModuleUrl = "#",
                moduleDescription = "Responsive Behavior of Carousals",
                learnerFirstName = "John",
                learnerLastName = "Doe",
                moduleTypeName = "classroom module",
                skillName = "React JS",
                status = "Confirmed",
                trainerFirstName = "John",
                trainerLastName = "Doe",
                venue = "Corporate Office - Meeting Room 1",
                fromStatus = "Waitlisted",
                toStatus = "Confirmed",
                registrationClosingDate = $"Last date of registration: {DateTime.UtcNow.AddDays(5).ToString("MMMM dd, yyyy")}",
                clientTimeZone = "India Standard Time",
                skillImageUrl = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/ClassroomModulePoster.jpg",
                skillTerminology = "Skill"
            };
            return genericTemplateEmail;
        }

        public object getSampleDataForPreviewGeneration(int emailTypeId)
        {
            throw new NotImplementedException();
        }
    }
}