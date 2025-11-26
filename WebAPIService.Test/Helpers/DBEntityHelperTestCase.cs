using Dapper;
using DisprzCommonLibrary.Models.SearchService;
using FluentAssertions;
using System.Collections.Generic;
using System.Configuration;
using System.Data.SqlClient;
using System.Linq;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebAPIService.Test.Modal;
using Xunit;

namespace WebAPIService.Test.Helpers
{
    public class DBEntityHelperTestCase
    {
        [Fact]
        public async void AddModuleUnEnrollmentLog_Test()
        {
            using (var db = new Skilltron_ClientConnection(ConfigurationManager.AppSettings["dbPointer"]))
            {
                var moduleId = 14;
                var learnerIds = new List<int> { 1011, 1012 };
                var adminUserId = 1010;
                await DBEntityHelper.AddModuleUnEnrollmentLogAsync(db, ConfigurationManager.AppSettings["dbPointer"], moduleId, learnerIds, adminUserId, (int)UnEnrollmentContexts.TRAINER_UNENROLL);

                
                using (var sqlConnection = new SqlConnection(db.Database.Connection.ConnectionString))
                {
                    var selectQuery = $"Select Module_Id as ModuleId, UnEnrolled_By as UnEnrolledBy, User_Id as UserId, Unenrolment_Context as UnenrolmentContext from Module_UnEnrollment_Log where Module_Id ={moduleId} and UnEnrolled_By = {adminUserId} and Unenrolment_Context = {(int)UnEnrollmentContexts.TRAINER_UNENROLL}";
                    var response = sqlConnection.Query<ModuleUnEnrollmentLog>(selectQuery).ToList();
                    var deleteQuery = $"delete from Module_UnEnrollment_Log where Module_Id ={moduleId} and User_Id in ({string.Join(",", learnerIds)}) and UnEnrolled_By = {adminUserId} and Unenrolment_Context = {(int)UnEnrollmentContexts.TRAINER_UNENROLL}";
                    sqlConnection.Execute(deleteQuery);
                    var unenrolledUsers = response.Select(a => a.UserId).ToList();
                    learnerIds.Should().Equal(unenrolledUsers);
                }
            }
        }

        [Fact]
        public async void TriggerWelcomeWhatsappMsgAsync_Test()
        {
            string dbPointer = ConfigurationManager.AppSettings["dbPointer"];
            var accessToken= ApiAccessModerator.generateAccessToken(ApiAccessModerator.generateApiKey(dbPointer),"QA").accessToken;
            try
            {
                await DBEntityHelper.TriggerWelcomeWhatsappMsgAsync(DataHelper.UserInfoList(), dbPointer, false, accessToken); 
                Assert.True(true);
            }
            catch
            {
                Assert.True(false);
            }
            
        }

        [Fact]
        public async void TriggerWelcomeWhatsappMsgAsync_For_ResetPassword_Test()
        {
            string dbPointer = ConfigurationManager.AppSettings["dbPointer"];
            var accessToken = ApiAccessModerator.generateAccessToken(ApiAccessModerator.generateApiKey(dbPointer), "QA").accessToken;
            try
            {
                await DBEntityHelper.TriggerWelcomeWhatsappMsgAsync(DataHelper.UserInfoList(), dbPointer, true, accessToken);
                Assert.True(true);
            }
            catch
            {
                Assert.True(false);
            }

        }

        [Fact]
        public void GetLearningItemTrainerSearchResult_ShouldReturnLearningItems()
        {
            // Arrange
            var searchRequest = new SearchRequestModel();
            string dbPointer = ConfigurationManager.AppSettings["dbPointer"];
            var accessToken = ApiAccessModerator.generateAccessToken(ApiAccessModerator.generateApiKey(dbPointer), "QA").accessToken;

            var expectedLearningItems = new LearningItemSearchResultModel();

            try
            {
                expectedLearningItems = DBEntityHelper.getLearningItemTrainerSearchResult(searchRequest, dbPointer, accessToken);
                Assert.True(true);
            }
            catch
            {
                Assert.True(false);
            }
        }
    }
}


