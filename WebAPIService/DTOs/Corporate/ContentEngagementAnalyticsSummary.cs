using System;
using System.Collections.Generic;
using WebApiService.AppClasses.Enums;
using WebApiService.Controllers.Corporate;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Corporate
{
    public class ContentEngagementAnalyticsSummary
    {
        public int moduleType { get; set; }
        public int activityType { get; set; }
        public double averageTimeSpent { get; set; }
        public int numberOfEnrolledUsers { get; set; }
        public int numberOfActivities { get; set; }
        public double completionRatio { get; set; }
        public string activityTypeName { get; set; }
        public int numberOfModules { get; set; }
        public string programName { get; set; }
        public int programId { get; set; }
        public string partnerName { get; set; }
        public int partnerId { get; set; }
    }

    public class ContentEngagementAnalyticsByModuleType
    {
        public int ModuleType { get; set; }
        public List<ContentEngagementAnalyticsSummary> contentEngagementAnalyticsSummary { get; set; }
    }
    public class ContentEngagementAnalyticsModel
    {
        public int moduleType { get; set; }
        public int activityType { get; set; }
        public DateTime activityStartTime { get; set; }
        public DateTime activityEndTime { get; set; }
        public int numberOfEnrolledUsers { get; set; }
        public int userId { get; set; }
        public Nullable<bool> isComplete { get; set; } = false;
        public int numberOfActivities { get; set; }
        public string activityName { get; set; }
        public string activityTypeName { get; set; }
        public int activityId { get; set; }
        public string programName { get; set; }
        public int programId { get; set; }
        public int moduleId { get; set; }
        public int cumulativeTimeSpent { get; set; }
        public string userName { get; set; }
        public string userFullName { get; set; }
        public int partnerId { get; set; }
        public string partnerName { get; set; }
        public string skillName { get; set; }
        public string moduleName { get; set; }
        public double completionPercentage { get; set; }
    }

    public class ContentEngagementSPAnalytics : FileDetail
    {
        public DateTime? startTime { get; set; }
        public DateTime? endTime { get; set; }
        public int moduleType { get; set; }
        public int activityType { get; set; }
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }
        public List<ExcelField> excelColumns { get; set; }
    }

    public class ContentEngagementLiveAnalytics : FileDetail
    {
        public DateTime? startTime { get; set; }
        public DateTime? endTime { get; set; }
        public int programId { get; set; }
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }
        public List<ExcelField> excelColumns { get; set; }
    }

    public class ContentEngagementMoocAnalytics :FileDetail
    {
        public DateTime? startTime { get; set; }
        public DateTime? endTime { get; set; }
        public int partnerId { get; set; }
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }
        public List<ExcelField> excelColumns { get; set; }
    }

    public class PaginatedContentEngagementDetailedSummary
    {
        public int totalCount { get; set; }
        public List<ContentEngagementDetailedSummary> contentEngagementDetailedSummary { get; set; } = new List<ContentEngagementDetailedSummary>();
    }

    public class PaginatedMOOCContentEngagementDetailedSummary
    {
        public int totalCount { get; set; }
        public List<ContentEngagementDetailedSummary> moocModuleDetailedSummary { get; set; } = new List<ContentEngagementDetailedSummary>();
    }

    public class ContentEngagementDetailedSummaryBase {
        public string userFullName { get; set; }
        public string userName { get; set; }
        public int userID { get; set; }
        public string activityName { get; set; }
        public string moduleName { get; set; }
        public string programName { get; set; }
        public string skillName { get; set; }
        public DateTime? accessedOn { get; set; }
        public DateTime? completedOn { get; set; }
        public Nullable<bool> isComplete { get; set; }
        public List<IDictionary<string, Object>> userDefinedFields { get; set; }
    }

    public class ContentEngagementDetailedSummary : ContentEngagementDetailedSummaryBase
    {
        public double completionPercentage { get; set; }
        public int activityId { get; set; }
        public int moduleId { get; set; }
    }

    public class ContentEngagementDetailedSummaryExport : ContentEngagementDetailedSummaryBase
    {
        
    }

    public class MOOCDetailedSummary
    {
        public string userFullName { get; set; }
        public string userName { get; set; }
        public double completionPercentage { get; set; }
        public string moduleName { get; set; }
        public string programName { get; set; }
        public string skillName { get; set; }
        public List<IDictionary<string, Object>> userDefinedFields { get; set; }
    }

    public class PaginatedLiveModuleDetailedSummary
    {
        public int totalCount { get; set; }
        public List<LiveModuleDetailedSummary> liveModuleDetailedSummary = new List<LiveModuleDetailedSummary>();
    }

    public class LiveModuleDetailedSummary
    {
        public string userFullName { get; set; }
        public string userName { get; set; }
        
        public int userID { get; set; }

        public int moduleId { get; set; }

        public string moduleName { get; set; }

        public string programName { get; set; }

        public double completionPercentage { get; set; }
        public double timeSpent { get; set; }

        public string skillName { get; set; }
        public Nullable<bool> isComplete { get; set; }
        public List<IDictionary<string, Object>> userDefinedFields { get; set; }
    }

    public class LiveModuleDetailedSummaryExport
    {
        public string userFullName { get; set; }
        public string userName { get; set; }
        public string moduleName { get; set; }
        public double timeSpent { get; set; }
        public string skillName { get; set; }
        public Nullable<bool> isComplete { get; set; }
        public List<IDictionary<string, Object>> userDefinedFields { get; set; }
    }

    public class ContentEngagementAnalyticsRequest
    {
        public DateTime startTime { get; set; }
        public DateTime endTime { get; set; }

    }

    public class UsersessionsDetail
    {
        public int userId { get; set; }
        public string browserDetails { get; set; }
    }

    public class UserSessionMetaField: UsersessionsDetail
    {
        public string fieldValue { get; set; }
    }

    public class ContentEngagementDetailedAnalyticsRequest
    {
        public DateTime startTime { get; set; }
        public DateTime endTime { get; set; }
        public int moduleType { get; set; }
        public int activityType { get; set; }
    }

    public class LiveModuleContentEngagementDetailedRequest
    {
        public DateTime startTime { get; set; }
        public DateTime endTime { get; set; }
        public int programId { get; set; }
    }

    public class MoocModuleContentEngagementDetailedRequest
    {
        public DateTime startTime { get; set; }
        public DateTime endTime { get; set; }
        public int partnerId { get; set; }
    }
}