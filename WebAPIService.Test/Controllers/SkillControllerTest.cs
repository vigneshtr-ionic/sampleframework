using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Net.Http;
using System.Runtime.Remoting.Messaging;
using System.Text;
using System.Threading.Tasks;
using System.Web.UI.WebControls;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using WebAPIService.Test.Interfaces;
using DisprzApiTesting;
using Xunit;
using WebApiService.DTOs.Corporate;
using WebAPIService.Test.Helpers;
using System.Net;

namespace WebAPIService.Test.Controllers
{
    public class SkillControllerTest
    {
        DisprzHttpClientHelper<ISkillControllerTest> skillHttpClient;
        DisprzHttpClientHelper<IProgramControllerTest> programHttpClient;

        public SkillControllerTest()
        {
            skillHttpClient = new DisprzHttpClientHelper<ISkillControllerTest>();
            programHttpClient = new DisprzHttpClientHelper<IProgramControllerTest>();
        }

        [Fact]
        public async void Create_Skill_Not_Authorized_Result()
        {
            int userId = 36; // user with no skill creation permission
            skillHttpClient.setUserId(userId);

            var creationRequest = DataHelper.GetSkillInfo();
            creationRequest.userContext = 2;
            var creationResponse = await skillHttpClient.service.CreateSkill(creationRequest);
            Assert.True(creationResponse.StatusCode == System.Net.HttpStatusCode.Unauthorized);

        }

        [Fact]
        public async void Delete_Skills_Not_Authorized_Result()
        {
            int skillId = 0;
            int userId = 36; // user with no skill deletion permission

            skillHttpClient.setUserId(userId);

            var deletionResponse = await skillHttpClient.service.DeleteSkill(skillId);
            Assert.True(deletionResponse.StatusCode == System.Net.HttpStatusCode.Unauthorized);
        }

        [Fact]
        public async void Get_All_Skills_OkResult()
        {
            //Arrange
            int userId = 1;
            skillHttpClient.setUserId(userId);
            programHttpClient.setUserId(userId);
            var programCreationResponse = await programHttpClient.service.CreateProgram(DataHelper.GetProgramInfo());
            Assert.True(programCreationResponse.StatusCode == System.Net.HttpStatusCode.OK);
            int programId = programCreationResponse.Content;
         
            var creationResponse = await skillHttpClient.service.CreateSkill(DataHelper.GetSkillInfo(programId));
            Assert.True(creationResponse.StatusCode == System.Net.HttpStatusCode.OK);
            int skillId = creationResponse.Content;
            
            //Act
            var response = await skillHttpClient.service.GetAllSkills();

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.Any());
            Assert.IsType<List<SkillInfo>>(response.Content);
            Assert.Contains(response.Content, skill => skill.skillId == skillId);

            var deletionResponse = await skillHttpClient.service.DeleteSkill(skillId);
            Assert.True(deletionResponse.StatusCode == System.Net.HttpStatusCode.OK && deletionResponse.Content == true);


            var programDeletionResponse = await programHttpClient.service.DeleteProgram(programId);
            Assert.True(programDeletionResponse.StatusCode == System.Net.HttpStatusCode.OK);
        }

        [Fact]
        public async Task Get_Modules_BreakUp_Details_ValidSkillId_ReturnsOk()
        {
            int userId = 1;
            int skillId = 1;
            skillHttpClient.setUserId(userId);
            programHttpClient.setUserId(userId);

            var response = await skillHttpClient.service.GetModulesBreakUpDetails(skillId);

            Assert.True(response.StatusCode == HttpStatusCode.OK);
            Assert.NotNull(response.Content);
            Assert.IsType<List<dynamic>>(response.Content);
        }

        [Fact]
        public async Task Get_Modules_BreakUp_Details_NoModules_ReturnsEmptyList()
        {
            int userId = 1;
            int skillId = 2; // Assuming this skill ID has no modules
            skillHttpClient.setUserId(userId);
            programHttpClient.setUserId(userId);

            var response = await skillHttpClient.service.GetModulesBreakUpDetails(skillId);

            Assert.True(response.StatusCode == HttpStatusCode.OK);
            Assert.NotNull(response.Content);
            Assert.Empty(response.Content);
        }
    }
}
