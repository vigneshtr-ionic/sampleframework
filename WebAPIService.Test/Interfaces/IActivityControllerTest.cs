using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebAPIService.Test.Comparers;

namespace WebAPIService.Test.Interfaces
{
    public interface IActivityControllerTest
    {
        [Get("/api/activity/getModuleWithActivitiesForLearner/{moduleId}/{userContext}")]
        Task<ApiResponse<string>> GetModuleWithActivitiesForLearner(int moduleId, int userContext, bool isHostedModule);
        [Get("/api/activity/getDocumentActivityDetails/{activityId}/{forceAnalyticsTracking}/{isLearner}")]
        Task<ApiResponse<DocumentActivityDetails>> GetDocumentActivityDetails(int activityId, bool forceAnalyticsTracking, bool isLearner, int? moduleId, bool isHostedModule);
        [Get("/api/activity/getVideoActivityDetails/{activityId}/{forceAnalyticsTracking}/{isLearner}")]
        Task<ApiResponse<VideoActivityDetails>> GetVideoActivityDetails(int activityId, bool forceAnalyticsTracking, bool isLearner, int? moduleId, bool isHostedModule);
        [Get("/api/activity/getScormDetailsForActivity")]
        Task<ApiResponse<string>> getScormDetailsForActivity(int activityId, int? moduleId, bool isHostedModule);
        [Get("/api/activity/getActivityById/{activityId}/{forceAnalyticsTracking}/{isLearner}")]
        Task <ApiResponse<LearnerModuleActivity>> GetActivityById(int activityId, bool forceAnalyticsTracking, bool isLearner, int? moduleId, bool isHostedModule);
        [Post("/api/activity/updateAnalytics")]
        Task<ApiResponse<bool>> UpdateAnalytics([Body] LearnerActivityAnalytics request, int? moduleId, bool isHostedModule);
        [Post("/api/activity/markActivityCompletionForUsers/{activityId}")]
        Task<ApiResponse<bool>> markActivityCompletionForUsers(int activityId, [Body] List<int> userIds);
        [Post("/api/activity/createActivities")]
        Task<ApiResponse<List<ModuleActivityRequest>>> CreateActivities(List<ModuleActivityRequest> requests);
    }
}
