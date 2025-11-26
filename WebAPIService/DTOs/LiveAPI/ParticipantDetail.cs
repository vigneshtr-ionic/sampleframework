namespace WebApiService.DTOs.LiveAPI
{
    public class ParticipantDetail
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public string displayName { get; set; }

        public string emailAddress { get; set; }
        public int userType { get; set; }
        public string joinUrl { get; set; }
    }
}