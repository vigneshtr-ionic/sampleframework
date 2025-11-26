using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.LiveAPI
{
    public class SessionCreation
    {
        public string title { get; set; }
        public DateTime scheduledDate { get; set; }
        public string presenterUniqueName { get; set; }
        public string presenterDisplayName { get; set; }
        public bool isRecordedSessionViewable { get; set; } = true;
        public int durationinMinutes { get; set; } = 60;
        public bool canExtend { get; set; } = true;
        public int surveyTemplateId { get; set; }
        public bool avRequired { get; set; } = true;
        public string logoIdentifier { get; set; }
        public object canRecord { get; set; }
        public object sessionId { get; set; }
    }
}