using Dapper;
using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Dynamic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Reflection;
using System.Reflection.Emit;
using System.Web.Http;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.OrganisationalAnalytics;
using WebApiService.DTOs.Common;
using Newtonsoft.Json;
using System.Threading.Tasks;
using System.IO;
using WebApiService.DbModels;
using WebApiService.DTOs.Admin.UserDeviceManagement;
using WebApiService.AppClasses.Extensions;
using Quobject.SocketIoClientDotNet.Client;
using DisprzCommonLibrary.Extensions;

namespace WebApiService.Controllers
{
    public class OrganisationalAnalyticsController : AppApiController
    {
        public const int commandTimeout = 180;

        [HttpGet,Route("api/organisationalanalytics/getManagerTypeDefinitions")]
        public List<ManagerTypeDefinition> getManagerTypeDefinitions()
        {
            var managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db);
            var availableManagerTrees = (from userManager in DbForReadReplica.User_Managers where userManager.Manager_Id == userId select userManager.Manager_Type_Id).Distinct();
            return managerTypeDefinitions.Where(a => availableManagerTrees.Contains(a.managerTypeId)).ToList();
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportByUser")]
        public List<Dictionary<string,object>> getOrganisationReportByUser(OrganisationReportByUserRequest request)
        {
            string sqlQuery = @"GetOrganisationReportByUser @managerId,@managerTypeId,@params";            
           
            string param = JsonConvert.SerializeObject(new { moduleIds = request.moduleIds,
 	                                                        journeyIds =  request.journeyIds,
 	                                                        skillIds = request.skillIds,
 	                                                        fromTimePeriod = request.fromTimePeriod,
 	                                                        toTimePeriod = request.toTimePeriod,
 	                                                        timePeriodType =  request.timePeriodType
                                                            });
            using (var sqlConnection = new SqlConnection(DbForReadReplica.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@managerId", request.managerId);
                queryParameters.Add("@managerTypeId", request.managerTypeId);
                queryParameters.Add("@params", param);
                var reportByUsers = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                {
                    AppHelpers.DecodeEncryptedColumns<object>(reportByUsers, new List<string> { "UserName" });
                }
                return reportByUsers;
            }
        }        

        [HttpGet, Route("api/organisationalanalytics/getReporteesCount/{managerId}/{managerTypeId}")]
        public ReporteesCount getReporteesCount(int managerId, int managerTypeId)
        {
            string sqlQuery = @"GetReporteesCount @managerId,@managerTypeId";

            SqlParameter managerIdParameter = new SqlParameter("@managerId", managerId);
            SqlParameter managerTypeIdParameter = new SqlParameter("@managerTypeId", managerTypeId);

            object[] parameters = new object[] { managerIdParameter, managerTypeIdParameter };
            DbForReadReplica.Database.CommandTimeout = commandTimeout;
            var reporteesCount = DbForReadReplica.Database.SqlQuery<ReporteesCount>(sqlQuery, parameters).FirstOrDefault();

            return reporteesCount;
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportByUDF")]
        public List<OrganisationReportByUDFResponse> getOrganisationReportByUDF(OrganisationReportByUDFRequest request)
        {
            string sqlQuery = @"GetOrganisationReportByUDF @managerId,@managerTypeId,@reporteeType,@fieldId";

            SqlParameter managerIdParameter = new SqlParameter("@managerId", request.managerId);
            SqlParameter managerTypeIdParameter = new SqlParameter("@managerTypeId", request.managerTypeId);
            SqlParameter reporteeTypeParameter = new SqlParameter("@reporteeType", request.reporteeType);
            SqlParameter fieldIdParameter = new SqlParameter("@fieldId", request.fieldId);

            object[] parameters = new object[] { managerIdParameter, managerTypeIdParameter, reporteeTypeParameter , fieldIdParameter };
            DbForReadReplica.Database.CommandTimeout = commandTimeout;
            var response = DbForReadReplica.Database.SqlQuery<OrganisationReportByUDFResponse>(sqlQuery, parameters).ToList();

            return response;
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportBySkills")]
        public List<OrganisationReportBySkillsResponse> getOrganisationReportBySkills(OrganisationReportBaseRequest request)
        {
            string sqlQuery = @"GetOrganisationReportBySkills @managerId,@managerTypeId,@reporteeType";

            SqlParameter managerIdParameter = new SqlParameter("@managerId", request.managerId);
            SqlParameter managerTypeIdParameter = new SqlParameter("@managerTypeId", request.managerTypeId);
            SqlParameter reporteeTypeParameter = new SqlParameter("@reporteeType", request.reporteeType);

            object[] parameters = new object[] { managerIdParameter, managerTypeIdParameter, reporteeTypeParameter };
            DbForReadReplica.Database.CommandTimeout = commandTimeout;
            var response = DbForReadReplica.Database.SqlQuery<OrganisationReportBySkillsResponse>(sqlQuery, parameters).ToList();

            return response;
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportByModules")]
        public List<OrganisationReportByModulesResponse> getOrganisationReportByModules(OrganisationReportByModulesRequest request)
        {
            string sqlQuery = @"GetOrganisationReportByModules @managerId,@managerTypeId,@reporteeType,@skillId,@isComplete,@isParticipation,@startDate,@endDate";

            SqlParameter managerIdParameter = new SqlParameter("@managerId", request.managerId);
            SqlParameter managerTypeIdParameter = new SqlParameter("@managerTypeId", request.managerTypeId);
            SqlParameter reporteeTypeParameter = new SqlParameter("@reporteeType", request.reporteeType);
            SqlParameter skillIdParameter = new SqlParameter("@skillId", request.skillId > 0 ? (object)request.skillId : DBNull.Value);
            SqlParameter isCompleteParameter = new SqlParameter("@isComplete", request.isComplete > 0 ? (object)request.isComplete : DBNull.Value);
            SqlParameter isParticipationParameter = new SqlParameter("@isParticipation", request.isParticipation > 0 ? (object)request.isParticipation : DBNull.Value);
            SqlParameter startDateParameter = new SqlParameter("@startDate", request.startDate != null ? (object)request.startDate : DBNull.Value);
            SqlParameter endDateParameter = new SqlParameter("@endDate", request.endDate != null ? (object)request.endDate : DBNull.Value);

            object[] parameters = new object[] { managerIdParameter, managerTypeIdParameter, reporteeTypeParameter , skillIdParameter, isCompleteParameter, isParticipationParameter, startDateParameter, endDateParameter };
            DbForReadReplica.Database.CommandTimeout = commandTimeout;
            var response = DbForReadReplica.Database.SqlQuery<OrganisationReportByModulesResponse>(sqlQuery, parameters).ToList();

            var ioHelper = AppHelpers.getIoHelper();
            foreach (var module in response)
            {
                if (!string.IsNullOrEmpty(module.moduleImage))
                {
                    module.moduleImage = ioHelper.getAbsoluteUrl(module.moduleImage, false);
                }
            }

            return response;
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportCompletionDetailsForModule")]
        public List<Dictionary<string, object>> getOrganisationReportCompletionDetailsForModule(OrganisationReportCompletionDetailsForModuleRequest request)
        {
            string sqlQuery = @"GetOrganisationReportCompletionDetailsForModule @managerId,@managerTypeId,@reporteeType,@moduleId,@skillId";

            using (var sqlConnection = new SqlConnection(DbForReadReplica.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@managerId", request.managerId);
                queryParameters.Add("@managerTypeId", request.managerTypeId);
                queryParameters.Add("@reporteeType", request.reporteeType);
                queryParameters.Add("@moduleId", request.moduleId > 0 ? (object)request.moduleId : null);
                queryParameters.Add("@skillId", request.skillId > 0 ? (object)request.skillId : null);

                var reportByUser = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport((int)request.timezoneOffsetInMins);
                if (reportByUser != null && reportByUser.Count > 0)
                {
                    if (DBEntityHelper.isUserNameEncoded(dbPointer))
                    {
                        AppHelpers.DecodeEncryptedColumns<object>(reportByUser, new List<string> { "UserName" });
                    }
                    foreach (var user in reportByUser)
                    {
                        user["PublishedOn"] = formatTimeToLocalTimeZone(user["PublishedOn"]);
                        user["CompletedOn"] = formatTimeToLocalTimeZone(user["CompletedOn"]);
                    }
                }

                return reportByUser;
            }
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportAggregateCounts")]
        public OrganisationReportAggregateCountsResponse getOrganisationReportAggregateCounts(OrganisationReportBaseRequest request)
        {
            string sqlQuery = @"GetOrganisationReportAggregateCounts @managerId,@managerTypeId,@reporteeType";

            SqlParameter managerIdParameter = new SqlParameter("@managerId", request.managerId);
            SqlParameter managerTypeIdParameter = new SqlParameter("@managerTypeId", request.managerTypeId);
            SqlParameter reporteeTypeParameter = new SqlParameter("@reporteeType", request.reporteeType);

            object[] parameters = new object[] { managerIdParameter, managerTypeIdParameter, reporteeTypeParameter };
            DbForReadReplica.Database.CommandTimeout = commandTimeout;
            var response = DbForReadReplica.Database.SqlQuery<OrganisationReportAggregateCountsResponse>(sqlQuery, parameters).FirstOrDefault();

            return response;
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportByAssesments")]
        public List<OrganisationReportByAssesmentResponse> getOrganisationReportByAssesments(OrganisationReportByAssesmentRequest request)
        {
            string sqlQuery = @"GetOrganisationReportByAssesments @managerId,@managerTypeId,@reporteeType,@result";

            SqlParameter managerIdParameter = new SqlParameter("@managerId", request.managerId);
            SqlParameter managerTypeIdParameter = new SqlParameter("@managerTypeId", request.managerTypeId);
            SqlParameter reporteeTypeParameter = new SqlParameter("@reporteeType", request.reporteeType);
            SqlParameter resultParameter = new SqlParameter("@result", !string.IsNullOrEmpty(request.result) ? (object)request.result : DBNull.Value);

            object[] parameters = new object[] { managerIdParameter, managerTypeIdParameter, reporteeTypeParameter, resultParameter };
            DbForReadReplica.Database.CommandTimeout = commandTimeout;
            var response = DbForReadReplica.Database.SqlQuery<OrganisationReportByAssesmentResponse>(sqlQuery, parameters).ToList();

            return response;
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportByActivitiesForModule")]
        public List<OrganisationReportByActivitiesForModuleResponse> getOrganisationReportByActivitiesForModule(OrganisationReportBaseRequest request)
        {
            string sqlQuery = @"GetOrganisationReportByActivitiesForModule @managerId,@managerTypeId,@reporteeType,@moduleId";

            SqlParameter managerIdParameter = new SqlParameter("@managerId", request.managerId);
            SqlParameter managerTypeIdParameter = new SqlParameter("@managerTypeId", request.managerTypeId);
            SqlParameter reporteeTypeParameter = new SqlParameter("@reporteeType", request.reporteeType);
            SqlParameter moduleIdParameter = new SqlParameter("@moduleId", request.moduleId);

            object[] parameters = new object[] { managerIdParameter, managerTypeIdParameter, reporteeTypeParameter, moduleIdParameter };
            DbForReadReplica.Database.CommandTimeout = commandTimeout;
            var response = DbForReadReplica.Database.SqlQuery<OrganisationReportByActivitiesForModuleResponse>(sqlQuery, parameters).ToList();

            return response;
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportByBatchesForModule")]
        public List<OrganisationReportByBatchesForModuleResponse> getOrganisationReportByBatchesForModule(OrganisationReportBaseRequest request)
        {
            string sqlQuery = @"GetOrganisationReportByBatchesForModule @managerId,@managerTypeId,@reporteeType,@moduleId";

            SqlParameter managerIdParameter = new SqlParameter("@managerId", request.managerId);
            SqlParameter managerTypeIdParameter = new SqlParameter("@managerTypeId", request.managerTypeId);
            SqlParameter reporteeTypeParameter = new SqlParameter("@reporteeType", request.reporteeType);
            SqlParameter moduleIdParameter = new SqlParameter("@moduleId", request.moduleId);

            object[] parameters = new object[] { managerIdParameter, managerTypeIdParameter, reporteeTypeParameter, moduleIdParameter };
            DbForReadReplica.Database.CommandTimeout = commandTimeout;
            var response = DbForReadReplica.Database.SqlQuery<OrganisationReportByBatchesForModuleResponse>(sqlQuery, parameters).ToList();

            return response;
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportByUserForUDF")]
        public List<Dictionary<string, object>> getOrganisationReportByUserForUDF(OrganisationReportByUserForUDFRequest request)
        {
            string sqlQuery = @"GetOrganisationReportByUserForUDF @managerId,@managerTypeId,@reporteeType,@fieldId,@fieldValue";

            using (var sqlConnection = new SqlConnection(DbForReadReplica.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@managerId", request.managerId);
                queryParameters.Add("@managerTypeId", request.managerTypeId);
                queryParameters.Add("@reporteeType", request.reporteeType);
                queryParameters.Add("@fieldId", request.fieldId);
                queryParameters.Add("@fieldValue", request.fieldValue);
                var reportByUsers = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                {
                    AppHelpers.DecodeEncryptedColumns<object>(reportByUsers, new List<string> { "UserName" });
                }
                return reportByUsers;
            }
        }

        [HttpPost, Route("api/organisationalanalytics/getActivityDetailsForModuleAndUser")]
        public List<ActivityDetailsForModuleAndUserResponse> getActivityDetailsForModuleAndUser(ActivityDetailsForModuleAndUserRequest request)
        {
            string sqlQuery = @"GetActivityDetailsForModuleAndUser @moduleId,@userId";

            SqlParameter moduleIdParameter = new SqlParameter("@moduleId", request.moduleId);
            SqlParameter userIdParameter = new SqlParameter("@userId", request.userId);

            object[] parameters = new object[] {  moduleIdParameter , userIdParameter };
            DbForReadReplica.Database.CommandTimeout = commandTimeout;
            var response = DbForReadReplica.Database.SqlQuery<ActivityDetailsForModuleAndUserResponse>(sqlQuery, parameters).ToList();

            return response;
        }

        [HttpPost, Route("api/organisationalanalytics/getOrganisationReportByUserForActivity")]
        public List<OrganisationReportByUserForActivityResponse> getOrganisationReportByUserForActivity(OrganisationReportByUserForActivityRequest request)
        {
            string sqlQuery = @"GetOrganisationReportByUserForActivity @managerId,@managerTypeId,@reporteeType,@activityId";

            SqlParameter managerIdParameter = new SqlParameter("@managerId", request.managerId);
            SqlParameter managerTypeIdParameter = new SqlParameter("@managerTypeId", request.managerTypeId);
            SqlParameter reporteeTypeParameter = new SqlParameter("@reporteeType", request.reporteeType);
            SqlParameter moduleIdParameter = new SqlParameter("@activityId", request.activityId);

            object[] parameters = new object[] { managerIdParameter, managerTypeIdParameter, reporteeTypeParameter, moduleIdParameter };
            DbForReadReplica.Database.CommandTimeout = commandTimeout;
            var reportsByUsers = DbForReadReplica.Database.SqlQuery<OrganisationReportByUserForActivityResponse>(sqlQuery, parameters).ToList();

            if (reportsByUsers != null && reportsByUsers.Count > 0 && DBEntityHelper.isUserNameEncoded(dbPointer))
            {
                reportsByUsers.Decode(obj => obj.UserName);
            }

            return reportsByUsers;
        }

        [HttpGet, Route("api/organisationalanalytics/getUserDefinedFieldList")]
        public List<OrganizationMetaField> getUserDefinedFieldList()
        {

            var userDefinedFields = (from field in DbForReadReplica.Organisation_Meta_Data_Definitions
                                     select new OrganizationMetaField
                                     {
                                         fieldId = field.Field_ID,
                                         fieldName = field.Field_Name,
                                         fieldType = field.Field_Type
                                     }
                                    ).ToList();

            userDefinedFields = userDefinedFields.OrderBy(obj => obj.fieldName).ToList();

            return userDefinedFields;
        }
    }
}
