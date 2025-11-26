using DisprzApiTesting;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Corporate;
using WebApiService.Models.UserSession;
using WebAPIService.Test.Comparers;
using WebAPIService.Test.Constants;
using WebAPIService.Test.Interfaces;
using Xunit;

namespace WebAPIService.Test.Controllers
{
    public class LearningArchitectureControllerTest
    {
        DisprzHttpClientHelper<ILearningArchitectureControllerTest> skillHttpClient;
        DisprzHttpClientHelper<IProgramControllerTest> programHttpClient;

        public LearningArchitectureControllerTest()
        {
            skillHttpClient = new DisprzHttpClientHelper<ILearningArchitectureControllerTest>();
            programHttpClient = new DisprzHttpClientHelper<IProgramControllerTest>();
        }

        [Fact]
        public async void Get_Modules_BreakUp_Details_NoModules_ReturnsEmptyList()
        {
            int userId = 1;
            int skillId = 2; // Assuming this skill ID has no modules
            skillHttpClient.setUserId(userId);
            programHttpClient.setUserId(userId);

            // Await the async call
            var response = await skillHttpClient.service.getTrainerSkillLevelMeta(skillId);

            Assert.True(response.StatusCode == HttpStatusCode.OK);
            Assert.NotNull(response.Content);
            Assert.Empty(response.Content);
        }

    }
}
