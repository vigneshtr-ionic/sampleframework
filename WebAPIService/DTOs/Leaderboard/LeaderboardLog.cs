using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Constants;

namespace WebApiService.DTOs.Leaderboard
{
    public class LeaderboardLog
    {
        public int userId { get; set; }
        public string eventIdentifier { get; set; }
        public DateTime eventDate { get; set; }
        public int eventEntityId { get; set; }
        public decimal pointsEarned { get; set; }
        public string pointsMetaData { get; set; }
        public DateTime updatedOn { get; set; }

        public LeaderboardEventCategories entityType { get; set; }
        public string moduleName { get; set; }
        public string activityName { get; set; }
        public string moduleImageUrl { get; set; }
        public string artifactId { get; set; } = "";
        public LeaderboardEventCategories getEntityType()
        {
            HashSet<string> moduleEntities = LeaderboardEvents.getModuleEntities();
            HashSet<string> activityEntities = LeaderboardEvents.getActivityEntities();
            HashSet<string> buzzEntities = LeaderboardEvents.getBuzzEntities();
            HashSet<string> userEntities = LeaderboardEvents.getUserEntities();
            HashSet<string> artifactEntities = LeaderboardEvents.getArtifactEntities();
            if (moduleEntities.Contains(eventIdentifier))
            {
                return LeaderboardEventCategories.MODULE;
            }
            else if (activityEntities.Contains(eventIdentifier))
            {
                return LeaderboardEventCategories.ACTIVITY;
            }
            else if (buzzEntities.Contains(eventIdentifier))
            {
                return LeaderboardEventCategories.BUZZ;
            }
            else if (artifactEntities.Contains(eventIdentifier))
            {
                return LeaderboardEventCategories.ARTIFACT;
            }
            else
            {
                return LeaderboardEventCategories.USER_ACTION;
            }
        }
    }
    public enum LeaderboardEventCategories
    {
        MODULE = 1,
        ACTIVITY = 2,
        BUZZ = 3,
        USER_ACTION = 4,
        ARTIFACT=5
    }
}