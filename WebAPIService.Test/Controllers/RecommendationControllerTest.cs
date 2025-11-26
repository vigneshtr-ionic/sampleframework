using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using DisprzApiTesting;
using WebAPIService.Test.Interfaces;
using Xunit;

namespace WebAPIService.Test.Controllers
{
    public class RecommendationControllerTest
    {
        DisprzHttpClientHelper<IRecommendationControllerTest> httpClient;
        public RecommendationControllerTest()
        {
            httpClient = new DisprzHttpClientHelper<IRecommendationControllerTest>();
        }

        [Fact]
        public async void Get_Recommendations_By_Newly_Added_To_Skills_Ok_Result()
        {
            //Arrange
            int userId = 420; // LxpProQA  user vinoth11
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.getRecommendationBasedOnNewlyAddedToSkills();
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
        }
    }
}
