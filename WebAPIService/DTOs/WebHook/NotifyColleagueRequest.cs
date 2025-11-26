using System.Collections.Generic;

namespace WebApiService.DTOs.WebHook
{
    public class NotifyColleagueRequest
    {
        public string senderDisplayName { get; set; }
        public string senderUserName { get; set; }
        public List<string> colleaguesEmailIds { get; set; }
    }
}