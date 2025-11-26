using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Dynamic;
using System.Linq;
using System.Net;
using System.Text;
using System.Threading.Tasks;
using WebApiService.App_Start;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.SQLFiles;

namespace WebApiService.AppClasses.Observables
{
    public class IntegrationActions : IApplicationEvents
    {
        private readonly JsonSerializerSettings settings;
        //private string integrationAPIURL = $"{ConfigurationManager.AppSettings["DisprzIntegrationUrl"]}/api/integration/raiseevent";
        public IntegrationActions()
        {
            settings = new JsonSerializerSettings
            {
                ContractResolver = new UnderscorePropertyNamesContractResolver()
            };

        }



        public void onActivityLaunchedInBatch(MinimalisticUser user, int activityId, int batchId)
        {

        }

        public async Task onAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {

        }

        public async Task onBuzzPostCommentCreated(MinimalisticUser currUser, int buzzPostId, int buzzPostCommentId)
        {

        }

        public async Task onBuzzPostCreated(MinimalisticUser currUser, int buzzPostId)
        {

        }

        public async Task onClassroomModuleEnrolled(MinimalisticUser user, int moduleId, int batchId, bool isSelfEnrolled)
        {
            try
            {
                var userEventSubscribers = IOCContainer.getAll<IUserEvents>().ToList();
                userEventSubscribers.ForEach(async s => await s.onModuleEnroll(user.UserId, user.dbPointer, moduleId, ModuleTypes.CLASSROOM, null));
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Workflow event data construction failed", ex, new { eventName = "onClassroomModuleEnrolled", user.UserId, moduleId, batchId }, user.dbPointer);

            }
        }

        public async Task onClassroomSurveySubmitted(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {
            //This code needed when do classroom module gets complete

            //using (var Db = new Skilltron_ClientConnection(user.dbPointer))
            //{
            //    var moduleData = (from module in Db.Modules
            //                      join program in Db.Programs
            //                      on module.Skills.Program_Id equals program.Program_Id
            //                      join programCategories in Db.Program_Categories
            //                  on program.Program_Category_Id equals programCategories.Category_Id
            //                      where module.Module_ID == moduleId
            //                      select new
            //                      {
            //                          module.Module_ID,
            //                          module.Module_Name,
            //                          module.Skill_ID,
            //                          module.Skills.Skill_Name,
            //                          program.Program_Id,
            //                          program.Program_Name,
            //                          programCategories.Category_Id,
            //                          programCategories.Category_Name
            //                      }).FirstOrDefault();

            //    var userMetaData = DBEntityHelper.getUserDefinedFieldsSummary(Db, user.dbPointer, new List<int> { user.UserId }, false);

            //    var udfList = new List<OrganizationMetaField>();
            //    foreach (var metaData in userMetaData)
            //    {
            //        // userInfo.Add(getMetaFieldName(orgMetaDatas, metaData.Field_Id), metaData.Field_Value);
            //        var oraganizationMeta = new OrganizationMetaField
            //        {
            //            fieldName = metaData.fieldName,
            //            fieldValue = metaData.fieldValue,
            //            fieldId = metaData.fieldId,
            //            fieldType = metaData.fieldType,
            //            allowedValues = metaData.allowedValues
            //        };
            //        udfList.Add(oraganizationMeta);
            //    }

            //    user.organizationalMetaDataFields = udfList;

            //    var dynamicObject = getUserWithMetaData(user);
            //    dynamicObject.Add("batchId", batchId);
            //    dynamicObject.Add("batchName", Db.Batches.Where(a => a.Batch_ID == batchId).FirstOrDefault().Batch_Name);
            //    using (var webClient = getWebClient(user.dbPointer))
            //    {
            //        if (moduleData != null)
            //        {
            //            dynamicObject.Add("moduleId", moduleData.Module_ID);
            //            dynamicObject.Add("moduleName", moduleData.Module_Name);
            //            dynamicObject.Add("skillId", moduleData.Skill_ID);
            //            dynamicObject.Add("skillName", moduleData.Skill_Name);
            //            dynamicObject.Add("programId", moduleData.Program_Id);
            //            dynamicObject.Add("programName", moduleData.Program_Name);
            //            dynamicObject.Add("programCategoryId", moduleData.Category_Id);
            //            dynamicObject.Add("programCategoryName", moduleData.Category_Name);
            //        }
            //        var requestData = new RaiseEventRequest
            //        {
            //            eventName = IntegrationEventNames.ON_CLASSROOM_MODULE_COMPLETED,
            //            data = dynamicObject
            //        };
            //        webClient.UploadString(integrationAPIURL, JsonConvert.SerializeObject(requestData, settings));
            //    }
            //}
        }

        public async Task onExternalILTAttendanceMarked(MinimalisticUser user, int moduleId, int batchId, DateTime batchStartDate, DateTime batchEndDate, bool isAbsent)
        {

        }

        public void onJourneyPushedToLearner(MinimalisticUser trainer, MinimalisticUser currUser, int journeyId)
        {

        }

        public async Task onMaxScoreCredit(MinimalisticUser user, int activityId, int activityType)
        {

        }

        public async Task onMoocModuleCompleted(MinimalisticUser user, int moduleId)
        {
            try
            {
                var userEventSubscribers = IOCContainer.getAll<IUserEvents>().ToList();
                userEventSubscribers.ForEach(async s => await s.onModuleComplete(user.UserId, user.dbPointer, moduleId, ModuleTypes.MOOC, new
                {
                    moduleId,
                    meta = new
                    {
                        moduleType = ModuleTypes.MOOC,
                        Region = ConfigurationManager.AppSettings["DeploymentRegion"]
                    }
                }));
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Workflow event data construction failed", ex, new { eventName = "onMoocModuleCompleted", user.UserId, moduleId }, user.dbPointer);

            }
        }

        public async Task onSelfPacedModuleActivityCompleted(MinimalisticUser user, int activityId)
        {

        }
        public async Task onJourneyCompleted(MinimalisticUser user, int journeyId, string journeyName)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var systemConfig = DBEntityHelper.getSystemConfiguration(Db);
                    if (systemConfig.DisprzWorkflows.Enabled)
                    { 
                        var dynamicObject = getUserWithMetaData(user);
                        dynamicObject.Add("journeyId", journeyId);
                        dynamicObject.Add("journeyName", journeyName);
                        using (var webClient = getWebClient(user.dbPointer, getAccessToken(user.dbPointer)))
                        {
                            triggerWorkflowEvent(webClient, IntegrationEventNames.ON_JOURNEY_COMPLETED, dynamicObject, user);
                        }
                    }

                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Workflow event data construction failed", ex, new { eventName = IntegrationEventNames.ON_JOURNEY_COMPLETED, user.UserId, journeyId, journeyName }, user.dbPointer);
            }

        }

