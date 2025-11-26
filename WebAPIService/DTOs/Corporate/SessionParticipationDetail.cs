using System.Collections.Generic;

namespace WebApiService.DTOs.Corporate
{
    public class SessionParticipationDetail
    {
        public string participantUniqueName { get; set; }
        public int participantUserId { get; set; }
        public List<SessionDetailData> sessionDetails { get; set; } = new List<SessionDetailData>();
    }

    public class SessionDetailData
    {
        public int liveSessionId { get; set; }
        public bool isAttended { get; set; } = false;
        public bool isLiveNow { get; set; } = false;
        public double duration { get; set; } = 0;
        public int moduleId { get; set; }
    }
}