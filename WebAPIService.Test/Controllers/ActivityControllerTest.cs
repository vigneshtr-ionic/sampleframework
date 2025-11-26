using DisprzApiTesting;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.IO;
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
    public class ActivityControllerTest
    {
        DisprzHttpClientHelper<IActivityControllerTest> httpClient;
        IActivityControllerTest service;
        public ActivityControllerTest()
        {
            httpClient = new DisprzHttpClientHelper<IActivityControllerTest>(); 
        }
        #region HostedModules - GetModuleActivitiesDetail
        /// <summary>
        /// Getting module activity details for the hosted modules
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_Activities_Detail_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID; //ModuleId in LMSForQA instance DB 
            var userContext = 2; //Learner user context 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetModuleWithActivitiesForLearner(moduleId, userContext, true); 
            var output = JsonConvert.DeserializeObject<dynamic>(response.Content);
             
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && output.moduleId > 0);
        } 
        /// <summary>
        /// Wrong module id validation for getting module activities
        /// </summary>

        [Fact]
        public async void Get_Hosted_Module_Activities_Detail_NotFound()
        {
            //Arrange
            var moduleId = 1;
            var userContext = 2; //Learner user context  
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetModuleWithActivitiesForLearner(moduleId, userContext, true);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        #endregion

        #region HostedModules - DocumentActivityDetails  

        /// <summary>
        /// Getting document activity details like pdf, image, ppt for the hosted modules
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_DocumentActivity_Detail_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID; //ModuleId contains document activity in LMSForQA instance DB
            var activityId = HostedModuleConstants.DOCUMENT_ACTIVITY_ID; //document activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetDocumentActivityDetails(activityId, forceAnalyticsTracking, isLearner, moduleId, true);

            var expectedObj = new DocumentActivityDetailsComparer
            {
                activityId = HostedModuleConstants.DOCUMENT_ACTIVITY_ID,
                activityName = "Creating Compelling Proposals",
                isScrom = false,
                isAnimatedPpt =false,
                isXAPI = false,
                isValid =true,

            };

           int result = expectedObj.CompareTo(response.Content);
             
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && result == 0);
        }

        /// <summary>
        /// Checking bad request for document activity details like pdf, image, ppt for the hosted modules
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_DocumentActivity_Detail_BadRequest()
        {
            //Arrange  
            var activityId = HostedModuleConstants.DOCUMENT_ACTIVITY_ID; //document activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetDocumentActivityDetails(activityId, forceAnalyticsTracking, isLearner, null, true);

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.BadRequest);
        }

        /// <summary>
        /// Wrong module id validation for document activity details like pdf, image, ppt for the hosted modules
        /// </summary>

        [Fact]
        public async void Get_Hosted_Module_DocumentActivity_Detail_NotFound()
        {
            //Arrange
            var moduleId = 1;
            var activityId = HostedModuleConstants.DOCUMENT_ACTIVITY_ID;//document activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetDocumentActivityDetails(activityId, forceAnalyticsTracking, isLearner, moduleId, true);

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        #endregion

        #region HostedModules - VideoActivityDetails
        /// <summary>
        /// Getting video activity details for the hosted modules
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_VideoActivity_Detail_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID; //ModuleId contains video activity in LMSForQA instance DB
            var activityId = HostedModuleConstants.VIDEO_ACTIVITY_ID; //video activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetVideoActivityDetails(activityId, forceAnalyticsTracking, isLearner, moduleId, true); 
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.activityId == activityId);
        }
        /// <summary>
        /// Checking bad request for video activity  
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_VideoActivity_Detail_BadRequest()
        {
            //Arrange 
            var activityId = HostedModuleConstants.VIDEO_ACTIVITY_ID;//video activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetVideoActivityDetails(activityId, forceAnalyticsTracking, isLearner, null, true);

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.BadRequest);
        }

        /// <summary>
        /// Wrong module id validation for Video Activity
        /// </summary>

        [Fact]
        public async void Get_Hosted_Module_VideoActivity_Detail_NotFound()
        {
            //Arrange
            var moduleId = 1;
            var activityId = HostedModuleConstants.VIDEO_ACTIVITY_ID;//video activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetVideoActivityDetails(activityId, forceAnalyticsTracking, isLearner, moduleId, true);

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        #endregion

        #region HostedModules - ScromActivityDetails
        /// <summary>
        /// Getting video activity details for the hosted modules
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_ScormActivity_Detail_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID; //ModuleId contains scorm activity in LMSForQA instance DB
            var activityId = HostedModuleConstants.SCORM_ACTIVITY_ID;//scorm activity id from DisprzOriginals database 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.getScormDetailsForActivity(activityId, moduleId, true);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
        }
        /// <summary>
        /// Checking bad request for Scorm activity  
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_ScormActivity_Detail_BadRequest()
        {
            //Arrange 
            var activityId = HostedModuleConstants.SCORM_ACTIVITY_ID; //scorm activity id from DisprzOriginals database 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.getScormDetailsForActivity(activityId, null, true);

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.BadRequest);
        }

        /// <summary>
        /// Wrong module id validation for Scorm Activity
        /// </summary>

        [Fact]
        public async void Get_Hosted_Module_ScormActivity_Detail_NotFound()
        {
            //Arrange
            var moduleId = 1;
            var activityId = HostedModuleConstants.SCORM_ACTIVITY_ID; //scorm activity id from DisprzOriginals database 
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.getScormDetailsForActivity(activityId, moduleId, true);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        #endregion

        #region HostedModules - WebLink /  youtube ActivityDetails
        /// <summary>
        /// Getting video activity details for the hosted modules
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_WebLinkActivity_Detail_OkResult()
        { 
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID; //ModuleId contains scorm activity in LMSForQA instance DB
            var activityId = HostedModuleConstants.WEBLINK_ACTIVITY_ID;//Weblink activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetActivityById(activityId, forceAnalyticsTracking, isLearner, moduleId, true); 

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.activityId == activityId);
        }
        /// <summary>
        /// Checking bad request for Weblink/youtube activity  
        /// </summary>
        [Fact]
        public async void Get_Hosted_Module_WebLink_Detail_BadRequest()
        {
            //Arrange 
            var activityId = HostedModuleConstants.WEBLINK_ACTIVITY_ID; //Weblink activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetActivityById(activityId, forceAnalyticsTracking, isLearner, null, true);

            Assert.True(response.StatusCode == System.Net.HttpStatusCode.BadRequest);
        }

        /// <summary>
        /// Wrong module id validation for Weblink/youtube Activity
        /// </summary>

        [Fact]
        public async void Get_Hosted_Module_WebLink_Detail_NotFound()
        {
            //Arrange
            var moduleId = 1;
            var activityId = HostedModuleConstants.WEBLINK_ACTIVITY_ID; //Weblink activity id from DisprzOriginals database
            var isLearner = true;
            var forceAnalyticsTracking = false;
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetActivityById(activityId, forceAnalyticsTracking, isLearner, moduleId, true);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }
        #endregion

        #region HostedModules - UdpateAnalytics
        [Fact]
        public async void Hosted_Module_UpdateAnalytics_OkResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID;
            var userId = HostedModuleConstants.USER_ID;
            var request = new LearnerActivityAnalytics
            {
                activityId = HostedModuleConstants.FLASHCARD_ACTIVITY_ID,
                analyticsId = 54685,
                analyticsMeta = Convert.ToBase64String(EncryptStringToBytes($"false+{DateTime.UtcNow}", Encoding.UTF8.GetBytes(Convert.ToString(EncryptionKey.DisprzKeyBytes20)), Encoding.UTF8.GetBytes(Convert.ToString(EncryptionKey.DisprzIVBytes201))))
            };
            httpClient.setUserId(userId);
            Dictionary<string, string> headers = new Dictionary<string, string>();
            headers.Add("authToken", AppHelpers.EncodeTo64("false"));
            httpClient.authHeaderHandler.AddHeader(headers);
            //Act
            var response = await httpClient.service.UpdateAnalytics(request, moduleId, true); 

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content == true);
        }
        [Fact]
        public async void Hosted_Module_UpdateAnalytics_MarkCompletionResult()
        {
            //Arrange
            var moduleId = HostedModuleConstants.FLASHCARD_VIDEO_ACTIVITY_MODULE_ID;
            var userId = HostedModuleConstants.USER_ID;
            var request = new LearnerActivityAnalytics
            {
                activityId = HostedModuleConstants.FLASHCARD_ACTIVITY_ID,
                analyticsId = 54685,
                analyticsMeta = Convert.ToBase64String(EncryptStringToBytes($"true+{DateTime.UtcNow}", Encoding.UTF8.GetBytes(Convert.ToString(EncryptionKey.DisprzKeyBytes20)), Encoding.UTF8.GetBytes(Convert.ToString(EncryptionKey.DisprzIVBytes201))))
            };
            httpClient.setUserId(userId);

            Dictionary<string, string> headers = new Dictionary<string, string>();
            headers.Add("authToken", AppHelpers.EncodeTo64("true"));
            httpClient.authHeaderHandler.AddHeader(headers);
            //Act
            var response = await httpClient.service.UpdateAnalytics(request, moduleId, true);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content == true);
        }
        private static byte[] EncryptStringToBytes(string plainText, byte[] Key, byte[] iv)
        {
            // Check arguments.
            if (plainText == null || plainText.Length <= 0)
                throw new ArgumentNullException("plainText");
            if (Key == null || Key.Length <= 0)
                throw new ArgumentNullException("Key");
            byte[] encrypted;
            // Create an Rijndael object
            // with the specified key and IV.
            using (Rijndael rijAlg = Rijndael.Create())
            {
                rijAlg.Key = Key;
                rijAlg.IV = iv;

                // Create an encryptor to perform the stream transform.
                ICryptoTransform encryptor = rijAlg.CreateEncryptor(rijAlg.Key, rijAlg.IV);

                // Create the streams used for encryption.
                using (MemoryStream msEncrypt = new MemoryStream())
                {
                    using (CryptoStream csEncrypt = new CryptoStream(msEncrypt, encryptor, CryptoStreamMode.Write))
                    {
                        using (StreamWriter swEncrypt = new StreamWriter(csEncrypt))
                        {

                            //Write all data to the stream.
                            swEncrypt.Write(plainText);
                        }
                        encrypted = msEncrypt.ToArray();
                    }
                }
            }


            // Return the encrypted bytes from the memory stream.
            return encrypted;

        }
        #endregion

        #region Mark Activity Completed For Users

        [Fact]
        public async void mark_Activity_Completion_For_Users_OkResult()
        {
            //Arrange
            var activityId = HostedModuleConstants.SCORM_ACTIVITY_ID;
            var currentUserId = HostedModuleConstants.USER_ID;

            httpClient.setUserId(currentUserId);

            var userIds = new List<int>() { 43, 44, 45 };

            //Act
            var response = await httpClient.service.markActivityCompletionForUsers(activityId, userIds);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content == true);

        }

        #endregion

    }
}
