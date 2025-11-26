using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs
{
    public class ActivityLearnerAnalyticsDocumentDetails
    {
        public string userName { get; set; }

        public int userId { get; set; }
        public int userStatus { get; set; }

        public string firstName { get; set; }

        public string lastName { get; set; }

        public string viewerExperienceData { get; set; }

        public string startDate { get; set; }

        public string endDate { get; set; }
    }

    public class DocumentAnalyticsDetailByUser : ActivityLearnerAnalyticsDocumentDetails
    {
        public int viewedPageCount { get; set; }
        public List<OrganizationMetaFieldBase> userFields { get; set; }
        public DateTime viewedOn { get; set; }
        public string mappingMetaData { get; set; }
        public int activityId { get; set; }
    }
    
    public class DocumentAnalyticsByUserRequest: UserSearchRequest
    {
        public int activityId { get; set; }
    }

    public class DocumentPageViewDetail
    {
        public int activityId { get; set; }
        public string contentLanguage { get; set; }
        public int userId { get; set; }
        public int pageIndex { get; set; }
        public int viewedTime { get; set; }
    }

    public class DocumentPageAnalytics
    {
        public int pageNumber { get; set; }
        public int viewedUserCount { get; set; }
        public int avgViewTime { get; set; }
        public int activityId { get; set; }
        public string contentLanguage { get; set; }
    }
}