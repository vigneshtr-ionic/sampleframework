using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Activity;
using WebApiService.DTOs.Corporate;

namespace WebAPIService.Test.Interfaces
{
    public interface IRecommendationControllerTest
    {
        [Get("/api/learner/getRecommendationBasedOnNewlyAddedToSkills")]
        Task<ApiResponse<RecommendationSearchResult>> getRecommendationBasedOnNewlyAddedToSkills();
    }
}
