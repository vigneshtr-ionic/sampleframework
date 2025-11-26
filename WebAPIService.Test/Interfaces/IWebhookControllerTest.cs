using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.MyJourney;
using WebApiService.Models;

namespace WebAPIService.Test.Interfaces
{
    public interface IWebhookControllerTest
    {
        [Post("/api/webhook/updateMoocModuleAnalytics/bulk")]
        Task<ApiResponse<MoocAnalyticsResponse>> updateMoocModuleAnalytics([Body] MoocAnalyticsRequest request);
        
        [Post("/api/webhook/updateMoocModuleAnalytics")]
        Task<ApiResponse<HttpResponseMessage>> updateMoocModuleAnalytic([Body] MoocAnalytics request);

        [Post("/api/webhook/journey/evaluations/sync")]
        Task<ApiResponse<bool>> syncJourneyEvaluations([Body] JourneySyncRequest request);

    }
}
