using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Linq;
using System.Threading.Tasks;
using System.Web.Http;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization.Admin;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.MyJourney;
using WebApiService.DTOs.Teams;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using DisprzCommonLibrary.Models.SearchService;

namespace WebApiService.Controllers.Corporate
{
    [SkilltronAuthFilter]
    public class AnalyticsController : AppApiController
    {
        readonly IDapperHelper _dapperHelper;
        readonly ISqlFileHelper _sqlFileHelper;
        public AnalyticsController(IDapperHelper dapperHelper, ISqlFileHelper sqlFileHelper)
        {
            _dapperHelper = dapperHelper;
            _sqlFileHelper = sqlFileHelper;
        }
        [HttpGet, Route("api/analytics/getModuleCompletionAnalytics/")]
        public ModuleCompletionAnalyticsSummary getModuleCompletionAnalytics()
        {
            var moduleCompletionAnalyticsSummary = new ModuleCompletionAnalyticsSummary();

            string sqlQuery = @"GetCompletionRatioByModuleTypes";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@adminUserId", userId);

                var moduleDetails = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();

                List<MouduleCompletionRatioSummary> summaryDetails = new List<MouduleCompletionRatioSummary>();
                moduleDetails.ForEach(moduleDetail =>
                {
                    MouduleCompletionRatioSummary summary = new MouduleCompletionRatioSummary();

                    summary.moduleType = Convert.ToInt32(moduleDetail["ModuleType"]);
                    summary.moocPartnerId = !String.IsNullOrEmpty(moduleDetail["MoocPartnerId"]) ? Convert.ToInt32(moduleDetail["MoocPartnerId"]) : 0;
                    summary.moocCourseProviderName = moduleDetail["MoocCourseProviderName"];
                    summary.modulesCount = Convert.ToInt32(moduleDetail["ModuleCount"]);
                    summary.notStartedUserCount = Convert.ToInt32(moduleDetail["NotStartedUserCount"]);
                    summary.inProgressUserCount = Convert.ToInt32(moduleDetail["InProgressUserCount"]);
                    summary.completedUserCount = Convert.ToInt32(moduleDetail["CompletedUserCount"]);
                    summary.notStartedWeightedAverage = Math.Round(!String.IsNullOrEmpty(moduleDetail["NotStartedWeightedAverage"]) ? Convert.ToDouble(moduleDetail["NotStartedWeightedAverage"]) : 0, 3);
                    summary.inProgressWeightedAverage = Math.Round(!String.IsNullOrEmpty(moduleDetail["InProgressWeightedAverage"]) ? Convert.ToDouble(moduleDetail["InProgressWeightedAverage"]) : 0, 3);
                    summary.completedWeightedAverage = Math.Round(!String.IsNullOrEmpty(moduleDetail["CompletedWeightedAverage"]) ? Convert.ToDouble(moduleDetail["CompletedWeightedAverage"]) : 0, 3);

                    summaryDetails.Add(summary);
                });
                var modulesGroupByModuleType = summaryDetails.GroupBy(a => new { a.moduleType, a.moocPartnerId }).ToList();


                modulesGroupByModuleType.ForEach(module =>
                {
                    ModulesCountByType moduleCount = new ModulesCountByType();
                    moduleCount.moduleType = module.Key.moduleType;
                    moduleCount.moocPartnerId = module.Key.moocPartnerId;
                    moduleCount.count = module.FirstOrDefault().modulesCount;
                    moduleCount.moocCourseProviderName = module.FirstOrDefault().moocCourseProviderName;
                    moduleCompletionAnalyticsSummary.modulesCountByType.Add(moduleCount);

                    CompletionLevelSummary category1Summary = new CompletionLevelSummary();
                    category1Summary.moduleType = module.Key.moduleType;
                    category1Summary.moocCourseProviderName = moduleCount.moocCourseProviderName;
                    category1Summary.moocPartnerId = module.Key.moocPartnerId;
                    category1Summary.weightedAverage = module.FirstOrDefault().notStartedWeightedAverage;
                    category1Summary.moduleAssignments = module.FirstOrDefault().notStartedUserCount;

                    moduleCompletionAnalyticsSummary.completionLevelSummary.category1.Add(category1Summary);

                    CompletionLevelSummary category2Summary = new CompletionLevelSummary();
                    category2Summary.moduleType = module.Key.moduleType;
                    category2Summary.moocCourseProviderName = moduleCount.moocCourseProviderName;
                    category2Summary.moocPartnerId = module.Key.moocPartnerId;
                    category2Summary.weightedAverage = module.FirstOrDefault().inProgressWeightedAverage;
                    category2Summary.moduleAssignments = module.FirstOrDefault().inProgressUserCount;

                    moduleCompletionAnalyticsSummary.completionLevelSummary.category2.Add(category2Summary);

                    CompletionLevelSummary category3Summary = new CompletionLevelSummary();
                    category3Summary.moduleType = module.Key.moduleType;
                    category3Summary.moocCourseProviderName = moduleCount.moocCourseProviderName;
                    category3Summary.moocPartnerId = module.Key.moocPartnerId;
                    category3Summary.weightedAverage = module.FirstOrDefault().completedWeightedAverage;
                    category3Summary.moduleAssignments = module.FirstOrDefault().completedUserCount;

                    moduleCompletionAnalyticsSummary.completionLevelSummary.category3.Add(category3Summary);
                });

                moduleCompletionAnalyticsSummary.availableMoocPartners = summaryDetails.GroupBy(assignment => assignment.moocPartnerId).Select(assignment => assignment.FirstOrDefault()).Select(availableAssignment =>
                  new AvailableMoocPartners
                  {
                      moocPartnerId = availableAssignment.moocPartnerId,
                      moocPartnerName = availableAssignment.moocCourseProviderName
                  }).ToList();
            }

            return moduleCompletionAnalyticsSummary;
        }



        private List<CompletionLevelSummary> getCompletionLevelSummaryForBreakDownCategory(Func<ModuleAssignmentItem, bool> breakdownCondition, List<ModuleAudienceGroup> moduleAudienceGroupByPartners)
        {
            var breakDownList = new List<CompletionLevelSummary>();
            foreach (ModuleTypes moduleType in Enum.GetValues(typeof(ModuleTypes)))
            {

                var moduleAssignmentList = moduleAudienceGroupByPartners.Where(module => module.moduleType == (int)moduleType).ToList();
                if (moduleAssignmentList.Count == 0)
                {
                    breakDownList.Add(new CompletionLevelSummary
                    {
                        moduleType = (int)moduleType,
                        moocPartnerId = 0,
                        moocCourseProviderName = "",
                        moduleAssignments = 0,
                        weightedAverage = 0
                    });
                }
                moduleAssignmentList.ForEach(modulesByPartner =>
                {
                    var moduleAssignmentListByType = modulesByPartner.moduelAssignmentList.Where(breakdownCondition).ToList();
                    var moduleAssignmentsGroupedByModuleId = moduleAssignmentListByType.GroupBy(list => list.moduleId).Select(assignmentGroup => new ModuleAssignmentWeightAverageList
                    {
                        moduleId = assignmentGroup.Key,
                        assignmentCount = assignmentGroup.Count(),
                        completionAverage = Math.Round(assignmentGroup.Average(assignment => assignment.completionPercentage), 2)
                    }).ToList();
                    double weightedAverage = 0;
                    double moduleAverages = 0;
                    moduleAssignmentsGroupedByModuleId.ForEach(assignments =>
                    {
                        moduleAverages += assignments.completionAverage * assignments.assignmentCount;
                    });
                    if (moduleAverages > 0)
                    {
                        weightedAverage = Math.Round(moduleAverages / moduleAssignmentsGroupedByModuleId.Sum(assignment => assignment.assignmentCount), 3);
                    }
                    var moduleRecord = modulesByPartner.moduelAssignmentList.FirstOrDefault();
                    breakDownList.Add(new CompletionLevelSummary
                    {
                        moduleType = (int)moduleType,
                        moocPartnerId = modulesByPartner.moocPartnerId,
                        moocCourseProviderName = moduleRecord != null ? modulesByPartner.moduelAssignmentList.FirstOrDefault().moocCourseProviderName : "",
                        moduleAssignments = moduleAssignmentListByType.Count,
                        weightedAverage = weightedAverage
                    });
                });


            }
            return breakDownList;
        }


