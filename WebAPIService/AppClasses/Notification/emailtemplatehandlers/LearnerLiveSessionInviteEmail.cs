using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Admin.EmailSettings;

namespace WebApiService.AppClasses.Notification.EmailTemplateHandlers
{
    public class LearnerLiveSessionInviteEmail : IEmailTemplateHandler
    {
        public Object getSampleDataForPreviewGeneration()
        {
            LearnerLiveSessionInvitationData learnerLiveSessionInvitationData = new LearnerLiveSessionInvitationData
            {
                courseTypeName = "skill",
                skillName = "Mobile UX Design",
                joinSessionUrl = "#",
                sessionDate = DateTime.UtcNow.AddDays(5).ToString("MMMM dd, yyyy (dddd)"),
                sessionStartTime = "10:00 AM",
                sessionEndTime = "01:00 PM",
                sessionDuration = "180",
                liveModuleName = "Carousal Patterns",
                skillImageUrl = "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/LiveModulePoster.jpg",
                clientTimeZone = "IST",
                learnerName = "John"
            };
            return learnerLiveSessionInvitationData; // object of type LearnerLiveSessionIntimationData
        }
    }
}