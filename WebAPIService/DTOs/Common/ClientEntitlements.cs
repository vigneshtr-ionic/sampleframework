namespace WebApiService.DTOs.Common
{
     
    public class Appentitlements
    {
        public bool chatEnabled { get; set; }
        public bool teamsEnabled { get; set; }
        public bool leaderboardEnabled { get; set; }
        public bool buzzEnabled { get; set; }
        public string gameinarWebUrl { get; set; }
        public bool exploreEnabled { get; set; }
        public bool liveNowEnabled { get; set; }
        public bool enableIntercom { get; set; }
        public bool isInstantAppEnabled { get; set; }
    }

    public class Webentitlements
    {
        public bool isBuzzEnabled { get; set; } = true;
        public bool enableIntercom { get; set; }
        public bool enableExploration { get; set; }
        public bool enableJourney { get; set; }
        public bool leaderboardEnabled { get; set; }
        public bool isLearningTeamsEnabled { get; set; }
        public bool isAdaptiveVideoEnabled { get; set; } = true;
        public bool isEducationCertificateEnabled { get; set; }
        public bool isSMSNotificationsEnabled { get; set; } = false;
        public bool isGo1Enabled { get; set; } = false;
        public bool isContentPermissionsEnabled { get; set; } = false;
        public bool isTrainerSkillsViewV2Enabled { get; set; } = false;
        public bool isQuizMultiSelectEnabled { get; set; } = false; //Remove this property when quizmultiselect setting is removed from Application Setting = 33
        public bool enableContentRetirementView { get; set; } = false;
    }

}