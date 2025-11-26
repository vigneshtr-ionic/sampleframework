using Refit;
using System;
using System.IO;
using System.Threading.Tasks;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;

namespace WebAPIService.Test.Interfaces
{
    public interface IModuleControllerTest
    {
        [Post("/api/module/addNewLearnersToMoocModule")]
        Task<ApiResponse<bool>> addNewLearnersToMoocModule(ModulePublishRequest request);

        [Post("/api/module/addNewLearnersToMoocModuleInThread")]
        Task<ApiResponse<bool>> addNewLearnersToMoocModuleInThread(ModulePublishRequest request);

        [Post("/api/module/pushMoocModule")]
        Task<ApiResponse<bool>> pushMoocModule(SkillModuleRequest skillModuleRequest, [Query] bool isJourneyMode = false);

        [Get("/api/module/enrolltomoocmodule/{moduleId}")]
        Task<ApiResponse<bool>> EnrollToMoocModule(int moduleId);

        [Post("/api/module/unEnrollLearner")]
        Task<ApiResponse<bool>> UnEnrollToMoocModule([Body] object classRoomAudienceDetail);

        [Get("/api/module/getPointsEarnedForModule")]
        Task<ApiResponse<ModuleCompletionPoints>> GetPointsEarnedForModule(int moduleId, bool isHostedModule);

        [Get("/api/mooc/url/{moduleId}")]
        Task<ApiResponse<MoocCourseUrls>> GetMoocModuleUrl(int moduleId);

        [Multipart]
        [Post("/api/module/importUserForModule/{moduleId}/{skillId}")]
        Task<ApiResponse<String>> ImportUserForModule(int moduleId, int skillId, [Query] int batchId, [Query] bool canReturnInvalidUsers, [AliasAs("files")] FileStream stream);

        [Post("/api/module/create")]
        Task<ApiResponse<int>> CreateModule(SkillModuleRequest moduleEntity);

        [Get("/api/module/delete/{moduleId}")]
        Task<ApiResponse<bool>> DeleteModule(int moduleId);
    }
}
