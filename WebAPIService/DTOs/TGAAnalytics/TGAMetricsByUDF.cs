using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.TGAAnalytics
{
    public class TGAMetricsByUDF
    {
        public string fieldValue { get; set; }
        public int? totalUsers { get; set; }
        public int? totalUsersAttempted { get; set; }
        public int? totalUsersCompleted { get; set; }
        public int? averageTime { get; set; }
        public decimal? attemptedPercentage {
            get
            {
                if (totalUsers.HasValue && totalUsersAttempted.HasValue)
                {
                    return decimal.Round((decimal)totalUsersAttempted.Value / totalUsers.Value * 100, 2);
                }
                return null;
            }
        }
        public decimal? completedPercentage
        {
            get
            {
                if (totalUsers.HasValue && totalUsersCompleted.HasValue)
                {
                    return decimal.Round((decimal)totalUsersCompleted.Value / totalUsers.Value * 100, 2);
                }
                return null;
            }
        }
    }
}