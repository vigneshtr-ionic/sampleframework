namespace WebApiService.DTOs.Common
{
    public class SessionUpdateRequest
    {
        public int lastLoggedinMode { get; set; }
        public bool isLoggedOut { get; set; }
    }
}