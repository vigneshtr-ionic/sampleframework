using System.Collections.Generic;

namespace WebApiService.DTOs.LiveAPI
{
    public class SessionUrlResponse
    {
        public string participantName { get; set; }
        public string Url { get; set; }
    }
    public class UpComingSessions
    {
        public int providerId { get; set; }
        public List<string> upcomingSessionIds { get; set; }
    }

    public class AddUsertoSessionResponse
    {
        public bool status { get; set; }
        public List<SessionUrlResponse> urls { get; set; }
    }
}