using DisprzApiTesting;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using WebAPIService.Test.Constants;
using WebAPIService.Test.Interfaces;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using Xunit;
using FluentAssertions;

namespace WebAPIService.Test.Controllers
{
    public class ArtifactControllerTest
    {
        DisprzHttpClientHelper<IArtifactControllerTest> httpClient;
        IArtifactControllerTest service;

        public ArtifactControllerTest()
        {
            httpClient = new DisprzHttpClientHelper<IArtifactControllerTest>("lmsforqa", "QA");
        }

        #region artifactEnrolled - Get enrolled artifacts

        /// <summary>
        /// Getting a learner's artifacts for himself / herself
        /// </summary>
        [Fact]
        public async void Get_Artifact_Enrollments_For_Learner_Self_OkResult()
        {
            //Arrange             
            var userId = UserConstants.VALID_LEANER_ID;

            //Act
            httpClient.setUserId(userId);
            var response = await httpClient.service.artifactEnrolled();

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.count > 0 );
        }

        /// <summary>
        /// Getting a learner's artifacts as another user who does not exist
        /// </summary>
        [Fact]
        public async void Get_Artifact_Enrollments_For_Learner_InValidUser_NotFound()
        {
            //Arrange
            var userId = UserConstants.VALID_LEANER_ID;
            var forUserId = UserConstants.NOT_EXIST_LEANER_ID;

            //Act
            httpClient.setUserId(userId);
            var response = await httpClient.service.artifactEnrolled(forUserId: forUserId);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.NotFound);
        }

        /// <summary>
        /// Getting a learner's artifacts as another user who is a super-admin
        /// </summary>
        [Fact]
        public async void Get_Artifact_Enrollments_For_Learner_AsSuperAdmin_OkResult()
        {
            //Arrange             
            var userId = UserConstants.VALID_SUPER_ADMIN_ID;
            var forUserId = UserConstants.VALID_LEANER_ID;

            //Prepare expected data
            httpClient.setUserId(forUserId);
            var expectedResponse = await httpClient.service.artifactEnrolled();
            var expectedArtifactIds = expectedResponse.Content.results.Select(artifact => artifact.id);

            //Act
            httpClient.setUserId(userId);
            var response = await httpClient.service.artifactEnrolled(forUserId: forUserId);
            var actualArtifactIds = response.Content.results.Select(artifact => artifact.id);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.count > 0);
            Assert.Equal(expectedResponse.Content.count, response.Content.count);
            actualArtifactIds.Should().Equal(expectedArtifactIds);
        }

        /// <summary>
        /// Getting a learner's artifacts as another user who is a valid sub-admin
        /// </summary>
        [Fact]
        public async void Get_Artifact_Enrollments_For_Learner_AsValidSubAdmin_OkResult()
        {
            //Arrange             
            var userId = UserConstants.VALID_SUB_ADMIN_ID;
            var forUserId = UserConstants.VALID_LEANER_ID;

            //Prepare expected data
            httpClient.setUserId(forUserId);
            var expectedResponse = await httpClient.service.artifactEnrolled();
            var expectedArtifactIds = expectedResponse.Content.results.Select(artifact => artifact.id);

            //Act
            httpClient.setUserId(userId);
            var response = await httpClient.service.artifactEnrolled(forUserId: forUserId);
            var actualArtifactIds = response.Content.results.Select(artifact => artifact.id);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.count > 0);
            Assert.Equal(expectedResponse.Content.count, response.Content.count);
            actualArtifactIds.Should().Equal(expectedArtifactIds);
        }

        /// <summary>
        /// Getting a learner's artifacts as another user who is a direct manager
        /// </summary>
        [Fact]
        public async void Get_Artifact_Enrollments_For_Learner_AsDirectManager_OkResult()
        {
            //Arrange             
            var userId = UserConstants.VALID_DIRECT_MANAGER_ID;
            var forUserId = UserConstants.VALID_LEANER_ID;

            //Prepare expected data
            httpClient.setUserId(forUserId);
            var expectedResponse = await httpClient.service.artifactEnrolled();
            var expectedArtifactIds = expectedResponse.Content.results.Select(artifact => artifact.id);

            //Act
            httpClient.setUserId(userId);
            var response = await httpClient.service.artifactEnrolled(forUserId: forUserId);
            var actualArtifactIds = response.Content.results.Select(artifact => artifact.id);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.count > 0);
            Assert.Equal(expectedResponse.Content.count, response.Content.count);
            actualArtifactIds.Should().Equal(expectedArtifactIds);
        }

        /// <summary>
        /// Getting a learner's artifacts as another user who is a indirect manager
        /// </summary>
        [Fact]
        public async void Get_Artifact_Enrollments_For_Learner_AsInDirectManager_OkResult()
        {
            //Arrange             
            var userId = UserConstants.VALID_INDIRECT_MANAGER_ID;
            var forUserId = UserConstants.VALID_LEANER_ID;

            //Prepare expected data
            httpClient.setUserId(forUserId);
            var expectedResponse = await httpClient.service.artifactEnrolled();
            var expectedArtifactIds = expectedResponse.Content.results.Select(artifact => artifact.id);

            //Act
            httpClient.setUserId(userId);
            var response = await httpClient.service.artifactEnrolled(forUserId: forUserId);
            var actualArtifactIds = response.Content.results.Select(artifact => artifact.id);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content.count > 0);
            Assert.Equal(expectedResponse.Content.count, response.Content.count);
            actualArtifactIds.Should().Equal(expectedArtifactIds);
        }

        /// <summary>
        /// Getting a learner's artifacts as another user who is a invalid subadmin
        /// </summary>
        [Fact]
        public async void Get_Artifact_Enrollments_For_Learner_AsValidOtherSubAdmin_NotAuthorized()
        {
            //Arrange             
            var userId = UserConstants.INVALID_SUB_ADMIN_ID;
            var forUserId = UserConstants.VALID_LEANER_ID;

            //Act
            httpClient.setUserId(userId);
            var response = await httpClient.service.artifactEnrolled(forUserId: forUserId);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.Unauthorized);
        }

        /// <summary>
        /// Getting a learner's artifacts as another user who is a invalid subadmin
        /// </summary>
        [Fact]
        public async void Get_Artifact_Enrollments_For_Learner_AsValidOtherManager_NotAuthorized()
        {
            //Arrange             
            var userId = UserConstants.INVALID_MANAGER_ID;
            var forUserId = UserConstants.VALID_LEANER_ID;

            //Act
            httpClient.setUserId(userId);
            var response = await httpClient.service.artifactEnrolled(forUserId: forUserId);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.Unauthorized);
        }
        /// <summary>
        /// Getting a learner's artifacts as another user who is a invalid subadmin
        /// </summary>
        [Fact]
        public async void Get_Artifact_Enrollments_For_Learner_AsValidOtherUser_NotAuthorized()
        {
            //Arrange             
            var userId = UserConstants.INVALID_LEANER_ID;
            var forUserId = UserConstants.VALID_LEANER_ID;

            //Act
            httpClient.setUserId(userId);
            var response = await httpClient.service.artifactEnrolled(forUserId: forUserId);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.Unauthorized);
        }

        #endregion
    }
}
