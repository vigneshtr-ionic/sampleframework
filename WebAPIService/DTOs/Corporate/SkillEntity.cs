using System;
using System.Collections.Generic;
using WebApiService.AppClasses;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.Corporate.Interface;

namespace WebApiService.DTOs
{
    [Serializable]
    public class SkillInfo
    {
        public int skillId { get; set; }
        [FormulaInjectionValidtor]
        public string name { get; set; }
        [FormulaInjectionValidtor]
        public string description { get; set; }
        public string imageUrl { get; set; }
        public int programId { get; set; }
        public string programName { get; set; }
        public string programDescription { get; set; }
        public int? programCategoryId { get; set; }
        public string programCategoryName { get; set; }
        public int? disprzSkillId { get; set; }
        public int programType { get; set; }
    }

    [Serializable]
    public class SkillCreationRequest : SkillInfo
    {
        public string skillUserRoleName { get; set; }
        public int userContext { get; set; }
        public int competencyLevel { get; set; } = 0;
    }

    [Serializable]
    public class SkillMappingRequest : SkillInfo
    {
        public int competencyLevel { get; set; } = 0;
        public int userCount { get; set; }
        public bool isMandatory { get; set; }
        public int? targetProficiencyLevel { get; set; }
        public DateTime? updatedOn { get; set; }
    }

    public class SkillInfoForUser : SkillInfo
    {
        public int userId { get; set; } = 0;
    }


    [Serializable]
    public class SkillEntity : SkillCreationRequest
    {        
        public int authorUserId { get; set; }
        public string programCategoryName { get; set; }
        public int modulesCount { get; set; }
        public int skillMastersCount { get; set; }
        public int learnersCount { get; set; }
        public int programId { get; set; }
        public int programType { get; set; }
        public List<CompetencyLevel> competencyLevels { get; set; }
        public List<ProgramCategory> allProgramCategories { get; set; } = new List<ProgramCategory>(); // TO BE MOVED OUTSIDE THIS CLASS
        public int sortOrder { get; set; } = 0;
        public bool isAccessible { get; set; }
        public bool isSkill { get; set; }
		public float searchScore { get; set; }
		public DateTime updatedOn { get; set; }
		public List<ModuleCounts> moduleCountsList { get; set; }
		public string authorUserName { get; set; }        
        public int programCount { get; set; }
        public int programCategoriesCount { get; set; }
        public int createdByMeCount { get; set; }
        public int createdByOthersCount { get; set; }
    }

    public class SkillMappingUpdate: SkillMappingRequest
    {
        public int userId { get; set; }
        public int userContext { get; set; }
        public int competencyLevel { get; set; }
        public bool isSkillDrivenEnrolment { get; set; } = false;
    }

	public class ModuleCounts
	{
		public int moduleType { get; set; }
		public int count { get; set; }
	}

    [Serializable]
    public class SkillTrainerSearchingResult : SkillEntity, ISearchScorable
    {
        public float searchScore { get; set; } = 0;        
    }

    public class SkillEntityForLearner : SkillEntity
    {
        //public int peersAheadCount { get; set; } -  CAN BE REMOVED
        public int peersCount { get; set; }
        public int completionPercentage { get; set; }
        public bool isEnrolled { get; set; } = true;
        public bool isSelfEnrolled { get; set; } = false;
        public string programImageUrl { get; set; }
        public int explorableModulesCount { get; set; }
        public int artifactsCount { get; set; }
        public bool isSkillPinned { get; set; }
    }

    public class LearnerModuleCompletionExportRequest
    {
        public int skillId { get; set; }
        public List<ExcelField> excelFields { get; set; } = new List<ExcelField>();
    }

    public class ExcelField
    {
        public string fieldName { get; set; } // Name of the property to lookup the value in a data dictionary for the Excel column
        public string fieldDisplayName { get; set; } // The Column in the Excel report
        public string dataType { get; set; }
        public bool isStringType()
        {
            return !string.IsNullOrEmpty(dataType) && dataType == "string";
        }
    }

    public class CompetencyLevel
    {
        public int level { get; set; }
        public int associatedSkillId { get; set; }
        public string levelName { get; set; }
        public string levelDescription { get; set; }
    }

    public class CompetencyLevelWithSkill : CompetencyLevel
    {
        public int associatedSkillId { get; set; }
    }

    public class CompetencyImportRequest
    {
        public string name { get; set; }
        public string userName { get; set; }
        public string skillName { get; set; }
        public string competency { get; set; }
        public string programCategory { get; set; }
        public string programName { get; set; }
    }

    public class SimpleSkillUserIdentifier {
        public int skillId { get; set; }
        public int userId { get; set; }
    }

    public class SkillAssignmentEmailRequest
    {
        public int skillId { get; set; }
        public List<int> userIds { get; set; }
    }

    public class triggerMappingRequest
    {
        public int mappingId { get; set; }
        public bool assignPushModulesToAllLearners { get; set; }
    }

    public class SkillToExploreDTO
    {
        public int skillId { get; set; }
        public string name { get; set; }
        public string description { get; set; }
        public string imageUrl { get; set; }
        public int programId { get; set; }
        public string programName { get; set; }
        public string programDescription { get; set; }
        public int? programCategoryId { get; set; }
        public string programCategoryName { get; set; }
        public int? disprzSkillId { get; set; }
        public int modulesCount { get; set; }
        public bool isModulesAvailable { get; set; }
        public int learnersCount { get; set; }
        public int artifactsCount { get; set; }
    }

}