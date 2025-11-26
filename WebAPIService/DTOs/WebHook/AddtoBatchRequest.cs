using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.WebHook
{
    public class AddtoBatchRequest
    {
        public int batchId { get; set; }
        public string userRoleName { get; set; }
        public UserInfo userDetail { get; set; }
    }
}