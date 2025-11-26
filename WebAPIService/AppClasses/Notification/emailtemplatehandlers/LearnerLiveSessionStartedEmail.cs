using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Notification.EmailTemplateHandlers
{
    public class LearnerLiveSessionStartedEmail : IEmailTemplateHandler
    {
        public object getSampleDataForPreviewGeneration()
        {
            LearnerLiveSessionIntimationData learnerLiveSessionIntimationData = new LearnerLiveSessionIntimationData
            {
                learnerName = "John",
                liveModuleName = "Carousal Patterns",
                skillName = "Mobile UX Design",
                skillImageUrl = "https://yellowpencil.com/assets/blog/banners/banner-angularjs.jpg",
                joinSessionUrl = "#",
                courseTypeName = "skill",
                moduleTerminology = "Live module"
            };
            return learnerLiveSessionIntimationData;
        }
    }
}