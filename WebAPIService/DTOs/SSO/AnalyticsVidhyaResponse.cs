namespace WebApiService.DTOs.SSO
{
    public class AnalyticsVidhyaResponse
    {
        public bool success { get; set; }
        public string message { get; set; }
        public AVData data { get; set; }
    }

    public class AVData
    {
        public string redirect_url { get; set; }
    }
}