using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12
{
    public class ApplicationWebHookSetting
    {

        public string activityPublishedForBatchEvent { get; set; }
        public string moduleBeforeEnrolEvent { get; set; }
        public string selfPacedModuleCompletedEvent { get; set; }
        public string classroomSurveySubmittedEvent { get; set; }
        public string attendanceMarkedEvent { get; set; }
        public string classroomModuleEnrollEvent { get; set; }

        public string userLoginEvent { get; set; }
        public string activityCompletedEvent { get; set; }
        public string journeyPushedToLearnerEvent { get; set; }
        public string userCreationEvent { get; set; }
        public string moduleEnrollEvent { get; set; }
        public string moduleUnEnrollEvent { get; set; }
        public string assessmentGradingEvent { get; set; }
        public string moduleCompletedEvent { get; set; }
        public List<WebhookHeader> customHeaders { get; set; } = new List<WebhookHeader>();
        public string classroomModuleCompletedEvent { get; set; }
        public string liveModuleCompletedEvent { get; set; }
}

    public class WebhookHeader
    {
        public string headerName { get; set; }
        public string headerValue { get; set; }


        public bool isValid()
        {
            return !string.IsNullOrWhiteSpace(headerName) && !string.IsNullOrWhiteSpace(headerValue);
        }
    }
}