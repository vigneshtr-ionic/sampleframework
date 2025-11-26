using System.Collections.Generic;

namespace WebApiService.DTOs.LiveAPI
{
    public class SessionUrlRequest
    {
        public int moduleId { get; set; }
        public int sessionId { get; set; }
        public int userId { get; set; }
        public List<string> participants { get; set; } = new List<string>();
    }
}