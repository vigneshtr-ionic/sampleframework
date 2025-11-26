using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using WebApiService.App_Start;
using WebApiService.DbModels;

namespace WebApiService.AppClasses.Helpers
{
    public static class DBActivityEntityHelper
    {

        public static void deleteAnalyticsForActivities(Skilltron_ClientConnection Db, List<int> activityIds)
        {
            var parameters = new
            {
                activityIds = String.Join(",", activityIds)
            };
            var queries = new SqlQueries
            {
                SqlQueryString = "EXEC DeleteLearnerActivityAnalytics @activityIds",
                PostgreSqlQueryString = "CALL public.delete_learner_activity_analytics(@activityIds)"
            };
            UnityConfig.GetService<IDapperHelper>().Execute(queries, parameters, Db.DbPointer);
        }
        public static void deleteModuleAudiences(Skilltron_ClientConnection Db, int moduleId)
        {
            List<SqlParameter> parameterList = new List<SqlParameter>();
            parameterList.Add(new SqlParameter("@moduleId", moduleId));
            SqlParameter[] parameters = parameterList.ToArray();
            Db.Database.CommandTimeout = 600;
            Db.Database.ExecuteSqlCommand("Delete from Module_Audiences Where module_Id = @moduleId", parameters);
        }
    }

}

