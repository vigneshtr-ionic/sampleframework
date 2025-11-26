using System;
using System.Collections.Generic;
using WebApiService.AppClasses.Enums;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class ModulePublishRequest
    {
        public int moduleId { get; set; }
        public bool autoPublish { get; set; }
        public DateTime? publishDate { get; set; }
        public DateTime moduleDueDate { get; set; }
        public bool toAllLearnersUnderSkill { get; set; }
        public List<int> selectedLearnerIds { get; set; }
        public List<int> additionalLearnerIds { get; set; }
        public List<int> prerequisiteModuleIds { get; set; }
        public List<int> moduleRemedials { get; set; }
        /// <summary>
        /// Defines whether to consider the enrolled skill as skills for the user and show in skill wheel for lxp essentials
        /// </summary>
        public bool isSkillDrivenEnrolment { get; set; } = false;
        public int moduleEnrollmentType { get; set; } = (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT;
        public bool isOptedPublishLater { get; set; }
    }

    public class ClassroomModuleAndBatchDetails
    {
        public int moduleState { get; set; }
        public int moduleID { get; set; }
        public List<int> batchIds { get; set; }
        public List<int> userIds { get; set; }
        public string accessTokenString { get; set; }
        public int moduleType { get; set; }
    }

    public class ClassroomModulePublishReqeust : ModulePublishRequest
    {
        public int batchId { get; set; }
    }

    /// <summary>
    /// Request for module reopen
    /// </summary>
    public class ModuleReopenRequest
    {
        /// <summary>
        /// activities Ids Parsed to update in meta
        /// </summary>
        public List<int> ActivitiesIdsParsed { get; set; }
    }
}