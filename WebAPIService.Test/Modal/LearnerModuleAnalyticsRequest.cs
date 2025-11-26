using System;
using System.Collections.Generic;

namespace WebAPIService.Test.Modal
{
    public class LearnerModuleAnalyticsRequest
    {
        public int? offset { get; set; }
        public int? fetchCount { get; set; }
        public int?[] fieldId { get; set; }
        public string[] fieldValue { get; set; }
        public int? managerId { get; set; }
        public int? managerTypeId { get; set; }
        public bool? fetchNestedReportees { get; set; }
        public int? userId { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string userName { get; set; }
        public string email { get; set; }
        public int[] userContexts { get; set; }
        public int? userStatus { get; set; }
        public int? programId { get; set; }
        public int? skillId { get; set; }
        public int?[] moduleId { get; set; }
        public int? moduleType { get; set; }
        public int? partnerId { get; set; }
        public DateTime? moduleFromDate { get; set; }
        public DateTime? moduleToDate { get; set; }
        public bool? isComplete { get; set; }
        public bool? inProgress { get; set; }
        public bool? notStarted { get; set; }
        public DateTime? fromTimePeriod { get; set; }
        public DateTime? toTimePeriod { get; set; }
        public int? timezoneOffsetInMins { get; set; }
        public string orderBy { get; set; }
        public string orderByType { get; set; }
        public bool? fetchCompletionDetails { get; set; }
        public bool? fetchLastAccessedOn { get; set; }
        public bool? fetchUdfDetails { get; set; }
        public bool? fetchManagerDetails { get; set; }
        public bool? fetchAssesmentDetail { get; set; }
        public bool? fetchActivityAnalytics { get; set; }
        public bool? fetchModuleSpecificDetails { get; set; }
        public bool? fetchAssesmentResult { get; set; }
        public bool? fetchIltDetails { get; set; }
        public bool? fetchTotalCount { get; set; }
        public bool? isReport { get; set; }
        public int?[] journeyId { get; set; }
        public bool? includeInActiveUsers { get; set; }
        public string searchText { get; set; }
        public bool fetchCountByStatus { get; set; } = false;
        public bool fetchJourneySpecificDetails { get; set; } = false;
        public bool toExportAsCSV { get; set; } = false;
        public List<string> withPrimaryTags { get; set; } = new List<string>();
        public List<string> withSecondaryTags { get; set; } = new List<string>();
        public List<string> uId { get; set; } = new List<string>();
        public int datePeriodType { get; set; }
        public bool isMyPeopleReport { get; set; }
    }
}
