using Refit;
using System.Collections.Generic;
using System.Threading.Tasks;
using System.Web.Http;
using WebAPIService.Test.Modal;

namespace WebAPIService.Test.Interfaces
{
    internal interface IAnalytics
    {
        [Get("/api/analytics/getLearnerModuleAnalytics")]
        Task<ApiResponse<List<Dictionary<string,object>>>> getLearnerModuleAnalytics([FromUri(Name = "")] LearnerModuleAnalyticsRequest request);
    }
}
