using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class ContentEngagementStatistics
    {
        public int activityTypeId { get; set; }
        public string activityType { get; set; }
        public int activityCount { get; set; }
        public int userCount { get; set; }
        public int completedUserCount { get; set; }
        public decimal completionRatio { get; set; }
        public decimal averageActivityLength { get; set; }
        public double? timeSpentPerUserPerActivity { get; set; }
    }
}