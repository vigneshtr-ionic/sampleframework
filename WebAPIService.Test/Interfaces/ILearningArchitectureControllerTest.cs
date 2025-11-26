using Refit;    
using System.Threading.Tasks;
using System.Web.Http;
using WebApiService.DTOs.Corporate;

namespace WebAPIService.Test.Interfaces
{
    public interface ILearningArchitectureControllerTest
    {
        [Post("/api/module/publishselfpacedmodule")]
        Task<ApiResponse<bool>> publishselfpacedmoduleSync(ModulePublishRequest request);

        [Get("api/trainer/getTrainerSkillLevelMeta")]
        Task<ApiResponse<dynamic>>  getTrainerSkillLevelMeta(int skillId);
    }
}
