using DisprzApiTesting;
using WebApiService.DTOs.Activity;
using WebAPIService.Test.Constants;
using WebAPIService.Test.Interfaces;
using Xunit;

namespace WebAPIService.Test.Controllers
{
    public class FlashcardActivityControllerTest
    {
        DisprzHttpClientHelper<IFlashcardActivityControllerTest> httpClient;
        public FlashcardActivityControllerTest()
        {
            httpClient = new DisprzHttpClientHelper<IFlashcardActivityControllerTest>();
        }

        #region HostedModules - FlashcardActivityDetails
        /// <summary>
        /// Getting flashcard activity details for the hosted modules
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_FlashcardActivity_Detail_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID; //ModuleId contains scorm activity in LMSForQA instance DB
            var activityId = HostedModuleConstants.FLASHCARD_ACTIVITY_ID;//Flashcard activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetFlashCardActivity(activityId, forceAnalyticsTracking, isLearner, moduleId, true); 

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.activityId == activityId);
        }
        /// <summary>
        /// Checking bad request for Scorm activity  
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_FlashcardActivity_Detail_BadRequest()
        {
            //Arrange 
            var activityId = HostedModuleConstants.FLASHCARD_ACTIVITY_ID; //Flashcard activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetFlashCardActivity(activityId, forceAnalyticsTracking, isLearner, null, true);

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.BadRequest);
        }

        /// <summary>
        /// Wrong module id validation for Scorm Activity
        /// </summary>

        [Fact]
        public async void Get_Hosted_Module_FlashcardActivity_Detail_NotFound()
        {
            //Arrange
            var moduleId = 1;
            var activityId = HostedModuleConstants.FLASHCARD_ACTIVITY_ID; //Flashcard activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetFlashCardActivity(activityId, forceAnalyticsTracking, isLearner, moduleId, true);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        #endregion

        #region HostedModules - FlashcardActivityQuiz Save
        /// <summary>
        /// Getting flashcard activity details for the hosted modules
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_FlashcardActivity_SaveQuestionResponse_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_QUESTIONACTIVITY_MODULE; //ModuleId contains scorm activity in LMSForQA instance DB
            var questionId = HostedModuleConstants.FLASHCARD_ACTIVITY_QUESTION_ID;//Flashcard activity id from DisprzOriginals database 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            var requestData = new FlashCardQuestionResponse
            {
                answer = "[\"option1\"]",
                answerState = 2 
            };
            //Act
            var response = await httpClient.service.SaveQuestionResponse(questionId, requestData,  moduleId, true);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content);
        }
         
        #endregion
    }
}
