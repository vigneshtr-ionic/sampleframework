using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;
using LocaleAssist = DisprzCommonLibrary.Models.LocaleAssist;
using DbObjectToPropertyName = DisprzCommonLibrary.Models.DbObjectToPropertyName;
namespace WebApiService.DTOs.Corporate
{

    public class LeaderboardConfiguration
    {
        public GamificationPointsSetting pointsTable { get; set; }
        public List<LeaderBoardFieldBehavior> leaderboardFields { get; set; }
        public List<LeaderBoardFieldBehavior> fields { get; set; }
        public int cacheTimeToLive { get; set; }
        public Redemptionconfig redemptionConfig { get; set; } = new Redemptionconfig();

    }
    public class Redemptionconfig
    {
        public bool enabled { get; set; } = false;
        public decimal conversionFactor { get; set; } = 1;
        public string launchUrl { get; set; } = "";
    }
    public class GamificationPointsSetting
    {
        public decimal login { get; set; }
        public decimal selfPacedModuleCompletion { get; set; }
        public decimal earlySelfPacedModuleCompletion { get; set; }
        public decimal selfPacedModuleSurveySubmission { get; set; }
        public decimal maxScoreCredit { get; set; }
        public decimal selfPacedModuleActivityCompletion { get; set; }
        public decimal selfPacedModuleDeadlineMiss { get; set; } // Not implemented
        public decimal classroomModuleCompletion { get; set; }
        public decimal externalClassroomModuleCompletion { get; set; }
        public decimal classroomModuleSurveySubmission { get; set; }

        public decimal moocModuleCompletion { get; set; } // Not implemented
        public decimal buzzPostCreation { get; set; }
        public decimal firstLogin { get; set; }
        public decimal buzzPostCommentCreation { get; set; }

        public decimal documentActivityCompletion { get; set; }
        public decimal assignmentActivityCompletion { get; set; }
        public decimal quizActivityPassCompletion { get; set; }
        public decimal quizActivityFailCompletion { get; set; }
        public decimal webLinkActivityCompletion { get; set; }
        public decimal videoActivityCompletion { get; set; }
        public decimal interactiveActivityCompletion { get; set; }
        public decimal youTubeActivityCompletion { get; set; }
        public decimal flashCardActivityCompletion { get; set; }

        public decimal artifactArticleCompletion { get; set; }

        public decimal artifactVideoCompletion { get; set; }
        public decimal artifactPodcastCompletion { get; set; }
        public decimal attendLiveClass { get; set; }
        public decimal watchRecordingReplay { get; set; }
        public decimal attendLiveClassAndWatchRecordingReplay { get; set; }
        public int liveClassParticipationPercentage { get; set; }
        public int replayParticipationPercentage { get; set; }
        public decimal journeyCompletion { get; set; }

    }

    public class LeaderBoardFieldBehavior
    {
        public int fieldId { get; set; }
        public bool displayed { get; set; }
        public bool defaultToUserValue { get; set; }
    }

    public class LeaderboardPointDefinition : LocaleAssist
    {
        public int eventId { get; set; }
        public string eventName { get; set; }
        public string description { get; set; }
        public string category { get; set; }

        public override string getTranslationIdentifier()
        {
            return this.eventName;
        }
        /// <summary>
        /// To get ObjectToProperty name
        /// </summary>
        /// <returns></returns>
        public override List<DbObjectToPropertyName> getDbObjectToPropertyNameMappings()
        {
            return new List<DbObjectToPropertyName>() {
                new DbObjectToPropertyName {
                    DbColumnName = "Description",
                    PropertyName = "description"
                },
                new DbObjectToPropertyName {
                    DbColumnName = "Category",
                    PropertyName = "category"
                }
            };
        }

    }

    public class CustomLeaderboardPointDefinition
    {
        public string Description { get; set; }
    }
}