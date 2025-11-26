using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Admin
{
    public class UserDefinedFieldsToSkillsMappingBase
    {
        public int mappingId { get; set; }
        public int userCount { get; set; }
    }
    public class UserDefinedFieldsToSkillsMapping : UserDefinedFieldsToSkillsMappingBase
    {
        public List<SkillMappingRequest> defaultSkills { get; set; } = new List<SkillMappingRequest>();
        public List<OrganizationMetaFieldWithValuesSummary> qualifyingFields { get; set; } = new List<OrganizationMetaFieldWithValuesSummary>();
    }
    public class UserDefinedFieldsToSkillsMappingInternal : UserDefinedFieldsToSkillsMappingBase
    {
        public string defaultSkillsJson { get; set; }
        public string qualifyingFieldsJson { get; set; }
    }

    public class LeaderboardUpdateObject
    {
        public int userId { get; set; }
        public int moduleId { get; set; }
        public string eventIdentifier { get; set; }
    }

    public class LeaderboardRecomputeObject
    {
        public int userId { get; set; }
        public int moduleId { get; set; }
        public double completionPercentage { get; set; }
    }
}