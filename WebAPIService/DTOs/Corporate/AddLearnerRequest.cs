using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class AddLearnerRequest
    {
        public int skillId { get; set; }
        public List<int> learnerIds { get; set; }
        public int userContext { get; set; }
        public string userRoleName { get; set; }
        public int competencyLevel { get; set; }
        public bool isSelfEnrolled { get; set; } = false;
        /// <summary>
        /// Defines whether to consider the enrolled skill as skills for the user and show in skill wheel for lxp essentials
        /// </summary>
        public bool isSkillDrivenEnrolment { get; set; } = false;
        public List<int> moduleIdsToExclude { get; set; } = new List<int>();
        public string metaData { get; set; }
        public Dictionary<int, int?> usersToTargetProficiencyMap { get; set; } = new Dictionary<int, int?>();
    }

    public class UserSkillsMappingRequest
    {
        public int userId { get; set; }
        public List<SkillMappingRequest> skills { get; set; }
        public int userContext { get; set; }
        public string userRoleName { get; set; }
        public List<OrganizationMetaField> fieldsToUpdate { get; set; }
        public bool isSelfEnrolled { get; set; }
        public bool isSkillDrivenEnrolment { get; set; }
        public List<SkillAndMappedUserIds> skillAndUsers { get; set; }
        public List<int> moduleIdsToExclude { get; set; } = new List<int>();
        public string metaData { get; set; }
        public int moduleIdToMap { get; set; }
        public EnrollmentSource enrollmentSource { get; set; }
    }

    public class SkillAndMappedUserIds
    {
        public int skillId { get; set; }
        public List<int> skillUsers { get; set; }
    }

    public enum EnrollmentSource
    {
        ADD_SKILL = 1
    };

}