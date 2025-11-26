using DisprzApiTesting;
using Newtonsoft.Json;
using System.Net.Http;
using WebApiService.DTOs.quiz;
using WebAPIService.Test.Constants;
using WebAPIService.Test.Interfaces;
using Xunit;

namespace WebAPIService.Test.Controllers
{
    public class QuizControllerTest
    {
        DisprzHttpClientHelper<IQuizActivityControllerTest> httpClient;
        public QuizControllerTest()
        {
            httpClient = new DisprzHttpClientHelper<IQuizActivityControllerTest>();
        }

        #region HostedModules - GetQuizActivityDetails
        /// <summary>
        /// Getting quiz activity details for the hosted modules
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_QuizActivity_Detail_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID; //ModuleId contains quiz activity in LMSForQA instance DB
            var activityId = HostedModuleConstants.QUIZ_ACTIVITY_ID;//Quiz activity id from DisprzOriginals database
            var isLearner = true;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetQuizForParticipant(activityId,isLearner, moduleId, true); 

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.quizId == activityId);
        }
        /// <summary>
        /// Checking bad request for quiz activity  
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_QuizActivity_Detail_BadRequest()
        {
            //Arrange 
            var activityId = HostedModuleConstants.QUIZ_ACTIVITY_ID; //Quiz activity id from DisprzOriginals database
            var isLearner = true;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetQuizForParticipant(activityId, isLearner, null, true);

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.BadRequest);
        }

        /// <summary>
        /// Wrong module id validation for quiz activity
        /// </summary>

        [Fact]
        public async void Get_Hosted_Module_QuizActivity_Detail_NotFound()
        {
            //Arrange
            var moduleId = 1;
            var activityId = HostedModuleConstants.QUIZ_ACTIVITY_ID; //Quiz activity id from DisprzOriginals database
            var isLearner = true;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetQuizForParticipant(activityId, isLearner, moduleId, true);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        #endregion

        #region HostedModules - StartParticipantQuiz
        /// <summary>
        /// Starting quiz activity for the participant in the hosted modules instance
        /// </summary>
        [Fact]
        public async void Hosted_Module_QuizActivity_StartParticipant_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID; //ModuleId contains quiz activity in LMSForQA instance DB
            var activityId = HostedModuleConstants.QUIZ_ACTIVITY_ID_1;//Quiz activity id from DisprzOriginals database 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.StartParticipantQuiz(activityId, moduleId, true);  

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content);
        }
        /// <summary>
        /// Checking bad request while starting the quiz by participant
        /// </summary>
        [Fact]
        public async void Hosted_Module_QuizActivity_StartParticipant_BadRequest()
        {
            //Arrange 
            var activityId = HostedModuleConstants.QUIZ_ACTIVITY_ID; //Quiz activity id from DisprzOriginals database 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.StartParticipantQuiz(activityId, null, true);

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.BadRequest);
        }

        /// <summary>
        /// Wrong module id validation  while starting the quiz by participant
        /// </summary>

        [Fact]
        public async void Hosted_Module_QuizActivity_StartParticipant_NotFound()
        {
            //Arrange
            var moduleId = 1;
            var activityId = HostedModuleConstants.QUIZ_ACTIVITY_ID; //Quiz activity id from DisprzOriginals database 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.StartParticipantQuiz(activityId, moduleId, true);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        #endregion

        #region HostedModules - SubmitParticipantQuiz
        /// <summary>
        /// Success result for submit quiz activity by participant
        /// </summary> 
        /// 
        //ToDO: Submit participant test case will work for reattempt quiz or we are passing message in exception. Current exception handle doesn't allow to read message.
        // we need to make this public once the exception handled properly in microservices and monolith.
        internal async void Hosted_Module_QuizActivity_SubmitParticipant_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID; //ModuleId contains quiz activity in LMSForQA instance DB
            var activityId = HostedModuleConstants.QUIZ_ACTIVITY_ID;//Quiz activity id from DisprzOriginals database 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            var request = new ParticipantQuizRequest()
            {
                quizId = activityId,
                participantUserId = userId
            }; 
            //Act
            var response = await httpClient.service.SubmitQuizResponsesForParticipant(request, moduleId, true);
             

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.status == true);
        }
        /// <summary>
        /// Checking bad request while submitting quiz by participant
        /// </summary>
        [Fact]
        public async void Hosted_Module_QuizActivity_SubmitParticipant_BadRequest()
        {
            //Arrange 
            var activityId = HostedModuleConstants.QUIZ_ACTIVITY_ID; //Quiz activity id from DisprzOriginals database 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            var request = new ParticipantQuizRequest()
            {
                quizId = activityId,
                participantUserId = userId
            }; 
            //Act
            var response = await httpClient.service.SubmitQuizResponsesForParticipant(request, null, true);

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.BadRequest);
        }

        /// <summary>
        /// Wrong module id validation while submitting quiz by participant
        /// </summary>

        [Fact]
        public async void Hosted_Module_QuizActivity_SubmitParticipant_NotFound()
        {
            //Arrange
            var moduleId = 1;
            var activityId = HostedModuleConstants.QUIZ_ACTIVITY_ID; //Quiz activity id from DisprzOriginals database 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            var request = new ParticipantQuizRequest()
            {
                quizId = activityId,
                participantUserId = userId
            };
            StringContent httpContent = new StringContent(JsonConvert.SerializeObject(request), System.Text.Encoding.UTF8, "application/json");

            //Act
            var response = await httpClient.service.SubmitQuizResponsesForParticipant(request, moduleId, true);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        #endregion
    }
}
