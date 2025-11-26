using DisprzApiTesting;
using System;
using System.Collections.Generic;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.MyJourney;
using WebApiService.Models;
using WebAPIService.Test.Interfaces;
using Xunit;

namespace WebAPIService.Test.Controllers
{
    public class WebhookControllerTest
    {
        DisprzHttpClientHelper<IWebhookControllerTest> httpClient;
        DisprzHttpClientHelper<IAnalytics> analyticsHttpClient;
        public WebhookControllerTest()
        {
            httpClient = new DisprzHttpClientHelper<IWebhookControllerTest>();
            analyticsHttpClient = new DisprzHttpClientHelper<IAnalytics>();
            analyticsHttpClient.baseAddress = "https://analytics-msvc.disprz.com";
        }

        #region UpdateMoocAnalytics
        [Fact]
        public async void Hosted_Module_UpdateMoocAnalytics_OkResult()
        {
            //Arrange 
            var userId = 1339; //Userid in LMSForQA Db
            var request = new MoocAnalyticsRequest
            {
                partnerId = 11,
                data = new List<MoocAnalytics>
                   {
                       new MoocAnalytics
                       {
                           userId = userId,
                           partnerId= 11,
                           completedOn= DateTime.UtcNow,
                           completionPercentage = 100,
                           timeSpent = 10,
                           enrolledOn = DateTime.UtcNow,
                           lastAccessedOn= DateTime.UtcNow,
                           partnerCourseid = "56", // ModuleId from disprz originals,
                           score= 60
                       }
                   }
            };
            Dictionary<String, string> headers = new Dictionary<string, string>();
            headers.Add("Learntron-Api-Token", "yD78bGutEq+0F/rvLdDtIeJQj8XFqmlZM7H7kmMTlMsjDFKDuUyD2sdvt+B0RD6H");
            httpClient.authHeaderHandler.AddHeader(headers);
            //todo: analyticsHttpClient code commented due to unavailability of score in response. Need to uncomment once analytics service updated
            // set the Access-Token
            //analyticsHttpClient.setUserId(1);  // Admin userId

            //Act
            var response = await httpClient.service.updateMoocModuleAnalytics(request);
            //var analytics = await analyticsHttpClient.service.getLearnerModuleAnalytics(new LearnerModuleAnalyticsRequest
            //{
            //    offset = 0,
            //    fetchCount = 10,
            //    userId = userId,
            //    moduleType = (int)ModuleTypes.MOOC,
            //    isComplete = true,
            //    fetchCompletionDetails = true,
            //    fetchAssesmentDetail = true,
            //    fetchModuleSpecificDetails = true,
            //    fromTimePeriod = DateTime.UtcNow.AddMinutes(-10),
            //    toTimePeriod = DateTime.UtcNow,
            //    datePeriodType = 2
            //});
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.successCount == 1);
            //Assert.True(analytics.StatusCode == System.Net.HttpStatusCode.OK && Convert.ToInt32(analytics.Content[0]["averageScore"]) == 60);
        }

        [Fact]
        public async void Hosted_Module_UpdateMoocAnalytic_OkResult()
        {
            //Arrange 

            var request =
                new MoocAnalytics
                {
                    userName = "malcom.d@disprz.com",
                    partnerId = 1,
                    completedOn = DateTime.UtcNow,
                    completionPercentage = 100,
                    timeSpent = 10,
                    enrolledOn = DateTime.UtcNow,
                    lastAccessedOn = DateTime.UtcNow,
                    partnerCourseid = "4068518",
                    score = 60
                };

            var apikey = ApiAccessModerator.generateAccessToken(ApiAccessModerator.generateApiKey("PlatformQA")).accessToken;
            Dictionary<string, string> headers = new Dictionary<string, string>
            {
                { "Learntron-Api-Token", apikey }
            };
            httpClient.authHeaderHandler.AddHeader(headers);
            //todo: analyticsHttpClient code commented due to unavailability of score in response. Need to uncomment once analytics service updated
            // set the Access-Token
            //analyticsHttpClient.setUserId(1);  // Admin userId

            //Act
            var response = await httpClient.service.updateMoocModuleAnalytic(request);
            //var analytics = await analyticsHttpClient.service.getLearnerModuleAnalytics(new LearnerModuleAnalyticsRequest
            //{
            //    offset = 0,
            //    fetchCount = 10,
            //    userName = "malcom.d@disprz.com",
            //    moduleType = (int)ModuleTypes.MOOC,
            //    isComplete = true,
            //    fetchCompletionDetails = true,
            //    fetchAssesmentDetail = true,
            //    fetchModuleSpecificDetails = true,
            //    fromTimePeriod = DateTime.UtcNow.AddMinutes(-10),
            //    toTimePeriod = DateTime.UtcNow,
            //    datePeriodType = 2
            //});
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
            //Assert.True(analytics.StatusCode == System.Net.HttpStatusCode.OK && Convert.ToInt32(analytics.Content[0]["averageScore"]) == 60);
        }
        #endregion

        #region Journey
        [Fact]
        public async void Sync_Journey_Evaluation_OKResult()
        {
            //Arrange 
            var userId = 1316; //Userid in LMSForQA Db
            var request = new JourneySyncRequest
            {
                userId = userId,
                LearningItemId = 43,
                LearningItemType = (int)LearningItemType.OJT,
                dbPointer = "lmsforqa"
            };
            Dictionary<String, string> headers = new Dictionary<string, string>();
            headers.Add("Learntron-Api-Token", "yD78bGutEq+0F/rvLdDtIeJQj8XFqmlZM7H7kmMTlMsjDFKDuUyD2sdvt+B0RD6H");
            httpClient.authHeaderHandler.AddHeader(headers);

            //Act
            var response = await httpClient.service.syncJourneyEvaluations(request);

            //Assert 
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content == true);
        }
        #endregion
    }
}
