using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.DTOs.Admin.Analytics
{
    public class UserLoginMetricByRole
    {
        public UserLoginMetricByRole()
        {
            metrics = new List<UserLoginMetric>();
        }
        public List<UserLoginMetric> metrics { get; set; }
        public string roleName { get; set; }
    }

    public class UserLoginMetric
    {
        public DateTime loginDate { get; set; }

        public int loginUserCount { get; set; }
    }

    public class UserUsageAnalyticsRequest : FileDetail
    {
        public int limit { get; set; }
        public int offset { get; set; }
        public DateTime? startTime { get; set; }
        public DateTime? endTime { get; set; }
        public string[] sortBy { get; set; }
        public string order { get; set; }
    }

    public class ExportUserUsageAnalytics : UserUsageAnalyticsRequest
    {
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }
        public List<ExcelField> excelColumns { get; set; }
    }

    public class ExportUserDetails : FileDetail
    {
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }
        public List<ExcelField> excelColumns { get; set; }
        public string userStatus { get; set; }
        public bool includeDeletedUser { get; set; }
    }
}