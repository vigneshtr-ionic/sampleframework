using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportAggregateCountsResponse
    {
        public int SkillCount { get; set; }
        public int ModuleCount { get; set; }
        public int JourneyCount { get; set; }
        public int ModuleUsersCount { get; set; }
        public int AssesmentCount { get; set; }
        public int AssesmentUserCount { get; set; }
        public decimal AssesmentAverageScore { get; set; }
        public decimal AssesmentPassPercentage { get; set; }
        public decimal ModuleParticipationPercentage { get; set; }
        public decimal ModuleCompletionPercentage { get; set; }
    }
}