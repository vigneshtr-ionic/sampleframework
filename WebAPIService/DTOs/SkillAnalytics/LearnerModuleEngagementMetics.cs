using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs
{
    public class LearnerModuleEngagementMetics
    {
        public int moduleType { get; set; }
        public decimal? averageTimeSpent { get; set; }
        public decimal? completionPercentage { get; set; }
    }

}