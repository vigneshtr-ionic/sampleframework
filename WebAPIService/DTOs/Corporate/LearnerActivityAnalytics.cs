using System;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class LearnerActivityAnalytics
    {
        public int analyticsId { get; set; }
        public int activityId { get; set; }
        public string metaData { get; set; }
        public bool? markComplete { get; set; }
        public DateTime startTime { get; set; }
        public DateTime endTime { get; set; }
        public bool isAccessedOnline { get; set; }
        public bool isXAPI { get; set; }
        public LRSConfigurations lrsConfig { get; set; }
        public bool closingActivity { get; set; }
        public string analyticsMeta { get; set; }
        public string trackingMetadata { get; set; }
        public int? actualTimeSpent { get; set; }
    }
}