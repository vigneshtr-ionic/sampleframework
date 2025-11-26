using System.Collections.Generic;

namespace WebApiService.DTOs.Teams
{
    public class ChatClientConfig
    {
        public string serverUrl { get; set; }
        public List<int> teamIds { get; set; } = new List<int>();
    }
}