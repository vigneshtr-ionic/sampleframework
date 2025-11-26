using DisprzApiTesting;
using FluentAssertions;
using Newtonsoft.Json;
using System.Collections.Generic;
using System.Linq;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebAPIService.Test.Comparers;
using WebAPIService.Test.Constants;
using WebAPIService.Test.Interfaces;
using Xunit;

namespace WebAPIService.Test.Controllers
{
    public class ModuleControllerTest
    {
        DisprzHttpClientHelper<IModuleControllerTest> httpClient; 
        public ModuleControllerTest()
        {
            httpClient = new DisprzHttpClientHelper<IModuleControllerTest>(); 
        }

        #region HostedModule - Enroll/unenroll
  
        [Fact]
        public async void Enroll_To_Mooc_Hosted_Module_OkResult()
        {
            //Arrange
            var moduleId =  HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID;//ModuleId which mapped to hosted instance from LMSForQA instance DB
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.EnrollToMoocModule(moduleId);
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
        }

        [Fact]
        public async void UnEnroll_To_Mooc_Hosted_Module_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID;//ModuleId which mapped to hosted instance from LMSForQA instance DB 
            var userId = HostedModuleConstants.USER_ID;
            var request = new
            {
                moduleId = moduleId,
                participantId = userId
            };
            httpClient.setUserId(userId);
            //Act
            var response = await httpClient.service.UnEnrollToMoocModule(request);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content);

        }
        #endregion

        #region HostedModule - GetPointsEarned
        [Fact] 
        public async void Hosted_Module_Get_Points_Earned_OkResult()
        {  
            //Arrange
            var moduleId = HostedModuleConstants.DOCUMENT_ACTIVITY_COMPLETED_MODULE;//ModuleId which mapped to hosted instance from LMSForQA instance DB
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetPointsEarnedForModule(moduleId, true);
            var expectedObject = new ModuleCompletionPointsComparer
            {
                modulePoints = 10,// 10 is the module completion points in LMSForQA Db
                assessmentPoints = 0,
                earlyCompletionPoints = 0
            };
            var result = expectedObject.CompareTo(response.Content);
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && result == 0); // 10 is the module completion points in LMSForQA Db
         }
        #endregion

        #region ModuleUser- import/export
        [Fact]
        public async void Import_User_For_Module_OkResult()
        {
            //Arrange

            var moduleId = HostedModuleConstants.ILT_MODULE_ID;
            var skillId = 250;
            var batchId = 2101;
            var path = "C:\\Users\\user\\source\\repos\\Disprz\\WebAPIService.Test\\files\\Excel-Template-For-User-Import-Learning.xlsx";
            var stream = System.IO.File.OpenRead(path);
            httpClient.setUserId(1628);
            var expectedObject = new UserWithMetaData
            {
                Email = "",
                FirstName = "Ajay Learner",
                LastName = "5",
                ProfilePic = null,
                ReasonCode = 0,
                RoleName = null,
                UserId = 1499,
                UserName = "AjayS_Learner5",
                consumableProfileLink = "",
                contexts = null,
                profileUrl = null,
                userFullName = "Ajay Learner 5",
                userPreferredLanguage = null,
                userProfileLinks = "{\"profileDocumentLink\":\"\",\"privateDocumentLinks\":[]}",
                userStatus = 1
            };

            //Act
            var response = await httpClient.service.ImportUserForModule(moduleId, skillId, batchId, true, stream);
            var result = JsonConvert.DeserializeObject<List<UserWithMetaData>>(JsonConvert.DeserializeObject(response.Content).ToString());

            //Assert

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
            Assert.True(result.Count == 6);
            Assert.False(!result.Any());
            expectedObject.Should().BeEquivalentTo(result[0]);
        }

        [Fact]
        public async void Import_User_For_Module_EmptyResult()
        {
            //Arrange

            var moduleId = HostedModuleConstants.ILT_MODULE_ID;
            var skillId = 250;
            var batchId = 2064;
            var path = "C:\\Users\\user\\source\\repos\\Disprz\\WebAPIService.Test\\files\\Excel-Template-For-User-Import-Learning.xlsx";
            var stream = System.IO.File.OpenRead(path);
            httpClient.setUserId(1628);

            //Act
            var response = await httpClient.service.ImportUserForModule(moduleId, skillId, batchId, true, stream);
            var result = JsonConvert.DeserializeObject<List<UserWithMetaData>>(JsonConvert.DeserializeObject(response.Content).ToString());

            //Assert

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
            Assert.True(result.Count == 0);
            Assert.False(result.Any());
        }
        #endregion

        #region Mooc - GetMoocUrl
        [Fact]
        public async void Get_MoocUrl_For_Existing_Module()
        {
            //Arrange
            var moduleId = 42;
            var userId = 15;
            httpClient.setUserId(userId);
            var response = await httpClient.service.GetMoocModuleUrl(moduleId);
            Assert.True(response.StatusCode==System.Net.HttpStatusCode.OK && !string.IsNullOrEmpty(response.Content.partnerRedirectUrl));
        }
        [Fact]
        public async void Get_MoocUrl_For_NonExisting_Module()
        {
            //Arrange
            var moduleId = 41;
            var userId = 15;
            httpClient.setUserId(userId);
            var response = await httpClient.service.GetMoocModuleUrl(moduleId);
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        #endregion

        #region Mooc Enrollment
        [Fact]
        public async void Push_To_Mooc_Hosted_Module_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID;//ModuleId which mapped to hosted instance from LMSForQA instance DB
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.pushMoocModule(new SkillModuleRequest
            {
                moduleId = moduleId
            },false);
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
        }

        [Fact]
        public async void Push_To_Mooc_Hosted_Module_NotFound()
        {
            //Arrange
            var moduleId = 41;
            var userId = 15;
            httpClient.setUserId(userId);
            var response = await httpClient.service.pushMoocModule(new SkillModuleRequest
            {
                moduleId = moduleId
            },false);
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        
        [Fact]
        public async void Push_To_Mooc_Hosted_Module_Journey_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID;//ModuleId which mapped to hosted instance from LMSForQA instance DB
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.pushMoocModule(new SkillModuleRequest
            {
                moduleId = moduleId
            },true);
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
        }

        [Fact]
        public async void Push_To_Mooc_Hosted_Module_Journey_NotFound()
        {
            //Arrange
            var moduleId = 41;
            var userId = 15;
            httpClient.setUserId(userId);
            var response = await httpClient.service.pushMoocModule(new SkillModuleRequest
            {
                moduleId = moduleId
            },true);
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        
        [Fact]
        public async void Add_New_Learners_To_Hosted_Mooc_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID;//ModuleId which mapped to hosted instance from LMSForQA instance DB
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.addNewLearnersToMoocModule(new ModulePublishRequest
            {
                moduleId = moduleId,
                selectedLearnerIds = new List<int> { userId }
            });
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
        }

        [Fact]
        public async void Add_New_Learners_To_Hosted_Mooc_NotFound()
        {
            //Arrange
            var moduleId = 41;
            var userId = 15;
            httpClient.setUserId(userId);
            var response = await httpClient.service.addNewLearnersToMoocModule(new ModulePublishRequest
            {
                moduleId = moduleId,
                selectedLearnerIds = new List<int> { userId }
            });
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }

        [Fact]
        public async void Add_New_Learners_To_Hosted_Mooc_In_Thread_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID;//ModuleId which mapped to hosted instance from LMSForQA instance DB
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.addNewLearnersToMoocModuleInThread(new ModulePublishRequest
            {
                moduleId = moduleId,
                selectedLearnerIds = new List<int> { userId }
            });
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
        }
        #endregion
    }
}