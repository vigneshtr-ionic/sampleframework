using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class CompletionDrillDownForActivity
    {
        public int id { get; set; }
        public string name { get; set; }
        public string type { get; set; }
        public int userCount { get; set; }
        public int completedUserCount { get; set; }
        public decimal completionRatio { get; set; }
    }
}