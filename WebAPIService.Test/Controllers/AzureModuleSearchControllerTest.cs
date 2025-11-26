using DisprzApiTesting;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using WebApiService.DTOs.Corporate;
using WebAPIService.Test.Helpers;
using WebAPIService.Test.Interfaces;
using Xunit;

namespace WebAPIService.Test.Controllers
{
    public class AzureModuleSearchControllerTest
    {
        DisprzHttpClientHelper<IAzureModuleSearchControllerTest> httpClient;
        public AzureModuleSearchControllerTest() 
        {
            httpClient = new DisprzHttpClientHelper<IAzureModuleSearchControllerTest>();
        }
        [Fact]
        public async void NlpSearch_WithInvalidRequests_ReturnsInternalServer()
        {
            //Arrange
            httpClient.setUserId(1); // Admin userId from LxpProQa

            //Act
            var response = await httpClient.service.NlpSearch(new ModuleSearchRequest());

            //Assert
            Assert.True(!response.IsSuccessStatusCode);
            Assert.True(response.StatusCode == HttpStatusCode.InternalServerError);
        }
        [Fact]
        public async void NlpSearch_WithEmptySearch_ReturnsOk()
        {
            //Arrange
            httpClient.setUserId(1); // Admin userId from LxpProQa
            var request = new ModuleSearchRequest { pageSize = 50, stringParameter = string.Empty };

            //Act
            var response = await httpClient.service.NlpSearch(request);

            //Assert
            Assert.True(response.IsSuccessStatusCode);
            Assert.True(response.Content.results.Any());
        }

        [Fact]
        public async void NlpSearch_WithFilterValues_ReturnsOk()
        {
            //Arrange
            httpClient.setUserId(1); // Admin userId from LxpProQa
            var request = new ModuleSearchRequest 
            { 
                pageSize = 50, 
                stringParameter = string.Empty,
                filters = new List<FilterFacet>
                {
                    new FilterFacet
                    {
                        fieldName= "PARTNER_NAME",
                        options = new List<FacetOption>
                        { 
                            new FacetOption 
                            {
                                label="Live Modules",
                                value="Live Modules"
                            }
                        }
                    }
                }
            };

            //Act
            var response = await httpClient.service.NlpSearch(request);

            //Assert
            var liveModuleCount = response.Content.results.Where(w => w.moduleType == 2).Count(); // 2 - Live Module type
            var totalModuleCount = response.Content.results.Count();
            Assert.True(response.IsSuccessStatusCode);
            Assert.True(liveModuleCount == totalModuleCount);
        }

        [Fact]
        public async void NlpSearch_WithDefaultFilterValues_ReturnsOk()
        {
            //Arrange
            httpClient.setUserId(1); // Admin userId from LxpProQa
            var request = new ModuleSearchRequest
            {
                pageSize = 50,
                stringParameter = string.Empty,
                defaultFilters = new List<FilterFacet>
                {
                    new FilterFacet
                    {
                        fieldName= "PARTNER_NAME",
                        options = new List<FacetOption>
                        {
                            new FacetOption
                            {
                                label="Live Modules",
                                value="Live Modules"
                            }
                        }
                    }
                }
            };

            //Act
            var response = await httpClient.service.NlpSearch(request);

            //Assert
            var liveModuleCount = response.Content.results.Where(w => w.moduleType == 2).Count(); // 2 - Live Module type
            var totalModuleCount = response.Content.results.Count();
            Assert.True(response.IsSuccessStatusCode);
            Assert.True(liveModuleCount == totalModuleCount);
        }

        [Fact]
        public async void NlpSearch_WithSkillFilter_ReturnsOk()
        {
            
            //Arrange
            int userId = 1; // admin user id for access token
            var programId = 0;
            var skillId = 0;
            var moduleId = 0;

            httpClient.setUserId(userId);
            
            try
            {
                // Create test data
                programId = await TestHelper.CreateProgram(userId);
                skillId = await TestHelper.CreateSkill(userId, programId);
                moduleId = await TestHelper.CreateModule(userId, skillId);
                await TestHelper.CreateActivities(userId, new List<ModuleActivityRequest>() { DataHelper.WebLinkActivityCreationData(moduleId) });
                await TestHelper.PublishModule(userId, moduleId);

                var request = new ModuleSearchRequest
                {
                    pageSize = 50,
                    stringParameter = string.Empty,
                    skillId = skillId
                };

                //Act
                var response = await httpClient.service.NlpSearch(request);

                //Assert
                Assert.True(response.IsSuccessStatusCode);
                Assert.True(response.Content.results.Where(w => w.moduleId == moduleId).Any());
            }
            finally
            {
                //Clear Test data
                await TestHelper.DeleteModule(userId, moduleId);
                await TestHelper.DeleteSkill(userId, skillId);
                await TestHelper.DeleteProgram(userId, programId);
            }
            
        }

