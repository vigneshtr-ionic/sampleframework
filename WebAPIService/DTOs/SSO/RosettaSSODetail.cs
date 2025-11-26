namespace WebApiService.DTOs.SSO
{
    public class RosettaSSODetail
    {
        public string userName { get; set; }
        public string lang { get; set; }
        public string email { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string regcode { get; set; } = "butterworth";
    }
}