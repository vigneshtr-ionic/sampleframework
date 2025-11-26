using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.K12.Analytics
{
    public class CourseCompletionDetailedStatistics
    {
        public List<OrganizationMetaField> OrganizationMetaFields { get; set; }
        public List<BatchEntity> Batches { get; set; }
        public List<CompletionDrillDown> BatchWiseCompletionDetails { get; set; }
    }
}