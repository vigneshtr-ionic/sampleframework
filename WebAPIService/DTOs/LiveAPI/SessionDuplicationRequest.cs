using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.LiveAPI
{
    public class SessionDuplicationRequest
    {
        public int sessionId { get; set; }
        public List<LiveSessionParticipant> participants { get; set; } = new List<LiveSessionParticipant>();
        public DateTime scheduledOn { get; set; }
        public int duration { get; set; }
        public int surveyTemplateId { get; set; }
        public string presenterUniqueName { get; set; }
        public string presenterDisplayName { get; set; }
    }
}