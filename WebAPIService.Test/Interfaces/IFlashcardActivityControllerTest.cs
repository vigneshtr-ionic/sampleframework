using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Activity;
using WebApiService.DTOs.Common;
using WebAPIService.Test.Comparers;

namespace WebAPIService.Test.Interfaces
{
    public interface IFlashcardActivityControllerTest
    {
        [Get("/api/flashcards/getFlashCardActivity/{activityId}/{forceAnalyticsTracking}/{isLearner}")]
        Task<ApiResponse<FlashCardActivity>> GetFlashCardActivity(int activityId, bool forceAnalyticsTracking, bool isLearner, int? moduleId, bool isHostedModule);

        [Post("/api/flashcards/saveQuestionResponse/{questionId}")]
        Task<ApiResponse<bool>> SaveQuestionResponse(int questionId, [Body] FlashCardQuestionResponse userResponse, int? moduleId, bool isHostedModule);
    }
}