        [Fact]
        public async void UpdateSearchIndex_WithInValidRequest_ReturnsBadRequest()
        {
            //Arrange
            int userId = 1; // admin user id for access token
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.UpdateSearchIndex(new List<int>());

            //Assert
            Assert.True(response.StatusCode == HttpStatusCode.BadRequest);
        }

        [Fact]
        public async void UpdateSearchIndex_WithValidRequest_ReturnsNoContent()
        {
            //Arrange
            int userId = 1; // admin user id for access token
            var programId = 0;
            var skillId = 0;
            var moduleId = 0;
            httpClient.setUserId(userId);
            try
            {
                // Create test data
                programId = await TestHelper.CreateProgram(userId);
                skillId = await TestHelper.CreateSkill(userId, programId);
                moduleId = await TestHelper.CreateModule(userId, skillId);
                await TestHelper.CreateActivities(userId, new List<ModuleActivityRequest>() { DataHelper.WebLinkActivityCreationData(moduleId) });
                await TestHelper.PublishModule(userId, moduleId);

                //Act
                var response = await httpClient.service.UpdateSearchIndex(new List<int> { moduleId });

                //Assert
                Assert.True(response.IsSuccessStatusCode);
                Assert.True(response.StatusCode == HttpStatusCode.NoContent);

            }
            finally
            {
                //Clear Test data
                await TestHelper.DeleteModule(userId, moduleId);
                await TestHelper.DeleteSkill(userId, skillId);
                await TestHelper.DeleteProgram(userId, programId);
            }
        }

        [Fact]
        public async void GetModuleInformation_WithInValidRequest_ReturnsBadRequest()
        {
            //Arrange
            int userId = 1; // admin user id for access token
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.GetModuleInformation(null, false);

            //Assert
            Assert.True(response.StatusCode == HttpStatusCode.BadRequest);
        }

        [Fact]
        public async void GetModuleInformation_WithValidRequestAndNotForLearner_ReturnsOk()
        {
            //Arrange
            int userId = 1; // admin user id for access token
            var programId = 0;
            var skillId = 0;
            var moduleId = 0;
            httpClient.setUserId(userId);
            try
            {
                // Create test data
                programId = await TestHelper.CreateProgram(userId);
                skillId = await TestHelper.CreateSkill(userId, programId);
                moduleId = await TestHelper.CreateModule(userId, skillId);
                await TestHelper.CreateActivities(userId, new List<ModuleActivityRequest>() { DataHelper.WebLinkActivityCreationData(moduleId) });
                await TestHelper.PublishModule(userId, moduleId);

                //Act
                var response = await httpClient.service.GetModuleInformation(new List<int> { moduleId }, false);

                //Assert
                Assert.True(response.IsSuccessStatusCode);
            }
            finally
            {
                //Clear Test data
                await TestHelper.DeleteModule(userId, moduleId);
                await TestHelper.DeleteSkill(userId, skillId);
                await TestHelper.DeleteProgram(userId, programId);
            }
            
        }

        [Fact]
        public async void GetModuleInformation_WithValidRequestAndForLearner_ReturnsOk()
        {
            //Arrange
            int userId = 1; // admin user id for access token
            var programId = 0;
            var skillId = 0;
            var moduleId = 0;
            httpClient.setUserId(userId);
            try
            {
                // Create test data
                programId = await TestHelper.CreateProgram(userId);
                skillId = await TestHelper.CreateSkill(userId, programId);
                moduleId = await TestHelper.CreateModule(userId, skillId);
                await TestHelper.CreateActivities(userId, new List<ModuleActivityRequest>() { DataHelper.WebLinkActivityCreationData(moduleId) });
                await TestHelper.PublishModule(userId, moduleId);

                //Act
                var response = await httpClient.service.GetModuleInformation(new List<int> { moduleId }, true);

                //Assert
                Assert.True(response.IsSuccessStatusCode);
            }
            finally
            {
                //Clear Test data
                await TestHelper.DeleteModule(userId, moduleId);
                await TestHelper.DeleteSkill(userId, skillId);
                await TestHelper.DeleteProgram(userId, programId);
            }
        }

    }
}
