using System.Collections.Generic;

namespace WebApiService.DTOs.Common
{
    public class xAPIAnalytics
    {
        public string lrsUserName { get; set; }
        public int percentageofCompletion { get; set; }
    }
    public class LRSUserObject
    {
        public List<string> name { get; set; }
        public List<string> mbox { get; set; }
        public List<LRSAccount> account { get; set; }
        public string objectType { get; set; }
    }
    public class LRSAccount
    {
        public string accountServiceHomePage { get; set; }
        public string accountName { get; set; }
    }

    public class LRSConfigurations
    {
        public string activityUrl { get; set; }
        public string activityId { get; set; }
    }
}