namespace WebApiService.DTOs.LiveAPI
{
    public class LiveSessionParticipant
    {
        public string participantUniqueName { get; set; }
        public string participantDisplayName { get; set; } 
        public string participantEmail { get; set; }
        public string role { get; set; } = "participant";
        public int userId { get; set; }
    }

    public enum LiveSessionEngagementTypes
    {
        PRESENTER = 1,
        ATTENDEE = 2,
        MODERERATOR = 3,
        GUEST = 4,
        MIRRORTEACHER = 5,
        DEMOUSER = 6
    }


}