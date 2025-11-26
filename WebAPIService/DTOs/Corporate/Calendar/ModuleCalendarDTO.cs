using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate.Calendar
{
    public class ModuleCalendarDTO
    {
        public List<ManagerTypeDefinition> managerTypeDefinitions { get; set; } = new List<ManagerTypeDefinition>();

        public List<LearnerModuleCalendarDTO> moduleItems { get; set; } = new List<LearnerModuleCalendarDTO>();
    }
    public class CalendarRequestDTO
    {
        public DateTime? startDate { get; set; }
        public DateTime? endDate { get; set; }
        public List<int> userIds { get; set; }
    }

    public class LearnerModuleCalendarDTO
    {
        public int userId { get; set; }
        public string userFullName { get; set; }
        public string userImageUrl { get; set; }
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public string moduleDescription { get; set; }
        public DateTime moduleDate { get; set; } // Will be due date for SP module, scheduled or happened date for live module
        public int moduleType { get; set; }
        public string moduleImageUrl { get; set; }
        public string metaInformation { get; set; }
        public int skillId { get; set; }
        public bool isEnrolledInSkill { get; set; }
        public int enrollmentType { get; set; }
        public int? lessonId { get; set; }
        public string skillName { get; set; }
        public ModuleBatch batchInfo { get; set; }
        public DiscoverabilitySettings discoverabilityData { get; set; }
        public string audienceMeta { get; set; }
        public LiveClassConfig liveClassConfig { get; set; }
        public DateTime? publishDate { get; set; }
        public int programId { get; set; }
        public decimal? modulePrice { get; set; }
        public string programName { get; set; }
        public int state { get; set; }
        public string participationLog { get; set; }
        public bool isComplete { get; set; }
        public int allLearnersCount { get; set; }
        public int completedLearnersCount { get; set; }
        public decimal? moduleCost { get; set; }

    }
}