using DisprzApiTesting;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Corporate;
using WebAPIService.Test.Interfaces;
using Xunit;

namespace WebAPIService.Test.Helpers
{
    public class TestHelper
    {
        public static async Task<int> CreateProgram(int userId)
        {
            var programHttpClient = new DisprzHttpClientHelper<IProgramControllerTest>();
            programHttpClient.setUserId(userId);
            var programCreationResponse = await programHttpClient.service.CreateProgram(DataHelper.GetProgramInfo());
            Assert.True(programCreationResponse.StatusCode == System.Net.HttpStatusCode.OK);
            return programCreationResponse.Content;
        }
        public static async Task<int> CreateSkill(int userId, int programId)
        {
            var skillHttpClient = new DisprzHttpClientHelper<ISkillControllerTest>();
            skillHttpClient.setUserId(userId);
            var skillCreationResponse = await skillHttpClient.service.CreateSkill(DataHelper.GetSkillInfo(programId));
            Assert.True(skillCreationResponse.StatusCode == System.Net.HttpStatusCode.OK);
            return skillCreationResponse.Content;
        }

        public static async Task<int> CreateModule(int userId, int skillId)
        {
            var moduleHttpClient = new DisprzHttpClientHelper<IModuleControllerTest>();
            moduleHttpClient.setUserId(userId);
            var moduleCreationResponse = await moduleHttpClient.service.CreateModule(DataHelper.SelfPacedModuleCreationData(skillId));
            Assert.True(moduleCreationResponse.IsSuccessStatusCode);
            return moduleCreationResponse.Content;
        }

        public static async Task CreateActivities(int userId, List<ModuleActivityRequest> moduleActivities)
        {
            var activityHttpClient = new DisprzHttpClientHelper<IActivityControllerTest>();
            activityHttpClient.setUserId(userId);
            var activitiesCreationResponse = await activityHttpClient.service.CreateActivities(moduleActivities);
            Assert.True(activitiesCreationResponse.IsSuccessStatusCode && activitiesCreationResponse.Content.Any());
        }

        public static async Task PublishModule(int userId, int moduleId)
        {
            var laHttpClient = new DisprzHttpClientHelper<ILearningArchitectureControllerTest>();
            laHttpClient.setUserId(userId);
            var modulePublishResponse = await laHttpClient.service.publishselfpacedmoduleSync(DataHelper.ModulePublishData(moduleId));
            Assert.True(modulePublishResponse.IsSuccessStatusCode);
            Assert.True(modulePublishResponse.Content);
        }

        public static async Task DeleteModule(int userId, int moduleId)
        {
            var moduleHttpClient = new DisprzHttpClientHelper<IModuleControllerTest>();
            moduleHttpClient.setUserId(userId);
            var moduleDeleteResponse = await moduleHttpClient.service.DeleteModule(moduleId);
            Assert.True(moduleDeleteResponse.IsSuccessStatusCode && moduleDeleteResponse.Content);
        }
        public static async Task DeleteSkill(int userId, int skillId)
        {
            var skillHttpClient = new DisprzHttpClientHelper<ISkillControllerTest>();
            skillHttpClient.setUserId(userId);
            var skillDeletionResponse = await skillHttpClient.service.DeleteSkill(skillId);
            Assert.True(skillDeletionResponse.StatusCode == System.Net.HttpStatusCode.OK && skillDeletionResponse.Content == true);
        }
        public static async Task DeleteProgram(int userId, int programId)
        {
            var programHttpClient = new DisprzHttpClientHelper<IProgramControllerTest>();
            programHttpClient.setUserId(userId);
            var programDeletionResponse = await programHttpClient.service.DeleteProgram(programId);
            Assert.True(programDeletionResponse.StatusCode == System.Net.HttpStatusCode.OK);
        }
    }
}
