using Refit;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Web.Http;
using WebApiService.DTOs;
using WebApiService.DTOs.Corporate;

namespace WebAPIService.Test.Interfaces
{
    public interface ISkillControllerTest
    {
        [Get("/api/skill/getAllSkills")]
        Task<ApiResponse<List<SkillInfo>>> GetAllSkills();

        [Post("/api/skill/create")]
        Task<ApiResponse<int>> CreateSkill([Body] SkillEntity skillEntity);

        [Get("/api/skill/deleteSkill/{skillId}")]
        Task<ApiResponse<bool>> DeleteSkill(int skillId);

        [Get("api/skill/getModulesBreakUpDetails")]
        Task<ApiResponse<List<dynamic>>> GetModulesBreakUpDetails(int skillId);

    }
}
