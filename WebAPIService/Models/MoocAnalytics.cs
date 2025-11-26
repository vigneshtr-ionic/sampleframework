using System;
using System.Collections.Generic;
using WebApiService.DbModels;

namespace WebApiService.Models
{
    public class MoocAnalytics
    {
        public int partnerId { get; set; }
        public string partnerCourseid { get; set; }
        public int completionPercentage { get; set; }
        public DateTime? enrolledOn { get; set; }
        public DateTime completedOn { get; set; }
        public DateTime? lastAccessedOn { get; set; }
        public string userName { get; set; }
        public int userId { get; set; }
        public int timeSpent { get; set; } //the consumer will send the necessary units that skilltron expects
        public decimal? score { get; set; }
        public int attempts { get; set; }
        public int remainingAttempts { get; set; }
        public string assessmentResult { get; set; }
        public string proctoringResult { get; set; }
        public string overallResult { get; set; }
    }
    public class MoocBulkUpdate :Module_Audiences
    {
        public bool shouldFireEvent { get; set; }
        public bool enrollingForFirstTime { get; set; }

    }

    public class MoocModuleDetails
    {
        public int partnerId { get; set; }
        public string partnerCourseId { get; set; }
        public int moduleId { get; set; }
        public int moocCourseId { get; set; }
        public int skillId { get; set; }

    }


    public class MoocAnalyticsRequest
    {
        public int partnerId { get; set; }
        public List<MoocAnalytics> data { get; set; }
    }

    public class MoocAnalyticsResponse
    {
        public int successCount { get; set; }
        public int failedCount { get; set; }
        public List<MoocAnalytics> failedObjects { get; set; } = new List<MoocAnalytics>();
    }
}