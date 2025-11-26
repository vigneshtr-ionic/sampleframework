using System;
using WebApiService.DTOs.Admin.EmailSettings;

namespace WebApiService.AppClasses.Notification
{
    public class LearnerLiveSessionIntimationData
    {
        public string learnerName { get; set; }
        public string liveModuleName { get; set; }
        public string presenterName { get; set; }
        public string skillName { get; set; }
        public string joinSessionUrl { get; set; }
        public string courseTypeName { get; set; }
        public string skillImageUrl { get; set; }
        public string moduleTerminology { get; set; }
    }
}