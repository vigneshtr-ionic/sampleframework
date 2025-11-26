using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportByBatchesForModuleResponse
    {
        public int BatchId { get; set; }
        public string BatchName { get; set; }
        public DateTime? BatchStartDate { get; set; }
        public DateTime? BatchEndDate { get; set; }
        public int UserCount { get; set; }
        public int AttendedCount { get; set; }
    }
}