        [HttpPost, Route("api/analytics/getModuleAnalyticsByUsers/")]
        public List<UserModuleDetailsWithUDFValues> getModuleAnalyticsByUsers(ModuleAnalyticsByUserReqeuest request)
        {

            var userDefinedFields = Db.Organisation_Meta_Data_Definitions.ToList();
            Func<ModuleAssignmentItem, bool> breakDownCondition = null;
            List<ModuleAssignmentItem> userCompletionLevelList = new List<ModuleAssignmentItem>();
            switch (request.breakdownCategory)
            {

                case (int)BreakDownCategory.CATEGORY_1:
                    breakDownCondition = level => level.completionPercentage <= 0;
                    break;
                case (int)BreakDownCategory.CATEGORY_2:
                    breakDownCondition = level => level.completionPercentage >= 1 && level.completionPercentage <= 99;
                    break;
                case (int)BreakDownCategory.CATEGORY_3:
                    breakDownCondition = level => level.completionPercentage == 100;
                    break;
                default:
                    return null;
            }
            if (request.moocPartnerId == 0 || (request.moocPartnerId > 0 && request.moocPartnerId >= 100))
            {
                userCompletionLevelList = (from moduleAudiences in Db.getAdminRestrictedModuleAudiences(userId)
                                           where moduleAudiences.Modules.Module_Type == request.moduleType
                                           && (moduleAudiences.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudiences.Modules.Module_State == (int)ModuleStates.REPUBLISHED
                              || (moduleAudiences.Modules.Module_Type == (int)ModuleTypes.CLASSROOM && (moduleAudiences.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudiences.Modules.Module_State == (int)ModuleStates.COMPLETED)))
                                           select new ModuleAssignmentItem
                                           {
                                               userId = moduleAudiences.Users.User_Id,
                                               userName = moduleAudiences.Users.Display_Name,
                                               moduleName = moduleAudiences.Modules.Module_Name,
                                               completionPercentage = moduleAudiences.Completion_Percentage,
                                               metaData = moduleAudiences.Modules.Module_Metadata,
                                               moduleId = moduleAudiences.Modules.Module_ID
                                           }).Where(breakDownCondition).ToList();

                userCompletionLevelList = this.getModulesUnderPartnerId(request.moocPartnerId, userCompletionLevelList);
            }
            //getting the completion level list under the category and module type
            else
            {
                userCompletionLevelList = (from moduleAudiences in Db.getAdminRestrictedModuleAudiences(userId)
                                           join moocCourseCatalog in Db.MOOC_Course_Catalog on moduleAudiences.Modules.Module_LessonId equals moocCourseCatalog.MOOC_Course_ID
                                           where moduleAudiences.Modules.Module_Type == request.moduleType && moocCourseCatalog.Partner_ID == request.moocPartnerId
                                           select new ModuleAssignmentItem
                                           {
                                               userId = moduleAudiences.Users.User_Id,
                                               userName = moduleAudiences.Users.Display_Name,
                                               moduleName = moduleAudiences.Modules.Module_Name,
                                               completionPercentage = moduleAudiences.Completion_Percentage,
                                               metaData = moduleAudiences.Modules.Module_Metadata,
                                               moduleId = moduleAudiences.Modules.Module_ID
                                           }).Where(breakDownCondition).ToList();
            }

            //filtering all unique user ids for to get user defined fields
            var uniqueUserIds = userCompletionLevelList.Select(user => user.userId).Distinct().ToList();

            var userDefinedFieldsMapping = DBEntityHelper.getUserDefinedFieldsWithValuesForUserIds(uniqueUserIds, Db);

            //constructing dynamic object since we dont know the udf keys and sending to response
            List<UserModuleDetailsWithUDFValues> userModuleCompletionDetailsWithUDFValues = new List<UserModuleDetailsWithUDFValues>();
            userCompletionLevelList.ForEach(completionList =>
            {
                UserModuleDetailsWithUDFValues userModuleCompletionDetail = new UserModuleDetailsWithUDFValues();
                var completionData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                userModuleCompletionDetail.userId = completionList.userId;
                userModuleCompletionDetail.userName = completionList.userName;
                userModuleCompletionDetail.completionLevel = completionList.completionPercentage;
                userModuleCompletionDetail.moduleName = completionList.moduleName;
                List<IDictionary<string, Object>> udfList = new List<IDictionary<string, object>>();

                userDefinedFields.ForEach(userFields =>
                {
                    var userDefinedFieldsData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                    userDefinedFieldsData.Add("fieldName", userFields.Field_Name);
                    userDefinedFieldsData.Add("fieldValue", userDefinedFieldsMapping.Where(field => field.fieldId == userFields.Field_ID && field.userId == completionList.userId).Select(field => field.fieldValue).FirstOrDefault());
                    udfList.Add(userDefinedFieldsData);
                });
                userModuleCompletionDetail.userDefinedFields = udfList;
                userModuleCompletionDetailsWithUDFValues.Add(userModuleCompletionDetail);
            });

            return userModuleCompletionDetailsWithUDFValues;
        }
        [HttpGet, Route("api/analytics/getModuleAnalyticsByUserDefinedField")]
        public dynamic getModuleAnalyticsByUserDefinedField()
        {
            string sqlQuery = @"GetCompletionDataForUDFField";
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 20;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 20;
            int fieldId = int.TryParse(Request.GetQueryString("fieldId"), out fieldId) ? fieldId : 0;
            string fieldValue = Request.GetQueryString("fieldValue");
            int getTotalCount = int.TryParse(Request.GetQueryString("getTotalUserCount"), out getTotalCount) ? getTotalCount : 1;
            string orderBy = Request.GetQueryString("orderBy");
            string orderByType = Request.GetQueryString("orderByType");

            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();

                queryParameters.Add("@userId", userId);
                queryParameters.Add("@fieldId", fieldId > 0 ? (object)fieldId : null);
                queryParameters.Add("@fieldValue", fieldValue);
                queryParameters.Add("@offset", offset > 0 ? (object)offset : null);
                queryParameters.Add("@fetchCount", limit > 0 ? (object)limit : null);
                queryParameters.Add("@getTotalCount", getTotalCount > 0 ? (object)getTotalCount : null);
                queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                queryParameters.Add("@orderBy", !string.IsNullOrEmpty(orderBy) ? (object)orderBy : null);
                queryParameters.Add("@orderByType", !string.IsNullOrEmpty(orderByType) ? (object)orderByType : null);

                var i = 1;
                var userDetails = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                int? totalUserCount = queryParameters.Get<int?>("@totalCount");
                List<Dictionary<string, string>> userDetailRecords = new List<Dictionary<string, string>>();
                userDetails.ForEach(x =>
                {
                    x["key"] = i.ToString();
                    i++;
                    Dictionary<string, string> userRecord = new Dictionary<string, string>();
                    foreach (KeyValuePair<string, string> entry in x)
                    {
                        userRecord.Add(entry.Key.ToLower(), entry.Value);
                    }
                    userDetailRecords.Add(userRecord);
                });
                var userDefinedFields = (from field in Db.Organisation_Meta_Data_Definitions
                                         select new OrganizationMetaField
                                         {
                                             fieldId = field.Field_ID,
                                             fieldName = field.Field_Name,
                                             fieldType = field.Field_Type
                                         }
                                 ).ToList();
                return new { userDetailRecords, totalUserCount, userDefinedFields };
            }
        }

        [HttpGet, Route("api/analytics/getModuleAnalyticsByStatus")]
        public dynamic getModuleAnalyticsByStatus()
        {
            string sqlQuery = @"GetModuleCompletionDataForUser";
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 20;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 20;
            int programId = int.TryParse(Request.GetQueryString("programId"), out programId) ? programId : 0;
            int skillId = int.TryParse(Request.GetQueryString("skillId"), out skillId) ? skillId : 0;
            int partnerId = int.TryParse(Request.GetQueryString("partnerId"), out partnerId) ? partnerId : 0;
            int moduleType = int.TryParse(Request.GetQueryString("moduleType"), out moduleType) ? moduleType : 0;
            String moduleUserId = Request.GetQueryString("moduleUserId");
            int isComplete = int.TryParse(Request.GetQueryString("isComplete"), out isComplete) ? isComplete : 0;
            int inProgress = int.TryParse(Request.GetQueryString("inProgress"), out inProgress) ? inProgress : 0;
            int notStarted = int.TryParse(Request.GetQueryString("notStarted"), out notStarted) ? notStarted : 0;
            int getTotalUserCount = int.TryParse(Request.GetQueryString("getTotalUserCount"), out getTotalUserCount) ? getTotalUserCount : 1;
            int fieldId = int.TryParse(Request.GetQueryString("fieldId"), out fieldId) ? fieldId : 0;

            int timezoneOffsetInMins = Convert.ToInt32(Request.GetQueryString("timezoneOffsetInMins"));
            string fieldValue = Request.GetQueryString("fieldValue");
            string orderBy = Request.GetQueryString("orderBy");
            string orderByType = Request.GetQueryString("orderByType");

            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();

                queryParameters.Add("@userId", userId);
                queryParameters.Add("@programId", programId > 0 ? (object)programId : null);
                queryParameters.Add("@skillId", skillId > 0 ? (object)skillId : null);
                queryParameters.Add("@moduleType", moduleType > 0 ? (object)moduleType : null);
                queryParameters.Add("@partnerId", partnerId > 0 ? (object)partnerId : null);
                queryParameters.Add("@isComplete", isComplete > 0 ? (object)isComplete : null);
                queryParameters.Add("@inProgress", inProgress > 0 ? (object)inProgress : null);
                queryParameters.Add("@notStarted", notStarted > 0 ? (object)notStarted : null);
                queryParameters.Add("@moduleUserId", !String.IsNullOrEmpty(moduleUserId) ? (object)moduleUserId : null);
                queryParameters.Add("@fieldId", fieldId > 0 ? (object)fieldId : null);
                queryParameters.Add("@fieldValue", !string.IsNullOrEmpty(fieldValue) ? (object)fieldValue : null);
                queryParameters.Add("@offset", offset > 0 ? (object)offset : null);
                queryParameters.Add("@fetchCount", limit > 0 ? (object)limit : null);
                queryParameters.Add("@orderBy", !string.IsNullOrEmpty(orderBy) ? (object)orderBy : null);
                queryParameters.Add("@orderByType", !string.IsNullOrEmpty(orderByType) ? (object)orderByType : null);
                queryParameters.Add("@getTotalUserCount", getTotalUserCount);
                queryParameters.Add("@returnRows", 1);
                queryParameters.Add("@totalUserCount", dbType: DbType.Int32, direction: ParameterDirection.Output);

                var userDetails = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                int? totalUserCount = queryParameters.Get<int?>("@totalUserCount");
                var i = 1;
                List<Dictionary<string, string>> userDetailRecords = new List<Dictionary<string, string>>();
                var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(timezoneOffsetInMins);
                userDetails.ForEach(x =>
                {
                    x["key"] = i.ToString();
                    x["Enrolled On"] = formatTimeToLocalTimeZone(x["Enrolled On"]);
                    x["Completed On"] = formatTimeToLocalTimeZone(x["Completed On"]);
                    x["Started On"] = formatTimeToLocalTimeZone(x["Started On"]);
                    Dictionary<string, string> userRecord = new Dictionary<string, string>();
                    foreach (KeyValuePair<string, string> entry in x)
                    {
                        userRecord.Add(entry.Key.ToLower(), entry.Value);
                    }
                    userDetailRecords.Add(userRecord);
                    i++;
                });

                var userDefinedFields = (from field in Db.Organisation_Meta_Data_Definitions
                                         select new OrganizationMetaField
                                         {
                                             fieldId = field.Field_ID,
                                             fieldName = field.Field_Name,
                                             fieldType = field.Field_Type
                                         }
                                  ).ToList();

                userDefinedFields = userDefinedFields.OrderBy(obj => obj.fieldName).ToList();
                return new { userDetailRecords, totalUserCount, userDefinedFields };
            }
            //return true;
        }


        [HttpGet, Route("api/analytics/getReporteeModuleAnalytics/{userId}")]
        public List<UserCompletionRatio> getReporteeModuleAnaltics(int userId)
        {
            return getModuleAnalytics(userId, false);
        }

        [HttpGet, Route("api/analytics/getModuleAnalyticsForUser/{userId}")]
        public List<UserCompletionRatio> getModuleAnalyticsForUser(int userId)
        {
            return getModuleAnalytics(userId, true);
        }

        public List<UserCompletionRatio> getModuleAnalytics(int forUserId, bool toRestrictForSubadmin)
        {
            List<UserCompletionRatio> userCompletionRatio = new List<UserCompletionRatio>();

            var moduleAudiencesDB = toRestrictForSubadmin ? Db.getAdminRestrictedModuleAudiences(userId) : Db.Module_Audiences;

            userCompletionRatio = (from moduleAudiences in moduleAudiencesDB
                                   where moduleAudiences.User_Id == forUserId &&
                                    (moduleAudiences.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudiences.Modules.Module_State == (int)ModuleStates.REPUBLISHED
                                    || (moduleAudiences.Modules.Module_Type == (int)ModuleTypes.CLASSROOM && (moduleAudiences.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudiences.Modules.Module_State == (int)ModuleStates.COMPLETED)))
                                   select new UserCompletionRatio
                                   {
                                       moduleName = moduleAudiences.Modules.Module_Name,
                                       moduleId = moduleAudiences.Module_ID,
                                       enrolledOn = moduleAudiences.Published_On,
                                       completedOn = moduleAudiences.Completed_On,
                                       completionLevel = moduleAudiences.Completion_Percentage,
                                       skillName = moduleAudiences.Modules.Skills.Skill_Name,
                                       moduleType = moduleAudiences.Modules.Module_Type,
                                       moduleImageUrl = moduleAudiences.Modules.Module_Image_URL
                                   }).ToList();

            var journeyModules = (from journeyUsers in Db.Journey_Users
                                  join moduleJourneys in Db.Journey_Mandatory_Learning on journeyUsers.Journey_Id equals moduleJourneys.Journey_Id
                                  join learnerJourneys in Db.Learner_Journeys on journeyUsers.Journey_Id equals learnerJourneys.Journey_Id
                                  where journeyUsers.User_Id == forUserId && moduleJourneys.Learning_Item_Type == 1
                                  select new
                                  {
                                      journeyName = learnerJourneys.Journey_Name,
                                      moduleId = moduleJourneys.Learning_Item_Id
                                  }).ToList();



            List<SqlParameter> parameterList = new List<SqlParameter>();
            parameterList.Add(new SqlParameter("@userId", forUserId));

            SqlParameter[] parameters = parameterList.ToArray();
            string query = "GetModuleAssesmentDetailsForUser @userId";
            List<ModuleAssessmentDetail> moduleAssesmentDetails = Db.Database.SqlQuery<ModuleAssessmentDetail>(query, parameters).ToList();

            var moduleIds = userCompletionRatio.Select(module => module.moduleId).Concat(journeyModules.Select(a => a.moduleId)).Distinct().AsQueryable();
            var modules = (from module in Db.Modules
                           join moduleId in moduleIds on module.Module_ID equals moduleId
                           where (module.Module_State == (int)ModuleStates.PUBLISHED || module.Module_State == (int)ModuleStates.REPUBLISHED
                                || (module.Module_Type == (int)ModuleTypes.CLASSROOM && (module.Module_State == (int)ModuleStates.PUBLISHED || module.Module_State == (int)ModuleStates.COMPLETED)))
                           select new BasicModuleInfo
                           {
                               moduleType = module.Module_Type,
                               state = module.Module_State,
                               moduleId = module.Module_ID,
                               metaInformation = module.Module_Metadata,
                               lessonId = module.Module_LessonId
                           }).ToList();
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            List<BasicModuleInfo> modulesWithMoocPartners = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules(modules, Db, currUser);
            userCompletionRatio.ForEach(completionRatio =>
            {
                completionRatio.enrolledOn = AppHelpers.getDateInUTCFormatForClient(completionRatio.enrolledOn);
                completionRatio.completedOn = AppHelpers.getDateInUTCFormatForClient(completionRatio.completedOn);
                var currentModule = modules.FirstOrDefault(module => module.moduleId == completionRatio.moduleId);
                if (currentModule != null)
                {
                    completionRatio.moocCourseProviderName = currentModule.moocCourseProviderName;
                    completionRatio.moocProviderId = currentModule.moocPartnerId;
                    completionRatio.lessonId = currentModule.lessonId;

                }
                completionRatio.journeyName = journeyModules.Where(obj => obj.moduleId == completionRatio.moduleId).Select(obj => obj.journeyName).FirstOrDefault();
                completionRatio.AssessmentDetails = moduleAssesmentDetails.Where(obj => obj.ModuleId == completionRatio.moduleId).Select(obj => obj.AssessmentDetails).FirstOrDefault();
                completionRatio.moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(completionRatio.moduleImageUrl, false);
            });
            return userCompletionRatio;
        }

        [HttpGet, Route("api/analytics/getModuleAnalyticsForLearnerLanding/{learnerUserId}")]
        public List<UserCompletionRatioWithLeaderBoardAndWalletPoints> getModuleAnalyticsForLearnerLanding(int learnerUserId)
        {
            List<UserCompletionRatio> learnerAnalytics = getModuleAnalyticsForUser(learnerUserId);
            var completionRatioRecords = new List<UserCompletionRatioWithLeaderBoardAndWalletPoints>();

            foreach (var analytic in learnerAnalytics)
            {
                completionRatioRecords.Add(new UserCompletionRatioWithLeaderBoardAndWalletPoints
                {
                    AssessmentDetails = analytic.AssessmentDetails,
                    completedOn = analytic.completedOn,
                    completionLevel = analytic.completionLevel,
                    enrolledOn = analytic.enrolledOn,
                    moduleId = analytic.moduleId,
                    moduleImageUrl = analytic.moduleImageUrl,
                    moduleName = analytic.moduleName,
                    moduleType = analytic.moduleType,
                    moocCourseProviderName = analytic.moocCourseProviderName,
                    moocProviderId = analytic.moocProviderId,
                    skillName = analytic.skillName,
                    lessonId = analytic.lessonId
                });
            }

            completionRatioRecords = populateLeaderBoardPointAndEnrollmentCost(completionRatioRecords);
            return completionRatioRecords;
        }

        private List<UserCompletionRatioWithLeaderBoardAndWalletPoints> populateLeaderBoardPointAndEnrollmentCost(List<UserCompletionRatioWithLeaderBoardAndWalletPoints> moduleRecords)
        {
            var moduleIds = moduleRecords.Select(a => a.moduleId).ToList();
            var activityMappings = (from activityMap in Db.Module_Activities_Mapping
                                    where moduleIds.Contains(activityMap.Module_ID)
                                    select new
                                    {
                                        moduleId = activityMap.Module_ID,
                                        activityId = activityMap.Activity_ID
                                    }).ToList();

            var enrolmentRecords = (from transaction in Db.Wallet_Transactions
                                    where transaction.Transaction_Type == (int)WalletTransactionTypes.COURSE_CONSUMPTION
                                    && transaction.User_Id == userId
                                    && moduleIds.Contains(transaction.Module_Id)
                                    select new
                                    {
                                        moduleId = transaction.Module_Id,
                                        costOfEnrollment = transaction.Wallet_Withdrawl
                                    }).ToList();

            var entityIds = moduleIds.Concat(activityMappings.Select(am => am.activityId).ToList());
            var eventTypes = new List<string> {
                    "onMaxScoreCredit",
                    "onDocumentActivityCompleted",
                    "onAssignmentActivityCompleted",
                    "onQuizActivityPassCompleted",
                    "onQuizActivityFailCompleted",
                    "onWebLinkActivityCompleted",
                    "onVideoActivityCompleted",
                    "onInteractiveActivityCompleted",
                    "onYouTubeActivityCompleted",
                    "onFlashCardActivityCompleted",
                    "onSelfPacedModuleActivityCompleted",
                    "onearlySelfPacedModuleCompletion",
                    "onSelfPacedModuleCompleted",
                    "onClassroomModuleCompletion",
                    "onClassroomSurveySubmitted",
                    "onSelfPacedModuleSurveySubmitted",
                    "onMoocModuleCompleted"
                };
            var leaderBoardLogs = (from log in Db.Leaderboard_Log
                                   where eventTypes.Contains(log.Event_Identifier)
                                   && log.User_Id == userId
                                   && entityIds.Contains(log.Event_Entity_Id)
                                   select new
                                   {
                                       entityId = log.Event_Entity_Id,
                                       pointsEarned = log.Points_Earned
                                   }).ToList();
            foreach (var moduleRecord in moduleRecords)
            {
                var entityIdsOfModule = new List<int> { moduleRecord.moduleId };
                entityIdsOfModule.AddRange(activityMappings.Where(a => a.moduleId == moduleRecord.moduleId).Select(a => a.activityId).ToList());

                var logRecords = leaderBoardLogs.Where(a => entityIdsOfModule.Contains(a.entityId)).Select(a => a.pointsEarned).ToList();
                var enrollmentRecord = enrolmentRecords.Where(a => a.moduleId == moduleRecord.moduleId).FirstOrDefault();

                if (logRecords.Any())
                {
                    moduleRecord.leaderBoardPoint = logRecords.Sum().ToString();
                }
                if (enrollmentRecord != null)
                {
                    moduleRecord.enrollmentCost = enrollmentRecord.costOfEnrollment.ToString();
                }
            }
            return moduleRecords;
        }

        private List<ModuleAssignmentItem> getModulesUnderPartnerId(int partnerId, List<ModuleAssignmentItem> moduleAssignments)
        {
            var filteredList = new List<ModuleAssignmentItem>();
            foreach (var assignment in moduleAssignments)
            {
                var metaData = assignment.metaData;
                if (!String.IsNullOrEmpty(metaData))
                {
                    var courseTypeMeta = JsonConvert.DeserializeObject<SelfPacedModuleMetaData>(assignment.metaData);
                    if (courseTypeMeta.moduleCourseType == partnerId)
                    {
                        filteredList.Add(assignment);
                    }
                }
                else if (partnerId == 0)
                {
                    filteredList.Add(assignment);
                }
            }
            return filteredList;
        }

        [HttpGet, Route("api/analytics/getCompletionRatioByPrograms/")]
        public List<CompletionRatioProgramSummary> getCompletionRatioByPrograms()
        {
            string sqlQuery = @"GetCompletionRatioByPrograms @userId";

            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@userId", userId);
                var completionRatioList = sqlConnection.Query<CompletionRatioProgramSummary>(sqlQuery, queryParameters, commandTimeout: 600).ToList();
                return completionRatioList;
            }
        }


        [HttpGet, Route("api/analytics/getCompletionRatioForSkill/{skillId}")]
        public List<CompletionRatioForSkill> getCompletionRatioForSkill(int skillId)
        {
            var moduleAudiencesForSkill = (from moduleAudience in Db.getAdminRestrictedModuleAudiences(userId)
                                           where moduleAudience.Modules.Skills.Skill_ID == skillId
                                           where (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED
                               || (moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM && (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED)))
                                           select new CompletionRatioForSkill
                                           {
                                               completionLevel = moduleAudience.Completion_Percentage,
                                               userId = moduleAudience.User_Id,
                                               userName = moduleAudience.Users.User_Name,
                                               userFullName = moduleAudience.Users.Display_Name,
                                               isComplete = moduleAudience.Is_Complete,
                                               enrolledOn = moduleAudience.Published_On,
                                               completedOn = moduleAudience.Completed_On,
                                               moduleId = moduleAudience.Module_ID,
                                               moduleType = moduleAudience.Modules.Module_Type,
                                               moduleName = moduleAudience.Modules.Module_Name,
                                               userEmail = moduleAudience.Users.Email
                                           }).ToList();
            var moduleIds = moduleAudiencesForSkill.Select(module => module.moduleId).Distinct().ToList();
            var modules = (from module in Db.Modules
                           where moduleIds.Contains(module.Module_ID) && (module.Module_State == (int)ModuleStates.PUBLISHED || module.Module_State == (int)ModuleStates.REPUBLISHED
                                || (module.Module_Type == (int)ModuleTypes.CLASSROOM && (module.Module_State == (int)ModuleStates.PUBLISHED || module.Module_State == (int)ModuleStates.COMPLETED)))
                           select new BasicModuleInfo
                           {
                               moduleType = module.Module_Type,
                               state = module.Module_State,
                               moduleId = module.Module_ID,
                               metaInformation = module.Module_Metadata,
                               lessonId = module.Module_LessonId
                           }).ToList();
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            List<BasicModuleInfo> modulesWithMoocPartners = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules(modules, Db, currUser);
            moduleAudiencesForSkill.ForEach(completionRatio =>
            {
                completionRatio.enrolledOn = AppHelpers.getDateInUTCFormatForClient(completionRatio.enrolledOn);
                completionRatio.completedOn = AppHelpers.getDateInUTCFormatForClient(completionRatio.completedOn);
                var currentModule = modules.FirstOrDefault(module => module.moduleId == completionRatio.moduleId);
                if (currentModule != null)
                {
                    completionRatio.moocCourseProviderName = currentModule.moocCourseProviderName;
                    completionRatio.moocProviderId = currentModule.moocPartnerId;
                }

            });
            return moduleAudiencesForSkill;
        }

        [HttpGet, Route("api/analytics/getCompletionRatioByUserDefinedFields/")]
        public CompletionRatioWithUDFSummary getCompletionRatioByUserDefinedFields()
        {
            var completionRatioWithUDFSummary = new CompletionRatioWithUDFSummary();
            var userDefinedFields = Db.Organisation_Meta_Data_Definitions.ToList();
            var moduleAudiencesGroupedByUserId = (from moduleAudience in Db.getAdminRestrictedModuleAudiences(userId)
                                                  where (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED
                               || (moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM && (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED)))
                                                  select new
                                                  {
                                                      userId = moduleAudience.User_Id,
                                                      userName = moduleAudience.Users.Display_Name,
                                                      completionPercentage = moduleAudience.Completion_Percentage,
                                                      isComplete = moduleAudience.Is_Complete,
                                                      moduleId = moduleAudience.Module_ID,
                                                      moduleType = moduleAudience.Modules.Module_Type,
                                                      moduleName = moduleAudience.Modules.Module_Name
                                                  }).GroupBy(audiences => audiences.userId).ToList();

            List<int> userIds = moduleAudiencesGroupedByUserId.Select(users => users.Key).ToList();
            var userDefinedFieldsMapping = DBEntityHelper.getUserDefinedFieldsWithValuesForUserIds(userIds, Db);
            List<UserModuleCompletionDetailsWithUDFValues> completionRatioListWithUDFs = new List<UserModuleCompletionDetailsWithUDFValues>();
            moduleAudiencesGroupedByUserId.ForEach(modules =>
            {
                var completionRatioWithUDFs = new UserModuleCompletionDetailsWithUDFValues();
                var completedModules = modules.Where(audience => audience.isComplete == true).ToList();
                var completionData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                completionRatioWithUDFs.averageCompletionPercentage = Math.Round(modules.Average(audience => audience.completionPercentage), 2);
                completionRatioWithUDFs.completionRatio = completedModules.Count > 0 ? completedModules.Count * completedModules.Average(audience => audience.completionPercentage) : 0;
                completionRatioWithUDFs.completedAudiencesCount = completedModules.Count;
                completionRatioWithUDFs.userId = modules.Key;
                completionRatioWithUDFs.moduleCount = modules.Select(audience => audience.moduleId).Distinct().Count();
                completionRatioWithUDFs.moduleAssignmentCount = modules.Count();
                completionRatioWithUDFs.userName = modules.Select(audience => audience.userName).FirstOrDefault();
                List<IDictionary<string, Object>> udfList = new List<IDictionary<string, object>>();

                userDefinedFields.ForEach(userFields =>
                {
                    var userDefinedFieldsData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                    userDefinedFieldsData.Add("fieldName", userFields.Field_Name);
                    userDefinedFieldsData.Add("fieldId", userFields.Field_ID);
                    userDefinedFieldsData.Add("fieldValue", userDefinedFieldsMapping.Where(field => field.fieldId == userFields.Field_ID && field.userId == modules.Key).Select(field => field.fieldValue).FirstOrDefault());
                    udfList.Add(userDefinedFieldsData);
                });
                completionRatioWithUDFs.userDefinedFields = udfList;
                completionRatioListWithUDFs.Add(completionRatioWithUDFs);
            });
            completionRatioWithUDFSummary.organizationMetaFieldSummary = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, false);
            completionRatioWithUDFSummary.userCompletionRatioSummary = completionRatioListWithUDFs;
            return completionRatioWithUDFSummary;
        }

        [HttpGet, Route("api/analytics/getUDFListAndFirstUDFCompletionRatio/")]
        public UDFCompletionRatioResponse getUDFListAndFirstUDFCompletionRatio()
        {
            var response = new UDFCompletionRatioResponse();
            var userDefinedFields = Db.Organisation_Meta_Data_Definitions
                .Select(obj => new OrganizationMetaField { fieldId = obj.Field_ID, fieldName = obj.Field_Name, fieldType = obj.Field_Type })
                .OrderBy(obj => obj.fieldName).ToList();

            List<UDFCompletionRatio> firstCompletionRatio = getCompletionRatioForUserDefinedField(userDefinedFields.First().fieldId);
            response.OrganizationMetaFields = userDefinedFields;
            response.CompletionRatio = firstCompletionRatio;
            return response;
        }

        [HttpGet, Route("api/analytics/getCompletionRatioForUserDefinedField/{metaDataId}")]
        public List<UDFCompletionRatio> getCompletionRatioForUserDefinedField(int metaDataId)
        {
            string sqlQuery = @"GetCompletionRatioForUserDefinedField @fieldId,@userId";

            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@fieldId", metaDataId);
                queryParameters.Add("@userId", userId);
                var completionRatioList = sqlConnection.Query<UDFCompletionRatio>(sqlQuery, queryParameters, commandTimeout: 600).ToList();
                return completionRatioList;
            }
        }

        [HttpPost, Route("api/analytics/getCompletionRatioForUserDefinedFieldDrillDown")]
        public List<UDFCompletionRatio> getCompletionRatioForUserDefinedFieldDrillDown(CompletionRatioUDFRequest request)
        {
            var query = (from moduleAudience in Db.getAdminRestrictedModuleAudiences(userId)
                         join user in Db.Users on moduleAudience.User_Id equals user.User_Id
                         join userMetaData in Db.User_Meta_Data on user.User_Id equals userMetaData.User_Id
                         where userMetaData.Field_Id == request.metaDataId && userMetaData.Field_Value == request.itemId &&
                           (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED
                                || (moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM && (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED)))
                         select new
                         {
                             FirstName = user.First_Name,
                             LastName = user.Last_Name,
                             UserName = user.User_Name,
                             UserId = user.User_Id,
                             UserEmail = user.Email,
                             ModuleId = moduleAudience.Module_ID,
                             CompletionPercentage = moduleAudience.Completion_Percentage,
                             IsComplete = moduleAudience.Is_Complete
                         } into records
                         group records by new { records.UserId, records.FirstName, records.LastName, records.UserEmail, records.UserName } into grp
                         select new UDFCompletionRatio
                         {
                             UserDisplayName = (grp.Key.FirstName + " " + grp.Key.LastName),
                             UserId = grp.Key.UserId,
                             UserEmail = grp.Key.UserEmail,
                             UserName = grp.Key.UserName,
                             LearnersCount = grp.Select(obj => obj.UserId).Distinct().Count(),
                             CoursesCount = grp.Select(obj => obj.ModuleId).Distinct().Count(),
                             AvgCompletionPercentage = grp.Average(obj => obj.CompletionPercentage),
                             completionRatio = grp.Average(obj => obj.IsComplete ? obj.CompletionPercentage : 0)
                         });
            var moduleAudiencesGroupedByUserId = query.ToList();

            return moduleAudiencesGroupedByUserId;
        }

        [DoesUserHasAdminContext]
        [HttpPost, Route("api/analytics/getContentEngagementAnalytics/")]
        public List<ContentEngagementAnalyticsByModuleType> getContentEngagementAnalytics(ContentEngagementAnalyticsRequest request)
        {
            List<ContentEngagementAnalyticsByModuleType> contentEngagementAnalyticsByModuleType = new List<ContentEngagementAnalyticsByModuleType>();

            List<SqlParameter> parameterList = new List<SqlParameter>();
            parameterList.Add(new SqlParameter("@startDate", request.startTime));
            parameterList.Add(new SqlParameter("@endDate", request.endTime));
            parameterList.Add(new SqlParameter("@userId", userId));

            SqlParameter[] parameters = parameterList.ToArray();
            string query = "GetContentEngagementAnalytics @startDate,@endDate,@userId";
            Db.Database.CommandTimeout = 600;
            List<ContentEngagementAnalyticsSummary> analyticsData = Db.Database.SqlQuery<ContentEngagementAnalyticsSummary>(query, parameters).ToList();

            foreach (ModuleTypes moduleType in Enum.GetValues(typeof(ModuleTypes)))
            {
                contentEngagementAnalyticsByModuleType.Add(new ContentEngagementAnalyticsByModuleType
                {
                    ModuleType = (int)moduleType,
                    contentEngagementAnalyticsSummary = analyticsData.Where(obj => obj.moduleType == (int)moduleType).ToList()
                });
            }

            return contentEngagementAnalyticsByModuleType;
        }


        [HttpPost, Route("api/analytics/getDetailedContentAnalyticsForActivity/")]
        public PaginatedContentEngagementDetailedSummary getDetailedContentAnalyticsForActivity(ContentEngagementDetailedAnalyticsRequest request)
        {

            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 25;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
            var userDefinedFields = Db.Organisation_Meta_Data_Definitions.ToList();

            var activityAnalyticsQuery = (from activityAnalytics in Db.getAdminRestrictedLearnerActivityAnalytics(userId)
                                          join map in Db.Module_Activities_Mapping on activityAnalytics.Activity_Id equals map.Activity_ID
                                          join module in Db.Modules on map.Module_ID equals module.Module_ID
                                          where (activityAnalytics.Start_Time >= request.startTime && activityAnalytics.Start_Time <= request.endTime) &&
                                              module.Module_Type == request.moduleType &&
                                              activityAnalytics.Activities.Activity_Type_ID == request.activityType
                                          orderby activityAnalytics.Start_Time descending
                                          group activityAnalytics by new { activityAnalytics.Activity_Id, activityAnalytics.User_Id } into data
                                          select new
                                          {
                                              activityStartTime = data.FirstOrDefault().Start_Time,
                                              activityId = data.Key.Activity_Id,
                                              activityName = data.FirstOrDefault().Activities.Activity_Name,
                                              userId = data.Key.User_Id,
                                              userName = data.FirstOrDefault().Users.User_Name,
                                              userFullName = data.FirstOrDefault().Users.Display_Name
                                          });

            var ceDataQuery = (from activityAnalytics in activityAnalyticsQuery
                               join activityCompletion in Db.Learner_Activity_Completion
                                    on new { activityId = activityAnalytics.activityId, userId = activityAnalytics.userId }
                                    equals new { activityId = activityCompletion.Activity_Id, userId = activityCompletion.User_Id }
                                    into activityCompletionData
                               from activityCompletionRecord in activityCompletionData.DefaultIfEmpty()
                               join map in Db.Module_Activities_Mapping on activityAnalytics.activityId equals map.Activity_ID
                               join module in Db.Modules on map.Module_ID equals module.Module_ID
                               join program in Db.Programs on module.Skills.Program_Id equals program.Program_Id
                               select new ContentEngagementDetailedSummary
                               {
                                   userID = activityAnalytics.userId,
                                   userName = activityAnalytics.userName,
                                   userFullName = activityAnalytics.userFullName,
                                   activityId = activityAnalytics.activityId,
                                   activityName = activityAnalytics.activityName,
                                   accessedOn = activityAnalytics.activityStartTime,
                                   isComplete = activityCompletionRecord != null && activityCompletionRecord.Is_Complete,
                                   completedOn = activityCompletionRecord != null ? activityCompletionRecord.Completed_On : null,
                                   moduleId = module.Module_ID,
                                   moduleName = module.Module_Name,
                                   skillName = module.Skills.Skill_Name,
                                   programName = program.Program_Name
                               });

            Db.Database.CommandTimeout = 180;

            var contentEngagementDetailedSummaryRecords = ceDataQuery.OrderBy(a => a.userName).Skip(offset).Take(limit).ToList();
            var totalCount = ceDataQuery.Count();
            var uniqueUserIds = contentEngagementDetailedSummaryRecords.Select(data => data.userID).Distinct().ToList();
            var userDefinedFieldsMapping = DBEntityHelper.getUserDefinedFieldsWithValuesForUserIds(uniqueUserIds, Db);
            contentEngagementDetailedSummaryRecords.ForEach(data =>
            {
                List<IDictionary<string, Object>> udfList = new List<IDictionary<string, object>>();
                userDefinedFields.ForEach(userFields =>
                {
                    var userDefinedFieldsData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                    userDefinedFieldsData.Add("fieldName", userFields.Field_Name);
                    userDefinedFieldsData.Add("fieldId", userFields.Field_ID);
                    userDefinedFieldsData.Add("fieldValue", userDefinedFieldsMapping
                        .Where(field => field.fieldId == userFields.Field_ID && field.userId == data.userID)
                        .Select(field => field.fieldValue).FirstOrDefault());
                    udfList.Add(userDefinedFieldsData);
                });
                data.accessedOn = AppHelpers.getDateInUTCFormatForClient(data.accessedOn);
                data.userDefinedFields = udfList;
                data.completedOn = AppHelpers.getDateInUTCFormatForClient(data.completedOn);
            });

            var response = new PaginatedContentEngagementDetailedSummary
            {
                totalCount = totalCount,
                contentEngagementDetailedSummary = contentEngagementDetailedSummaryRecords
            };
            return response;
        }


        [HttpPost, Route("api/analytics/getDetailedContentAnalyticsForLiveModule/")]
        public PaginatedLiveModuleDetailedSummary getDetailedContentAnalyticsForLiveModule(LiveModuleContentEngagementDetailedRequest request)
        {
            PaginatedLiveModuleDetailedSummary response = new PaginatedLiveModuleDetailedSummary();
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 25;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
            var userDefinedFields = Db.Organisation_Meta_Data_Definitions.ToList();
            //content analytics for modules self paced and class room 
            List<LiveModuleDetailedSummary> liveModuleDetailedSummary = new List<LiveModuleDetailedSummary>();

            var liveContentEngagementQuery = (from moduleAudience in Db.getAdminRestrictedModuleAudiences(userId)
                                              join programs in Db.Programs
                                              on moduleAudience.Modules.Skills.Program_Id equals programs.Program_Id
                                              where moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE &&
                                              programs.Program_Id == request.programId &&
                                               moduleAudience.Completed_On >= request.startTime && moduleAudience.Completed_On <= request.endTime
                                              select new ContentEngagementAnalyticsModel
                                              {
                                                  cumulativeTimeSpent = moduleAudience.Cumulative_Time_Spent,
                                                  programName = programs.Program_Name,
                                                  isComplete = moduleAudience.Is_Complete,
                                                  moduleName = moduleAudience.Modules.Module_Name,
                                                  skillName = moduleAudience.Modules.Skills.Skill_Name,
                                                  programId = programs.Program_Id,
                                                  moduleId = moduleAudience.Module_ID,
                                                  userId = moduleAudience.User_Id,
                                                  userName = moduleAudience.Users.User_Name,
                                                  userFullName = moduleAudience.Users.Display_Name
                                              });

            var totalCount = liveContentEngagementQuery.Count();

            var liveModules = liveContentEngagementQuery.OrderBy(a => a.userName).Skip(offset).Take(limit).ToList();

            var uniqueUserIds = liveModules.Select(data => data.userId).Distinct().ToList();
            var userDefinedFieldsMapping = DBEntityHelper.getUserDefinedFieldsWithValuesForUserIds(uniqueUserIds, Db);
            liveModules.ForEach(data =>
            {
                List<IDictionary<string, Object>> udfList = new List<IDictionary<string, object>>();

                userDefinedFields.ForEach(userFields =>
                {
                    var userDefinedFieldsData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                    userDefinedFieldsData.Add("fieldName", userFields.Field_Name);
                    userDefinedFieldsData.Add("fieldId", userFields.Field_ID);
                    userDefinedFieldsData.Add("fieldValue", userDefinedFieldsMapping.Where(field => field.fieldId == userFields.Field_ID && field.userId == data.userId).Select(field => field.fieldValue).FirstOrDefault());
                    udfList.Add(userDefinedFieldsData);
                });
                liveModuleDetailedSummary.Add(new LiveModuleDetailedSummary
                {
                    programName = data.programName,
                    skillName = data.skillName,
                    isComplete = data.isComplete,
                    moduleName = data.moduleName,
                    moduleId = data.moduleId,
                    userDefinedFields = udfList,
                    userID = data.userId,
                    timeSpent = data.cumulativeTimeSpent,
                    userName = data.userName,
                    userFullName = data.userFullName
                });
            });
            response.totalCount = totalCount;
            response.liveModuleDetailedSummary = liveModuleDetailedSummary;
            return response;
        }

        [HttpPost, Route("api/analytics/getDetailedContentAnalyticsForMooc/")]
        public PaginatedMOOCContentEngagementDetailedSummary getDetailedContentAnalyticsForMooc(MoocModuleContentEngagementDetailedRequest request)
        {
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 25;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
            var userDefinedFields = Db.Organisation_Meta_Data_Definitions.ToList();
            //content analytics for modules self paced and class room 
            List<ContentEngagementDetailedSummary> moocModuleDetailedSummary = new List<ContentEngagementDetailedSummary>();
            PaginatedMOOCContentEngagementDetailedSummary response = new PaginatedMOOCContentEngagementDetailedSummary();

            var moocContentEngagementQuery = (from moduleAudience in Db.getAdminRestrictedModuleAudiences(userId)
                                              join moocCourseCatalog in Db.MOOC_Course_Catalog
                                              on moduleAudience.Modules.Module_LessonId equals moocCourseCatalog.MOOC_Course_ID
                                              where moduleAudience.Modules.Module_Type == (int)ModuleTypes.MOOC &&
                                               moduleAudience.Updated_On >= request.startTime && moduleAudience.Updated_On <= request.endTime
                                               && moocCourseCatalog.Partner_ID == request.partnerId
                                              select new ContentEngagementAnalyticsModel
                                              {
                                                  cumulativeTimeSpent = moduleAudience.Cumulative_Time_Spent,
                                                  partnerId = moocCourseCatalog.Partner_ID,
                                                  isComplete = moduleAudience.Is_Complete,
                                                  partnerName = moocCourseCatalog.MOOC_Partners.Partner_Name,
                                                  moduleId = moduleAudience.Module_ID,
                                                  userId = moduleAudience.User_Id,
                                                  programId = moduleAudience.Modules.Skills.Program_Id,
                                                  moduleName = moduleAudience.Modules.Module_Name,
                                                  skillName = moduleAudience.Modules.Skills.Skill_Name,
                                                  userName = moduleAudience.Users.User_Name,
                                                  userFullName = moduleAudience.Users.Display_Name,
                                                  programName = moocCourseCatalog.Course_Name
                                              });

            var totalCount = moocContentEngagementQuery.Count();

            var moocModules = moocContentEngagementQuery.OrderBy(a => a.userName).Skip(offset).Take(limit).ToList();

            var uniqueUserIds = moocModules.Select(data => data.userId).Distinct().ToList();
            var userDefinedFieldsMapping = DBEntityHelper.getUserDefinedFieldsWithValuesForUserIds(uniqueUserIds, Db);
            moocModules.ForEach(data =>
            {
                List<IDictionary<string, Object>> udfList = new List<IDictionary<string, object>>();

                userDefinedFields.ForEach(userFields =>
                {
                    var userDefinedFieldsData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                    userDefinedFieldsData.Add("fieldName", userFields.Field_Name);
                    userDefinedFieldsData.Add("fieldId", userFields.Field_ID);
                    userDefinedFieldsData.Add("fieldValue", userDefinedFieldsMapping.Where(field => field.fieldId == userFields.Field_ID && field.userId == data.userId).Select(field => field.fieldValue).FirstOrDefault());
                    udfList.Add(userDefinedFieldsData);
                });
                moocModuleDetailedSummary.Add(new ContentEngagementDetailedSummary
                {
                    programName = data.programName,
                    skillName = data.skillName,
                    completionPercentage = data.completionPercentage,
                    moduleName = data.moduleName,
                    moduleId = data.moduleId,
                    userDefinedFields = udfList,
                    userID = data.userId,
                    userName = data.userName,
                    userFullName = data.userFullName
                });
            });
            response.totalCount = totalCount;
            response.moocModuleDetailedSummary = moocModuleDetailedSummary;
            return response;
        }

        [HttpGet, Route("api/analytics/getReporteesCompetencyMap")]
        public ReporteesCompetencyMap getReporteesCompetencyMap()
        {
            var requiredCompetencyLevels = new List<int> { 1, 2 }; // These two levels are only needed as per MnM's Business requirements
            ReporteesCompetencyMap reporteesCompetencyMap = new ReporteesCompetencyMap
            {
                competencyLevels = (from competencyLevel in Db.Competency_Levels
                                    where requiredCompetencyLevels.Contains(competencyLevel.Competency_Level) && competencyLevel.Associated_Skill_Id == 0
                                    select new CompetencyLevelWithSkill
                                    {
                                        level = competencyLevel.Competency_Level,
                                        levelName = competencyLevel.Competency_Level_Name,
                                        associatedSkillId = competencyLevel.Associated_Skill_Id
                                    }).ToList(),
                programCategories = DBEntityHelper.getAvailableProgramCategories(Db),
                managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db)
            };

            //getting reportees user ids
            var myReporteeUsers = (from user in Db.User_Managers
                                   where user.Manager_Id == userId &&
                                      (user.Users1.User_Status != (int)UserStatus.INACTIVE && user.Users1.User_Status != (int)UserStatus.GUEST)
                                   select user.Users1);

            if (dbPointer.ToLower() == "mnm" || dbPointer.ToLower() == "mnmqa")
            {
                var gradesNotAllowed = new List<String> { "6347", "6349", "6350", "6351", "6353", "6356", "6358", "6434" };
                myReporteeUsers = myReporteeUsers.Where(reportee =>
                    reportee.User_Meta_Data.Any(field => field.Field_Id == 6 && !gradesNotAllowed.Contains(field.Field_Value)));
            }

            var myReporteeUserIds = myReporteeUsers.Select(user => user.User_Id);

            //getting skill list for the reportees (including people who may not be enrolled in any skills)
            var reporteesSkills = (from users in Db.Users
                                   join skillUserMapping in Db.Skill_Users_Mapping on new { userId = users.User_Id, role = (int)SkillEngagementTypes.LEARNER } equals new { userId = skillUserMapping.User_Id, role = skillUserMapping.User_Context_Id }
                                   into skillUserMappingCollection
                                   from skillMapping in skillUserMappingCollection.DefaultIfEmpty()
                                   join program in Db.Programs on skillMapping.Skills.Program_Id equals program.Program_Id
                                   into programCollection
                                   from programRecord in programCollection.DefaultIfEmpty()
                                   where myReporteeUserIds.Contains(users.User_Id) && users.User_Status != (int)UserStatus.INACTIVE
                                   select new
                                   {
                                       users.User_Id,
                                       learnerName = users.Display_Name,
                                       learnerUserName = users.User_Name,
                                       learnerImageUrl = users.Profile_Pic,
                                       skillName = (skillMapping != null) ? skillMapping.Skills.Skill_Name : "",
                                       isSelfEnrolled = (skillMapping != null) ? skillMapping.Is_User_Self_Enrolled : false,
                                       learnersCount = (skillMapping != null) ? skillMapping.Skills.Skill_Learners_Count : 0,
                                       modulesCount = (skillMapping != null) ? skillMapping.Skills.Skill_Modules_Count : 0,
                                       imageUrl = (skillMapping != null) ? skillMapping.Skills.Skill_Image_URL : "",
                                       skillId = (skillMapping != null) ? skillMapping.Skills.Skill_ID : 0,
                                       programName = (programRecord != null) ? programRecord.Program_Name : "",
                                       programId = (programRecord != null) ? programRecord.Program_Id : 0,
                                       competencyLevel = (skillMapping != null) ? skillMapping.Current_Competency_Level : 0,
                                       categoryId = (programRecord != null) ? programRecord.Program_Category_Id : 0,
                                       managerTypeId =
                                           users.Managers.Where(m => m.Manager_Id == userId).Select(m => m.Manager_Type_Id).FirstOrDefault()
                                   }).ToList();

            //getting only skill id list for mapping module audience 
            var skillIds = reporteesSkills.Select(skill => skill.skillId).Distinct().ToList();

            var ioHelper = AppHelpers.getIoHelper();
            var moduleAudienceList = (from moduleAudience in Db.Module_Audiences
                                      where skillIds.Contains(moduleAudience.Modules.Skill_ID) &&
                                   (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.DRAFT && moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE))
                                      select new
                                      {
                                          moduleAudience.Module_ID,
                                          moduleAudience.User_Id,
                                          moduleAudience.Modules.Skill_ID,
                                          moduleAudience.Completion_Percentage,
                                          moduleAudience.Is_Complete
                                      }).ToList();

            foreach (var skill in reporteesSkills)
            {
                var moduleAudienceCompletedCountForSkill = moduleAudienceList.Count(module => module.Skill_ID.Equals(skill.skillId) && module.User_Id == skill.User_Id && module.Is_Complete == true);
                var totalModuleAudienceCount = moduleAudienceList.Count(module => module.Skill_ID.Equals(skill.skillId) && module.User_Id == skill.User_Id);
                double completionRatio = 0;
                if (totalModuleAudienceCount > 0)
                {
                    completionRatio = Math.Round(moduleAudienceCompletedCountForSkill / (double)totalModuleAudienceCount, 2) * 100;
                }
                reporteesCompetencyMap.reporteesCompetencyList.Add(new LearnerSkillCompletionDetails
                {
                    completionRatio = completionRatio,
                    learnerName = skill.learnerName,
                    learnerUserName = skill.learnerUserName,
                    learnerImageUrl = ioHelper.getAbsoluteUrl(skill.learnerImageUrl, false),
                    level = skill.competencyLevel,
                    modulesCount = totalModuleAudienceCount,
                    skillId = skill.skillId,
                    skillImageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false),
                    skillName = skill.skillName,
                    isSelfEnrolled = skill.isSelfEnrolled,
                    learnerId = skill.User_Id,
                    programId = skill.programId,
                    programName = skill.programName,
                    programCategoryId = skill.categoryId,
                    associatedManagerLevel = skill.managerTypeId
                });
            }
            return reporteesCompetencyMap;
        }

        [HttpGet, Route("api/analytics/getHomePageAnalyticsSummaryForLearner")]
        public Object getHomePageAnalyticsSummaryForLearner()
        {
            return DBEntityHelper.getHomePageAnalyticsSummaryForLearner(getDBConnectionToUseForHomePageData(), userId, dbPointer);
        }

        [HttpGet, Route("api/analytics/getLearningPartners")]
        public List<LearningPartnerInfo> getLearningPartners(bool isUserOnNewSearch = true)
        { 
            var go1AggregatedProviderId = 20000;
            var nlpSearchConfig = AzureSearchHelper.getNLPSetting(Db);
            var searchResult = Task.FromResult<AzureSearchResultDetail>(null);
            if (nlpSearchConfig != null && !isUserOnNewSearch)
            {
                searchResult = TaskWithContext.Run<AzureSearchResultDetail>(() =>
                {
                    try
                    {
                        return AzureSearchHelper.getAzureSearchResultDetail(
                                Db,
                                userId,
                                0,
                                new List<String>(),
                                0,
                                0,
                                new List<FilterFacet>(),
                                false,
                                nlpSearchConfig,
                                new List<int>(),
                                true,
                                SearchSortTypes.RELEVANCE
                            );
                    }
                    catch (Exception ex)
                    {
                        return null;
                    }

                });
            }

            int GetPartnerModuleCount(LearningPartnerInfo learningPartner, Dictionary<object, long?> partnerNameToCountMap, Dictionary<object, long?> providerIdToCountMap)
            {
                long? contentCount = 0;

                if(partnerNameToCountMap.TryGetValue(learningPartner.partnerName, out contentCount))
                {
                    return (int)contentCount;
                }

                if(providerIdToCountMap.TryGetValue(learningPartner.partnerId.ToString(), out contentCount))
                {
                    return (int)contentCount;
                }

                return 0;
            }

            // Retrieves the module count for each learning partner based on search results from Cerebro
            int GetPartnerModuleCountV2(LearningPartnerInfo learningPartner, Dictionary<string, int> partnerNameToCountMap)
            {
                int moduleCount = 0;

                if (partnerNameToCountMap.TryGetValue(learningPartner.partnerName.ToLower(), out moduleCount))
                {
                    return moduleCount;
                }

                return 0;
            }

            var learningPartners = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetLearningPartners), queries =>
            {
                return _dapperHelper.QueryList<LearningPartnerInfo>(queries, new { go1AggregatedProviderId }, dbPointer);
            });

            if (nlpSearchConfig != null)
            {
                if(isUserOnNewSearch)
                {
                    var searchRequest = new SearchRequestModel
                    {
                        Size = 0,
                        SortDirection = "asc",
                        IncludeFacets = true,
                        FacetsWithAllRecords = new List<string> { "provider_name.keyword" },
                        SortBy = "relevance",
                        AdditionalFacets = new List<string> { "aggregator_id" }
                    };

                    var learningItems = DBEntityHelper.getLearningItemSearchResult(searchRequest, dbPointer, accessTokenString);
                    if (learningItems != null && learningItems.Filters != null && learningItems.Filters.Any())
                    {
                        var facetPartnersCountDict = learningItems.Filters.Where(f => f.FieldName == "provider_name.keyword").FirstOrDefault().Options.ToDictionary(f => f.Value.ToLower(), f => f.Count);
                        var aggregators = learningItems.Filters.FirstOrDefault(f => f.FieldName == "aggregator_id");
                        learningPartners.ForEach(l =>
                        {
                            l.moduleCount = aggregators?.Options
                                .FirstOrDefault(o => o.Value == l.partnerId.ToString())?.Count ?? GetPartnerModuleCountV2(l, facetPartnersCountDict);
                        });
                        learningPartners = learningPartners.Where(l => l.moduleCount > 0).ToList();
                    }
                }
                else
                {
                    var facetResult = searchResult.Result;
                    if (facetResult != null)
                    {
                        var facets = facetResult.facets;
                        var facetPartnersCountDict = facets.Where(f => f.Key == "PARTNER_NAME").FirstOrDefault().Value.ToDictionary(f => f.Value, f => f.Count);
                        var facetProviderIdsCountDict = facets.FirstOrDefault(f => f.Key == "PROVIDER_ID").Value.ToDictionary(f => f.Value, f => f.Count);
                        learningPartners = learningPartners.Where(l => facetPartnersCountDict.ContainsKey(l.partnerName) || facetProviderIdsCountDict.ContainsKey(l.partnerId.ToString())).ToList();
                        learningPartners.ForEach(l => { l.moduleCount = GetPartnerModuleCount(l, facetPartnersCountDict, facetProviderIdsCountDict); });
                    }
                }
            }
            return learningPartners;
        }

        [HttpGet, Route("api/analytics/getMyTeamsAnlayticsSummary/{managerTypeId}")]
        public MyTeamsSummary getMyTeamsAnlayticsSummary(int managerTypeId)
        {
            MyTeamsSummary myTeamsSummary = new MyTeamsSummary();
            var managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db);
            myTeamsSummary.managerTypeDefinitions = managerTypeDefinitions;
            List<UserManagerInfo> managerList;

            managerList = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetManagerList), queries =>
            {
                return _dapperHelper.QueryList<UserManagerInfo>(queries, new { userId, managerTypeId }, dbPointer);
            });

            if (managerList.Count > 0)
            {
                var myOrgUserIDs = managerList.Select(manager => manager.userId).ToList();

                var activeUserIds = (from users in Db.Users
                                     where myOrgUserIDs.Contains(users.User_Id) && users.User_Status != (int)UserStatus.INACTIVE
                                     select users.User_Id).ToList();

                myOrgUserIDs = myOrgUserIDs.Where(a => activeUserIds.Contains(a)).ToList();

                //getting skill list for the reportees
                var orgReporteesSkills = (from skillUserMapping in Db.Skill_Users_Mapping
                                          where myOrgUserIDs.Contains(skillUserMapping.User_Id) &&
                                                skillUserMapping.User_Context_Id == (int)UserContexts.LEARNER
                                          select new
                                          {
                                              skillUserMapping.User_Id,
                                              skillUserMapping.Skills.Skill_Modules_Count,
                                              skillUserMapping.Skills.Skill_ID
                                          }).ToList();

                //getting only skill id list for mapping module audience 
                var orgReporteeSkillIds = orgReporteesSkills.Select(skill => skill.Skill_ID).Distinct().ToList();
                var orgModuleCounts = orgReporteesSkills.GroupBy(skill => new { skill.Skill_ID, skill.Skill_Modules_Count }).Sum(skill => skill.Key.Skill_Modules_Count);

                var moduleAudienceList = (from moduleAudience in Db.Module_Audiences
                                          where orgReporteeSkillIds.Contains(moduleAudience.Modules.Skill_ID) &&
                                   (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.DRAFT && moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE))
                                          select new
                                          {
                                              moduleAudience.Module_ID,
                                              moduleAudience.User_Id,
                                              moduleAudience.Modules.Skill_ID,
                                              moduleAudience.Completion_Percentage,
                                              moduleAudience.Cumulative_Time_Spent,
                                              moduleAudience.Is_Complete
                                          }).ToList();
                foreach (var managerType in managerTypeDefinitions)
                {
                    var reporteeManagerTypeList = managerList.Where(manager => manager.managerId == userId && manager.managerTypeId == managerType.managerTypeId).ToList();
                    if (reporteeManagerTypeList.Count > 0)
                    {
                        //getting my reportees user ids
                        var myReporteeUserIds = reporteeManagerTypeList.Where(manager => manager.managerId == userId && myOrgUserIDs.Contains(manager.userId)).Select(manager => manager.userId).ToList();
                        if (myReporteeUserIds.Count > 0)
                        {
                            var myreporteeSkills = orgReporteesSkills.Where(skill => myReporteeUserIds.Contains(skill.User_Id)).ToList();
                            var myReporteeSkillIds = myreporteeSkills.Select(skill => skill.Skill_ID).Distinct().ToList();
                            var myReporteeModuleCounts = myreporteeSkills.GroupBy(skill => new { skill.Skill_ID, skill.Skill_Modules_Count }).Sum(skill => skill.Key.Skill_Modules_Count);
                            var myReporteeModuleAudiences = moduleAudienceList.Where(audience => myReporteeSkillIds.Contains(audience.Skill_ID)).ToList();
                            var myReporteeCompletedModules = myReporteeModuleAudiences.Count(audience => audience.Is_Complete == true);
                            myTeamsSummary.reportees.Add(new TeamSummayByManagerType
                            {
                                ManagerType = managerType.managerTypeId,
                                teamSummary = new TeamAnalyticsSummary
                                {
                                    skillCount = myReporteeSkillIds.Count,
                                    moduleCount = myReporteeModuleCounts,
                                    completionRatio = myReporteeModuleAudiences.Count > 0 ? myReporteeCompletedModules / (double)myReporteeModuleAudiences.Count * 100 : 0,
                                    userCount = myReporteeUserIds.Count
                                }
                            });
                        }
                    }


                    var orgManagerTypeList = managerList.Where(manager => manager.managerId == userId && manager.managerTypeId == managerType.managerTypeId).ToList();

                    if (orgManagerTypeList.Count > 0)
                    {

                        var myOrguserIds = orgManagerTypeList.Select(manager => manager.userId).ToList();

                        var usersUnderMe = managerList.Where(manager => myOrguserIds.Contains(manager.managerId) && manager.managerTypeId == managerType.managerTypeId).ToList();
                        var allUserIdsUnderMe = usersUnderMe.Select(a => a.userId).ToList();
                        allUserIdsUnderMe.AddRange(myOrguserIds);
                        var myOrgSkills = orgReporteesSkills.Where(skill => allUserIdsUnderMe.Contains(skill.User_Id)).ToList();
                        var myOrgSkillIds = myOrgSkills.Select(skill => skill.Skill_ID).Distinct().ToList();
                        var myOrgModuleCount = myOrgSkills.GroupBy(skill => new { skill.Skill_ID, skill.Skill_Modules_Count }).Sum(skill => skill.Key.Skill_Modules_Count);
                        var myOrgModuleAudiences = moduleAudienceList.Where(audience => myOrgSkillIds.Contains(audience.Skill_ID)).ToList();
                        var myOrgCompletedModules = myOrgModuleAudiences.Count(audience => audience.Is_Complete == true);
                        myTeamsSummary.organization.Add(new TeamSummayByManagerType
                        {
                            ManagerType = managerType.managerTypeId,
                            teamSummary = new TeamAnalyticsSummary
                            {
                                skillCount = myOrgSkillIds.Count,
                                moduleCount = myOrgModuleCount,
                                completionRatio = myOrgModuleAudiences.Count > 0 ? myOrgCompletedModules / (double)myOrgModuleAudiences.Count * 100 : 0,
                                userCount = allUserIdsUnderMe.Count
                            }
                        });
                    }
                }
            }

            List<TeamSummaryByLearningTeam> teamCollection = (from teamMember in Db.Team_Members
                                                              join team in Db.Teams on teamMember.Team_Id equals team.Team_Id
                                                              where team.Created_By == userId || (teamMember.Member_Id == userId && teamMember.Member_Status != (int)TeamMemberStatusEnum.REJECTED && !team.Is_Disabled)
                                                              select new TeamSummaryByLearningTeam
                                                              {
                                                                  teamId = team.Team_Id,
                                                                  totalMemberCount = team.Team_Members.Count(teamMembers => (team.Created_By == userId && teamMembers.Member_Status != (int)TeamMemberStatusEnum.REJECTED) || (teamMembers.Member_Status == (int)TeamMemberStatusEnum.ENROLLED))
                                                              }).Distinct().ToList();

            myTeamsSummary.learningTeamInfo = teamCollection;
            return myTeamsSummary;

        }

        [HttpGet, Route("api/analytics/getManagersCompletionAnalytics/{managerTypeId}")]
        public List<ManagerSummary> getManagersCompletionAnalytics(int managerTypeId)
        {
            List<ManagerSummary> summary = new List<ManagerSummary>();
            List<UserManagerInfo> managerList;

            managerList = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetManagerList), queries =>
            {
                return _dapperHelper.QueryList<UserManagerInfo>(queries, new { userId, managerTypeId }, dbPointer);
            });
            //getting my org user ids
            var myOrgUserIDs = managerList.Select(manager => manager.userId).ToList();

            var managersBelowMeUserIds = managerList.Where(manager => manager.managerId == userId).Select(manager =>
            new
            {
                manager.userId,
                manager.managerTypeId
            }).ToList();
            var myReporteeUserIds = managersBelowMeUserIds.Select(manager => manager.userId).ToList();


            var moduleAudienceList = (from moduleAudience in Db.Module_Audiences
                                      where myOrgUserIDs.Contains(moduleAudience.User_Id) && (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.DRAFT && moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE))
                                      select new
                                      {
                                          moduleAudience.Module_ID,
                                          moduleAudience.User_Id,
                                          moduleAudience.Modules.Skill_ID,
                                          moduleAudience.Completion_Percentage,
                                          moduleAudience.Cumulative_Time_Spent,
                                          moduleAudience.Is_Complete
                                      }).ToList();

            var userInfo = (from users in Db.Users
                            where myReporteeUserIds.Contains(users.User_Id) && users.User_Status != (int)UserStatus.INACTIVE
                            select new
                            {
                                userId = users.User_Id,
                                userName = users.User_Name,
                                userFullName = users.Display_Name
                            }).ToList();

            managersBelowMeUserIds.ForEach(manager =>
            {
                ManagerSummary managerSummary = new ManagerSummary();
                var currentManagerUserInfo = userInfo.FirstOrDefault(user => user.userId == manager.userId);
                if (currentManagerUserInfo != null)
                {
                    managerSummary.managerName = currentManagerUserInfo.userFullName;
                    managerSummary.managerId = currentManagerUserInfo.userId;
                    managerSummary.associatedManagerLevel = manager.managerTypeId;

                    var allUserIdsUnderManager = getManagerUserIdsUnderMe(manager.userId, managerList, new List<int>()).ToList();
                    if (allUserIdsUnderManager.Count > 0)
                    {
                        managerSummary.directLearners = managerList.Count(currentmanager => currentmanager.managerId == manager.userId);
                        managerSummary.indirectLearners = allUserIdsUnderManager.Count - managerSummary.directLearners;

                        var moduleAudienceListForManager = moduleAudienceList.Where(audience => allUserIdsUnderManager.Contains(audience.User_Id)).ToList();
                        if (moduleAudienceListForManager.Count > 0)
                        {
                            var completedModulesCount = moduleAudienceListForManager.Count(audience => audience.Is_Complete == true);
                            managerSummary.completionRatio = moduleAudienceListForManager.Count > 0 ? completedModulesCount / (double)moduleAudienceListForManager.Count * 100 : 0;
                            managerSummary.completionLevel = moduleAudienceListForManager.Average(audience => audience.Completion_Percentage);
                        }
                        summary.Add(managerSummary);
                    }
                }
            });
            return summary;
        }



        [HttpGet, Route("api/analytics/getManagersCompletionAnalytics/{userId}/{managerTypeId}")]
        public List<ManagerSummary> getManagersCompletionAnalytics(int userId, int managerTypeId)
        {
            List<ManagerSummary> summary = new List<ManagerSummary>();
            List<UserManagerInfo> managerList;

            //using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            //{
            managerList = (from manager in Db.User_Managers
                           where manager.Manager_Id == userId
                           select new UserManagerInfo
                           {
                               userId = manager.User_Id,
                               managerId = manager.Manager_Id,
                               managerName = manager.Users.Display_Name,
                               managerTypeId = manager.Manager_Type_Id
                           }).ToList();/*sqlConnection.Query<UserManagerInfo>("WITH q AS (SELECT * FROM    User_Managers where Manager_Id = " + userId + " AND Manager_Type_Id = " + managerTypeId + " UNION ALL SELECT  m.* FROM    User_Managers m JOIN q ON  m.Manager_Id = q.User_Id where m.Manager_Type_id = " + managerTypeId + ") SELECT distinct User_Id as userId, Manager_Id as managerId, Manager_Type_Id as managerTypeId FROM  q").ToList();*/
            //}
            //getting my org user ids



            var myOrgUserIDs = managerList.Select(manager => manager.userId).ToList();

            var activeUserIds = (from users in Db.Users
                                 where myOrgUserIDs.Contains(users.User_Id) && users.User_Status != (int)UserStatus.INACTIVE
                                 select users.User_Id).ToList();
            myOrgUserIDs = myOrgUserIDs.Where(a => activeUserIds.Contains(a)).ToList();

            var directManagersUnderManagers = (from managerRecord in Db.User_Managers
                                               where myOrgUserIDs.Contains(managerRecord.Manager_Id)
                                               select new UserManagerInfo
                                               {
                                                   userId = managerRecord.User_Id,
                                                   managerId = managerRecord.Manager_Id,
                                                   managerName = managerRecord.Users.Display_Name,
                                                   managerTypeId = managerRecord.Manager_Type_Id
                                               }).ToList();

            myOrgUserIDs.AddRange(directManagersUnderManagers.Select(dm => dm.userId).ToList());
            managerList.AddRange(directManagersUnderManagers);

            var managersBelowMeUserIds = managerList.Where(manager => manager.managerId == userId).Select(manager =>
            new
            {
                manager.userId,
                manager.managerTypeId
            }).ToList();
            var myReporteeUserIds = managersBelowMeUserIds.Select(manager => manager.userId).ToList();

            //getting skill list for the reportees
            var orgReporteesSkills = (from skillUserMapping in Db.Skill_Users_Mapping
                                      where myOrgUserIDs.Contains(skillUserMapping.User_Id) &&
                                            skillUserMapping.User_Context_Id == (int)UserContexts.LEARNER
                                      select new
                                      {
                                          skillUserMapping.User_Id,
                                          skillUserMapping.Skills.Skill_Modules_Count,
                                          skillUserMapping.Skills.Skill_ID
                                      }).ToList();
            //getting only skill id list for mapping module audience 
            var orgReporteeSkillIds = orgReporteesSkills.Select(skill => skill.Skill_ID).Distinct().ToList();

            var moduleAudienceList = (from moduleAudience in Db.Module_Audiences.Include("Modules")
                                      where myOrgUserIDs.Contains(moduleAudience.User_Id) && (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.DRAFT && moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE))
                                      select new
                                      {
                                          moduleId = moduleAudience.Module_ID,
                                          userId = moduleAudience.User_Id,
                                          skillId = moduleAudience.Modules.Skill_ID,
                                          completionPercentage = moduleAudience.Completion_Percentage,
                                          cumulativeTimeSpent = moduleAudience.Cumulative_Time_Spent,
                                          isComplete = moduleAudience.Is_Complete
                                      }).ToList();

            var userInfo = (from users in Db.Users
                            where myReporteeUserIds.Contains(users.User_Id)
                            select new
                            {
                                userId = users.User_Id,
                                userName = users.User_Name,
                                userFullName = users.Display_Name
                            }).ToList();
            var managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db);
            managersBelowMeUserIds.ForEach(manager =>
            {

                ManagerSummary managerSummary = new ManagerSummary();
                var currentManagerUserInfo = userInfo.FirstOrDefault(user => user.userId == manager.userId);
                managerSummary.managerName = currentManagerUserInfo.userFullName;
                managerSummary.managerId = currentManagerUserInfo.userId;
                managerSummary.associatedManagerLevel = manager.managerTypeId;
                var modules = moduleAudienceList.Where(a => a.userId == manager.userId).ToList();
                managerSummary.modulesCount = modules.Count;
                managerSummary.skillsCount = orgReporteesSkills.Count(skill => skill.User_Id == manager.userId);
                if (modules.Count > 0)
                {
                    var completedModuleCount = modules.Count(mm => mm.isComplete);
                    managerSummary.completionRatio = completedModuleCount / (double)modules.Count * 100;
                }
                foreach (var managerType in managerTypeDefinitions)
                {
                    var reporteeManagerTypeList = managerList.Where(currentmanager => currentmanager.managerId == manager.userId && currentmanager.managerTypeId == managerType.managerTypeId).ToList();
                    var reporteeUserIds = reporteeManagerTypeList.Select(a => a.userId).ToList();
                    var moduleAudienceListForManager = moduleAudienceList.Where(audience => reporteeUserIds.Contains(audience.userId)).ToList();
                    var completedModulesCount = (moduleAudienceListForManager.Count > 0) ? moduleAudienceListForManager.Count(audience => audience.isComplete == true) : 0;

                    managerSummary.managerDrilldownList.Add(new ManagerDrillDownData
                    {
                        associatedManagerType = managerType.managerTypeId,
                        directLearners = reporteeUserIds.Count,
                        completionRatio = moduleAudienceListForManager.Count > 0 ? completedModulesCount / (double)moduleAudienceListForManager.Count * 100 : 0
                    });
                }
                var allUserIdsUnderManager = directManagersUnderManagers.Select(dm => dm.userId).ToList();
                if (allUserIdsUnderManager.Count > 0)
                {
                    var leanerModules = moduleAudienceList.Where(a => allUserIdsUnderManager.Contains(a.userId)).ToList();
                    managerSummary.learnerModulesCount = leanerModules.Count;
                    managerSummary.learnerSkillsCount = leanerModules.Select(a => a.skillId).Distinct().ToList().Count;
                    managerSummary.directLearners = managerList.Count(currentmanager => currentmanager.managerId == manager.userId);
                    managerSummary.indirectLearners = allUserIdsUnderManager.Count - managerSummary.directLearners;
                    var moduleAudienceListForManager = moduleAudienceList.Where(audience => allUserIdsUnderManager.Contains(audience.userId)).ToList();
                    if (moduleAudienceListForManager.Count > 0)
                    {
                        var completedModulesCount = moduleAudienceListForManager.Count(audience => audience.isComplete == true);
                        managerSummary.learnerCompletionRatio = moduleAudienceListForManager.Count > 0 ? completedModulesCount / (double)moduleAudienceListForManager.Count * 100 : 0;
                    }
                }
                summary.Add(managerSummary);
            });
            return summary;
        }

        [HttpGet, Route("api/analytics/getManagerJourneyReport/{managerId}/{managerTypeId}")]
        public ManagerLearnerAnalyticsSummary getManagerJourneyReport(int managerId, int managerTypeId)
        {
            ManagerLearnerAnalyticsSummary learnerAnalyticsSummary = new ManagerLearnerAnalyticsSummary();

            List<UserManagerInfo> managerList;
            managerList = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetManagerList), queries =>
            {
                return _dapperHelper.QueryList<UserManagerInfo>(queries, new { userId = managerId, managerTypeId }, dbPointer);
            });

            //get all managerIds
            var allLearnerIds = managerList.Select(manager => manager.userId).ToList();

            var activeUserIds = (from users in Db.Users
                                 where allLearnerIds.Contains(users.User_Id) && users.User_Status != (int)UserStatus.INACTIVE
                                 select users.User_Id).ToList();
            allLearnerIds = allLearnerIds.Where(a => activeUserIds.Contains(a)).ToList();

            var directLearners = managerList.Where(manager => manager.managerId == managerId).Select(manager =>
            new
            {
                manager.userId,
                manager.managerTypeId
            }).ToList();


            //getting my direct learner ids
            var directLearnerIds = managerList.Where(manager => manager.managerId == managerId).Select(manager => manager.userId).ToList();

            //getting skill list for the reportees
            var orgReporteesSkills = (from skillUserMapping in Db.Skill_Users_Mapping
                                      where directLearnerIds.Contains(skillUserMapping.User_Id) &&
                                            skillUserMapping.User_Context_Id == (int)UserContexts.LEARNER
                                      select new
                                      {
                                          skillUserMapping.User_Id,
                                          userFullName = skillUserMapping.Users.Display_Name,
                                          skillUserMapping.Skills.Skill_Modules_Count,
                                          skillUserMapping.Skills.Skill_ID
                                      }).GroupBy(skill => skill.User_Id).Select(skill => new LearnerAnalyticsSummary
                                      {
                                          managerId = skill.Key,
                                          skillCount = skill.Count(),
                                          modulesCount = skill.Sum(currentSkill => currentSkill.Skill_Modules_Count),
                                          managerName = skill.FirstOrDefault().userFullName

                                      }).ToList();

            var moduleAudienceList = (from moduleAudience in Db.Module_Audiences
                                      where allLearnerIds.Contains(moduleAudience.User_Id) && (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.DRAFT && moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE))
                                      select new
                                      {
                                          moduleAudience.Module_ID,
                                          moduleAudience.User_Id,
                                          moduleAudience.Modules.Skill_ID,
                                          moduleAudience.Completion_Percentage,
                                          moduleAudience.Cumulative_Time_Spent,
                                          moduleAudience.Is_Complete
                                      }).ToList();

            var journeyUserList = (from journeyUsers in Db.Journey_Users
                                   where allLearnerIds.Contains(journeyUsers.User_Id)
                                   && (journeyUsers.Status == (int)MyJourneyStatus.SUBMITTED || journeyUsers.Status == (int)MyJourneyStatus.RESUBMITTED || journeyUsers.Status == (int)MyJourneyStatus.APPROVED)
                                   select journeyUsers).ToList();

            var userInfo = (from users in Db.Users
                            where (directLearnerIds.Contains(users.User_Id) || users.User_Id == managerId)
                            select new
                            {
                                userId = users.User_Id,
                                userFullName = users.Display_Name
                            }).ToList();

            var managerJourney = journeyUserList.Where(user => user.User_Id == managerId).FirstOrDefault();
            var managerModulesCount = moduleAudienceList.Count(audience => audience.User_Id == managerId);
            var managerCompletedModules = moduleAudienceList.Count(audience => audience.User_Id == managerId && audience.Is_Complete == true);
            learnerAnalyticsSummary.managerJourney = new ManagerJourneyDetails();
            var managerDetails = orgReporteesSkills.Where(skill => skill.managerId == managerId).FirstOrDefault();
            if (managerDetails != null)
            {
                learnerAnalyticsSummary.managerJourney.skillCount = managerDetails.skillCount;
                learnerAnalyticsSummary.managerJourney.moduleCount = managerDetails.modulesCount;
            }
            learnerAnalyticsSummary.managerJourney.completionPercentage = managerModulesCount > 0 ? managerCompletedModules / (double)managerModulesCount : 0;

            if (managerJourney != null)
            {
                learnerAnalyticsSummary.managerJourney = new ManagerJourneyDetails
                {
                    managerJourneyDuration = managerJourney.Learner_Journeys.Duration_Days,
                    managerJourneyModules = managerJourney.Learner_Journeys.Journey_Modules.Count
                };
            }
            var managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db);
            directLearners.ForEach(learner =>
            {
                var learnerId = learner.userId;
                var learnerSummary = new LearnerAnalyticsSummary();
                learnerSummary.managerId = learnerId;
                var currentUserInfo = userInfo.FirstOrDefault(user => user.userId == learnerId);
                learnerSummary.managerName = currentUserInfo.userFullName;
                var directLearnerIdList = managerList.Where(manager => manager.managerId == managerId).Select(a => a.userId).ToList();
                learnerSummary.directLearners = directLearnerIdList.Count;
                learnerSummary.journeyCount = journeyUserList.Where(user => user.User_Id == learnerId).Count();
                learnerSummary.associatedManagerLevel = learner.managerTypeId;

                var currentJourneyUser = journeyUserList.Where(user => user.User_Id == learnerId).FirstOrDefault();
                if (currentJourneyUser != null)
                {
                    learnerSummary.journeyDuration = currentJourneyUser.Learner_Journeys.Duration_Days;
                    learnerSummary.journeyModules = currentJourneyUser.Learner_Journeys.Journey_Modules.Count;
                    learnerSummary.modulesCount = currentJourneyUser.Learner_Journeys.Journey_Modules.Count;
                    learnerSummary.skillCount = currentJourneyUser.Learner_Journeys.Journey_Modules.Select(a => a.Modules.Skill_ID).Distinct().ToList().Count;

                    var completedModuleCount = 0;

                    var currentJourneyModules = currentJourneyUser.Learner_Journeys.Journey_Modules.ToList();
                    foreach (var module in currentJourneyModules)
                    {
                        completedModuleCount += module.Modules.Module_Audiences.Where(a => a.Is_Complete).Count();
                    }

                    learnerSummary.completionPercentage = learnerSummary.journeyModules > 0 ? completedModuleCount / (double)learnerSummary.journeyModules : 0;
                }

                var managerDirectReporteeIds = managerList.Where(manager => manager.managerId == learner.userId).Select(a => a.userId).ToList();

                foreach (var managerType in managerTypeDefinitions)
                {
                    var reporteeManagerTypeList = managerList.Where(currentmanager => currentmanager.managerId == learner.userId && currentmanager.managerTypeId == managerType.managerTypeId).ToList();
                    var reporteeUserIds = reporteeManagerTypeList.Select(a => a.userId).ToList();

                    var learnerJourneys = journeyUserList.Where(user => managerDirectReporteeIds.Contains(user.User_Id)).ToList();
                    var learnerModulesCount = 0; var learnerCompletedCount = 0;
                    foreach (var journey in learnerJourneys)
                    {
                        var journeyModules = journey.Learner_Journeys.Journey_Modules.ToList();
                        foreach (var module in journeyModules)
                        {
                            learnerCompletedCount += module.Modules.Module_Audiences.Where(a => a.Is_Complete).Count();
                        }
                        // learnerCompletedCount += journey.Learner_Journeys.Journey_Modules.Select(module => module.Modules.Module_Audiences.Where(audience => audience.Is_Complete == true)).Count();
                        learnerModulesCount += journey.Learner_Journeys.Journey_Modules.Count;
                    }
                    learnerSummary.managerDrilldownList.Add(new ManagerDrillDownData
                    {
                        associatedManagerType = managerType.managerTypeId,
                        directLearners = reporteeUserIds.Count,
                        journeyCount = journeyUserList.Where(a => reporteeUserIds.Contains(a.User_Id)).Count(),
                        completionRatio = learnerModulesCount > 0 ? learnerCompletedCount / learnerModulesCount * 100 : 0
                    });
                }

                learnerAnalyticsSummary.learnerAnalytics.Add(learnerSummary);
            });
            return learnerAnalyticsSummary;
        }



        [HttpGet, Route("api/analytics/getManagersDirectLearnersAnalytics/{managerId}/{managerTypeId}")]
        public ManagerLearnerAnalyticsSummary getManagersDirectLearnersAnalytics(int managerId, int managerTypeId)
        {
            ManagerLearnerAnalyticsSummary learnerAnalyticsSummary = new ManagerLearnerAnalyticsSummary();

            List<UserManagerInfo> managerList;
            managerList = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetManagerList), queries =>
            {
                return _dapperHelper.QueryList<UserManagerInfo>(queries, new { userId = managerId, managerTypeId }, dbPointer);
            });
            var directLearners = managerList.Where(manager => manager.managerId == managerId).Select(manager =>
            new
            {
                manager.userId,
                manager.managerTypeId
            }).ToList();
            //getting my direct learner ids
            var directLearnerIds = managerList.Where(manager => manager.managerId == managerId).Select(manager => manager.userId).ToList();

            //getting skill list for the reportees
            var orgReporteesSkills = (from skillUserMapping in Db.Skill_Users_Mapping
                                      where directLearnerIds.Contains(skillUserMapping.User_Id) &&
                                            skillUserMapping.User_Context_Id == (int)UserContexts.LEARNER
                                      select new
                                      {
                                          skillUserMapping.User_Id,
                                          userFullName = skillUserMapping.Users.Display_Name,
                                          skillUserMapping.Skills.Skill_Modules_Count,
                                          skillUserMapping.Skills.Skill_ID
                                      }).GroupBy(skill => skill.User_Id).Select(skill => new LearnerAnalyticsSummary
                                      {
                                          managerId = skill.Key,
                                          skillCount = skill.Count(),
                                          modulesCount = skill.Sum(currentSkill => currentSkill.Skill_Modules_Count),
                                          managerName = skill.FirstOrDefault().userFullName

                                      }).ToList();

            var moduleAudienceList = (from moduleAudience in Db.Module_Audiences
                                      where moduleAudience.User_Id == managerId && (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.DRAFT && moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE))
                                      select new
                                      {
                                          moduleAudience.Module_ID,
                                          moduleAudience.User_Id,
                                          moduleAudience.Modules.Skill_ID,
                                          moduleAudience.Completion_Percentage,
                                          moduleAudience.Cumulative_Time_Spent,
                                          moduleAudience.Is_Complete
                                      }).ToList();
            var journeyUserList = (from journeyUsers in Db.Journey_Users
                                   where (directLearnerIds.Contains(journeyUsers.User_Id) || journeyUsers.User_Id == managerId)
                                   && journeyUsers.Status == (int)MyJourneyStatus.SUBMITTED
                                   select journeyUsers).ToList();
            var userInfo = (from users in Db.Users
                            where (directLearnerIds.Contains(users.User_Id) || users.User_Id == managerId)
                            select new
                            {
                                userId = users.User_Id,
                                userFullName = users.Display_Name
                            }).ToList();
            var managerJourney = journeyUserList.Where(user => user.User_Id == managerId).FirstOrDefault();
            var managerCompletedModules = moduleAudienceList.Count(audience => audience.Is_Complete == true);
            learnerAnalyticsSummary.managerJourney = new ManagerJourneyDetails();
            var managerDetails = orgReporteesSkills.Where(skill => skill.managerId == managerId).FirstOrDefault();
            if (managerDetails != null)
            {
                learnerAnalyticsSummary.managerJourney.skillCount = managerDetails.skillCount;
                learnerAnalyticsSummary.managerJourney.moduleCount = managerDetails.modulesCount;
            }
            learnerAnalyticsSummary.managerJourney.completionPercentage = moduleAudienceList.Count > 0 ? managerCompletedModules / (double)moduleAudienceList.Count : 0;
            if (managerJourney != null)
            {
                learnerAnalyticsSummary.managerJourney = new ManagerJourneyDetails
                {
                    managerJourneyDuration = managerJourney.Learner_Journeys.Duration_Days,
                    managerJourneyModules = managerJourney.Learner_Journeys.Journey_Modules.Count
                };


            }

            directLearners.ForEach(learner =>
            {
                var learnerId = learner.userId;
                var learnerSummary = new LearnerAnalyticsSummary();
                learnerSummary.managerId = learnerId;
                var currentUserInfo = userInfo.FirstOrDefault(user => user.userId == learnerId);
                learnerSummary.managerName = currentUserInfo.userFullName;
                var learnerDetails = orgReporteesSkills.Where(skill => skill.managerId == learnerId).FirstOrDefault();
                learnerSummary.associatedManagerLevel = learner.managerTypeId;
                if (learnerDetails != null)
                {
                    learnerSummary.modulesCount = learnerDetails.modulesCount;
                    learnerSummary.skillCount = learnerDetails.skillCount;
                }
                var currentJourneyUser = journeyUserList.Where(user => user.User_Id == learnerId).FirstOrDefault();
                if (currentJourneyUser != null)
                {
                    learnerSummary.journeyDuration = currentJourneyUser.Learner_Journeys.Duration_Days;
                    learnerSummary.journeyModules = currentJourneyUser.Learner_Journeys.Journey_Modules.Count;


                    var completedModuleCount = currentJourneyUser.Learner_Journeys.Journey_Modules.Select(module => module.Modules.Module_Audiences.Where(audience => audience.Is_Complete == true)).Count();
                    learnerSummary.completionPercentage = learnerSummary.journeyModules > 0 ? completedModuleCount / (double)learnerSummary.journeyModules : 0;
                }

                learnerAnalyticsSummary.learnerAnalytics.Add(learnerSummary);
            });
            return learnerAnalyticsSummary;
        }

        [HttpGet, Route("api/analytics/getManagersInDirectLearnersAnalytics/{managerId}/{managerTypeId}")]
        public ManagerLearnerAnalyticsSummary getManagersInDirectLearnersAnalytics(int managerId, int managerTypeId)
        {
            ManagerLearnerAnalyticsSummary learnerAnalyticsSummary = new ManagerLearnerAnalyticsSummary();

            List<UserManagerInfo> managerList;
            managerList = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetManagerList), queries =>
            {
                return _dapperHelper.QueryList<UserManagerInfo>(queries, new { userId = managerId, managerTypeId }, dbPointer);
            });
            var inDirectLearners = managerList.Where(manager => manager.managerId != managerId).Select(manager =>
       new
       {
           manager.userId,
           manager.managerTypeId
       }).ToList();
            //getting my direct learner ids 
            var inDirectLearnerIds = managerList.Where(manager => manager.managerId != managerId).Select(manager => manager.userId).ToList();

            //getting skill list for the reportees
            var orgReporteesSkills = (from skillUserMapping in Db.Skill_Users_Mapping
                                      where (inDirectLearnerIds.Contains(skillUserMapping.User_Id) || skillUserMapping.User_Id == managerId) &&
                                            skillUserMapping.User_Context_Id == (int)UserContexts.LEARNER
                                      select new
                                      {
                                          skillUserMapping.User_Id,
                                          userFullName = skillUserMapping.Users.Display_Name,
                                          skillUserMapping.Skills.Skill_Modules_Count,
                                          skillUserMapping.Skills.Skill_ID
                                      }).GroupBy(skill => skill.User_Id).Select(skill => new LearnerAnalyticsSummary
                                      {
                                          managerId = skill.Key,
                                          skillCount = skill.Count(),
                                          modulesCount = skill.Sum(currentSkill => currentSkill.Skill_Modules_Count),
                                          managerName = skill.FirstOrDefault().userFullName

                                      }).ToList();
            var journeyUserList = (from journeyUsers in Db.Journey_Users
                                   where (inDirectLearnerIds.Contains(journeyUsers.User_Id) || journeyUsers.User_Id == managerId)
                                   && journeyUsers.Status == (int)MyJourneyStatus.SUBMITTED
                                   select journeyUsers).ToList();
            var userInfo = (from users in Db.Users
                            where (inDirectLearnerIds.Contains(users.User_Id) || users.User_Id == managerId)
                            select new
                            {
                                userId = users.User_Id,
                                userFullName = users.Display_Name
                            }).ToList();

            var moduleAudienceList = (from moduleAudience in Db.Module_Audiences
                                      where moduleAudience.User_Id == managerId && (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.DRAFT && moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE))
                                      select new
                                      {
                                          moduleAudience.Module_ID,
                                          moduleAudience.User_Id,
                                          moduleAudience.Modules.Skill_ID,
                                          moduleAudience.Completion_Percentage,
                                          moduleAudience.Cumulative_Time_Spent,
                                          moduleAudience.Is_Complete
                                      }).ToList();

            var managerJourney = journeyUserList.Where(user => user.User_Id == managerId).FirstOrDefault();
            var managerDetails = orgReporteesSkills.Where(skill => skill.managerId == managerId).FirstOrDefault();
            var managerCompletedModules = moduleAudienceList.Count(audience => audience.Is_Complete == true);
            learnerAnalyticsSummary.managerJourney = new ManagerJourneyDetails();
            if (managerDetails != null)
            {
                learnerAnalyticsSummary.managerJourney.skillCount = managerDetails.skillCount;
                learnerAnalyticsSummary.managerJourney.moduleCount = managerDetails.modulesCount;
            }
            learnerAnalyticsSummary.managerJourney.completionPercentage = moduleAudienceList.Count > 0 ? managerCompletedModules / (double)moduleAudienceList.Count : 0;
            if (managerJourney != null)
            {
                learnerAnalyticsSummary.managerJourney.managerJourneyDuration = managerJourney.Learner_Journeys.Duration_Days;
                learnerAnalyticsSummary.managerJourney.managerJourneyModules = managerJourney.Learner_Journeys.Journey_Modules.Count;
            }
            inDirectLearners.ForEach(learner =>
            {
                var learnerId = learner.userId;
                var learnerSummary = new LearnerAnalyticsSummary();
                learnerSummary.managerId = learnerId;
                var currentUserInfo = userInfo.FirstOrDefault(user => user.userId == learnerId);
                learnerSummary.managerName = currentUserInfo.userFullName;
                var learnerDetails = orgReporteesSkills.Where(skill => skill.managerId == learnerId).FirstOrDefault();
                learnerSummary.associatedManagerLevel = learner.managerTypeId;
                if (learnerDetails != null)
                {
                    learnerSummary.modulesCount = learnerDetails.modulesCount;
                    learnerSummary.skillCount = learnerDetails.skillCount;
                }
                var currentJourneyUser = journeyUserList.Where(user => user.User_Id == learnerId).FirstOrDefault();

                if (currentJourneyUser != null)
                {
                    learnerSummary.journeyDuration = currentJourneyUser.Learner_Journeys.Duration_Days;

                    learnerSummary.journeyModules = currentJourneyUser.Learner_Journeys.Journey_Modules.Count;

                    var completedModuleCount = currentJourneyUser.Learner_Journeys.Journey_Modules.Select(module => module.Modules.Module_Audiences.Where(audience => audience.Is_Complete == true)).Count();
                    learnerSummary.completionPercentage = learnerSummary.journeyModules > 0 ? completedModuleCount / (double)learnerSummary.journeyModules : 0;
                }
                learnerAnalyticsSummary.learnerAnalytics.Add(learnerSummary);
            });
            return learnerAnalyticsSummary;
        }

        [HttpGet, Route("api/analytics/getManagersCompletionRatioByUserDefinedFields/{managerTypeId}")]
        public TeamCompletionRatioWithUDFSummary getManagersCompletionRatioByUserDefinedFields(int managerTypeId)
        {
            List<UserManagerInfo> managerList;
            managerList = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetManagerList), queries =>
            {
                return _dapperHelper.QueryList<UserManagerInfo>(queries, new { userId, managerTypeId }, dbPointer);
            });
            //getting my org user ids
            var completionRatioWithUDFSummary = new TeamCompletionRatioWithUDFSummary();

            var myOrgUserIds = managerList.Where(manager => manager.managerId == userId).Select(user => new { user.userId, user.managerTypeId }).Distinct().ToList();
            var orgUserIds = myOrgUserIds.Select(user => user.userId).ToList();

            var activeUserIds = (from users in Db.Users
                                 where orgUserIds.Contains(users.User_Id) && users.User_Status != (int)UserStatus.INACTIVE
                                 select users.User_Id).ToList();
            orgUserIds = orgUserIds.Where(a => activeUserIds.Contains(a)).ToList();
            myOrgUserIds = myOrgUserIds.Where(a => orgUserIds.Contains(a.userId)).ToList();
            if (orgUserIds.Count > 0)
            {

                completionRatioWithUDFSummary.managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db);
                var userDefinedFields = Db.Organisation_Meta_Data_Definitions.ToList();
                var moduleAudiences = (from moduleAudience in Db.Module_Audiences
                                       where orgUserIds.Contains(moduleAudience.User_Id) && (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                                    (moduleAudience.Modules.Module_State == (int)ModuleStates.DRAFT && moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE))
                                       select new
                                       {
                                           userId = moduleAudience.User_Id,
                                           userName = moduleAudience.Users.Display_Name,
                                           completionPercentage = moduleAudience.Completion_Percentage,
                                           isComplete = moduleAudience.Is_Complete,
                                           moduleId = moduleAudience.Module_ID,
                                           moduleType = moduleAudience.Modules.Module_Type,
                                           moduleName = moduleAudience.Modules.Module_Name
                                       }).ToList();
                var userInfo = (from users in Db.Users
                                where orgUserIds.Contains(users.User_Id)
                                select new
                                {
                                    userId = users.User_Id,
                                    userName = users.User_Name,
                                    userFullName = users.Display_Name
                                }).ToList();

                var journeyUserList = (from journeyUsers in Db.Journey_Users
                                       where orgUserIds.Contains(journeyUsers.User_Id)
                                       && journeyUsers.Status == (int)MyJourneyStatus.SUBMITTED
                                       select journeyUsers).ToList();

                var orgReporteesSkills = (from skillUserMapping in Db.Skill_Users_Mapping
                                          where orgUserIds.Contains(skillUserMapping.User_Id) &&
                                                skillUserMapping.User_Context_Id == (int)UserContexts.LEARNER
                                          select new
                                          {
                                              skillUserMapping.User_Id,
                                              skillUserMapping.Skills.Skill_ID

                                          }).GroupBy(skill => skill.User_Id).Select(entry =>
                                          new
                                          {
                                              userId = entry.Key,
                                              count = entry.Count()
                                          }).ToList();

                var userDefinedFieldsMapping = DBEntityHelper.getUserDefinedFieldsWithValuesForUserIds(orgUserIds, Db);
                List<UserModuleCompletionDetailsWithUDFValues> completionRatioListWithUDFs = new List<UserModuleCompletionDetailsWithUDFValues>();
                myOrgUserIds.ForEach(orgUser =>
                {
                    var currentUserId = orgUser.userId;
                    var completionRatioWithUDFs = new UserModuleCompletionDetailsWithUDFValues();
                    var modules = moduleAudiences.Where(audience => audience.userId == userId).ToList();
                    if (modules.Count > 0)
                    {
                        var completedModules = modules.Where(audience => audience.isComplete == true).ToList();
                        completionRatioWithUDFs.averageCompletionPercentage = Math.Round(modules.Average(audience => audience.completionPercentage), 2);
                        completionRatioWithUDFs.completedAudiencesCount = completedModules.Count;
                        completionRatioWithUDFs.moduleCount = modules.Select(audience => audience.moduleId).Distinct().Count();
                        completionRatioWithUDFs.moduleAssignmentCount = modules.Count;
                    }
                    var currentSkills = orgReporteesSkills.FirstOrDefault(skills => skills.userId == currentUserId);

                    if (currentSkills != null)
                    {
                        completionRatioWithUDFs.skillCount = currentSkills.count;
                    }
                    var currentJourneyUser = journeyUserList.Where(user => user.User_Id == currentUserId).FirstOrDefault();
                    if (currentJourneyUser != null)
                    {
                        completionRatioWithUDFs.journeyDuration = currentJourneyUser.Learner_Journeys.Duration_Days;
                        completionRatioWithUDFs.journeyModules = currentJourneyUser.Learner_Journeys.Journey_Modules.Count;
                        var completedModuleCount = currentJourneyUser.Learner_Journeys.Journey_Modules.Select(module => module.Modules.Module_Audiences.Where(audience => audience.Is_Complete == true)).Count();
                        completionRatioWithUDFs.completionRatio = completionRatioWithUDFs.journeyModules > 0 ? completedModuleCount / (double)completionRatioWithUDFs.journeyModules : 0;
                    }
                    var currentUser = userInfo.FirstOrDefault(user => user.userId == currentUserId);
                    completionRatioWithUDFs.userId = currentUserId;
                    completionRatioWithUDFs.associatedManagerLevel = orgUser.managerTypeId;
                    completionRatioWithUDFs.userName = currentUser.userFullName;
                    List<IDictionary<string, Object>> udfList = new List<IDictionary<string, object>>();

                    userDefinedFields.ForEach(userFields =>
                    {
                        var userDefinedFieldsData = new System.Dynamic.ExpandoObject() as IDictionary<string, Object>;
                        userDefinedFieldsData.Add("fieldName", userFields.Field_Name);
                        userDefinedFieldsData.Add("fieldId", userFields.Field_ID);
                        userDefinedFieldsData.Add("fieldValue", userDefinedFieldsMapping.Where(field => field.fieldId == userFields.Field_ID && field.userId == currentUserId).Select(field => field.fieldValue).FirstOrDefault());
                        udfList.Add(userDefinedFieldsData);
                    });
                    completionRatioWithUDFs.userDefinedFields = udfList;
                    completionRatioListWithUDFs.Add(completionRatioWithUDFs);
                });
                completionRatioWithUDFSummary.organizationMetaFieldSummary = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, orgUserIds, false);
                completionRatioWithUDFSummary.userCompletionRatioSummary = completionRatioListWithUDFs;
            }

            return completionRatioWithUDFSummary;
        }

        private List<int> getManagerUserIdsUnderMe(int userId, List<UserManagerInfo> managerList, List<int> userIds)
        {
            var myReportees = managerList.Where(manager => manager.managerId == userId).ToList();
            userIds.AddRange(myReportees.Select(reportee => reportee.userId).ToList());
            if (myReportees.Count > 0)
            {

                myReportees.ForEach(manager =>
                {
                    getManagerUserIdsUnderMe(manager.userId, managerList, userIds);
                });

            }
            return userIds;

        }
    }
}