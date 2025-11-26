using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.TGAAnalytics
{
    public class TGAOverallMetrics
    {
        public string gameName { get; set; }
        public int totalLevels { get; set; }
        public int questionsPerLevel { get; set; }
        public decimal passPercentage { get; set; }
        public int totalQuestions { get; set; }
        public int noOfUsersTotal { get; set; }
        public int noOfUsersAttempted { get; set; }
        public int noOfUsersPassed { get; set; }
        public int noOfUsersFailed { get; set; }
        public int highScore { get; set; }
        public int totalPlay { get; set; }
        public double averagePlayDuration { get; set; }
    }
}