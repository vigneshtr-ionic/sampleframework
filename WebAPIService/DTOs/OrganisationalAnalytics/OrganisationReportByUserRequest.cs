using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportByUserRequest
    {
        public int managerId { get; set; }
        public int managerTypeId { get; set; }
        public DateTime? fromTimePeriod { get; set; }
        public DateTime? toTimePeriod { get; set; }
        public int timePeriodType { get; set; }
        public List<int> moduleIds { get; set; }
        public List<int> journeyIds { get; set; }
        public List<int> skillIds { get; set; }
       
    }
    public class FilterOptions
    {
        public string OptionId { get; set; }
        public string Label { get; set; }
    }
}