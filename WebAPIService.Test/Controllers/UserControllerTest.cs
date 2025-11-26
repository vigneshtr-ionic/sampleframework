using DisprzApiTesting;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net.Http.Headers;
using System.Net.Http;
using System.Net;
using System.Text;
using System.Threading.Tasks;
using WebApiService.DTOs.Common;
using WebAPIService.Test.Constants;
using WebAPIService.Test.Helpers;
using WebAPIService.Test.Interfaces;
using Xunit;
using OfficeOpenXml;
using WebAPIService.Test.Modal;

namespace WebAPIService.Test.Controllers
{
    public class UserControllerTest
    {
        DisprzHttpClientHelper<IUserControllerTest> httpClient;
        public UserControllerTest()
        {
            httpClient = new DisprzHttpClientHelper<IUserControllerTest>();
        }

        #region send email to unused acounts

        [Fact]

        public async void Trigger_Email_For_UnusedAccounts_OkResult()
        {
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);
            var request = new TriggerEmailForUnusedAccountsDTO
            {
                selectedUsers = new List<int> { UserConstants.UN_USED_ACCOUNT_USER_ID },
                userSearchRequest = null
            };

            //Act
            var response = await httpClient.service.triggerUnusedEmailForUsers(request);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content);
        }

        [Fact]
        public async void Trigger_Email_For_All_UnusedAccounts_OkResult()
        {
            var userId = HostedModuleConstants.USER_ID;
            httpClient.setUserId(userId);

            //Act
            var response = await httpClient.service.triggerUnusedEmailForUsers(null);

            //Assert
            Assert.True(response.StatusCode == System.Net.HttpStatusCode.OK && response.Content);
        }

        #endregion
        [Fact]
        public async void SearchUsers_WithContentPermissionUsersForMooc_ReturnOK()
        {
            //Arrange
            var request = new UserSearchRequest
            {
                excludeSelectedUsers = true,
                fetchAllUsers = false,
                fetchOnlyActiveUsers = true,
                fetchUserWithValidEmailIds = false,
                includeSkillScore = false,
                moduleId = 47, // Udemy mooc module id from LxpProQA
                pagingInfo = new PagingInfo
                {
                    pageSize = 25,
                    pageNumber = 1
                },
                restrictToMyUsers = false,
                userContexts = new List<int>() { 2 },
                userIdsToExclude = new List<int>()
            };
            // set the Access-Token
            httpClient.setUserId(1);  // Admin userId

            //Act
            var response = await httpClient.service.SearchUsers(request);

            //Assert
            Assert.True(response.IsSuccessStatusCode);

        }

        [Fact]
        public async void SearchUsers_BySubAdmin_WithUserIdFilter_ReturnOK()
        {
            //Arrange
            httpClient.setUserId(6684);  // SubAdmin userId
            var request = new UserSearchRequest
            {
                excludeSelectedUsers = true,
                fetchAllUsers = false,
                fetchOnlyActiveUsers = false,
                fetchUserWithValidEmailIds = false,
                includeSkillScore = false,
                pagingInfo = new PagingInfo
                {
                    pageSize = 25,
                    pageNumber = 1
                },
                restrictToMyUsers = true,
                searchString = "",
                userId = "admin",
                userFieldFilters = new List<UserFieldFilter>(),
                userIdsToExclude = new List<int>()
            };

            //Act
            var response = await httpClient.service.SearchUsers(request);

            //Assert
            Assert.True(response.IsSuccessStatusCode);
        }

        [Theory]
        [InlineData(false)]
        [InlineData(true)]
        public async void ParseUserImport_WhenEmptyExcelFilePassed_ReturnsBadRequest(bool isUpdateSpecificFields)
        {
            //Arrange
            httpClient.setUserId(1);
            var formData = new MultipartFormDataContent();
            var fileStream = new MemoryStream();
            using (var package = new ExcelPackage())
            {
                var worksheet = package.Workbook.Worksheets.Add("Sheet1");
                var columnHeaders = DataHelper.UserImportExcelColumnHeaderData();

                columnHeaders.ForEach(headerString => {
                    worksheet.Cells[1, columnHeaders.IndexOf(headerString) + 1].Value = headerString;
                });
                package.SaveAs(fileStream);
            }
            fileStream.Position = 0;
            var fileContent = new StreamContent(fileStream);
            fileContent.Headers.ContentType = new MediaTypeHeaderValue("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            formData.Add(fileContent, "file", "fileName.xlsx");

            //Act
            var response = await httpClient.service.parseUserImport(formData, isUpdateSpecificFields);

            //Assert
            Assert.False(response.IsSuccessStatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        }

        [Theory]
        [InlineData(false)]
        [InlineData(true)]
        public async void ParseUserImport_WhenValidDataGiven_ReturnsOk(bool isUpdateSpecificFields)
        {
            //Arrange
            httpClient.setUserId(1);
            httpClient.dbPointer = "LXPProQA"; //System Defined UDF's are available for LXP instance
            var formData = new MultipartFormDataContent();
            var fileStream = new MemoryStream();
            using (var package = new ExcelPackage())
            {
                // Add a new worksheet to the package
                var worksheet = package.Workbook.Worksheets.Add("Sheet1");
                var columnHeaders = DataHelper.UserImportExcelColumnHeaderData();
                var rowValues = DataHelper.ValidUserImportExcelRowData();
                columnHeaders.ForEach(headerString =>
                {
                    worksheet.Cells[1, columnHeaders.IndexOf(headerString) + 1].Value = headerString;
                });
                rowValues.ForEach(valueString => {
                    worksheet.Cells[2, rowValues.IndexOf(valueString) + 1].Value = valueString;
                });
                package.SaveAs(fileStream);
            }
            fileStream.Position = 0;
            var fileContent = new StreamContent(fileStream);
            fileContent.Headers.ContentType = new MediaTypeHeaderValue("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            formData.Add(fileContent, "file", "fileName.xlsx");

            //Act
            var response = await httpClient.service.parseUserImport(formData, isUpdateSpecificFields);

            //Assert
            Assert.True(response.IsSuccessStatusCode);
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        }

        [Theory]
        [InlineData(false)]
        [InlineData(true)]
        public async void ParseUserImport_WhenInValidDataGiven_ReturnsBadRequest(bool isUpdateSpecificFields)
        {
            //Arrange
            httpClient.setUserId(1);
            httpClient.dbPointer = "LXPProQA"; //System Defined UDF's are available for LXP instance
            var formData = new MultipartFormDataContent();
            var fileStream = new MemoryStream();
            using (var package = new ExcelPackage())
            {
                // Add a new worksheet to the package
                var worksheet = package.Workbook.Worksheets.Add("Sheet1");
                var columnHeaders = DataHelper.UserImportExcelColumnHeaderData();
                var rowValues = DataHelper.InvalidUserImportExcelRowData();
                columnHeaders.ForEach(headerString =>
                {
                    worksheet.Cells[1, columnHeaders.IndexOf(headerString) + 1].Value = headerString;
                });
                rowValues.ForEach(valueString => {
                    worksheet.Cells[2, rowValues.IndexOf(valueString) + 1].Value = valueString;
                });
                package.SaveAs(fileStream);
            }
            fileStream.Position = 0;
            var fileContent = new StreamContent(fileStream);
            fileContent.Headers.ContentType = new MediaTypeHeaderValue("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            formData.Add(fileContent, "file", "fileName.xlsx");

            //Act
            var response = await httpClient.service.parseUserImport(formData, isUpdateSpecificFields);
            var errorMessageJSON = JsonConvert.DeserializeObject<dynamic>(response.Error.Content).message.Value;

            //Assert
            Assert.False(response.IsSuccessStatusCode);
            Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
            Assert.Equal(DataHelper.ParseUserImportErrorMessage().errorCode, JsonConvert.DeserializeObject<ErrorResponse>(errorMessageJSON).errorCode);
            Assert.Equal(DataHelper.ParseUserImportErrorMessage().errorMessage, JsonConvert.DeserializeObject<ErrorResponse>(errorMessageJSON).errorMessage);
        }
    
        [Fact]
        public async void UpdateUserStatus_InactivateManagerWithReporteesNotHavingBackupManagers_ReturnBadRequest()
        {
            //Arrange
            UserStatusUpdateRequest userStatusUpdateRequest = new UserStatusUpdateRequest { userIds = new List<int> { UserConstants.MANAGER_WITH_REPORTEES_NOT_HAVING_BACKUP_MANAGERS }, userStatus = 2 };
            httpClient.setUserId(UserConstants.VALID_SUPER_ADMIN_ID);
            //Act
            var response = await httpClient.service.updateUserStatusForUsers(userStatusUpdateRequest);
            //Assert
            Assert.Equal(response.StatusCode, HttpStatusCode.BadRequest);

        }

        [Fact]
        public async void UpdateUserStatus_InactivateManagerWithReporteesHavingBackupManagers_ReturnOk()
        {
            //Arrange
            UserStatusUpdateRequest userStatusUpdateRequest = new UserStatusUpdateRequest { userIds = new List<int> { UserConstants.MANAGER_WITH_REPORTEES_HAVING_BACKUP_MANAGERS }, userStatus = 2 };
            httpClient.setUserId(UserConstants.VALID_SUPER_ADMIN_ID);
            //Act
            var response = await httpClient.service.updateUserStatusForUsers(userStatusUpdateRequest);
            //Assert
            Assert.Equal(response.StatusCode, HttpStatusCode.OK);
            // revert the user status changed for testing 
            userStatusUpdateRequest.userStatus = 1;
            response = await httpClient.service.updateUserStatusForUsers(userStatusUpdateRequest);
            Assert.Equal(response.StatusCode, HttpStatusCode.OK);

        }

    }
}
