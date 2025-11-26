using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportByUDFResponse
    {
        public string fieldName { get; set; }
        public string fieldValue { get; set; }
        public int userCount { get; set; }
        public int skillCount { get; set; }
        public int moduleCount { get; set; }
        public int journeyCount { get; set; }
        public int assesmentCount { get; set; }
        public int assesmentUserCount { get; set; }
        public int listId { get; set; }
        public decimal passPercentage { get; set; }
        public decimal averageScore { get; set; }
        public decimal participationPercentage { get; set; }
        public decimal completionPercentage { get; set; }
    }
}