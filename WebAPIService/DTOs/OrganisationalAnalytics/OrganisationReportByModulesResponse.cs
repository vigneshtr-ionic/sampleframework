using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportByModulesResponse
    {
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public string moduleImage { get; set; }
        public int ModuleType { get; set; }
        public int skillId { get; set; }
        public string skillName { get; set; }
        public int userCount { get; set; }
        public decimal averageScore { get; set; }
        public int participationCount { get; set; }
        public int completionCount { get; set; }
        public int assesmentCount { get; set; }
        public int assesmentUserCount { get; set; }
        public decimal passPercentage { get; set; }
    }
}