        public async Task onJourneyProgress(string dbPointer, List<int> userIds, int journeyId)
        {

        }


        public async Task onSelfPacedModuleCompleted(MinimalisticUser user, int moduleId, bool isEarlyCompletion)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var systemConfig = DBEntityHelper.getSystemConfiguration(Db);
                    if (systemConfig.DisprzWorkflows.Enabled)
                    {
                        var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                        var moduleData = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleDetailsForUserId), queries =>
                        {
                            //Converting linq query to sql because linq take more time to fetch data
                            return UnityConfig.GetService<IDapperHelper>().Query<ModuleData>(queries, new { moduleId, userId = user.UserId }, dbPointer: user.dbPointer);
                        });

                        var dynamicObject = getUserWithMetaData(user);
                    
                        using (var webClient = getWebClient(user.dbPointer, getAccessToken(user.dbPointer)))
                        {
                            if (moduleData != null)
                            {
                                dynamicObject.Add("moduleId", moduleData.moduleId);
                                dynamicObject.Add("moduleName", moduleData.moduleName);
                                dynamicObject.Add("skillId", moduleData.skillId);
                                dynamicObject.Add("skillName", moduleData.skillName);
                                dynamicObject.Add("programId", moduleData.programId);
                                dynamicObject.Add("programName", moduleData.programName);
                                dynamicObject.Add("programCategoryId", moduleData.categoryId);
                                dynamicObject.Add("programCategoryName", moduleData.categoryName);
                                dynamicObject.Add("moduleCompletionDate", moduleData.moduleCompletionDate);
                                dynamicObject.Add("moduleEnrollmentDate", moduleData.moduleEnrollmentDate);
                                dynamicObject.Add("moduleCompletionDueDate", moduleData.moduleCompletionDueDate);
                            }
                            triggerWorkflowEvent(webClient, IntegrationEventNames.ON_SELF_MODULE_COMPLETED, dynamicObject, user);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Workflow event data construction failed", ex, new { eventName = IntegrationEventNames.ON_SELF_MODULE_COMPLETED, user.UserId, moduleId }, user.dbPointer);
            }
        }

        public async Task onSelfPacedModuleSurveySubmitted(MinimalisticUser user, int moduleId)
        {
        }

        public async Task onUserCreated(MinimalisticUser user)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var systemConfig = DBEntityHelper.getSystemConfiguration(Db);
                    if (systemConfig.DisprzWorkflows.Enabled)
                    {
                        using (var webClient = getWebClient(user.dbPointer,getAccessToken(user.dbPointer)))
                        {
                            var dynamicObject = getUserWithMetaData(user);
                            triggerWorkflowEvent(webClient, IntegrationEventNames.ON_USER_CREATED, dynamicObject, user);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Workflow event data construction failed", ex, new { eventName = IntegrationEventNames.ON_USER_CREATED, user.UserId }, user.dbPointer);
            }
        }

        public async Task onUserCreated(List<MinimalisticUser> userList, string dbPointer)
        { 
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var systemConfig = DBEntityHelper.getSystemConfiguration(Db);
                if (systemConfig.DisprzWorkflows.Enabled)
                {
                    userList.ForEach((a) =>
                    {
                        try
                        {
                            using (var webClient = getWebClient(dbPointer, getAccessToken(dbPointer)))
                            {
                                var dynamicObject = getUserWithMetaData(a);
                                triggerWorkflowEvent(webClient, IntegrationEventNames.ON_USER_CREATED, dynamicObject, a);
                            }
                        }
                        catch (Exception ex)
                        {
                            LogHelper.logError($"Workflow event data construction failed", ex, new { eventName = IntegrationEventNames.ON_USER_CREATED, a.UserId }, a.dbPointer);
                        }
                    });

                }
            }

        }

        public async Task onUserAttributeChanged(MinimalisticUser user, List<UserAttributeChange> userAttributeChanges)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var systemConfig = DBEntityHelper.getSystemConfiguration(Db);
                    if (systemConfig.DisprzWorkflows.Enabled)
                    {
                        using (var webClient = getWebClient(user.dbPointer, getAccessToken(user.dbPointer)))
                        {
                            var dynamicObject = getUserWithMetaData(user);
                            dynamicObject.Add("userAttributeChanges", userAttributeChanges);
                            triggerWorkflowEvent(webClient, IntegrationEventNames.ON_USER_ATTRIBUTE_CHANGED, dynamicObject, user);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Workflow event data construction failed", ex, new { eventName = IntegrationEventNames.ON_USER_ATTRIBUTE_CHANGED, user.UserId, userAttributeChanges }, user.dbPointer);
            }

        }

        private IDictionary<string, Object> getUserWithMetaData(MinimalisticUser user)
        {
            var dynamicObject = new ExpandoObject() as IDictionary<string, Object>;
            dynamicObject.Add("firstName", user.FirstName);
            dynamicObject.Add("lastName", user.LastName);
            dynamicObject.Add("userImage", user.UserImage);
            dynamicObject.Add("email", user.Email);
            dynamicObject.Add("userName", user.UserName);
            dynamicObject.Add("userId", user.UserId);
            return dynamicObject;
        }
        public async Task onUserLogin(MinimalisticUser user, bool isFirstLogin)
        {

        }

        public WebClient getWebClient(string dbPointer, string accessToken)
        {
            
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["Learntron-Api-Token"] =accessToken
                },
                Encoding = Encoding.UTF8
            };
            return webClient;
        }

        public async Task onArtifactArticleCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
        }

        public async Task onArtifactVideoCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
        }

        public async Task onClassroomModuleCompleted(MinimalisticUser user, int moduleId, int batchId = 0)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(user.dbPointer))
                {
                    var systemConfig = DBEntityHelper.getSystemConfiguration(Db);
                    if (systemConfig.DisprzWorkflows.Enabled)
                    {
                        var moduleData = (from module in Db.Modules
                                          join program in Db.Programs
                                          on module.Skills.Program_Id equals program.Program_Id
                                          join program_category in Db.Program_Categories on program.Program_Category_Id equals program_category.Category_Id into programCategory
                                          from category in programCategory.DefaultIfEmpty()
                                          join moduleAudiences in Db.Module_Audiences
                                          on module.Module_ID equals moduleAudiences.Module_ID
                                          where module.Module_ID == moduleId && moduleAudiences.User_Id == user.UserId
                                          select new ModuleData
                                          {
                                              moduleId = module.Module_ID,
                                              moduleName = module.Module_Name,
                                              skillId = module.Skill_ID,
                                              skillName = module.Skills.Skill_Name,
                                              programId = program.Program_Id,
                                              programName = program.Program_Name,
                                              categoryId = category.Category_Id,
                                              categoryName = category.Category_Name,
                                              moduleCompletionDate = moduleAudiences.Completed_On,
                                              moduleEnrollmentDate = moduleAudiences.Published_On,
                                              moduleCompletionDueDate = moduleAudiences.Completion_Due_Date
                                          }).FirstOrDefault();

                        var dynamicObject = getUserWithMetaData(user);
                        using (var webClient = getWebClient(user.dbPointer, getAccessToken(user.dbPointer)))
                        {
                            if (moduleData != null)
                            {
                                dynamicObject.Add("moduleId", moduleData.moduleId);
                                dynamicObject.Add("moduleName", moduleData.moduleName);
                                dynamicObject.Add("skillId", moduleData.skillId);
                                dynamicObject.Add("skillName", moduleData.skillName);
                                dynamicObject.Add("programId", moduleData.programId);
                                dynamicObject.Add("programName", moduleData.programName);
                                dynamicObject.Add("programCategoryId", moduleData.categoryId);
                                dynamicObject.Add("programCategoryName", moduleData.categoryName);
                                dynamicObject.Add("moduleCompletionDate", moduleData.moduleCompletionDate);
                                dynamicObject.Add("moduleEnrollmentDate", moduleData.moduleEnrollmentDate);
                                dynamicObject.Add("moduleCompletionDueDate", moduleData.moduleCompletionDueDate);
                            }
                            triggerWorkflowEvent(webClient, IntegrationEventNames.ON_CLASSROOM_MODULE_COMPLETED, dynamicObject, user);
                        }
                    }
                }

                var userEventSubscribers = IOCContainer.getAll<IUserEvents>().ToList();
                userEventSubscribers.ForEach(async s => await s.onModuleComplete(user.UserId, user.dbPointer, moduleId, ModuleTypes.CLASSROOM, new
                {
                    moduleId,
                    meta = new
                    {
                        moduleType = ModuleTypes.CLASSROOM,
                        batchId,
                        Region = ConfigurationManager.AppSettings["DeploymentRegion"]
                    }
                }));
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Workflow event data construction failed", ex, new { eventName = IntegrationEventNames.ON_CLASSROOM_MODULE_COMPLETED, user.UserId, moduleId }, user.dbPointer);
            }

        }

        public async Task onLiveModuleCompleted(MinimalisticUser user, int moduleId, string eventIdentifier)
        {
            try
            {
                var userEventSubscribers = IOCContainer.getAll<IUserEvents>().ToList();
                userEventSubscribers.ForEach(async s => await s.onModuleComplete(user.UserId, user.dbPointer, moduleId, ModuleTypes.LIVE, new
                {
                    moduleId,
                    meta = new
                    {
                        moduleType = ModuleTypes.LIVE,
                        Region = ConfigurationManager.AppSettings["DeploymentRegion"]
                    }
                }));
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Workflow event data construction failed", ex, new { eventName = "onLiveModuleCompleted", user.UserId, moduleId, eventIdentifier }, user.dbPointer);

            }
        }

        public async Task onArtifactPodcastCompleted(MinimalisticUser user, int clientArtifactId, string artifactId)
        {
        }

        public void onAssessmentGraded(MinimalisticUser trainerUser, int userId, int assessmentId)
        {

        }

        public async Task onLiveModuleProgress(MinimalisticUser user, int moduleId)
        {
            var userEventSubscribers = IOCContainer.getAll<IUserEvents>().ToList();
            userEventSubscribers.ForEach(async s => await s.onModuleProgress(user.UserId, user.dbPointer, moduleId, ModuleTypes.LIVE, null));
        }
        private string getAccessToken(string dbPointer)
        {
            string apiKey = ApiAccessModerator.generateApiKey(dbPointer);
            return ApiAccessModerator.generateAccessToken(apiKey, ConfigurationManager.AppSettings["DeploymentRegion"]).accessToken;

        }
        private void triggerWorkflowEvent(WebClient webClient, string eventName, IDictionary<string, Object> requestData, MinimalisticUser user)
        {
            var triggerId = Guid.NewGuid().ToString();
            var logData = new
            {
                triggerId,
                user.UserId,
                eventName
            };
            try
            {
                LogHelper.logInfo($"Workflow event trigger started - {triggerId}", logData, user.dbPointer);
                var postData = new RaiseEventRequest
                {
                    eventName = eventName,
                    triggerId = triggerId,
                    data = requestData
                };
                var integrationAPIURL =
                    $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.DISPRZINTEGRATIONURL, user.dbPointer)}/api/integration/raiseevent";
                webClient.UploadString(integrationAPIURL, JsonConvert.SerializeObject(postData, settings));
                LogHelper.logInfo($"Workflow event trigger completed - {triggerId}", logData, user.dbPointer);

            }
            catch (Exception ex)
            {
                LogHelper.logError($"Workflow event trigger failed - {triggerId}", ex, logData, user.dbPointer);
                throw;
            }

        }
    }

}