using DisprzApiTesting;
using WebAPIService.Test.Interfaces;
using Xunit;

namespace WebAPIService.Test.Controllers
{
    public class ClassroomModuleControllerTest
    {
        DisprzHttpClientHelper<IClassroomModuleControllerTest> httpClient;
        IClassroomModuleControllerTest service;
        public ClassroomModuleControllerTest()
        {
            httpClient = new DisprzHttpClientHelper<IClassroomModuleControllerTest>();
        }
        /// <summary>
        /// Getting Published batch names of a Classroom module
        /// </summary>
        [Fact]
        public async void Get_Published_Batch_Names_Ok_Result()
        {
            //Arrange
            int moduleId = 1429;
            int userId = 1409;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.getPublishedBatchNames(moduleId);
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK);
        }

        [Fact]
        public async void Get_Published_Batch_Names_Bad_Request()
        {
            //Arrange
            int moduleId = 0;
            int userId = 1409;
            httpClient.setUserId(userId);
            //Act
            var response = await httpClient.service.getPublishedBatchNames(moduleId);
            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.BadRequest);
        }
    }
}
