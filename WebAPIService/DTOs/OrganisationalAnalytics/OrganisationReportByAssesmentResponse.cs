using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportByAssesmentResponse
    {
        public int ActivityId { get; set; }
        public string ActivityName { get; set; }
        public string ModuleName { get; set; }
        public string SkillName { get; set; }
        public int UserCount { get; set; }
        public int AttemptCount { get; set; }
        public int PassCount { get; set; }
        public decimal AverageScore { get; set; }
    }
}