using DisprzCommonLibrary.Dapper.Interface;
using Newtonsoft.Json;
using System.Collections.Generic;
using WebApiService.App_Start;
using WebApiService.DTOs.Common;
using SQLFileConstants = WebApiService.SQLFiles.SQLFileConstants;

namespace WebApiService.AppClasses.Helpers.UserHelpers
{
    /// <summary>
    /// User Entity related DB query methods
    /// </summary>
    public static class DBUserEntityHelper
    {
        /// <summary>
        /// Method to get preferred language of list of users
        /// </summary>
        /// <param name="userIds"></param>
        /// <param name="dbPointer"></param>
        /// <returns></returns>
        public static List<UserDetails> GetUserPreferredLanguageDetails(List<int> userIds, string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserPreferredLanguageDetails), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<UserDetails>(queries, new { userIdsJson = JsonConvert.SerializeObject(userIds) } , dbPointer: dbPointer);
            });
        }
        /// <summary>
        /// Method to get profile update settings for instance
        /// </summary>
        /// <returns></returns>
        public static ProfileUpdateSettings getProfileUpdateSettings(string dbPointer)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserProfileUpdateSettings), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<ProfileUpdateSettings>(queries, dbPointer: dbPointer);
            });
        }
    }
}