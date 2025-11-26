using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportBySkillsResponse
    {
        public int skillId { get; set; }
        public string skillName { get; set; }
        public int userCount { get; set; }
        public int moduleCount { get; set; }
        public int skillCount { get; set; }
        public int assesmentCount { get; set; }
        public int assesmentUserCount { get; set; }
        public decimal passPercentage { get; set; }
        public decimal averageScore { get; set; }
        public decimal participationPercentage { get; set; }
        public decimal completionPercentage { get; set; }
    }
}