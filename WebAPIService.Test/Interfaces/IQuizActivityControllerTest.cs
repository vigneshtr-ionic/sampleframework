using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.quiz;

namespace WebAPIService.Test.Interfaces
{
    public interface IQuizActivityControllerTest
    {
        [Get("/api/quiz/getQuizForParticipant")]
        Task<ApiResponse<ParticipantQuiz>> GetQuizForParticipant(int quizId, bool isLearner, int? moduleId, bool isHostedModule);
        [Get("/api/quiz/startParticipantQuiz/{activityId}")]
        Task<ApiResponse<bool>> StartParticipantQuiz(int activityId, int? moduleId, bool isHostedModule);
        [Post("/api/quiz/submitQuizResponsesForParticipant")]
        Task<ApiResponse<dynamic>> SubmitQuizResponsesForParticipant([Body] ParticipantQuizRequest request, int? moduleId, bool isHostedModule);
    }
}
