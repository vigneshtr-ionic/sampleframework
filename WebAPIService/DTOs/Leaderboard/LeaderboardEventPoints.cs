using System;

namespace WebApiService.DTOs.Leaderboard
{
    public class LeaderboardEventPoints
    {
        public int UserId { get; set; }        
        public DateTime EventDate { get; set; }
        public int EventId { get; set; }
        public decimal PointsEarned { get; set; }
        public string PointsMetaData { get; set; }
    }
}