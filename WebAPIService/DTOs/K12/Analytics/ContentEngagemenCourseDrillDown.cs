using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class ContentEngagemenCourseDrillDown
    {
        public int lessonId { get; set; }
        public string lessonName { get; set; }
        public int activityId { get; set; }
        public string activityName { get; set; }
        public int userCount { get; set; }
        public int completedUserCount { get; set; }
        public decimal completionRatio { get; set; }
        public double activityLength { get; set; }
        public double timeSpentPerUser { get; set; }
        [JsonIgnore]
        public List<int> liveSessionIds { get; set; }
    }
}