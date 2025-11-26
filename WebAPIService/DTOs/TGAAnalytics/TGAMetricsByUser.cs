using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.TGAAnalytics
{
    public class TGAMetricsByUser
    {
        public int userId { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string userName { get; set; }
        [JsonIgnore]
        public string highScoreAndDate { get; set; }
        public int totalAnswered { get; set; }
        public int totalCorrect { get; set; }
        public int totalIncorrect { get; set; }
        public int averageTime { get; set; }
        public int totalSessions { get; set; }
        public bool pass { get; set; }
        public int highScore
        {
            get
            {
                if (!string.IsNullOrEmpty(highScoreAndDate))
                {
                    return Convert.ToInt32(highScoreAndDate.Split('~')[0]);
                }

                return 0;
            }
        }
        public DateTime date
        {
            get
            {
                if (!string.IsNullOrEmpty(highScoreAndDate))
                {
                    return Convert.ToDateTime(highScoreAndDate.Split('~')[1]);
                }

                return DateTime.MinValue;
            }
        }
    }
}