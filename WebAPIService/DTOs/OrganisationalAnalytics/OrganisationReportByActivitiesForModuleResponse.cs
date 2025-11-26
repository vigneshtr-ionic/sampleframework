using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportByActivitiesForModuleResponse
    {
        public int ActivityId { get; set; }
        public string ActivityName { get; set; }
        public int ActivityTypeId { get; set; }
        public int UserCount { get; set; }
        public int CompletionCount { get; set; }
        public int InProgressCount { get; set; }
        public int NotStartedCount { get; set; }
        public string mappingMetadata { get; set; }
        public int volume { get; set; }

    }
}