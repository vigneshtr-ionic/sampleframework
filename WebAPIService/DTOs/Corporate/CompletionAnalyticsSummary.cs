using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using WebApiService.AppClasses.Enums;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.MyJourney;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class CompletionLevelSummary
    {
        public int moduleType { get; set; }
        public int moduleAssignments { get; set; }
        public int moocPartnerId { get; set; }
        public string moocCourseProviderName { get; set; }
        public double weightedAverage { get; set; }
    }
    public class ModuleAudienceGroup
    {
        public int moocPartnerId { get; set; }
        public int moduleType { get; set; }
        public List<ModuleAssignmentItem> moduelAssignmentList { get; set; }
    }

    public class CompletionRatioSummary
    {
        public int moduleType { get; set; }
        public int totalUserCount { get; set; }
        public int completedUserCount { get; set; }
        public int totalModuleCount { get; set; }
    }
    public class ModuleAssignmentItem
    {
        public int moduleType { get; set; }
        public int userId { get; set; }
        public int moduleId { get; set; }
        public bool isComplete { get; set; }
        public double completionPercentage { get; set; }
        public string moduleName { get; set; }
        public string userName { get; set; }
        public string metaData { get; set; }
        public int moocPartnerId { get; set; }
        public string moocCourseProviderName { get; set; }
    }

    public class AvailableMoocPartners
    {
        public int moocPartnerId { get; set; }
        public string moocPartnerName { get; set; }
    }
    public class BreakDownCategorySummary
    {
        public List<CompletionLevelSummary> category1 { get; set; } = new List<CompletionLevelSummary>();
        public List<CompletionLevelSummary> category2 { get; set; } = new List<CompletionLevelSummary>();
        public List<CompletionLevelSummary> category3 { get; set; } = new List<CompletionLevelSummary>();
    }

    public class UserDefinedFieldMapping
    {
        public int userId { get; set; }
        public int fieldId { get; set; }
        public string fieldValue { get; set; }
        public string fieldName { get; set; }
        public string fieldType { get; set; }
    }
    public class MouduleCompletionRatioSummary
    {
        public int moduleType { get; set; }
        public int moocPartnerId { get; set; }
        public int modulesCount { get; set; }
        public int notStartedUserCount { get; set; }
        public int inProgressUserCount { get; set; }
        public int completedUserCount { get; set; }
        public double notStartedWeightedAverage { get; set; }
        public double inProgressWeightedAverage { get; set; }
        public double completedWeightedAverage { get; set; }

        public string moocCourseProviderName { get; set; }
    }
    public class ModuleCompletionAnalyticsSummary
    {
        public List<ModulesCountByType> modulesCountByType { get; set; } = new List<ModulesCountByType>();
        public BreakDownCategorySummary completionLevelSummary { get; set; } = new BreakDownCategorySummary();
        public List<AvailableMoocPartners> availableMoocPartners { get; set; } = new List<AvailableMoocPartners>();
    }

    public class UserModuleDetailsWithUDFValues
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public double completionLevel { get; set; }
        public string moduleName { get; set; }
        public List<IDictionary<string, Object>> userDefinedFields { get; set; }

    }
    public class UserCompletionRatio
    {
        public string moduleName { get; set; }
        public string skillName { get; set; }
        public string journeyName { get; set; }
        public int moduleId { get; set; }
        public int moduleType { get; set; }
        public string moduleImageUrl { get; set; }
        public string moocCourseProviderName { get; set; }
        public int state { get; set; }
        public string metaInformation { get; set; }
        public int? lessonId { get; set; }

        public int moocProviderId { get; set; }
        public double completionLevel { get; set; }
        public bool isComplete { get; set; }
        public DateTime? enrolledOn { get; set; }
        public Nullable<DateTime> completedOn { get; set; }
        public List<AssessmentDetail> AssessmentDetails { get; set; }
    }

    public class UserCompletionRatioWithLeaderBoardAndWalletPoints: UserCompletionRatio
    {
        public string leaderBoardPoint { get; set; }
        public string enrollmentCost { get; set; }
    }

    public class JourneyModuleAnalytics : UserCompletionRatio
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public int userStatus { get; set; }

        public string userFullName { get; set; }
        public bool isAssigned { get; set; }
        public DateTime? moduleAddedOn { get; set; }
    }

    public class JourneyUserModulesAnalytics
    {
        public int totalCount { get; set; }
        public List<JourneyModuleAnalytics> journeyModuleAnalytics { get; set; }
    }

    public class UserModuleCompletionDetailsWithUDFValues
    {
        public UserModuleCompletionDetailsWithUDFValues()
        {
            this.completionRatio = 0;
        }
        public double averageCompletionPercentage { get; set; }
        public double completionRatio { get; set; }
        public int skillCount { get; set; }

        public double completedAudiencesCount { get; set; }
        public int userId { get; set; }
        public string userName { get; set; }
        public int associatedManagerLevel { get; set; }
        public int moduleCount { get; set; }
        public int moduleAssignmentCount { get; set; }
        public Nullable<DateTime> journeyStartDate { get; set; }
        public double journeyDuration { get; set; }
        public int journeyModules { get; set; }
        public List<IDictionary<string, Object>> userDefinedFields { get; set; }
    }

    public class CompletionRatioWithUDFSummary
    {
        public List<OrganizationMetaFieldWithValuesSummary> organizationMetaFieldSummary { get; set; }
        public List<UserModuleCompletionDetailsWithUDFValues> userCompletionRatioSummary { get; set; }
    }

    public class TeamCompletionRatioWithUDFSummary : CompletionRatioWithUDFSummary
    {
        public List<ManagerTypeDefinition> managerTypeDefinitions { get; set; } = new List<ManagerTypeDefinition>();
    }

    public class UDFCompletionRatio
    {
        public string UDFName { get; set; }
        public string UserName { get; set; }
        public string UDFId { get; set; }
        public string UserEmail { get; set; }
        public int LearnersCount { get; set; }
        public int CoursesCount { get; set; }
        public double AvgCompletionPercentage { get; set; }
        public double completionRatio { get; set; }
        public string UserDisplayName { get; set; }
        public int UserId { get; set; }
    }

    public class CompletionRatioUDFRequest
    {
        public int metaDataId { get; set; }
        public string itemId { get; set; }
    }

    public class UDFCompletionRatioResponse
    {
        public List<OrganizationMetaField> OrganizationMetaFields { get; set; }
        public List<UDFCompletionRatio> CompletionRatio { get; set; }
    }

    public class CompletionRatioProgramSummary
    {
        public int skillId { get; set; }
        public string skillName { get; set; }
        public int modulesCount { get; set; }
        public string programName { get; set; }
        public int programId { get; set; }
        public double completionRatio { get; set; }
        public int learnersCount { get; set; }
        public double completedAudiencesCount { get; set; }
        public double averageCompletionPercentage { get; set; }
        public int moduleAudiencesCount { get; set; }
    }

    public class CompletionRatioForSkill
    {
        public int userId { get; set; }
        public string userFullName { get; set; }
        public string userName { get; set; }
        public string moduleName { get; set; }
        public int moduleType { get; set; }
        public double completionLevel { get; set; }
        public DateTime? enrolledOn { get; set; }
        public int moduleId { get; set; }
        public bool isComplete { get; set; }
        public DateTime? completedOn { get; set; }
        public int moocProviderId { get; set; }
        public string moocCourseProviderName { get; set; }
        public string userEmail { get; set; }
    }


    public class ModulesCountByType
    {
        public int moduleType { get; set; }
        public int count { get; set; }
        public int moocPartnerId { get; set; }
        public string moocCourseProviderName { get; set; }

    }

    public class ModuleAssignmentWeightAverageList
    {
        public int moduleId { get; set; }
        public int assignmentCount { get; set; }
        public double completionAverage { get; set; }
        public double weightedAverage { get; set; }
    }

    public class ModuleInfo
    {
        public int moduleId { get; set; }
        public string moocCourseProviderName { get; set; }
        public int moocPartnerId { get; set; }
        public int moduleType { get; set; }
        public int state { get; set; }
		public float searchScore { get; set; }
    }
    public enum BreakDownCategory
    {
        CATEGORY_1 = 1, // breakdown level 0  percent
        CATEGORY_2 = 2, // breakdown level 1 to 99 percent
        CATEGORY_3 = 3 // breakdown level 100 percent 
    }

    public class ReporteesCompetencyMap
    {
        public List<CompetencyLevelWithSkill> competencyLevels { get; set; } = new List<CompetencyLevelWithSkill>();
        public List<ManagerTypeDefinition> managerTypeDefinitions { get; set; } = new List<ManagerTypeDefinition>();
        public List<LearnerSkillCompletionDetails> reporteesCompetencyList { get; set; } = new List<LearnerSkillCompletionDetails>();
        public List<ProgramCategory> programCategories { get; set; } = new List<ProgramCategory>();
    }

    public class LearnerSkillCompletionDetails
    {
        public int skillId { get; set; }
        public string skillName { get; set; }
        public string skillImageUrl { get; set; }
        public string learnerName { get; set; }
        public string learnerUserName { get; set; }
        public string learnerImageUrl { get; set; }
        public bool isSelfEnrolled { get; set; }
        public int modulesCount { get; set; }
        public int associatedManagerLevel { get; set; }
        public double completionRatio { get; set; }
        public int level { get; set; }
        public int learnerId { get; set; }
        public int programId { get; set; }
        public string programName { get; set; }
        public int programCategoryId { get; set; }
    }

    public class ModuleAnalyticsByUserReqeuest
    {
        public int moduleType { get; set; }
        public int breakdownCategory { get; set; }
        public int moocPartnerId { get; set; }
    }

    public class ManagerSummary
    {
        public ManagerSummary()
        {
            this.completionLevel = 0;
            this.completionRatio = 0;
            this.skillsCount = 0;
            this.modulesCount = 0;
            this.learnerSkillsCount = 0;
            this.learnerSkillsCount = 0;
            this.learnerCompletionRatio = 0;
        }
        public string managerName { get; set; }
        public int directLearners { get; set; }
        public int associatedManagerLevel { get; set; }
        public int indirectLearners { get; set; }
        public double completionRatio { get; set; }
        public double learnerCompletionRatio { get; set; }
        public double completionLevel { get; set; }
        public int skillsCount { get; set; }
        public int modulesCount { get; set; }
        public int learnerSkillsCount { get; set; }
        public int learnerModulesCount { get; set; }
        public int managerId { get; set; }
        public List<ManagerDrillDownData> managerDrilldownList { get; set; } = new List<ManagerDrillDownData>();

    }


    public class ManagerDrillDownData
    {
        public int associatedManagerType { get; set; }
        public int directLearners { get; set; }
        public double completionRatio { get; set; }
        public int journeyCount { get; set; }
    }

    public class ManagerCompletionRatioSummary
    {
        public List<ManagerSummary> managerSummary { get; set; } = new List<ManagerSummary>();
        public List<ManagerTypeDefinition> managerTypeDefinitions { get; set; } = new List<ManagerTypeDefinition>();
    }
    public class LearnerAnalyticsSummary
    {
        public LearnerAnalyticsSummary()
        {
            this.skillCount = 0;
            this.modulesCount = 0;
        }
        public string managerName { get; set; }
        public int managerId { get; set; }
        public int journeyCount { get; set; }
        public int directLearners { get; set; }
        public int skillCount { get; set; }
        public int modulesCount { get; set; }
        public int learnerJourneyCount { get; set; }
        public int learnerCompletionRatio { get; set; }
        public Nullable<DateTime> journeyStartDate { get; set; }
        public double journeyDuration { get; set; }
        public int journeyModules { get; set; }


        public int associatedManagerLevel { get; set; }
        public double completionPercentage { get; set; }

        public List<ManagerDrillDownData> managerDrilldownList { get; set; } = new List<ManagerDrillDownData>();
    }

    public class ManagerJourneyDetails
    {
        public Nullable<DateTime> managerJourneyStartDate { get; set; }
        public double managerJourneyDuration { get; set; }
        public int managerJourneyModules { get; set; }
        public int skillCount { get; set; }
        public int moduleCount { get; set; }
        public double completionPercentage { get; set; }

        public ManagerJourneyDetails()
        {
            this.skillCount = 0;
            this.moduleCount = 0;
            this.completionPercentage = 0;
        }
    }
    public class ManagerLearnerAnalyticsSummary
    {
        public List<LearnerAnalyticsSummary> learnerAnalytics { get; set; } = new List<LearnerAnalyticsSummary>();
        public ManagerJourneyDetails managerJourney { get; set; } = new ManagerJourneyDetails();
    }

    public class MyTeamsSummary
    {
        public MyTeamsSummary()
        {
            this.reportees = new List<TeamSummayByManagerType>();
            this.organization = new List<TeamSummayByManagerType>();
            this.peers = new List<TeamSummayByManagerType>();
            this.learningTeams = new List<TeamSummayByManagerType>();
        }
        public List<TeamSummayByManagerType> reportees { get; set; }
        public List<TeamSummayByManagerType> organization { get; set; }
        public List<TeamSummayByManagerType> peers { get; set; }
        public List<TeamSummayByManagerType> learningTeams { get; set; }
        public List<ManagerTypeDefinition> managerTypeDefinitions { get; set; } = new List<ManagerTypeDefinition>();
        public List<TeamSummaryByLearningTeam> learningTeamInfo { set; get; }

    }

    public class TeamSummaryByLearningTeam
    {
        public int teamId { set; get; }
        public int totalMemberCount { set; get; }
    }
    public class TeamSummayByManagerType
    {
        public int ManagerType { get; set; }
        public TeamAnalyticsSummary teamSummary { get; set; }
    }
    public class TeamAnalyticsSummary
    {
        public int skillCount { get; set; }
        public int moduleCount { get; set; }
        public double completionRatio { get; set; }
        public int timeSpent { get; set; }
        public int userCount { get; set; }
    }

    public class UserManagerInfo
    {
        public int userId { get; set; }
        public int managerId { get; set; }
        public int managerTypeId { get; set; }
        public string managerName { get; set; }
        public string managerEmail { get; set; }
        public string managerTypeName { get; set; }
    }

    public class UserUdfForReport
    {
        public int userId { get; set; }
        public List<OrganizationMetaField> userDefinedFields { get; set; }
        public List<UserManagerInfo> managerList { get; set; }
    }

    public class FileDetail
    {
        public string fileName { get; set; } = "ExportData.xlsx";
        public List<ContentLanguage> contentLanguages { get; set; }

        public FileDetail()
        {
            Regex illegalInFileName = new Regex(@"[\\/:*?""<>|]");
            fileName = illegalInFileName.Replace(fileName, "-");
        }
    }

    public class CompletionRatioForModuleByUser : FileDetail
    {
        public int userId { get; set; }
        public int programId { get; set; }
        public int moduleType { get; set; }
        public int isComplete { get; set; }
        public int inProgress { get; set; }
        public int notStarted { get; set; }
        public int skillId { get; set; }
        public int fieldId { get; set; }
        public string fieldValue { get; set; }
        public string workSheetName { get; set; }
        public string moduleUserId { get; set; }
        public int timezoneOffsetInMins { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
    }

    public class CompletionRatioForUserDefined : FileDetail
    {
        public int fieldId { get; set; }
        public string fieldValue { get; set; }
        public string workSheetName { get; set; } 
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
    }

    public class ModuleAssessmentDetail
    {
        public int ModuleId { get; set; }
        public List<AssessmentDetail> AssessmentDetails
        {
            get
            {
                if (!string.IsNullOrEmpty(this.AssesmentDetailsJson))
                {
                    return JsonConvert.DeserializeObject<List<AssessmentDetail>>(this.AssesmentDetailsJson);
                }
                else
                {
                    return null;
                }
            }
        }
        [JsonIgnore]
        public string AssesmentDetailsJson { get; set; }
    }

    public class AssessmentDetail
    {
        public int ActivityId { get; set; }
        public string ActivityName { get; set; }
        public decimal? UserScorePercentage { get; set; }
        public string Result { get; set; }
    }

    public class ModuleAnalyticsSearchRequest
    {
        public string searchText { get; set; }
        public int skipCount { get; set; } = 0;
        public int takeCount { get; set; } = 50;
        public bool fetchAll { get; set; } = false;
        /// <summary>
        /// Activity type to filter the modules
        /// </summary>
        public ActivityTypes? activityType { get; set; } = null;

        /// <summary>
        /// enrollmentType for filtering the journey in periodic journey reminder summary 
        /// </summary>
        public PeriodicReminderEnrollmentType? enrollmentType { get; set; } = null;

    }
}