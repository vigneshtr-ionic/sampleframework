using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.DbHelper.Interfaces;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Newtonsoft.Json;
using RestSharp;
using System;
using System.Collections.Generic;
using System.Data;
using System.Data.Entity;
using System.Data.SqlClient;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web;
using System.Web.Configuration;
using System.Web.Http;
using System.Web.Http.Description;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authentication.AuthManagers;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Authorization.Activity;
using WebApiService.AppClasses.Authorization.Attachment;
using WebApiService.AppClasses.Authorization.Program;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Helpers.Activity;
using WebApiService.AppClasses.Helpers.ContentParserHelper;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using WebApiService.AppClasses.Helpers.mooc;
using WebApiService.AppClasses.Observables;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.Corporate.Versioning;
using WebApiService.DTOs.FileAttachment;
using WebApiService.DTOs.K12;
using WebApiService.DTOs.LearnerWallet;
using WebApiService.DTOs.MyJourney;
using WebApiService.DTOs.OJT;
using WebApiService.DTOs.quiz;
using WebApiService.Errors;
using WebApiService.Models;
using WebApiService.SQLFiles;

//using WebApiService.AppClasses.ms;

namespace WebApiService.Controllers.Corporate
{
    [ApiExplorerSettings(IgnoreApi = true)]
    [SkilltronAuthFilter]
    public class ActivityController : AppApiController
    {
        readonly IDapperHelper _dapperHelper;
        readonly ISqlFileHelper _sqlFileHelper;
        public ActivityController(IDapperHelper dapperHelper, ISqlFileHelper sqlFileHelper)
        {
            _dapperHelper = dapperHelper;
            _sqlFileHelper = sqlFileHelper;
        }
        [HttpGet, Route("api/activity/getActivitiesUnderModule/{moduleId}")]
        public List<ModuleActivity> getActivitiesUnderModule(int moduleId)
        {
            return _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetActivitiesUnderModule), queries =>
            {
                return _dapperHelper.QueryList<ModuleActivity>(queries, new { moduleId }, dbPointer);
            });
        }

        // Using IEnumerable<ModuleActivity> as parameter, per http://stackoverflow.com/a/28721664
        private void populateDocumentFileExtensions(IEnumerable<ModuleActivity> activities)
        {
            var docActivityIds = activities.Where(a => a.activityType == (int)ActivityTypes.DIGITALWHITEBOARD)
                .Select(a => a.activityId).ToList();
            if (docActivityIds.Any())
            {
                var docActivityDetails = (from d in Db.Document_Activity_Details
                                          where docActivityIds.Contains(d.Activity_Id)
                                          select d).ToList();
                foreach (var docActivityDetail in docActivityDetails)
                {
                    var activity = activities.FirstOrDefault(a => a.activityId == docActivityDetail.Activity_Id);
                    if (activity != null)
                    {
                        activity.documentFileExtension = docActivityDetail.File_Extn;
                    }
                }
            }
        }


        private void assignAssignmentGradedStatus(IEnumerable<ModuleActivity> activities)
        {
            var assignmentActivityIds = activities.Where(a => a.activityType == (int)ActivityTypes.ASSIGNMENT)
                .Select(a => a.activityId).ToList();
            if (assignmentActivityIds.Any())
            {
                var assignmentResponseDetails = (from d in Db.Question_User_Responses
                                                 where assignmentActivityIds.Contains(d.Question_Collection.Question_Context_Id) && d.Question_Collection.Question_Context_Type == (int)QuestionCollectionContextTypes.ASSIGNMENT && d.User_Id == userId
                                                 select new
                                                 {
                                                     questionCollection = d.Question_Collection,
                                                     response = d
                                                 }).ToList();

                var assignmentGradeSettings = (from assignment in Db.Assignments
                                               where assignmentActivityIds.Contains(assignment.Assignment_Id)
                                               select new
                                               {
                                                   assignmentId = assignment.Assignment_Id,
                                                   assignmentGradeSettings = assignment.Grading_Settings
                                               }).ToList();

                foreach (var activity in activities)
                {
                    var isGraded = false;
                    var gradedReponses = new List<dynamic>();
                    var responses = assignmentResponseDetails.Where(a => a.questionCollection.Question_Context_Id == activity.activityId).ToList();
                    if (responses.Count > 0)
                    {
                        var assignMentGradeSetting = assignmentGradeSettings.Where(a => a.assignmentId == activity.activityId).Select(b => b.assignmentGradeSettings).FirstOrDefault();

                        var isGradingRequired = !string.IsNullOrEmpty(assignMentGradeSetting) ? JsonConvert.DeserializeObject<AssignmentGradeSettings>(assignMentGradeSetting).allowGrading : false;
                        if (isGradingRequired)
                        {
                            AssignmentMetaData meta = !string.IsNullOrEmpty(activity.metaInformation) ? JsonConvert.DeserializeObject<AssignmentMetaData>(activity.metaInformation) : new AssignmentMetaData();
                            List<int> allEvaluators = new List<int>();
                            if (meta.evaluators.Any())
                            {
                                allEvaluators = meta.evaluators;
                            }
                            
                            foreach (var response in responses)
                            {
                                if (!string.IsNullOrEmpty(response.response.User_Response_MetaData))
                                {
                                    var userGradeResponses = JsonConvert.DeserializeObject<AssignmentGradeDetailsObject>(response.response.User_Response_MetaData);

                                    var isQuestionGradedByMinEvaluators = userGradeResponses.isGradedByMinimumTrainers(allEvaluators, meta.minEvaluatorCount);

                                    if (isQuestionGradedByMinEvaluators)
                                    {
                                        gradedReponses.Add(response);
                                    }
                                }
                            }
                            isGraded = (gradedReponses.Count == responses.Count);
                        }
                        else
                        {
                            isGraded = false;
                        }
                    }
                    activity.isGraded = isGraded;
                }
            }
        }

        private void assignQuizAttemptStatus(IEnumerable<ModuleActivity> activities)
        {
            var quizActivityIds = activities.Where(a => a.activityType == (int)ActivityTypes.QUIZ)
                .Select(a => a.activityId).ToList();
            if (quizActivityIds.Any())
            {
                var quizActivityParticipantDetails = (from quizScore in Db.QuizScore_View
                                                      where quizActivityIds.Contains(quizScore.ActivityId) && quizScore.UserId == userId
                                                      select quizScore).ToList();

                var quizTotalAttempts = (from quizAttempts in Db.Quiz_Participants_Past_Attempts
                                         where quizActivityIds.Contains(quizAttempts.Quiz_ID) && quizAttempts.Participant_User_Id == userId
                                         group quizAttempts by quizAttempts.Quiz_ID into grp
                                         select new
                                         {
                                             attemptCount = grp.Select(a => a.Quiz_ID == grp.Key).Count(),
                                             quizID = grp.Key
                                         }).ToList();

                foreach (var quizActivityDetail in quizActivityParticipantDetails)
                {
                    var currActivity = activities.FirstOrDefault(a => a.activityId == quizActivityDetail.ActivityId);
                    var quizSettings = JsonConvert.DeserializeObject<QuizSettings>(currActivity.metaInformation);

                    if ((quizSettings.reattemptsAllowed > 0 || quizSettings.reattemptsAllowed == -1))
                    {
                        if (quizSettings.reattemptsAllowed == -1)
                        {
                            if ((quizSettings.isReattemptToBeatScore && quizActivityDetail.UserScorePercentage != 100) || quizActivityDetail.Result == "Fail")
                            {
                                currActivity.isReattemptAllowed = true;
                                currActivity.reattemptsPending = -1;
                            }

                        }
                        else
                        {
                            var attemptsRemaining = quizSettings.reattemptsAllowed - (quizTotalAttempts.Where(a => a.quizID == currActivity.activityId).Select(a => a.attemptCount).FirstOrDefault() + 1) + 1; // 1 is for current attempt + past attempts
                            if (attemptsRemaining > 0)
                            {
                                if ((quizSettings.isReattemptToBeatScore && quizActivityDetail.UserScorePercentage != 100) || quizActivityDetail.Result == "Fail")
                                {
                                    currActivity.isReattemptAllowed = true;
                                    currActivity.reattemptsPending = attemptsRemaining;
                                }
                            }
                        }
                    }

                }
            }
        }

        /// <summary>
        /// Temporary method, need to be removed after Disprz update
        /// </summary>
        /// <param name="activityId"></param>
        /// <param name="forceActivityTracking"></param>
        /// <returns></returns>
        [IsUserAllowedtoViewActivity]
        [HttpGet, Route("api/activity/getActivityById/{activityId}/{forceActivityTracking}")]
        public async Task<ModuleActivity> getActivityById(int activityId, bool forceActivityTracking)
        {
            return await getActivityById(activityId, forceActivityTracking, true);
        }

        [IsUserAllowedtoViewActivity]
        [HttpGet, Route("api/activity/getActivityById/{activityId}/{forceActivityTracking}/{isLearner}")]
        public async Task<LearnerModuleActivity> getActivityById(int activityId, bool forceActivityTracking, bool isLearner)
        {
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            bool canGetAnalyticsMetaData = Convert.ToBoolean(Request.GetQueryString("canGetAnalyticsMetaData", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<LearnerModuleActivity>(HostedModuleConstants.ACTIVITY_API_URL, HttpContext.Current.Request.Path);
                return hostedModuleResponse;
            }
            var activity = Db.Activities.FirstOrDefault(s => s.Activity_ID == activityId);
            if (activity == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No activity with activityId: {activityId}");
            }
            var result = new LearnerModuleActivity
            {
                name = activity.Activity_Name,
                activityId = activity.Activity_ID,
                activityType = activity.Activity_Type_ID,
                metaInformation = activity.Activity_Meta_Information,
                volume = activity.Activity_Volume ?? 0,
                isCompleted = activity.Learner_Activity_Completion.Any(a => a.User_Id == userId),
                isMandatory = activity.Is_Mandatory
            };

            var activityData = (from moduleActivityMapping in Db.Module_Activities_Mapping
                                where moduleActivityMapping.Activity_ID == activityId
                                select new
                                {
                                    isPublished = moduleActivityMapping.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleActivityMapping.Modules.Module_State == (int)ModuleStates.REPUBLISHED,
                                    isPersonalized = false // APPLIES ONLY FOR EDUCATION WORKFLOW
                                }).FirstOrDefault();

            if (activityData != null)
            {
                result.isPersonalized = activityData.isPersonalized;
                result.isPublished = activityData.isPublished;
            }


            if (forceActivityTracking || (isLearner && !this.isForOfflineUse()))
            {
                if (canGetAnalyticsMetaData)
                {
                    try
                    {
                        var lastPlayedRecord = Db.Learner_Activity_Analytics
                            .Where(x => x.User_Id == userId
                                    && x.Activity_Id == activityId
                                    && !string.IsNullOrEmpty(x.Meta_Data))
                            .OrderByDescending(x => x.Updated_On)
                            .Select(x => x.Meta_Data)
                            .FirstOrDefault();

                        result.analyticsMetaData =  lastPlayedRecord ?? string.Empty;
                    }
                    catch (Exception ex)
                    {
                        result.analyticsMetaData = string.Empty;
                    }
                }
                result.analyticsId = await DBEntityHelper.recordActivityView(activityId, userId, Db, dbPointer);
                
            }
            if (isLearner)
            {
                var cumulativeTimeSpent = Db.Learner_Activity_Analytics
                    .Where(x => x.Activity_Id == activityId && x.User_Id == userId)
                    .Select(x => x.Time_Spent)
                    .DefaultIfEmpty(0)
                    .Sum() ?? 0;

                result.cumulativeTimeSpent = Math.Round((decimal)cumulativeTimeSpent, 2);
            }

            return result;
        }

        [HttpGet, Route("api/activity/getActivitiesCompletionBreakUp")]
        public object getActivitiesCompletionBreakUp()
        {
            int activityId = int.TryParse(Request.GetQueryString("activityId"), out activityId) ? activityId : 0;
            int activityType = int.TryParse(Request.GetQueryString("activityType"), out activityType) ? activityType : 0;
            var activityIds = new List<int> { activityId };

            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var isRestrictedAdmin = currentUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var users = isRestrictedAdmin ? Db.getAdminRestrictedUsers(userId) : Db.Users.AsQueryable();

            activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, activityId));
            var userDetail = (from learnerActivityAnalyticInfo in Db.Learner_Activity_Analytics
                              join learnerActivityCompletionInfo in Db.Learner_Activity_Completion
                              on new
                              {
                                  learnerActivityAnalyticInfo.Activity_Id,
                                  learnerActivityAnalyticInfo.User_Id
                              } equals new
                              {
                                  learnerActivityCompletionInfo.Activity_Id,
                                  learnerActivityCompletionInfo.User_Id
                              }
                              into learnerActivityCompletion
                              from learnerActivityCompletionDetail in
                                  learnerActivityCompletion.DefaultIfEmpty()
                              join user in users on learnerActivityAnalyticInfo.User_Id equals user.User_Id
                              where activityIds.Contains(learnerActivityAnalyticInfo.Activity_Id)
                              select new
                              {
                                  userId = learnerActivityAnalyticInfo.User_Id,
                                  isCompleted = learnerActivityCompletionDetail != null && learnerActivityCompletionDetail.Is_Complete
                              }).Distinct().ToList();

            int startedUsersCount = userDetail.Select(a => a.userId).Distinct().Count();
            int completedUsersCount = userDetail.Count(s => s.isCompleted);

            return new
            {
                startedUsersCount,
                completedUsersCount
            };
        }

        [HttpGet, Route("api/activity/getActivitiesUnderModuleForLearner/{moduleId}")]
        public List<LearnerModuleActivity> getActivitiesUnderModuleForLearner(int moduleId)
        {
            //Get the completion record for all activities under the module and filter inside the loop
            var allActivityCompletion = (from activityCompletion in Db.Learner_Activity_Completion
                                         join activity in Db.Module_Activities_Mapping on
                                         new { activityId = activityCompletion.Activity_Id, moduleId }
                                         equals
                                         new { activityId = activity.Activity_ID, moduleId = activity.Module_ID }
                                         where activity.Module_ID == moduleId && activityCompletion.User_Id == userId
                                         select activityCompletion).ToList();

            var allActivityAnalytics = (from activityAnalytics in Db.Learner_Activity_Analytics
                                        join activityMapping in Db.Module_Activities_Mapping on
                                        new { activityId = activityAnalytics.Activity_Id, moduleId }
                                         equals
                                         new { activityId = activityMapping.Activity_ID, moduleId = activityMapping.Module_ID }
                                        where activityMapping.Module_ID == moduleId && activityAnalytics.User_Id == userId
                                        select activityAnalytics).ToList();

            var isFlashCardFeatureEnabled = DBEntityHelper.isFlashCardFeatureEnabled(Db);
            var allActivities = (from moduleMapping in Db.Module_Activities_Mapping
                                 join quiz in Db.Quizzes on moduleMapping.Activity_ID equals quiz.Quiz_ID into quizDetails
                                 from quizActivity in quizDetails.DefaultIfEmpty()
                                 where moduleMapping.Module_ID == moduleId
                                 && (isFlashCardFeatureEnabled || moduleMapping.Activities.Activity_Type_ID != (int)ActivityTypes.FLASHCARD)
                                 select new
                                 {
                                     moduleMapping.Activities,
                                     moduleMapping.Mapping_Type,
                                     moduleMapping.Activity_Order,
                                     moduleMapping.Mapping_Meta_Data,
                                     isRevealed = quizActivity.Is_Revealed ? quizActivity.Is_Revealed : false,
                                     viewershipRecordCount = moduleMapping.Activities.Learner_Activity_Analytics
                                         .Count(analytics => analytics.User_Id == userId),
                                 }).ToList();

            var moduleSkillIdsJson = Db.Modules
                .Where(m => m.Module_ID == moduleId)
                .Select(m => m.All_Skill_Ids)
                .FirstOrDefault();

            var moduleSkillIds = JsonConvert.DeserializeObject<List<int>>(String.IsNullOrWhiteSpace(moduleSkillIdsJson) ? "[]" : moduleSkillIdsJson);
            var isLXPEssentialsInstance = DBEntityHelper.GetIsLXPEssentialsInstance(dbPointer);
            var skillUserDetails = new List<SkillUserDetails>();

            if (moduleSkillIds.Any())
            {
                skillUserDetails = Db.Skills
                                .Where(s => moduleSkillIds.Contains((int)s.Disprz_Skill_Id))
                                .Select(s => new SkillUserDetails
                                {
                                    SkillId = s.Skill_ID,
                                    SkillName = s.Skill_Name,
                                    IsMapped = Db.Skill_Users_Mapping.Any(su =>
                                                             su.Skill_ID == s.Skill_ID &&
                                                             su.User_Id == userId &&
                                                             (
                                                                 !isLXPEssentialsInstance  // if not LXP Essentials, no extra condition
                                                                 || su.Is_Skill_Driven_Enrolment == true
                                                                 || su.Is_Skill_Driven_Enrolment == null
                                                             )
                                                         )
                                })
                                .ToList();
            }
            //  completionRecord = moduleMapping.Activity.Learner_Activity_Completion.Any() ? moduleMapping.Activity.Learner_Activity_Completion.FirstOrDefault(c => c.User_Id.Equals(userId)) : null
            var allLearnerActivities = new List<LearnerModuleActivity>();

            // TODO: Prasanna to check if the below querying logic can be combined with the one above
            //Completed - Prasanna
            foreach (var a in allActivities)
            {
                bool isCompleted = false;
                DateTime? usercompletionDate = DateTime.UtcNow;
                var userRecord =
                    allActivityCompletion.FirstOrDefault(
                        u => u.User_Id == userId && u.Activity_Id == a.Activities.Activity_ID);

                var userActivityAnalytics = allActivityAnalytics.Where(analytic => analytic.User_Id == userId && analytic.Activity_Id == a.Activities.Activity_ID).ToList();

                if (userRecord != null)
                {
                    isCompleted = true;
                    usercompletionDate = userRecord.Completed_On;
                }
                var learnerActivityRecord = new LearnerModuleActivity
                {
                    name = a.Activities.Activity_Name,
                    activityId = a.Activities.Activity_ID,
                    activityType = a.Activities.Activity_Type_ID,
                    activityOrder = a.Activity_Order,
                    metaInformation = a.Activities.Activity_Meta_Information,
                    volume = a.Activities.Activity_Volume ?? 0,
                    estimatedDuration = a.Activities.Estimated_Duration,
                    isDownloadable = a.Activities.Is_Downloadable,
                    isInProgress = a.viewershipRecordCount > 0,
                    isCompleted = isCompleted,
                    mappingType = a.Mapping_Type,
                    isRevealed = a.isRevealed,
                    mappingMetadata = a.Mapping_Meta_Data,
                    completionDate = isCompleted ? AppHelpers.getDateInUTCFormatForClient(usercompletionDate) : null,
                    isMandatory = a.Activities.Is_Mandatory,
                    isConsumed = userActivityAnalytics.Any(),
                    isValid = a.Activities.Is_Valid,
                    skillUserDetails = skillUserDetails
                };
                if (userActivityAnalytics.Any())
                {
                    learnerActivityRecord.lastAccessedDate = userActivityAnalytics.Max(uan => uan.End_Time);
                }
                allLearnerActivities.Add(learnerActivityRecord);
            }

            // TODO: the below part can be optimally brought in with OUTER join in the above query
            this.populateDocumentFileExtensions(allLearnerActivities);
            this.assignAssignmentGradedStatus(allLearnerActivities);
            this.assignQuizAttemptStatus(allLearnerActivities);
            var orderedList = allLearnerActivities.OrderBy(a => a.activityOrder).ToList();
            return orderedList;
        }

        [HttpGet, Route("api/activity/getModuleWithActivities/{moduleId}/{userContext}")]
        public SkillModule getModuleWithActivities(int moduleId, int userContext)
        {
            var ioHelper = AppHelpers.getIoHelper();

            if (!AccessHelper.canSkillmasterAccessModule(moduleId))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "NOT_ACCESSIBLE", "You have no access to view this module");
            }

            var moduleData = (from module in Db.Modules
                              where module.Module_ID == moduleId
                              select new
                              {
                                  module,
                                  module.Module_Prerequisites,
                                  moduleUdfMappings = module.Module_User_Defined_Field_Associations.Select(moduleudfMap => new UserDefinedFieldListItem
                                  {
                                      fieldId = moduleudfMap.Field_Id,
                                      listItemId = moduleudfMap.List_Item_Id
                                  }).ToList(),
                                  moduleTagMappings = module.Module_Tag_Mapping.Select(moduleTagMap => new ModuleTag
                                  {
                                      tagId = moduleTagMap.Tag_Id,
                                      tagName = moduleTagMap.Module_Tags.Tag_Name,
                                      isPrimary = moduleTagMap.Module_Tags.Is_Primary
                                  }).ToList(),
                                  module.Skills,
                                  skillLearnerCount = module.Skills.Skill_Learners_Count,
                                  moduleActivitiesMapping = module.Module_Activities_Mapping.Select(a => new { a.Mapping_Type, a.Mapping_Meta_Data }).ToList(),
                                  mySkillUserMapping = module.Skills.Skill_Users_Mapping
                                        .FirstOrDefault(skillUser => skillUser.User_Id == userId && skillUser.User_Context_Id == userContext),
                                  completedLearnersCount = module.Module_Audiences.Count(audience => audience.Is_Complete),
                                  allLearnersCount = module.Module_Audiences.Count(),
                                  module.Users,
                                  moduleAttributeValues = module.Module_Attribute_Values.Select(s => new ModuleAttributeValue
                                  {
                                      moduleId = s.Module_Id,
                                      attributeValue = s.Attribute_Value,
                                      attributeId = s.Attribute_Id,
                                      attributeName = s.Module_Attribute_Definitions.Attribute_Name,
                                  }).ToList()
                              }).FirstOrDefault();

            var moduleAttachments = new List<FileAttachment>();
            var batchInfo = new ModuleBatch();
            if (moduleData.module.Module_Type == (int)ModuleTypes.CLASSROOM)
            {

                moduleAttachments = (from attachment in Db.File_Attachments
                                     where attachment.Attachment_Context_Id == moduleId
                                     && attachment.Attachment_Context_Type == (int)ContextTypes.MODULE_ATTACHMENT
                                     select new FileAttachment
                                     {
                                         attachmentId = attachment.Attachment_Id,
                                         fileUrl = attachment.Orginal_File_Url,
                                         fileExtension = attachment.File_Extn,
                                         attachmentMetaData = attachment.Attachment_MetaData,
                                         isDownloadable = attachment.Is_Downloadable
                                     }).ToList();

                moduleAttachments.ForEach(attachment =>
                {
                    attachment.fileSize = ioHelper.getBlobSize(attachment.fileUrl);
                    attachment.fileUrl = ioHelper.getAbsoluteUrl(attachment.fileUrl, false);
                });

                var completedBatchCount = (from batch in Db.Module_Batches where batch.Module_Id == moduleId where batch.Batch_Status == (int)ModuleStates.COMPLETED select batch).Count();
                if (completedBatchCount > 0)
                {
                    batchInfo.batchStatus = (int)ModuleStates.COMPLETED;
                }
            }

            List<SkillModule> preRequisiteModules = new List<SkillModule>();
            if (moduleData.Module_Prerequisites.Any())
            {
                var preRequisiteModuleIds = moduleData.Module_Prerequisites.GetProperties(m => m.Prerequesite_Module_Id);
                preRequisiteModules = (from module in Db.Modules
                                       where preRequisiteModuleIds.Contains(module.Module_ID)
                                       select new SkillModule
                                       {
                                           moduleId = module.Module_ID,
                                           name = module.Module_Name
                                       }).ToList();
            }

            AppLevelRole mySkillRoleInfo = null;
            if (moduleData.mySkillUserMapping != null)
            {
                var allSkillRoles = DBEntityHelper.getRolesForUserContext(Db, userContext);
                mySkillRoleInfo = allSkillRoles.FirstOrDefault(r => r.roleName == moduleData.mySkillUserMapping.Skill_User_Role_Name);
            }
            int numberOfLivePages = 0;
            if (moduleData.module.Module_Type == (int)ModuleTypes.LIVE)
            {
                numberOfLivePages = LiveMicroServiceHelper.getNumberOfLivePages(moduleData.module.Module_ID, dbPointer, accessTokenString);
            }

            var discoverabilitySettings = new DiscoverabilitySettings
            {
                moduleId = moduleData.module.Module_ID,
                competencyLevel = moduleData.module.Target_Competency_Level,
                isSelfEnrollmentAllowed = moduleData.module.Allow_Self_Enrollment,
                searchKeyWords = moduleData.module.Search_Keywords,
                moduleTags = moduleData.moduleTagMappings,
                udfValues = moduleData.moduleUdfMappings,
                moduleAttributeValues = moduleData.moduleAttributeValues
            };
            var moduleActivitiesMapping = moduleData.moduleActivitiesMapping.Select(a => new { a.Mapping_Type, groupId = JsonConvert.DeserializeObject<ModuleActivityMappingMeta>(a.Mapping_Meta_Data).groupId }).ToList();
            var skillModuleWithActivities = new SkillModule
            {
                skillId = moduleData.module.Skill_ID,
                moduleId = moduleData.module.Module_ID,
                moduleType = moduleData.module.Module_Type,
                autoPublish = moduleData.module.Module_Auto_Publish,
                authorUserId = moduleData.module.Module_Author,
                moduleDueDate = AppHelpers.getDateInUTCFormatForClient(moduleData.module.Module_Due_Date),
                estimatedTime = moduleData.module.Module_Est_Time,
                preModuleCount = moduleActivitiesMapping.Where(a => a.Mapping_Type == (int)ActivityMappingTypes.PRE_MODULE).Distinct().Count(),
                postModuleCount = moduleActivitiesMapping.Where(a => a.Mapping_Type == (int)ActivityMappingTypes.POST_MODULE).Distinct().Count(),
                materialCount = moduleActivitiesMapping.Where(a => a.Mapping_Type == (int)ActivityMappingTypes.TRAINING_MATERIAL).Distinct().Count(),
                author = moduleData.module.Module_Author,
                name = moduleData.module.Module_Name,
                authorName = moduleData.Users.Display_Name,
                state = moduleData.module.Module_State,
                lessonId = moduleData.module.Module_LessonId,
                description = moduleData.module.Module_Description,
                activityCount = moduleData.module.Module_Activity_Count,
                activities = getActivitiesUnderModule(moduleId),
                publishDate = AppHelpers.getDateInUTCFormatForClient(moduleData.module.Module_Publish_Date),
                preRequisiteModules = preRequisiteModules,
                skillName = moduleData.Skills.Skill_Name,
                metaInformation = moduleData.module.Module_Metadata,
                attachments = moduleAttachments,
                batchInfo = batchInfo,
                numberOfLivePages = numberOfLivePages,
                completedLearnersCount = moduleData.completedLearnersCount,
                allLearnersCount = moduleData.allLearnersCount,
                moduleImageUrl = ioHelper.getAbsoluteUrl(moduleData.module.Module_Image_URL, false),
                imageUrl = ioHelper.getAbsoluteUrl(moduleData.Skills.Skill_Image_URL, false),
                programId = moduleData.Skills.Program_Id,
                userSkillRoleInfo = mySkillRoleInfo,
                discoverabilityData = discoverabilitySettings,
                moduleCompletionDays = moduleData.module.Module_Completion_Days,
                skillLearnerCount = moduleData.skillLearnerCount,
                moduleCost = moduleData.module.Module_Cost
            };

            return skillModuleWithActivities;
        }


        [HttpGet, Route("api/activity/getModuleWithActivitiesForLearner/{moduleId}/{userContext}")]
        public async Task<object> getModuleWithActivitiesForLearner(int moduleId, int userContext)
        {
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            bool isLearnerSearchView = false;
            bool.TryParse(Request.GetQueryString("isLearnerSearchView"), out isLearnerSearchView);
            int preRequisiteCount = 0;
            bool isVersionEnabled = AppHelpers.IsVersionEnabled(dbPointer);
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId.ToString(), dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<dynamic>(HostedModuleConstants.MODULE_ACTIVITY_API_URL, string.Empty);
                if (hostedModuleResponse != null)
                {
                    var moduleDetail = Db.Modules.Find(moduleId);
                    hostedModuleResponse.skillId = moduleDetail.Skill_ID;
                    hostedModuleResponse.isHostedModule = true;
                    return hostedModuleResponse;
                }
            }

            var module = (from moduleRecord in Db.Modules
                          where moduleRecord.Module_ID == moduleId
                          select new
                          {
                              moduleRecord,
                              moduleRecord.Module_Prerequisites,
                              moduleRecord.Skills,
                              skillUserRecords = moduleRecord.Skills.Skill_Users_Mapping.Where(m => m.User_Id == userId).ToList(), // user can be in more than 1 roles in a skill
                              moduleRecord.Module_User_Defined_Field_Associations,
                              moduleRecord.Module_Tag_Mapping,
                              moduleRecord.Module_Cost,
                              moduleAttributeValues = moduleRecord.Module_Attribute_Values.Select(s => new ModuleAttributeValue
                              {
                                  moduleId = s.Module_Id,
                                  attributeValue = s.Attribute_Value,
                                  attributeId = s.Attribute_Id,
                                  attributeName = s.Module_Attribute_Definitions.Attribute_Name,
                              }).ToList()
                          }).FirstOrDefault();

            if (module == null)
            {
                var archivedModuleId = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetArchivedModuleId), queries =>
                {
                    return _dapperHelper.Query<int>(queries, new { moduleId }, dbPointer);
                });
                if (archivedModuleId != 0)
                {
                    string validationMessage = "This module has been archived and is not accessible. Contact your adminstrator for any assistance.";
                    throw AppHelpers.getHttpException(HttpStatusCode.ExpectationFailed, "", validationMessage);
                }
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No module exists with Module Id: {moduleId}.");
            }

            if (module.moduleRecord.Module_Type == (int)ModuleTypes.SELFPACED && (module.moduleRecord.Module_State == (int)ModuleStates.REOPENED || module.moduleRecord.Module_State == (int)ModuleStates.DRAFT))
            {
                return new { errorCode = (int)ModuleAccessabilityErrors.NOT_ACCESSIBLE };
            }

            int programTypeValue = 0;
            if (module.Skills != null && module.Skills.Program_Id != null)
            {
                programTypeValue = (from p in Db.Programs
                                    where p.Program_Id == module.Skills.Program_Id
                                    select p.Program_Type).FirstOrDefault();
            }
            var moduleSkillIdsJson = Db.Modules
                                        .Where(m => m.Module_ID == moduleId)
                                        .Select(m => m.All_Skill_Ids)
                                        .FirstOrDefault();

            var moduleSkillIds = JsonConvert.DeserializeObject<List<int>>(String.IsNullOrWhiteSpace(moduleSkillIdsJson) ? "[]" : moduleSkillIdsJson);
            var skillUserDetails = new List<SkillUserDetails>();

            if (moduleSkillIds.Any())
            {
                skillUserDetails = Db.Skills
                                .Where(s => moduleSkillIds.Contains((int)s.Disprz_Skill_Id))
                                .Select(s => new SkillUserDetails
                                {
                                    SkillId = s.Skill_ID,
                                    SkillName = s.Skill_Name,
                                    IsMapped = Db.Skill_Users_Mapping.Any(su => su.Skill_ID == s.Skill_ID && su.User_Id == userId)
                                })
                                .ToList();
            }

            if (AccessHelper.canUserAccessModule(moduleId))
            {
                var moduleAudienceRecord = (from audience in Db.Module_Audiences where audience.User_Id == userId && audience.Module_ID == moduleId select audience).FirstOrDefault();
                // NOTE: Inside this loop module.audienceRecord cannot be null, as AccessHelper.canUserAccessModule would have validated that

                var preRequisiteModuleIds = module.Module_Prerequisites.GetProperties(m => m.Prerequesite_Module_Id);

                bool isMappedToJourney = DBEntityHelper.isLearnerAndModuleMappedToJourney(userId, moduleId, Db);

                if (module.moduleRecord.Module_Type == (int)ModuleTypes.SELFPACED && preRequisiteModuleIds.Any())
                {
                    var allPreRequisiteSkillModules = await DBModuleEntityHelper.GetPrerequisiteModuleDetails(preRequisiteModuleIds, userId, dbPointer);
                    var uncompletedPreRequistesModules = new List<SkillModule>();
                    var moocModules = allPreRequisiteSkillModules.Where(a => a.moduleType== (int)ModuleTypes.MOOC).Select(a => new ModuleSearchingResult
                    {
                        moduleId = a.moduleId,
                        lessonId = a.lessonId
                    }).ToList();
                    if (moocModules.Any())
                    {
                        var moocModuleLessonIds = moocModules.Select(a => a.lessonId).ToList();
                        var moocCourses = (from moocCourseCatalog in Db.MOOC_Course_Catalog
                                           where moocModuleLessonIds.Contains(moocCourseCatalog.MOOC_Course_ID)
                                           select new
                                           {
                                               moocCourseCatalog.MOOC_Course_ID,
                                               moocCourseCatalog.Course_Url,
                                               moocCourseCatalog.MOOC_Partners.Partner_Name,
                                               moocCourseCatalog.Partner_ID,
                                               moocCourseCatalog.Course_Meta_Data,
                                               moocCourseCatalog.Course_Poster_Image,
                                               moocCourseCatalog.MOOC_Partners.Meta_Data,
                                               moocCourseCatalog.Partner_Course_ID
                                           }).ToList();
                        if (moocCourses.Any())
                        {
                            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                            var hostName = Db.Organization_Information.First().Client_Url;
                            moocModules.ForEach(moocModule =>
                            {
                                var moocCourse = moocCourses.Where(a => a.MOOC_Course_ID == moocModule.lessonId).FirstOrDefault();
                                if (moocCourse != null)
                                {
                                    var moocUrls = SkillModule.getMoocModuleUrlForUser(hostName, currUser, moocCourse.Course_Url, (MoocPartners)moocCourse.Partner_ID, moocCourse.Course_Meta_Data, moocCourse.Meta_Data, moocCourse.Partner_Course_ID);
                                    moocModule.enrollmentUrl = moocUrls.redirectUrl;
                                    moocModule.partnerRedirectUrl = moocUrls.partnerRedirectUrl;
                                }
                            });

                        }
                    }

                    preRequisiteModuleIds.ForEach(async preReqModulId =>
                    {
                        var moduleAudience = allPreRequisiteSkillModules.Where(a => a.moduleId== preReqModulId).FirstOrDefault();
                        bool isAnyPreRequisiteVersionsCompleted = false;
                        
                        if (isVersionEnabled)
                        {
                            int parentModuleId = moduleAudience.parentModuleId;
                            isAnyPreRequisiteVersionsCompleted = await DBModuleEntityHelper.IsAnyModuleVersionCompleted(parentModuleId, userId, dbPointer);
                            
                        }

                        var isCompleted = moduleAudience.isComplete || isAnyPreRequisiteVersionsCompleted;
                        if (!isCompleted)
                        {
                            var preReqModule = new SkillModule
                            {
                                name = moduleAudience.moduleName,
                                moduleType = moduleAudience.moduleType,
                                moduleId = moduleAudience.moduleId
                            };
                            if (moduleAudience.moduleType == (int)ModuleTypes.MOOC)
                            {
                                var moocModule = moocModules.Where(a => a.lessonId == moduleAudience.lessonId).FirstOrDefault();
                                if (moocModule != null)
                                {
                                    preReqModule.enrollmentUrl = moocModule.enrollmentUrl;
                                }
                            }
                            uncompletedPreRequistesModules.Add(preReqModule);
                        }                       
                    });

                    if (isLearnerSearchView)
                    {
                        preRequisiteCount = preRequisiteModuleIds.Count;
                    }                    

                    if (uncompletedPreRequistesModules.Count > 0 && !isLearnerSearchView) // Checking for uncompleted Pre-requisite modules
                    {
                        return new
                        {
                            errorCode = (int)ModuleAccessabilityErrors.PRE_REQUISITES_PENDING,
                            skillId = module.moduleRecord.Skill_ID,
                            prerequisiteModules = uncompletedPreRequistesModules
                        };
                    }
                }
                // This call will return List of Integers. 
                // First would be peerCount, second would be peerAheadCount, third would be completedActivitiescount
                var moduleSummary = DBEntityHelper.getPeerDetails(Db, module.moduleRecord.Module_ID, userId);
                var mySkillUserMapping = module.skillUserRecords.FirstOrDefault();
                AppLevelRole mySkillRoleInfo = null;
                if (mySkillUserMapping != null)
                {
                    var allSkillRoles = DBEntityHelper.getRolesForUserContext(Db, userContext);
                    mySkillRoleInfo = allSkillRoles.FirstOrDefault(r => r.roleName == mySkillUserMapping.Skill_User_Role_Name);
                }

                var batchDetail = new ModuleBatch();
                var moduleMeta = string.IsNullOrEmpty(module.moduleRecord.Module_Metadata) ? new ClassRoomMetaData() : JsonConvert.DeserializeObject<ClassRoomMetaData>(module.moduleRecord.Module_Metadata);
                if (module.moduleRecord.Module_Type == (int)ModuleTypes.CLASSROOM)
                {
                    var audienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(moduleAudienceRecord.Audience_Metadata);

                    var webhookParams = new WebhookParams
                    {
                        dbPointer = dbPointer,
                        entityId = moduleId,
                        shareEntityId = audienceMeta.batchId,
                        contextType = (int)EvaluationContextTypes.MODULE,
                        userId = userId
                    };
                    batchDetail = (from batch in Db.Module_Batches
                                   where batch.Batch_Id == audienceMeta.batchId
                                   select new ModuleBatch
                                   {
                                       batchId = batch.Batch_Id,
                                       batchName = batch.Batch_Name,
                                       batchStartDate = batch.Batch_Start_Date,
                                       batchEndDate = batch.Batch_End_Date,
                                       batchStatus = batch.Batch_Status,
                                       batchMetaData = batch.Batch_MetaData
                                   }).FirstOrDefault();
                    if (batchDetail != null)
                    {
                        var batchesAttachments = (from fileAttachment in Db.File_Attachments
                                                  where ((fileAttachment.Attachment_Context_Id == audienceMeta.batchId
                                                   && fileAttachment.Attachment_Context_Type == (int)ContextTypes.BATCH_ATTACHMENT) ||
                                                   (fileAttachment.Attachment_Context_Id == moduleId
                                                   && fileAttachment.Attachment_Context_Type == (int)ContextTypes.MODULE_ATTACHMENT))
                                                  select new FileAttachment
                                                  {
                                                      fileUrl = fileAttachment.Orginal_File_Url,
                                                      attachmentId = fileAttachment.Attachment_Id
                                                  }).ToList();

                        batchDetail.attachments = batchesAttachments;
                        batchDetail.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchStartDate);
                        batchDetail.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchEndDate);
                    }

                    string encryptedParams = CryptoHelper.Encrypt(webhookParams);
                    if (!string.IsNullOrEmpty(moduleMeta.surveyId))
                    {
                        moduleMeta.previewUrl = string.Format("{0}{1}?token={2}", CustomConfigurationProvider.AppSettings("TypeFormWebUrl"), moduleMeta.surveyId, encryptedParams);
                    }
                    else
                    {
                        moduleMeta.surveyId = "";
                    }
                    module.moduleRecord.Module_Metadata = JsonConvert.SerializeObject(moduleMeta);

                    if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.WAITING || (batchDetail != null && batchDetail.batchStatus == (int)ModuleStates.DRAFT)) // Checking for wait listed participant in Classroom
                    {
                        var moduleDetail = new ModuleSearchingResult
                        {
                            moduleId = module.moduleRecord.Module_ID,
                            state = module.moduleRecord.Module_State,
                            skillId = module.moduleRecord.Skill_ID,
                            name = module.moduleRecord.Module_Name,
                            description = module.moduleRecord.Module_Description,
                            moduleType = module.moduleRecord.Module_Type,
                            isEnrolledAlready = moduleAudienceRecord != null,
                            isEnrolledInSkill = module.skillUserRecords.Any(s => s.User_Context_Id == (int)SkillEngagementTypes.LEARNER), 
                            targetCompetencyLevel = module.skillUserRecords.Any(s => s.User_Context_Id == (int)SkillEngagementTypes.LEARNER) ?
                                module.skillUserRecords.FirstOrDefault(s => s.User_Context_Id == (int)SkillEngagementTypes.LEARNER).Current_Competency_Level : 0,
                            lessonId = module.moduleRecord.Module_LessonId,
                            batchInfo = batchDetail,
                            audienceMeta = moduleAudienceRecord.Audience_Metadata,
                            metaInformation = module.moduleRecord.Module_Metadata,
                            enrollmentType = moduleAudienceRecord.Enrollment_Type,
                            skillName = module.Skills.Skill_Name,
                            programType = programTypeValue,
                            moduleImageUrl = module.moduleRecord.Module_Image_URL,
                            participationLog = moduleAudienceRecord.Participation_Log,
                            moduleCost = module.Module_Cost,
                            discoverabilityData = new DiscoverabilitySettings
                            {
                                isSelfEnrollmentAllowed = module.moduleRecord.Allow_Self_Enrollment,
                                competencyLevel = module.moduleRecord.Target_Competency_Level,
                                searchKeyWords = module.moduleRecord.Search_Keywords,
                                moduleAttributeValues = module.moduleAttributeValues,
                                udfValues = module.Module_User_Defined_Field_Associations.Select(moduleudfMap =>
                                      new UserDefinedFieldListItem
                                      {
                                          fieldId = moduleudfMap.Field_Id,
                                          listItemId = moduleudfMap.List_Item_Id
                                      }).ToList(),
                                moduleTags = module.Module_Tag_Mapping.Select(tag => new ModuleTag
                                {
                                    tagId = tag.Module_Tags.Tag_Id,
                                    tagName = tag.Module_Tags.Tag_Name,
                                    isPrimary = tag.Module_Tags.Is_Primary
                                }).ToList()
                            },
                            isMappedUnderJourney = isMappedToJourney,
                            skillUserDetails = skillUserDetails
                        };
                        return new { errorCode = (int)ModuleAccessabilityErrors.WAIT_LISTED_ENROLLMENT, moduleData = moduleDetail };
                    }
                }


                if (module.moduleRecord.Module_Type == (int)ModuleTypes.SELFPACED && (moduleMeta != null) && !isLearnerSearchView)
                {
                    if (moduleMeta.isDueLockNeeded && !moduleAudienceRecord.Is_Complete && DateTime.UtcNow > moduleAudienceRecord.Completion_Due_Date)
                    {
                        return new
                        {
                            errorCode = (int)ModuleAccessabilityErrors.OVER_DUE_ERROR,
                            skillId = module.moduleRecord.Skill_ID,
                            dueDate = AppHelpers.getDateInUTCFormatForClient(moduleAudienceRecord.Completion_Due_Date)
                        };
                    }
                }

                var moocPartnerMeta = DBModuleEntityHelper.getModuleProviderMetaData(Db, module.moduleRecord.Module_Metadata);
                var courseTypeMeta = !string.IsNullOrEmpty(moocPartnerMeta) ? JsonConvert.DeserializeObject<ModuleCourseTypeMetaData>(moocPartnerMeta) : null;
                var moocPartner = DBModuleEntityHelper.getModuleProviderCoureName(Db, module.moduleRecord.Module_Metadata);
                ModuleCompletionPoints moduleCompletionPoints = null;
                List<VersionDetail> versionList = new List<VersionDetail>();
                if (module.moduleRecord.Module_Type == (int)ModuleTypes.SELFPACED)
                {                    
                    if (isVersionEnabled && module.moduleRecord.Parent_Module_Id != null)
                    {
                        versionList = DBModuleEntityHelper.GetAvailableVersionsOfModule((int)module.moduleRecord.Parent_Module_Id, dbPointer, userId, true, true);
                    }
                    if (moduleAudienceRecord.Is_Complete)
                    {
                        moduleCompletionPoints = DBModuleEntityHelper.getModuleCompletionPoints(moduleId, dbPointer, userId);
                    }
                }

                var prerequisiteModules = new List<LearnerDetailedModuleInfo>();
                if (module.moduleRecord.Module_Type == (int)ModuleTypes.CLASSROOM)
                {
                    prerequisiteModules = DBModuleEntityHelper.getUserModulesDetail(preRequisiteModuleIds, userId, dbPointer);
                }
                VersionDetail versionDetail = null;
                if(isVersionEnabled && module.moduleRecord.Version_Number != null)
                {
                    var metaData = !string.IsNullOrEmpty(module.moduleRecord.Module_Metadata) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(module.moduleRecord.Module_Metadata) : new ClassRoomMetaData();
                    versionDetail = new VersionDetail
                    {
                        moduleId = module.moduleRecord.Module_ID,
                        versionName = module.moduleRecord.Version_Name,
                        versionNumber = (int)module.moduleRecord.Version_Number,
                        parentModuleId = (int)module.moduleRecord.Parent_Module_Id,
                        versionModuleState = (int)module.moduleRecord.Module_State,
                        isVersionReopened = metaData.isReopened
                    };
                }

                var skillModuleWithActivities = new LearnerSkillModuleWithActivities
                {
                    skillId = module.moduleRecord.Skill_ID,
                    moduleId = module.moduleRecord.Module_ID,
                    moduleType = module.moduleRecord.Module_Type,
                    estimatedTime = module.moduleRecord.Module_Est_Time,
                    author = module.moduleRecord.Module_Author,
                    name = module.moduleRecord.Module_Name,
                    state = module.moduleRecord.Module_State,
                    description = module.moduleRecord.Module_Description,
                    activityCount = module.moduleRecord.Module_Activity_Count,
                    completedOn = AppHelpers.getDateInUTCFormatForClient(moduleAudienceRecord.Completed_On),
                    startedOn = AppHelpers.getDateInUTCFormatForClient(moduleAudienceRecord.Started_On),
                    completedActivitiesCount = moduleSummary[2],
                    peersAheadCount = moduleSummary[1],
                    peersCount = moduleSummary[0],
                    isComplete = moduleAudienceRecord.Is_Complete,
                    isEnrolledInSkill = isVersionEnabled ? module.skillUserRecords.Any(s => s.User_Context_Id == (int)SkillEngagementTypes.LEARNER) : false,
                    activities = getActivitiesUnderModuleForLearner(moduleId),
                    enrollmentType = moduleAudienceRecord.Enrollment_Type,
                    completionDueDate = AppHelpers.getDateInUTCFormatForClient(moduleAudienceRecord.Completion_Due_Date),
                    skillName = module.Skills.Skill_Name,
                    programId = module.Skills.Program_Id,
                    programType = programTypeValue,
                    preReadModules = prerequisiteModules,
                    lessonId = module.moduleRecord.Module_LessonId,
                    metaInformation = module.moduleRecord.Module_Metadata,
                    batchInfo = batchDetail,
                    audienceMeta = moduleAudienceRecord.Audience_Metadata,
                    moduleCompletionPoints = moduleCompletionPoints,
                    isAccessible = true,
                    versionDetail = versionDetail,
                    versionList = versionList,
                    providerMeta = moocPartnerMeta,
                    completionPercentage = moduleAudienceRecord.Completion_Percentage,
                    discoverabilityData = new DiscoverabilitySettings
                    {
                        isSelfEnrollmentAllowed = module.moduleRecord.Allow_Self_Enrollment,
                        competencyLevel = module.moduleRecord.Target_Competency_Level,
                        searchKeyWords = module.moduleRecord.Search_Keywords,
                        moduleAttributeValues = module.moduleAttributeValues,
                        udfValues = module.Module_User_Defined_Field_Associations.Select(moduleudfMap =>
                              new UserDefinedFieldListItem
                              {
                                  fieldId = moduleudfMap.Field_Id,
                                  listItemId = moduleudfMap.List_Item_Id
                              }).ToList(),
                        moduleTags = module.Module_Tag_Mapping.Select(tag => new ModuleTag
                        {
                            tagId = tag.Module_Tags.Tag_Id,
                            tagName = tag.Module_Tags.Tag_Name,
                            isPrimary = tag.Module_Tags.Is_Primary
                        }).ToList()
                    },
                    participationLog = moduleAudienceRecord.Participation_Log,
                    moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(module.moduleRecord.Module_Image_URL, false),
                    skillCourseId = module.Skills.Skill_CourseId,
                    userSkillRoleInfo = mySkillRoleInfo,
                    moduleCost = module.Module_Cost,
                    isMappedUnderJourney = isMappedToJourney,
                    moduleRating = moduleAudienceRecord.Module_Rating,
                    preRequisiteCount = preRequisiteCount,
                    publishDate = AppHelpers.getDateInUTCFormatForClient(module.moduleRecord.Module_Publish_Date),
                    moduleDueDate = AppHelpers.getDateInUTCFormatForClient(module.moduleRecord.Module_Due_Date),
                    moduleTypeImageUrl = courseTypeMeta!=null && !string.IsNullOrEmpty(courseTypeMeta.imageUrl) ?  courseTypeMeta.imageUrl : "",
                    moocCourseProviderName = string.IsNullOrEmpty(moocPartner) ? "" : moocPartner,
                    skillUserDetails = skillUserDetails
                };

                var firstUnCompletedActivity = skillModuleWithActivities.activities.FirstOrDefault(s => s.isCompleted == false);
                skillModuleWithActivities.activityIdToTrigger = firstUnCompletedActivity != null ? firstUnCompletedActivity.activityId : 0;
                skillModuleWithActivities.activities.ForEach(acti => acti.userStatus = (acti.activityType == 2 ? (from participant in Db.Assignment_Participants
                                                                                                                  where participant.Assignment_Id == acti.activityId
                                                                                                                  && participant.Participant_User_Id == userId
                                                                                                                  select participant.Participant_Status).FirstOrDefault() : 0));
                return skillModuleWithActivities;
            }
            else
            {
                var moduleDetail = new ModuleSearchingResult
                {
                    moduleId = module.moduleRecord.Module_ID,
                    state = module.moduleRecord.Module_State,
                    skillId = module.moduleRecord.Skill_ID,
                    name = module.moduleRecord.Module_Name,
                    description = module.moduleRecord.Module_Description,
                    moduleType = module.moduleRecord.Module_Type,
                    isEnrolledAlready = false,
                    isEnrolledInSkill = module.skillUserRecords.Any(s => s.User_Context_Id == (int)SkillEngagementTypes.LEARNER),
                    targetCompetencyLevel = module.skillUserRecords.Any(s => s.User_Context_Id == (int)SkillEngagementTypes.LEARNER) ?
                        module.skillUserRecords.FirstOrDefault(s => s.User_Context_Id == (int)SkillEngagementTypes.LEARNER).Current_Competency_Level : 0,
                    lessonId = module.moduleRecord.Module_LessonId,
                    metaInformation = module.moduleRecord.Module_Metadata,
                    skillName = module.Skills.Skill_Name,
                    programType = programTypeValue,
                    moduleImageUrl = module.moduleRecord.Module_Image_URL,
                    moduleCost = module.Module_Cost,
                    discoverabilityData = new DiscoverabilitySettings
                    {
                        isSelfEnrollmentAllowed = module.moduleRecord.Allow_Self_Enrollment,
                        competencyLevel = module.moduleRecord.Target_Competency_Level,
                        searchKeyWords = module.moduleRecord.Search_Keywords,
                        moduleAttributeValues = module.moduleAttributeValues,
                        udfValues = module.Module_User_Defined_Field_Associations.Select(moduleudfMap =>
                              new UserDefinedFieldListItem
                              {
                                  fieldId = moduleudfMap.Field_Id,
                                  listItemId = moduleudfMap.List_Item_Id
                              }).ToList(),
                        moduleTags = module.Module_Tag_Mapping.Select(tag => new ModuleTag
                        {
                            tagId = tag.Module_Tags.Tag_Id,
                            tagName = tag.Module_Tags.Tag_Name,
                            isPrimary = tag.Module_Tags.Is_Primary
                        }).ToList()
                    },
                    skillUserDetails = skillUserDetails
                };
                if (module.moduleRecord.Allow_Self_Enrollment) // Checking whether the module is enrollable by self enrollment setting
                {
                    var partnerId = 0;
                    var modulesAfterFilter = DBEntityHelper.filterOutPerDiscoverabilitySettings(Db, new List<ModuleSearchingResult> { moduleDetail }, userId);
                    if (modulesAfterFilter.Count() > 0) // Checking whether the module is enrollable by Discoverability
                    {
                        var learnerWalletApplicationSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.LEARNING_WALLET_CONFIGURATION, Db);
                        var learnerWalletSettingObject = JsonConvert.DeserializeObject<LearningWalletConfiguration>(learnerWalletApplicationSetting.Setting_Value);
                        var moduleInfo = new BasicModuleInfo { moduleId = moduleDetail.moduleId };
                        if (learnerWalletSettingObject.enabled)
                        {
                            if (moduleDetail.moduleType == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(moduleDetail.metaInformation))
                            {
                                var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleDetail.metaInformation);
                                partnerId = moduleMeta.moduleCourseType;
                            }
                            var providerModulePricings = (from modulePrice in Db.Wallet_Budget_Breakup
                                                          select new ProviderModulePricing
                                                          {
                                                              moduleType = modulePrice.Module_Type,
                                                              partnerId = modulePrice.Provider_Type,
                                                              costPerModule = modulePrice.Cost_Per_Module,
                                                              completionReward = modulePrice.Completion_Reward,
                                                              moduleId = modulePrice.Module_Id
                                                          }).ToList();
                            moduleInfo = DBModuleEntityHelper.populateModulePrice(new BasicModuleInfo { moduleId = moduleDetail.moduleId, moduleType = moduleDetail.moduleType, moocPartnerId = partnerId }, providerModulePricings);
                            moduleDetail.modulePrice = moduleInfo.modulePrice;
                            moduleDetail.rewardPoint = moduleInfo.rewardPoint;
                        }
                        return new { errorCode = (int)ModuleAccessabilityErrors.NOT_ENROLLED, moduleData = moduleDetail };
                    }
                    else
                    {
                        return new { errorCode = (int)ModuleAccessabilityErrors.NOT_ACCESSIBLE };
                    }
                }
                else
                {
                    return new { errorCode = (int)ModuleAccessabilityErrors.NOT_ACCESSIBLE };
                }
            }
        }

        [HttpGet, Route("api/activity/getBatchDetail/{batchId}")]
        public ModuleBatch getBatchDetail(int batchId)
        {
            var batchDetail = (from batch in Db.Module_Batches
                               where batch.Batch_Id == batchId
                               select new ModuleBatch
                               {
                                   batchName = batch.Batch_Name,
                                   batchStartDate = batch.Batch_Start_Date,
                                   batchEndDate = batch.Batch_End_Date,
                                   batchMetaData = batch.Batch_MetaData
                               }).FirstOrDefault();
            if (batchDetail != null)
            {
                batchDetail.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchStartDate);
                batchDetail.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchEndDate);
            }
            return batchDetail;
        }

        [CanUserCreateActivity]
        [HttpPost, Route("api/activity/createActivities")]
        public async Task<List<ModuleActivityRequest>> createActivities(List<ModuleActivityRequest> activityEntities)
        {
            var moduleId = activityEntities[0].moduleId;
            bool journeyCheck = false;
            bool.TryParse(Request.GetQueryString("journeyCheck"),out journeyCheck);

            //check for this module completed by any JourneyUsers and throw error
            if (journeyCheck)
            {
                var completedJourneyUserCount = DBEntityHelper.getCompletedJourneyUsersCount(moduleId, dbPointer);
                if (completedJourneyUserCount > 0)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.MethodNotAllowed, "ACTIVITY_MAPPED_IN_JOURNEY", "This module has completed journey users");
                }
            }

            foreach (var activity in activityEntities)
            {
                var activityIdentifier = DateTime.Now.Ticks;
                activity.suppressModuleProgressUpdate = true;
                if (string.IsNullOrEmpty(activity.mappingMetadata))
                {
                    activity.mappingMetadata = JsonConvert.SerializeObject(new ModuleActivityMappingMeta { groupId = activity.generateGroupId(), contentLanguage = activity.contentLanguage ?? "en" });
                }
                activity.activityId = await create(activity);
            }

            await checkAndRecomputeModuleAndSkillAnalytics(moduleId, userId);
            IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, moduleId));
            return activityEntities;
        }

        [CanUserCreateActivity]
        [HttpPost, Route("api/activity/importActivities")]
        public async Task<List<ModuleActivityRequest>> importActivities(List<ModuleActivityRequest> importActivityRequest)
        {
            var moduleId = importActivityRequest.Any() ? importActivityRequest[0].moduleId : 0;
            var moduleType = 0;
            bool journeyCheck = false;
            bool.TryParse(Request.GetQueryString("journeyCheck"), out journeyCheck);
            //check for this module completed by any JourneyUsers and throw error
            if (journeyCheck && moduleId > 0)
            {
                var completedJourneyUserCount = DBEntityHelper.getCompletedJourneyUsersCount(moduleId, dbPointer);
                if (completedJourneyUserCount > 0)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.MethodNotAllowed, "ACTIVITY_MAPPED_IN_JOURNEY", "This module has completed journey users");
                }
            }
            var assignmentEvaluatorsPresent = false;
            var cloningActivityIds = importActivityRequest.Select(a => a.activityId).ToList();
            var moduleActivityMappingRecords = (from moduleMap in Db.Module_Activities_Mapping
                                                where cloningActivityIds.Contains(moduleMap.Activity_ID)
                                                select new
                                                {
                                                    activityId = moduleMap.Activity_ID,
                                                    mappingMeta = moduleMap.Mapping_Meta_Data
                                                }).ToList();


            var activityGroups = importActivityRequest.GroupBy(a => a.groupId);
            var activityToBeParsed = new List<int>();

            //TODO :  need to uncomment once we found way to use same connection for both dapper and EF 
            //using (var transaction = Db.Database.BeginTransaction())
            //{
            //    try
            //    {
                    foreach (var activityGroup in activityGroups)
                    {
                        var firstActivityInGroupd = activityGroup.FirstOrDefault();
                        var newGroupId = firstActivityInGroupd.generateGroupId();
                        var activitiesInGroup = activityGroup.Select(a => a).ToList();
                        activitiesInGroup.ForEach(activity =>
                        {
                            int existingActivityId = activity.activityId;
                            var canActivityParsedForGenAi = false;
                            activity.activityId = DBEntityHelper.cloneActivity(Db, activity.activityId, userId,
                                dbPointer, out assignmentEvaluatorsPresent, out canActivityParsedForGenAi);
                            activity.groupId = newGroupId;
                            var activityModule = Db.Module_Activities_Mapping.Create();
                            activityModule.Activity_ID = activity.activityId;
                            var mappingRecord = moduleActivityMappingRecords.Where(a => a.activityId == existingActivityId).FirstOrDefault();
                            var mappingMetaObject = JsonConvert.DeserializeObject<ModuleActivityMappingMeta>(mappingRecord.mappingMeta);
                            activityModule.Mapping_Meta_Data = JsonConvert.SerializeObject(new ModuleActivityMappingMeta
                            {
                                contentLanguage = mappingMetaObject.contentLanguage,
                                groupId = newGroupId
                            });
                            activity.mappingMetadata = activityModule.Mapping_Meta_Data;
                            activityModule.Module_ID = activity.moduleId;
                            activityModule.Activity_Order = activity.activityOrder;
                            activityModule.Updated_On = DateTime.UtcNow;
                            activityModule.Mapping_Type = activity.mappingType;
                            Db.Module_Activities_Mapping.Add(activityModule);

                            var moduleRecord = activityModule.Modules;
                            moduleRecord.Module_Activity_Count += 1;
                            moduleId = activity.moduleId;
                            moduleType = moduleRecord.Module_Type;

                            if(activity.activityType == (int)ActivityTypes.QUIZ_V2)
                            {
                                activity.metaInformation = Db.Activities.Where(a => a.Activity_ID == activity.activityId).FirstOrDefault()?.Activity_Meta_Information;
                            }

                            if (canActivityParsedForGenAi)
                            {
                                activityToBeParsed.Add(activity.activityId);
                            }
                        });
                    }
                    Db.SaveChanges();

                    // parse contnet based on settings
                    var dbSettingHelper = UnityConfig.GetService<IDbSettingsHelper>();
                    var isGenAiQuizAuthoringEnabled = dbSettingHelper.GetClientEntitlements().WebEntitlements.QuizV2Config.IsGenAiQuizAuthoringEnabled;
                    if (isGenAiQuizAuthoringEnabled && activityToBeParsed.Any())
                    {
                        ActivityContentParserHelper.ParseActivityContent(moduleId, moduleType, activityToBeParsed, dbPointer, accessTokenString); //TODO: dapper transaction
                    }

                    IOCContainer
                            .getAll<IModuleEvents>()
                            .ToList()
                            .ForEach(s => s.onModuleUpdate(dbPointer, moduleId));
                    await checkAndRecomputeModuleAndSkillAnalytics(moduleId, userId, true);

                   // transaction.Commit();

                    return importActivityRequest;
                //}
                //catch(Exception ex)
                //{
                //    transaction.Rollback();
                //    LogHelper.logError("Failed to import activities", ex, importActivityRequest, dbPointer);
                //    throw;
                //}
           // }
        }

        public async Task checkAndRecomputeModuleAndSkillAnalytics(int moduleId, int userId, bool isImport = false)
        {
            if (moduleId > 0)
            {
                var moduleRecord = Db.Modules.Find(moduleId);
                var isSelfPaced = moduleRecord.Module_Type == (int)ModuleTypes.SELFPACED;
                if (isSelfPaced && moduleRecord.Module_State == (int)ModuleStates.REOPENED)
                {
                    if (isImport) //This will reset the module due date only on importing any new activity in reopened module
                    {
                        var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();

                        sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.ResetModuleDueDateForLearners), queries =>
                        {
                            return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { dueDate = new DateTime(1753, 1, 1), moduleId = moduleId }, dbPointer);
                        });
                    }
                    await DBModuleEntityHelper.recomputeModuleAndSkillAnalyticsInThread(dbPointer, moduleRecord.Module_ID, moduleRecord.Skill_ID, userId);
                }

            }
        }

        [CanUserCreateActivity]
        [HttpPost, Route("api/activity/create")]
        public async Task<int> create(ModuleActivityRequest activityEntity)
        {
            AppHelpers.ValidateRequestforFormulaInjection(activityEntity);
            var activity = Db.Activities.Create();
            activity.Activity_Type_ID = activityEntity.activityType;
            activity.Activity_Meta_Information = activityEntity.metaInformation;
            activity.Activity_Name = activityEntity.name;
            activity.Activity_Volume = activityEntity.volume;
            activity.Estimated_Duration = activityEntity.estimatedDuration;
            activity.Updated_On = DateTime.UtcNow;
            activity.Is_Mandatory = activityEntity.isMandatory;
            activity.Is_Valid = false;
            Db.Activities.Add(activity);
            Db.SaveChanges();
            var returnValue = activity.Activity_ID;

            var activityModule = Db.Module_Activities_Mapping.Create();
            activityModule.Activity_ID = returnValue;
            activityModule.Module_ID = activityEntity.moduleId;
            activityModule.Mapping_Meta_Data = activityEntity.mappingMetadata;
            activityModule.Activity_Order = activityEntity.activityOrder;
            activityModule.Updated_On = DateTime.UtcNow;
            activityModule.Mapping_Type = activityEntity.mappingType;
            Db.Module_Activities_Mapping.Add(activityModule);
            Db.SaveChanges();

            var moduleRecord = activityModule.Modules;
            moduleRecord.Module_Activity_Count += 1;
            Db.SaveChanges();

            var isSelfPaced = moduleRecord.Module_Type == (int)ModuleTypes.SELFPACED;
            if (!activityEntity.suppressModuleProgressUpdate && isSelfPaced && moduleRecord.Module_State == (int)ModuleStates.REOPENED)
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.ResetModuleDueDateForLearners), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { dueDate = new DateTime(1753, 1, 1), moduleId = activityEntity.moduleId }, dbPointer);
                });
                // recompute completion %.
                var moduleId = activityEntity.moduleId;
                var skillId = moduleRecord.Skill_ID;
                await DBModuleEntityHelper.recomputeModuleAndSkillAnalyticsInThread(dbPointer, moduleId, skillId, userId);
            }

            return returnValue;
        }

        [HttpPost, Route("api/activity/updateEstimatedActivityDuration")]
        public bool updateEstimatedActivityDuration(ModuleActivityRequest activityEntity)
        {
            if (activityEntity.activityId == 0)
            {
                return false;
            }

            var activity = Db.Activities.Find(activityEntity.activityId);
            if (activity == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No activity exists with Activity Id: {activityEntity.activityId}");
            }
            activity.Estimated_Duration = activityEntity.estimatedDuration;
            activity.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();
            DBModuleEntityHelper.updateSelfPacedModuleEstimatedDuration(dbPointer, activity.Module_Activities_Mapping.Select(a => a.Module_ID).FirstOrDefault());
            return true;
        }

        [HttpPost, Route("api/activity/update")]
        public bool update(ModuleActivity activityEntity)
        {
            ActivityHelper activityHelper = new ActivityHelper(accessTokenString);
            return activityHelper.Update(activityEntity, false);
        }

        [HttpPost, Route("api/activity/updateActivitySettings")]
        public async Task<bool> updateActivitySettings(ActivitySettings activitySettings)
        {
            var moduleActivityRecord = (from moduleActivity in Db.Module_Activities_Mapping
                                        where moduleActivity.Activity_ID == activitySettings.activityId
                                        select new
                                        {
                                            moduleActivity.Activities,
                                            moduleActivity.Modules.Module_ID,
                                            moduleActivity.Mapping_Meta_Data,
                                            moduleActivity.Modules.Skill_ID,
                                            moduleActivity.Activities.Is_Mandatory,
                                            moduleActivity.Modules.Module_Type,
                                            moduleActivity.Modules.Module_State
                                        }).FirstOrDefault();
            if (moduleActivityRecord == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Activity with :  {activitySettings.activityId} may not exist under a valid module");
            }
            if (!string.IsNullOrEmpty(moduleActivityRecord.Mapping_Meta_Data))
            {
                var currentActivityMetaObject = JsonConvert.DeserializeObject<ModuleActivityMappingMeta>(moduleActivityRecord.Mapping_Meta_Data);
                if (!string.IsNullOrEmpty(currentActivityMetaObject.groupId))
                {
                    if (moduleActivityRecord.Is_Mandatory && !activitySettings.isMandatory && moduleActivityRecord.Module_Type == (int)ModuleTypes.SELFPACED && moduleActivityRecord.Module_State != (int)ModuleStates.DRAFT && !DBEntityHelper.isAnyActivityMandatoryInModule(moduleActivityRecord.Module_ID, currentActivityMetaObject.groupId, Db))
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "NON_MANDATORY_UPDATE_NOT_ALLOWED", "");
                    }

                    var activityMetaData = (!string.IsNullOrEmpty(moduleActivityRecord.Activities.Activity_Meta_Information)) ? moduleActivityRecord.Activities.Activity_Meta_Information : "";
                    var parameters = new
                    {
                        groupId = currentActivityMetaObject.groupId,
                        isMandatory = activitySettings.isMandatory,
                        estimatedDuration = activitySettings.estimatedDuration,
                        activityType = moduleActivityRecord.Activities.Activity_Type_ID,
                        activityMeta = string.IsNullOrEmpty(activityMetaData) ? null : activityMetaData,
                        isRevealed = false,
                        isDownloadable = activitySettings.isDownloadable
                    };
                    var queries = new SqlQueries
                    {
                        SqlQueryString = "EXEC UpdateSameGroupActivitySettings @groupId,@isMandatory,@estimatedDuration,@activityType,@isDownloadable,@activityMeta,@isRevealed",
                        PostgreSqlQueryString = "CALL public.update_same_group_activity_settings(@groupId,@isMandatory,@estimatedDuration,@activityType,@isDownloadable,@activityMeta,@isRevealed)"
                    };
                    await UnityConfig.GetService<IDapperHelper>().ExecuteAsync(queries, parameters, dbPointer);
                }
            }

            if (moduleActivityRecord.Activities.Activity_Type_ID == (int)ActivityTypes.VIDEO || moduleActivityRecord.Activities.Activity_Type_ID == (int)ActivityTypes.DIGITALWHITEBOARD || moduleActivityRecord.Activities.Activity_Type_ID == (int)ActivityTypes.INTERACTIVE)
            {
                var documentActivityDetails = (from documentDetail in Db.Document_Activity_Details
                                               where documentDetail.Activity_Id == activitySettings.activityId
                                               select documentDetail).FirstOrDefault();

                if (documentActivityDetails != null)
                {
                    documentActivityDetails.Is_Downloadable = activitySettings.isDownloadable;
                    documentActivityDetails.Updated_On = DateTime.UtcNow;
                }
            }
            var activityRecord = moduleActivityRecord.Activities;
            var existingMandatoryValue = activityRecord.Is_Mandatory;
            activityRecord.Is_Mandatory = activitySettings.isMandatory;
            activityRecord.Is_Downloadable = activitySettings.isDownloadable;
            if (activityRecord.Activity_Type_ID != (int)ActivityTypes.VIDEO
                && activityRecord.Activity_Type_ID != (int)ActivityTypes.YOUTUBE)
            {
                activityRecord.Estimated_Duration = activitySettings.estimatedDuration;
            }
            activityRecord.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();

            DBModuleEntityHelper.updateSelfPacedModuleEstimatedDuration(dbPointer, moduleActivityRecord.Module_ID);
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var moduleInfo = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleInfoByActivityId), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<ActivityIdentifierInfo>(queries, new { activityId = activitySettings.activityId }, dbPointer);
            });
            if (moduleInfo.moduleStatus == (int)ModuleStates.REOPENED && activitySettings.isMandatory)
            {
                sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.ResetModuleDueDateForLearners), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { dueDate = new DateTime(1753, 1, 1), moduleId = moduleActivityRecord.Module_ID }, dbPointer);
                });
            }

            if (existingMandatoryValue != activitySettings.isMandatory)
            {
                await DBModuleEntityHelper.recomputeModuleAndSkillAnalyticsInThread(
                    dbPointer, moduleActivityRecord.Module_ID, moduleActivityRecord.Skill_ID, userId);
            }
            return true;
        }

        [HttpGet, Route("api/activity/updateDownloadableOption/{activityId}/{optionValue}")]
        public bool updateDownloadableOption(int activityId, bool optionValue)
        {
            var documentActivityRecord = (from documentActivity in Db.Document_Activity_Details
                                          where documentActivity.Activity_Id.Equals(activityId)
                                          select documentActivity).FirstOrDefault();
            if (documentActivityRecord == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No Document_Activity exists with Activity Id: {activityId}");
            }

            documentActivityRecord.Is_Downloadable = optionValue;
            documentActivityRecord.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();

            return true;
        }

        [HttpGet, Route("api/activity/updateMandatoryOption/{activityId}/{optionValue}")]
        public async Task<bool> updateMandatoryOption(int activityId, bool optionValue)
        {
            var moduleActivityRecord = (from moduleActivity in Db.Module_Activities_Mapping
                                        where moduleActivity.Activity_ID == activityId
                                        select new
                                        {
                                            moduleActivity.Activities,
                                            moduleActivity.Modules
                                        }).FirstOrDefault();
            if (moduleActivityRecord == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Activity with : {activityId} may not exist under a valid module");
            }

            var activityRecord = moduleActivityRecord.Activities;
            var existingMandatoryValue = activityRecord.Is_Mandatory;
            activityRecord.Is_Mandatory = optionValue;
            activityRecord.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();

            if (existingMandatoryValue != optionValue)
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var moduleInfo = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleInfoByActivityId), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<ActivityIdentifierInfo>(queries, new { activityId = activityId }, dbPointer);
                });
                if (moduleInfo.moduleStatus == (int)ModuleStates.REOPENED)
                {
                    sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.ResetModuleDueDateForLearners), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { dueDate = new DateTime(1753, 1, 1), moduleId = moduleInfo.moduleId }, dbPointer);
                    });
                }
                await DBModuleEntityHelper.recomputeModuleAndSkillAnalyticsInThread(
                    dbPointer, moduleActivityRecord.Modules.Module_ID, moduleActivityRecord.Modules.Skill_ID, userId);
            }

            return true;
        }

        [HttpGet, Route("api/activity/updateRevealOption/{quizId}/{optionValue}")]
        public bool updateRevealOption(int quizId, bool optionValue)
        {
            var quizRecord = Db.Quizzes.FirstOrDefault(s => s.Quiz_ID == quizId);
            if (quizRecord == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No quizRecord exists with Quiz Id: {quizId}");
            }

            quizRecord.Is_Revealed = optionValue;
            quizRecord.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();

            return true;
        }


        [HttpGet, Route("api/activity/getActivityAnalytics/{moduleId}/{activityId}")]
        public dynamic getActivityAnalytics(int moduleId, int activityId)
        {
            var participants = (from audience in Db.Module_Audiences
                                where audience.Module_ID == moduleId
                                select new
                                {
                                    audienceMeta = audience.Audience_Metadata,
                                    moduleType = audience.Modules.Module_Type,
                                    user = audience.Users
                                }).ToList();

            var analyticsRecords = (from activityAnalytics in Db.Learner_Activity_Analytics where activityAnalytics.Activity_Id == activityId select activityAnalytics).ToList();
            var completionRecords = (from completionAnalytics in Db.Learner_Activity_Completion where completionAnalytics.Activity_Id == activityId select completionAnalytics).ToList();
            var reportRecords = new List<dynamic>();
            foreach (var participant in participants)
            {
                var isConfirmed = true;
                if (participant.moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(participant.audienceMeta);
                    isConfirmed = (audienceMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED);
                }
                if (isConfirmed)
                {
                    var analyticsRecord = analyticsRecords.Where(a => a.User_Id == participant.user.User_Id).ToList();
                    var completionRecord = completionRecords.Where(a => a.User_Id == participant.user.User_Id).FirstOrDefault();
                    if (analyticsRecord.Count > 0)
                    {
                        var timeSpent = analyticsRecord.Sum(a => (a.End_Time - a.Start_Time).TotalSeconds);
                        reportRecords.Add(new
                        {
                            userId = participant.user.User_Id,
                            userName = participant.user.User_Name,
                            userFullName = participant.user.Display_Name,
                            isCompleted = (completionRecord != null),
                            completedOn = (completionRecord != null) ? completionRecord.Completed_On : null,
                            lastAccessed = analyticsRecord.OrderByDescending(a => a.Updated_On).First().Updated_On,
                            timeSpent = timeSpent
                        });
                    }
                    else
                    {
                        reportRecords.Add(new
                        {
                            userId = participant.user.User_Id,
                            userName = participant.user.User_Name,
                            userFullName = participant.user.Display_Name,
                            completedOn = "",
                            isCompleted = false,
                            lastAccessed = "",
                            timeSpent = ""
                        });
                    }
                }
            }
            return reportRecords;
        }

        [HttpGet, Route("api/activity/delete/{activityId}")]
        public async Task<bool> delete(int activityId)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var isGroupDelete = bool.Parse(Request.GetQueryString("isGroupDelete", "false"));
            var activity = (from activityRecord in Db.Activities
                            join activityMapping in Db.Module_Activities_Mapping
                            on activityRecord.Activity_ID equals activityMapping.Activity_ID
                            where activityRecord.Activity_ID == activityId
                            select new { activityRecord, activityMapping.Mapping_Meta_Data }).FirstOrDefault();
            if (activity == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No activity with activityId: {activityId}");
            }

            if (!AccessHelper.isUserSkillMasterforModule(activityId, userId, dbPointer))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "User is not allowed to delete the activity");
            }

            var activityIdsTodelete = new List<int> { activityId };

            var module = (from moduleActivityMapping in Db.Module_Activities_Mapping
                          where moduleActivityMapping.Activity_ID == activityId
                          select new { moduleActivityMapping.Modules }).FirstOrDefault();

            if (module != null && module.Modules.Module_Type == (int)ModuleTypes.SELFPACED)
            {
                if(DBEntityHelper.isModuleMappedToJourney(module.Modules.Module_ID, Db, (int)JourneyTypes.NORMAL))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.MethodNotAllowed, "MODULE_MAPPED_IN_STANDARD_JOURNEY", "This Module is part of a journey");
                }
                
                var moduleDetail = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleInfo), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<SkillModuleInfoDto>(queries, new { moduleId = module.Modules.Module_ID }, Db.DbPointer);
                });
                if (moduleDetail.state == (int)ModuleStates.PUBLISHED || moduleDetail.state == (int)ModuleStates.REPUBLISHED)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.MethodNotAllowed, "MODULE_PUBLISHED", "Activity deletion is not allowed in the module which is in published or republished state");
                }
                        
            }

            if (isGroupDelete && !string.IsNullOrEmpty(activity.Mapping_Meta_Data))
            {
                var moduleId = module.Modules.Module_ID;
                var activityMetaObject = JsonConvert.DeserializeObject<ModuleActivityMappingMeta>(activity.Mapping_Meta_Data);
                if (!string.IsNullOrEmpty(activityMetaObject.groupId))
                {
                    var groupActivityIds = await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetAllGroupActivityIdsOfaModule), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().QueryListAsync<int>(queries, new { groupId = activityMetaObject.groupId, activityId = activityId, moduleId = moduleId }, dbPointer);
                    });
                    activityIdsTodelete.AddRange(groupActivityIds);
                }
            }

            // Delete activity analytics first
            DBActivityEntityHelper.deleteAnalyticsForActivities(Db, activityIdsTodelete);

            Db.SaveChanges();

            if (module != null)
            {
                var activityIdsString = string.Join(",", activityIdsTodelete);
                module.Modules.Module_Activity_Count -= activityIdsTodelete.Count;
                _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.InsertToModuleActivityMappingDeleted), queries =>
                {
                    return _dapperHelper.Execute(queries, new { activityIdsString }, dbPointer);
                });
                _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.DeleteFromModuleActivityMapping), queries =>
                {
                    return _dapperHelper.Execute(queries, new { activityIdsString }, dbPointer);
                });
                var activitiesToDelete = new List<Activities> { activity.activityRecord };
                if (activityIdsTodelete.Count > 1)
                {
                    activitiesToDelete.AddRange((from activityToDelete in Db.Activities where activityIdsTodelete.Contains(activityToDelete.Activity_ID) select activityToDelete).ToList());
                }
                // Then Delete the activity itself
                await DBEntityHelper.deleteActivities(Db, activitiesToDelete, accessTokenString, dbPointer);
                Db.SaveChanges();
                if (module.Modules.Module_State != (int)ModuleStates.DRAFT && module.Modules.Module_Type == (int)ModuleTypes.SELFPACED)
                {
                    await DBModuleEntityHelper.recomputeModuleAndSkillAnalyticsInThread(dbPointer, module.Modules.Module_ID, module.Modules.Skill_ID, userId);
                }
                DBModuleEntityHelper.updateSelfPacedModuleEstimatedDuration(dbPointer, module.Modules.Module_ID);
            }
            LogHelper.logInfo($"The activity - {activityId} of the module - {module.Modules.Module_ID} has been deleted by {userId} ", new { userId = userId, activityId = activityId }, dbPointer);
            return true;
        }

        [HttpGet, Route("api/activity/getMetaInforamtion/{activityId}")]
        public string getMetaInforamtion(int activityId)
        {
            var activity = Db.Activities.Find(activityId);
            if (activity == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No activity with activityId: {activityId}");
            }
            return activity.Activity_Meta_Information;
        }

        [HttpPost, Route("api/activity/embedPagesUnderDocumentActivity")]
        public DocumentActivityDetails embedPagesUnderDocumentActivity(DocumentActivityDetails embedRequest)
        {
            ActivityHelper activityHelper = new ActivityHelper(accessTokenString);
            return activityHelper.EmbedPagesUnderDocumentActivity(embedRequest, false);
        }

        /// <summary>
        /// Temporary method, need to be removed after Disprz update
        /// </summary>
        /// <param name="activityId"></param>
        /// <param name="forceActivityTracking"></param>
        /// <returns></returns>
        [HttpGet, Route("api/activity/getDocumentActivityDetails/{activityId}/{forceActivityTracking}")]
        public async Task<DocumentActivityDetails> getDocumentActivityDetails(int activityId, bool forceActivityTracking)
        {
            return await getDocumentActivityDetails(activityId, forceActivityTracking, true);
        }

        [HttpGet, Route("api/activity/getDocumentActivityDetails/{activityId}/{forceActivityTracking}/{isLearner}")]
        public async Task<DocumentActivityDetails> getDocumentActivityDetails(int activityId, bool forceActivityTracking, bool isLearner)
        {
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<DocumentActivityDetails>(HostedModuleConstants.ACTIVITY_API_URL, HttpContext.Current.Request.Path);
                return hostedModuleResponse;
            }

            bool.TryParse(Request.GetQueryString("secure", "false"), out bool secure);
            DocumentActivityDetails result = new DocumentActivityDetails
            {
                activityId = activityId,
                convertedPagesInfo = new List<ConvertedPageInfo>()
            };
            var ioHelper = AppHelpers.getIoHelper();
            dynamic documentActivityDetailsSummary;

            documentActivityDetailsSummary = (from documentActivity in Db.Document_Activity_Details
                                              join activity in Db.Activities on documentActivity.Activity_Id equals activity.Activity_ID
                                              where documentActivity.Activity_Id == activityId
                                              select new
                                              {
                                                  activity.Activity_Meta_Information,
                                                  activityName = activity.Activity_Name,
                                                  isDownloadable =
                                                  activity.Is_Downloadable,
                                                  extension = documentActivity.File_Extn,
                                                  downloadUrl = documentActivity != null ? documentActivity.Original_File_Url : "",
                                                  isMandatory = activity.Is_Mandatory,
                                                  activityType = activity.Activity_Type_ID,
                                                  isValid = activity.Is_Valid,
                                                  originalUrl = documentActivity.Original_File_Url
                                              }).FirstOrDefault();

            if (documentActivityDetailsSummary != null)
            {
                if (!isLearner)
                {
                    var moduleState = (from moduleActivityMapping in Db.Module_Activities_Mapping
                                       where moduleActivityMapping.Activity_ID == activityId
                                       select new
                                       {
                                           isPublished = ((moduleActivityMapping.Modules.Module_State ==
                                           (int)ModuleStates.PUBLISHED
                                     || moduleActivityMapping.Modules.Module_State ==
                                         (int)ModuleStates.REPUBLISHED)
                                     || (moduleActivityMapping.Modules.Module_State ==
                                     (int)ModuleStates.REOPENED
                                     && moduleActivityMapping.Activities.Learner_Activity_Analytics.Count() > 0))
                                       }).FirstOrDefault();
                    if (moduleState != null)
                    {
                        result.isPublished = moduleState.isPublished;
                    }
                }

                result.extension = documentActivityDetailsSummary.extension;
                result.activityMetaInformation = documentActivityDetailsSummary.Activity_Meta_Information;
                result.isDownloadable = documentActivityDetailsSummary.isDownloadable ?? false;
                result.isMandatory = documentActivityDetailsSummary.isMandatory;
                result.activityType = documentActivityDetailsSummary.activityType;
                result.activityName = documentActivityDetailsSummary.activityName;
                result.isValid = documentActivityDetailsSummary.isValid;
            }

            if ((forceActivityTracking || isLearner) && documentActivityDetailsSummary != null)
            {
                updateLearnerActivityAnalytics(activityId, result, documentActivityDetailsSummary.activityType);
                if (!this.isForOfflineUse())
                {
                    result.analyticsId = await DBEntityHelper.recordActivityView(activityId, userId, Db, dbPointer);
                }

                if (isLearner)
                {
                    var cumulativeTimeSpent = Db.Learner_Activity_Analytics
                        .Where(x => x.Activity_Id == activityId && x.User_Id == userId)
                        .Select(x => x.Time_Spent)
                        .DefaultIfEmpty(0)
                        .Sum() ?? 0;

                        result.cumulativeTimeSpent = Math.Round((decimal)cumulativeTimeSpent, 2);
                    
                }
            }

            var documentPages = (from documentPage in Db.Document_Activity_Pages
                                 where documentPage.Activity_Id == activityId
                                 select new { documentPage.Page_Url, documentPage.Page_Preview_Url, documentPage.Page_Sequence, documentPage.Page_Size, documentPage.Preview_Size }).ToList();

            var isXAPI = false;
            if (documentPages.Count > 0)
            {
                var orderedDocumentPages = documentPages.OrderBy(page => page.Page_Sequence);

                if (documentActivityDetailsSummary != null && documentActivityDetailsSummary.activityType == (int)ActivityTypes.INTERACTIVE)
                {
                    var pageUrl = orderedDocumentPages.Count() > 0 ? orderedDocumentPages.First().Page_Url : "";
                    isXAPI = pageUrl.EndsWith("tincan.xml", StringComparison.InvariantCultureIgnoreCase);
                }
            }


            if (!string.IsNullOrEmpty(result.activityMetaInformation) && documentActivityDetailsSummary.activityType != (int)ActivityTypes.VIDEO && !isXAPI)
            {

                DocumentActivityMetaData response = JsonConvert.DeserializeObject<DocumentActivityMetaData>(result.activityMetaInformation);
                foreach (var page in response.convertedPagesInfo ?? Enumerable.Empty<ConvertedPageInfo>())
                {
                    page.pageUrl = ioHelper.getSharedAccessUrl(page.pageUrl);
                    page.previewUrl = ioHelper.getSharedAccessUrl(page.previewUrl);
                }
                result.activityMetaInformation = JsonConvert.SerializeObject(response);
            }

            if (documentPages.Count > 0)
            {
                var orderedDocumentPages = documentPages.OrderBy(page => page.Page_Sequence);

                if (documentActivityDetailsSummary != null && documentActivityDetailsSummary.activityType == (int)ActivityTypes.INTERACTIVE)
                {

                    bool isPrivate = true;
                    var baseUrl = "";
                    var appSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.UPLOAD_INTERACTIVE_IN_PUBLIC, Db);
                    if (appSetting != null && Convert.ToBoolean(appSetting.Setting_Value))
                    {
                        isPrivate = false;
                    }
                    var pageUrl = orderedDocumentPages.Count() > 0 ? orderedDocumentPages.First().Page_Url : "";
                    result.isScrom = pageUrl.EndsWith("imsmanifest.xml");
                    result.isAnimatedPpt = pageUrl.EndsWith("animatedpptmanifest.json", StringComparison.InvariantCultureIgnoreCase) || pageUrl.EndsWith("HTML5ConverterManifest.json", StringComparison.InvariantCultureIgnoreCase);
                    result.isXAPI = isXAPI;
                    if (isPrivate)
                    {
                        baseUrl = AppHelpers.getIoHelper().prepareInteractiveFiles(documentActivityDetailsSummary.downloadUrl, pageUrl); // TODO : Prasanna take care
                    }
                    foreach (var documentPageObject in orderedDocumentPages)
                    {
                        ConvertedPageInfo convertedPageInfo;
                        if (isPrivate)
                        {
                            result.cumulativeFileSize +=
                                AppHelpers.getIoHelper()
                                    .getBlobSize(AppHelpers.getIoHelper()
                                        .getSharedAccessUrl(documentPageObject.Page_Url), isPrivate);
                            result.cumulativeFileSize +=
                                AppHelpers.getIoHelper()
                                    .getBlobSize(AppHelpers.getIoHelper()
                                        .getSharedAccessUrl(documentPageObject.Page_Preview_Url), isPrivate);
                            convertedPageInfo = new ConvertedPageInfo
                            {
                                pageSize = JsonConvert.DeserializeObject<PageSize>(documentPageObject.Page_Size),
                                previewSize = JsonConvert.DeserializeObject<PageSize>(documentPageObject.Preview_Size),
                                pageUrl = ioHelper.getScromPlayerUrl(baseUrl + documentPageObject.Page_Url),
                                previewUrl = ioHelper.getScromPlayerUrl(baseUrl + documentPageObject.Page_Preview_Url)
                            };
                        }
                        else
                        {
                            result.cumulativeFileSize +=
                                ioHelper.getBlobSize(ioHelper.getAbsoluteUrl(documentPageObject.Page_Url, isPrivate), isPrivate);
                            result.cumulativeFileSize +=
                                ioHelper.getBlobSize(ioHelper.getAbsoluteUrl(documentPageObject.Page_Preview_Url, isPrivate), isPrivate);
                            convertedPageInfo = new ConvertedPageInfo
                            {
                                pageSize = JsonConvert.DeserializeObject<PageSize>(documentPageObject.Page_Size),
                                previewSize = JsonConvert.DeserializeObject<PageSize>(documentPageObject.Preview_Size),

                            };
                            if (!result.isXAPI)
                            {
                                convertedPageInfo.pageUrl =
                                    ioHelper.getScromPlayerUrl(
                                        ioHelper.getAbsoluteUrl(documentPageObject.Page_Preview_Url, false));
                                convertedPageInfo.previewUrl =
                                    ioHelper.getScromPlayerUrl(
                                        ioHelper.getAbsoluteUrl(documentPageObject.Page_Preview_Url, false));
                            }
                            else
                            {
                                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                                result.lrsConfig = ioHelper.getxAPIURl(
                                    ioHelper.getAbsoluteUrl(documentPageObject.Page_Preview_Url, false), currUser, activityId);
                                convertedPageInfo.pageUrl = result.lrsConfig.activityUrl;
                                convertedPageInfo.previewUrl = convertedPageInfo.pageUrl;
                            }
                        }
                        result.convertedPagesInfo.Add(convertedPageInfo);
                    }

                    if (result.isScrom || result.isAnimatedPpt)
                    {
                        var learnerAnalytics = (from analytics in Db.Learner_Activity_Analytics
                                                where analytics.Activity_Id == activityId && analytics.User_Id == userId
                                                && analytics.Meta_Data != null
                                                select analytics.Meta_Data).ToList();
                        result.usageAnalytics = learnerAnalytics;
                    }
                    result.originalUrl = ioHelper.getAbsoluteUrl(documentActivityDetailsSummary.originalUrl, isPrivate);
                }
                else
                {
                    foreach (var documentPageObject in orderedDocumentPages)
                    {
                        if (documentActivityDetailsSummary.activityType == (int)ActivityTypes.VIDEO)
                        {
                            result.cumulativeFileSize += 0;
                            //AppHelpers.getIoHelper()
                            //    .getBlobSize(
                            //        AppHelpers.getIoHelper()
                            //            .getSharedAccessUrl(documentActivityDetailsSummary.downloadUrl));
                            var mediaservicesConfiguration = DBEntityHelper.getMediaServicesConfiguration(Db);
                            var sharedAccessUrl =
                                AppHelpers.getIoHelper().getMediaServiceUrl(documentPageObject.Page_Url, mediaservicesConfiguration, dbPointer, secure);

                            result.convertedPagesInfo.Add(new ConvertedPageInfo
                            {
                                pageSize = JsonConvert.DeserializeObject<PageSize>(documentPageObject.Page_Size),
                                previewSize = JsonConvert.DeserializeObject<PageSize>(documentPageObject.Preview_Size),
                                pageUrl = sharedAccessUrl[0],
                                thumbnailUrl = sharedAccessUrl[1],
                                previewUrl = AppHelpers.isVideoServiceAsset(documentPageObject.Page_Preview_Url)
                                    ? sharedAccessUrl[0]
                                    : AppHelpers.getIoHelper().getSharedAccessUrl(documentPageObject.Page_Preview_Url)
                            });
                        }
                        else
                        {
                            result.cumulativeFileSize +=
                               ioHelper.getBlobSize(ioHelper.getSharedAccessUrl(documentPageObject.Page_Url));
                            result.cumulativeFileSize +=
                                ioHelper.getBlobSize(
                                        ioHelper.getSharedAccessUrl(documentPageObject.Page_Preview_Url));

                            result.convertedPagesInfo.Add(new ConvertedPageInfo
                            {
                                pageSize = JsonConvert.DeserializeObject<PageSize>(documentPageObject.Page_Size),
                                previewSize = JsonConvert.DeserializeObject<PageSize>(documentPageObject.Preview_Size),
                                pageUrl = ioHelper.getSharedAccessUrl(documentPageObject.Page_Url),
                                previewUrl = ioHelper.getSharedAccessUrl(documentPageObject.Page_Preview_Url)
                            });
                        }
                    }
                    if (!isLearner || result.isDownloadable)
                    {
                        if (documentActivityDetailsSummary.activityType == (int)ActivityTypes.VIDEO)
                        {
                            if (AppHelpers.isVideoServiceAsset(documentActivityDetailsSummary.originalUrl))
                            {
                                result.originalUrl = AppHelpers.getIoHelper().getVideoFromVideoService(documentActivityDetailsSummary.originalUrl, dbPointer, original: true).videoUrl;
                            }
                        }
                        else
                        {
                            result.originalUrl = ioHelper.getSharedAccessUrl(documentActivityDetailsSummary.originalUrl);
                        }
                    }

                }
            }
            return result;
        }

        private void updateLearnerActivityAnalytics(int activityId, DocumentActivityDetails inputDetails, int activityType)
        {
            var learnerActivityAnalytics = (from analytics in Db.Learner_Activity_Analytics
                                            join activitycompletion in Db.Learner_Activity_Completion
                                                on new { analytics.Activity_Id, analytics.User_Id }
                                                equals new { activitycompletion.Activity_Id, activitycompletion.User_Id }
                                                into completionSet
                                            from learnercompletion in completionSet.DefaultIfEmpty()
                                            where analytics.Activity_Id == activityId &&
                                                  analytics.User_Id == userId
                                            select new
                                            {
                                                analytics.Analytics_Id,
                                                analytics.Meta_Data,
                                                completed = learnercompletion != null
                                            }).ToList();

            inputDetails.isComplete = learnerActivityAnalytics.Count != 0 && learnerActivityAnalytics[0].completed;

            if (!inputDetails.isComplete || activityType == (int)ActivityTypes.VIDEO) // If learner has not finished this activity or if its video activity then, supply past analytics to client
            {
                var learnerActivityAnalyticsMetaData = learnerActivityAnalytics
                    .OrderBy(a => a.Analytics_Id)
                    .Select(a => a.Meta_Data)
                    .ToList();
                inputDetails.usageAnalytics = learnerActivityAnalyticsMetaData;
            }
        }

        [HttpGet, Route("api/activity/markComplete/{activityId}/{moduleId}/{skillId}")]
        public async Task<bool> markComplete(int activityId, int moduleId, int skillId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            await DBEntityHelper.markActivityAsComplete(skillId, moduleId, activityId, currUser, Db, accessTokenString);
            return true;
        }

        [HttpPost, Route("api/activity/updateAnalytics")]
        public async Task<bool> updateAnalytics(LearnerActivityAnalytics analytics)
        {
            // In some cases the json body for this request comes as null. This is causing null pointer exception
            if (analytics == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid Input");
            }
            var passwordEncryptedAuthManager = new PasswordEncryptedAuthManager();
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            int activityId = int.TryParse(Request.GetQueryString("activityId"), out int result) ? result : 0;
            decimal? actualTimeSpentInMinutes = null;
          
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var authTokenHeader = Request.Headers.GetValues("authToken");
                var headerValueList = (IList<string>)authTokenHeader ?? authTokenHeader.ToList();
                Dictionary<string, string> customHeader = new Dictionary<string, string>();
                customHeader.Add("authToken", headerValueList.First());
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<bool>(HostedModuleConstants.ACTIVITY_API_URL, HttpContext.Current.Request.Path, Method.Post, analytics, null, customHeader);
                return hostedModuleResponse;
            }
            // Need to remove on the code change of mobile
            if (analytics.analyticsMeta != null && analytics.markComplete != null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid Input");
            }

            if (!string.IsNullOrEmpty(analytics.trackingMetadata))
            {
                var decryptedMetaData = passwordEncryptedAuthManager.GetDecryptText(analytics.trackingMetadata);
                analytics.metaData = decryptedMetaData;
            }

            if (analytics.analyticsMeta != null)
            {
                string authToken = HttpContext.Current.Request.Headers["authToken"];
                string authTokenString = AppHelpers.DecodeFrom64(authToken);

                string analyticsMeta = new PasswordEncryptedAuthManager().GetDecryptText(analytics.analyticsMeta);
                string markComplete = analyticsMeta.Split('+')[0];


                if (authTokenString != markComplete)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid Input");
                }
                else
                {
                    analytics.markComplete = Convert.ToBoolean(markComplete);
                }

            }

            //For new YT activity trackning flow 
            if (activityId > 0 && analytics.analyticsId == 0) {
                analytics.analyticsId = await DBEntityHelper.recordActivityView(activityId, userId, Db, dbPointer);
            }
            var learnerAnalytics = Db.Learner_Activity_Analytics.Find(analytics.analyticsId);
            //Most cases the analytics would be there. For some cases, if the analytics id is not created we may see null pointer exception
            if (learnerAnalytics == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Analytics with id {analytics.analyticsId} not found");
            }

            //calculating actualTimeSpent in Minutes
            if (analytics.actualTimeSpent != null && analytics.actualTimeSpent > 0)
            {
                actualTimeSpentInMinutes = Math.Round((decimal)analytics.actualTimeSpent.Value / 60000, 2);
            }
            else
            {
                //currating old timespent logic; its to be removed later
                var difference = learnerAnalytics.End_Time - learnerAnalytics.Start_Time;
                actualTimeSpentInMinutes = Math.Round((decimal)difference.TotalMinutes, 2);
            }

            learnerAnalytics.End_Time = DateTime.UtcNow;
            learnerAnalytics.Meta_Data = analytics.metaData;
            learnerAnalytics.Is_Accessed_Online = analytics.isAccessedOnline;
            learnerAnalytics.Time_Spent = actualTimeSpentInMinutes;
            Db.SaveChanges();

            var skillData = (from moduleactivity in Db.Module_Activities_Mapping
                             where moduleactivity.Activity_ID.Equals(learnerAnalytics.Activity_Id)
                             select new
                             {
                                 moduleactivity.Modules.Module_ID,
                                 moduleactivity.Modules.Skill_ID,
                                 moduleactivity.Modules.Module_Type,
                                 moduleactivity.Activities.Activity_Type_ID,
                                 moduleactivity.Activities.Activity_Meta_Information
                             }).FirstOrDefault();
            if (skillData == null) // This error will not occur 99%
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid activityId info. No corresponding SkillData found.");
            }
            if (skillData.Activity_Type_ID == (int)ActivityTypes.QUIZ)
            {
                var isQuizAlreadySubmittedOrInprogress = DBEntityHelper.checkIfQuizAlreadyStartedOrSubmittedInOtherlanguage(dbPointer, learnerAnalytics.Activity_Id, userId, new List<int>() { (int)ParticipantAssignmentQuestionStatus.SUBMITTED, (int)ParticipantAssignmentQuestionStatus.INPROGRESS  });
                if(isQuizAlreadySubmittedOrInprogress)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "DIS_Quiz_007", "");
                }
            }

            var isActivityMarkedAsCompleted = false;
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            if (analytics.isXAPI && analytics.markComplete == true)
            {
                analytics.markComplete = LRSHelper.isActivityCompleted(analytics.lrsConfig, currUser, learnerAnalytics.Activity_Id);
            }

            //checking for learner completion in Assignment Activity
            if (skillData.Activity_Type_ID == (int)ActivityTypes.ASSIGNMENT)
            {
                LogHelper.logInfo("Assignment Activity Update analytics: Calling Mark activity as complete ", new { userId = userId, analytics, activityId = learnerAnalytics.Activity_Id }, dbPointer);
            }

            if (analytics.markComplete == true)
            {
                var canMarkActivityCompleted = true;
                if (skillData.Activity_Type_ID == (int)ActivityTypes.QUIZ && !string.IsNullOrEmpty(skillData.Activity_Meta_Information))
                {
                    var activityMetaObject = JsonConvert.DeserializeObject<QuizSettings>(skillData.Activity_Meta_Information);
                    if (activityMetaObject.isPassNeeded)
                    {
                        var isLearnerPassedQuiz = (from quizScore in Db.QuizScore_View where quizScore.ActivityId == learnerAnalytics.Activity_Id && quizScore.UserId == userId && quizScore.Result == "Pass" select quizScore).FirstOrDefault();
                        canMarkActivityCompleted = (isLearnerPassedQuiz != null);
                    }
                }

                if (canMarkActivityCompleted)
                {
                    if (skillData.Activity_Type_ID == (int)ActivityTypes.QUIZ)
                    {
                        LogHelper.logInfo("Quiz Activity Update analytics: Calling Mark activity as complete ", new { userId = userId, analytics, activityId = learnerAnalytics.Activity_Id }, dbPointer);
                    }
                    await DBEntityHelper.markActivityAsComplete(skillData.Skill_ID, skillData.Module_ID, learnerAnalytics.Activity_Id, currUser, Db, accessTokenString);
                    isActivityMarkedAsCompleted = true;
                }
            }
            // Only for incomplete SP modules update the key props in Module_Audiences for this user
            if (!isActivityMarkedAsCompleted && (skillData.Module_Type == (int)ModuleTypes.SELFPACED || skillData.Module_Type == (int)ModuleTypes.CLASSROOM) 
                    && analytics.closingActivity)
            {
                await DBEntityHelper.updateModuleConsumptionDates(Db, learnerAnalytics.Activity_Id, userId, true, dbPointer, isClosingActivity: analytics.closingActivity);
            }

            // TODO: Update User Session Analytics from here, so that it is more current.
            // Can the call to the same be async?
            return true;
        }

        [HttpPost, Route("api/activity/getDocumentAnalyticsByUser")]
        public dynamic getDocumentAnalyticsByUser(DocumentAnalyticsByUserRequest documentAnalyticsByUserRequest)
        {
            return getDocumentActivityAnalyticsByUser(documentAnalyticsByUserRequest);
        }


        private dynamic getDocumentActivityAnalyticsByUser(DocumentAnalyticsByUserRequest documentAnalyticsByUserRequest)
        {
            var activityIds = new List<int> { documentAnalyticsByUserRequest.activityId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, documentAnalyticsByUserRequest.activityId));
            }
            var totalUserCount = 0;
            string sqlQuery = @"GetDocumentAnalyticsByUser";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                List<OrganizationMetaField> orgmeta = DBEntityHelper.getOrganizationalMetaFields(Db, false);
                DynamicParameters queryParameters = new DynamicParameters();
                var activityIdString = string.Join(",", activityIds);
                queryParameters.Add("@activityIds", activityIdString);
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@offset", documentAnalyticsByUserRequest.pagingInfo != null ? ((documentAnalyticsByUserRequest.pagingInfo.pageNumber - 1) * documentAnalyticsByUserRequest.pagingInfo.pageSize) : 0);
                queryParameters.Add("@rowCount", documentAnalyticsByUserRequest.pagingInfo != null ? documentAnalyticsByUserRequest.pagingInfo.pageSize : 0);
                queryParameters.Add("@totalUserCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                var documentAnalytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();

                totalUserCount = queryParameters.Get<int>("@totalUserCount");
                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                {
                    AppHelpers.DecodeEncryptedColumns<object>(documentAnalytics, new List<string> { "userName" });
                }
                documentAnalytics.ForEach(user =>
                {
                    user["viewedOn"] = (DateTime)AppHelpers.getDateInUTCFormatForClient(Convert.ToDateTime(user["endDate"]));
                    user["completedDate"] = user["completedOn"] != null ? AppHelpers.getDateInUTCFormatForClient(Convert.ToDateTime(user["completedOn"])) : null;
                    foreach (var udf in orgmeta)
                    {
                        string[] field = udf.fieldName.ToLower().Split(' ');
                        var clientFieldName = String.Join("_", field);
                        user[clientFieldName] = user[udf.fieldName];
                    }
                });

                return new
                {
                    totalUserCount,
                    documentAnalytics
                };
            }
        }

        [HttpGet, Route("api/activity/getDocumentAnalyticsByPage")]
        public List<DocumentPageAnalytics> getDocumentAnalyticsByPage()
        {
            int activityId = int.TryParse(Request.GetQueryString("activityId"), out activityId) ? activityId : 0;
            var activityIds = new List<int> { activityId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, activityId));
            }
            var groupedAnalyticsRecords = new List<DocumentPageAnalytics>();
            var documentAnalyticsRecords = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetDocumentAnalytics), queries =>
            {
                return _dapperHelper.QueryList<DocumentPageViewDetail>(queries, new { activityIds = string.Join(",", activityIds).Replace("'", ""), userId }, dbPointer);
            });

            if (documentAnalyticsRecords.Any())
            {
                documentAnalyticsRecords.ForEach(analyticsRecord =>
                {

                    if (!groupedAnalyticsRecords.Any(a => a.pageNumber == analyticsRecord.pageIndex && a.activityId == analyticsRecord.activityId))
                    {
                        var viewRecords = documentAnalyticsRecords.Where(a => a.pageIndex == analyticsRecord.pageIndex && a.viewedTime > 0).ToList();
                        var averageViewTime = (viewRecords.Sum(a => a.viewedTime) > 0) ? viewRecords.Sum(a => a.viewedTime) / viewRecords.Select(a => a.userId).Distinct().ToList().Count : 0;
                        groupedAnalyticsRecords.Add(new DocumentPageAnalytics
                        {
                            pageNumber = analyticsRecord.pageIndex,
                            activityId = analyticsRecord.activityId,
                            contentLanguage = analyticsRecord.contentLanguage,
                            viewedUserCount = viewRecords.Select(a => a.userId).Distinct().Count(),
                            avgViewTime = averageViewTime
                        });
                    }
                });
            }
            return groupedAnalyticsRecords;
        }

        private ActivityLearnerAnalyticsDetails getActivityLearnerAnalyticsDetails(List<int> activityIds)
        {
            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var isRestrictedAdmin = currentUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var users = isRestrictedAdmin ? Db.getAdminRestrictedUsers(userId) : Db.Users.AsQueryable();

            var learnerActivityAnalyticsData = (from learnerActivityAnalytics in Db.Learner_Activity_Analytics
                                                join user in users on learnerActivityAnalytics.User_Id equals user.User_Id
                                                where activityIds.Contains(learnerActivityAnalytics.Activity_Id)
                                                select new
                                                {
                                                    userId = learnerActivityAnalytics.Users.User_Id,
                                                    userName = learnerActivityAnalytics.Users.User_Name,
                                                    firstName = learnerActivityAnalytics.Users.First_Name,
                                                    lastName = learnerActivityAnalytics.Users.Last_Name,
                                                    viewerExperienceData = learnerActivityAnalytics.Meta_Data,
                                                    startTime = learnerActivityAnalytics.Start_Time,
                                                    endTime = learnerActivityAnalytics.End_Time,
                                                    userStatus = learnerActivityAnalytics.Users.User_Status
                                                }).ToList();

            var views = learnerActivityAnalyticsData.Count();
            var viewers = learnerActivityAnalyticsData.Select(s => s.userId).Distinct().Count();
            var videoViewAnalytics = learnerActivityAnalyticsData.ToList().Select(s => new ActivityLearnerAnalyticsDocumentDetails()
            {
                userId = s.userId,
                userName = s.userName,
                firstName = s.firstName,
                userStatus = s.userStatus,
                lastName = s.lastName,
                viewerExperienceData = s.viewerExperienceData,
                startDate = s.startTime.ToString("MM/dd/yyyy HH:mm", CultureInfo.InvariantCulture),
                endDate = s.endTime.ToString("MM/dd/yyyy HH:mm", CultureInfo.InvariantCulture)
            }).ToList();

            var activityMaxVolume = (from activityRecord in Db.Activities
                                     where activityIds.Contains(activityRecord.Activity_ID)
                                     select activityRecord.Activity_Volume).Max();

            return new ActivityLearnerAnalyticsDetails()
            {
                viewCount = views,
                uniqueViewerCount = viewers,
                viewerExperienceDetails = videoViewAnalytics,
                activityVolume = (int)activityMaxVolume,
            };
        }

        [HttpGet, Route("api/activity/fetchLearnerActivityAnalytics/{activityId}")]
        public ActivityLearnerAnalyticsDetails fetchLearnerActivityAnalytics(int activityId)
        {
            var activityIds = new List<int> { activityId };
            activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, activityId));
            return getActivityLearnerAnalyticsDetails(activityIds);
        }

        [HttpPost, Route("api/activity/updateActivityOrdering/{moduleId}")]
        public bool updateActivityOrdering(int moduleId, List<ModuleActivity> moduleActivities)
        {
            var activities = Db.Module_Activities_Mapping.Where(s => s.Module_ID == moduleId).ToList();

            foreach (var moduleActivity in moduleActivities)
            {
                var activityMapping = activities.FirstOrDefault(s => s.Activity_ID == moduleActivity.activityId);
                if (activityMapping != null)
                {
                    activityMapping.Activity_Order = moduleActivity.activityOrder;
                }
            }

            Db.SaveChanges();

            return true;
        }

        [HttpPost, Route("api/activity/checkHeadersOfUrl")]
        public string checkHeadersOfUrl(ModuleActivity activityEntity)
        {
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<string>(HostedModuleConstants.ACTIVITY_API_URL, HttpContext.Current.Request.Path, Method.Post, activityEntity);
                return hostedModuleResponse;
            }


            if (!activityEntity.metaInformation.StartsWith("https://", StringComparison.InvariantCultureIgnoreCase) &&
                !activityEntity.metaInformation.StartsWith("http://", StringComparison.InvariantCultureIgnoreCase))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "HTTP_AND_HTTPS_URLS_ALLOWED", "Only http and https urls allowed");
            }
            SecuritySetting securitySetting = AppHelpers.getSecuritySetting(DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, Db));

            var isWeblinkAllowed = securitySetting.isWeblinkAllowedUnderWhitelist(activityEntity.metaInformation);
            if (!isWeblinkAllowed)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "WEBLINK_DOMAIN_NOT_WHITELISTED", "The weblink is not in the allowed list of white-listed domains");
            }

            try
            {
                using (var webClient = new WebClient())
                {
                    webClient.Headers.Add("Accept", "application/json");
                    //webClient.Headers.Add("Accept-Encoding", "gzip, deflate, br");
                    webClient.Headers.Add("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/98.0.4758.80 Safari/537.36 Edg/98.0.1108.43");
                    webClient.Headers.Add("Referer", "https://disprz.disprz.com/");
                    webClient.Headers.Add("origin", "https://disprz.disprz.com");
                    var response = webClient.DownloadString(activityEntity.metaInformation);
                    Debug.WriteLine(webClient.ResponseHeaders.AllKeys.Length);
                    var xframeHeader = webClient.ResponseHeaders.Get("X-Frame-Options");
                    var cspHeader = webClient.ResponseHeaders.Get("Content-Security-Policy");
                    string title =
                        Regex.Match(response, @"\<title\b[^>]*\>\s*(?<Title>[\s\S]*?)\</title\>", RegexOptions.IgnoreCase)
                            .Groups["Title"].Value;
                    object resultObject = new
                    {
                        xframeHeader = xframeHeader,
                        cspHeader = cspHeader,
                        titleValue = title
                    };
                    return JsonConvert.SerializeObject(resultObject);
                }


                /*ServicePointManager.SecurityProtocol = SecurityProtocolType.Ssl3 | SecurityProtocolType.Tls | SecurityProtocolType.Tls11 | SecurityProtocolType.Tls12;
            WebRequest req = WebRequest.Create(activityEntity.metaInformation);
            req.Proxy = null;
            WebResponse resp = req.GetResponse();
            StreamReader sr = new StreamReader(resp.GetResponseStream());
            string result = sr.ReadToEnd().Trim();
            string title =
                Regex.Match(result, @"\<title\b[^>]*\>\s*(?<Title>[\s\S]*?)\</title\>", RegexOptions.IgnoreCase)
                    .Groups["Title"].Value;
            object resultObject = new
            {
                headerValue = resp.Headers.Get("X-Frame-Options"),
                titleValue = title
            };
            return JsonConvert.SerializeObject(resultObject);*/
            }
            catch (Exception)
            {
                object resultObject = new
                {
                    headerValue = "",
                    titleValue = ""
                };
                return JsonConvert.SerializeObject(resultObject);
            }
        }

        [HttpPost, Route("api/activity/saveInteractiveQuestionsForActivity")]
        public QuestionItem saveInteractiveQuestionsForActivity(QuestionItem saveQuestionsRequest)
        {
            try
            {
                Question_Collection questionObject;
                if (saveQuestionsRequest.questionId != 0)
                {
                    questionObject = Db.Question_Collection.Find(saveQuestionsRequest.questionId);
                }
                else
                {
                    questionObject = Db.Question_Collection.Create();
                    questionObject.Question_Context_Id = saveQuestionsRequest.questionContextID;
                    questionObject.Question_Context_Type = saveQuestionsRequest.questionContextType;
                    Db.Question_Collection.Add(questionObject);
                }
                questionObject.Question_Definition = saveQuestionsRequest.questionObject;
                questionObject.Updated_On = DateTime.Now;
                Db.SaveChanges();

                saveQuestionsRequest.questionId = questionObject.Question_Id;
                return saveQuestionsRequest;

            }
            catch (Exception e)
            {
                throw e;
            }

        }

        [HttpGet, Route("api/activity/deleteInteractiveQuestionForActivity/{interactiveQuestionId}")]
        public bool deleteInteractiveQuestionForActivity(int interactiveQuestionId)
        {
            var questionCollection = Db.Question_Collection.Find(interactiveQuestionId);
            if (questionCollection != null)
            {
                var questionResponseCollection = (from userResponse in Db.Question_User_Responses
                                                  where userResponse.Question_Id == interactiveQuestionId
                                                  select userResponse).ToList();
                if (questionResponseCollection != null)
                {
                    Db.Question_User_Responses.RemoveRange(questionResponseCollection);
                }

                Db.Question_Collection.Remove(questionCollection);
                Db.SaveChanges();
            }
            return true;
        }

        /// <summary>
        /// Temporary Method, need to be removed after Disprz update
        /// </summary>
        /// <param name="activityId"></param>
        /// <param name="forceActivityTracking"></param>
        /// <returns></returns>
        [HttpGet, Route("api/activity/getVideoActivityDetails/{activityId}/{forceActivityTracking}")]
        public async Task<VideoActivityDetails> getVideoActivityDetails(int activityId, bool forceActivityTracking)
        {
            return await getVideoActivityDetails(activityId, forceActivityTracking, true);
        }

        [HttpGet, Route("api/activity/getVideoActivityDetails/{activityId}/{forceActivityTracking}/{isLearner}")]

        public async Task<VideoActivityDetails> getVideoActivityDetails(int activityId, bool forceActivityTracking, bool isLearner)
        {
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<VideoActivityDetails>(HostedModuleConstants.ACTIVITY_API_URL, HttpContext.Current.Request.Path);
                return hostedModuleResponse;
            }


            DocumentActivityDetails documentActivityDetails = await getDocumentActivityDetails(activityId, forceActivityTracking, isLearner);
            VideoActivityDetails videoActivityDetails = new VideoActivityDetails(documentActivityDetails);
            var passwordEncryptedAuthManager = new PasswordEncryptedAuthManager();

            if (isLearner)
            {
                var videoActivityViewLog = (from activityViewLog in Db.Activity_View_Log
                                            where activityViewLog.Activity_Id == activityId &&
                                                activityViewLog.User_Id == userId
                                            select activityViewLog).FirstOrDefault();
                var videoViewRestrictionConfig = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.VIDEO_VIEW_RESTRICTION, Db);

                if (videoViewRestrictionConfig != null)
                {
                    if (videoActivityViewLog == null)
                    {
                        VideoActivityViewConfiguration usageRestriction;
                        if (!String.IsNullOrEmpty(documentActivityDetails.activityMetaInformation))
                        {
                            usageRestriction = JsonConvert.DeserializeObject<VideoActivityViewConfiguration>(documentActivityDetails.activityMetaInformation);
                        }
                        else
                        {
                            usageRestriction = JsonConvert.DeserializeObject<VideoActivityViewConfiguration>(
                           videoViewRestrictionConfig.Setting_Value);
                        }
                        videoActivityViewLog = Db.Activity_View_Log.Create();
                        videoActivityViewLog.User_Id = userId;
                        videoActivityViewLog.Updated_On = DateTime.UtcNow;
                        videoActivityViewLog.Allowed_View_Count = usageRestriction != null ? usageRestriction.allowedViewCount : 0;
                        videoActivityViewLog.Activity_Id = activityId;
                        Db.Activity_View_Log.Add(videoActivityViewLog);
                        Db.SaveChanges();
                    }
                    videoActivityDetails.allowedViewCount = videoActivityViewLog.Allowed_View_Count;
                }

                var cumulativeTimeSpent = Db.Learner_Activity_Analytics
                      .Where(x => x.Activity_Id == activityId && x.User_Id == userId)
                      .Select(x => x.Time_Spent)
                      .DefaultIfEmpty(0)
                   .Sum() ?? 0;

                videoActivityDetails.cumulativeTimeSpent = Math.Round((decimal)cumulativeTimeSpent, 2);
            }
            videoActivityDetails.interactiveQuestions = (from interactiveQuestion in Db.Question_Collection
                                                         where interactiveQuestion.Question_Context_Id == activityId &&
                                                               interactiveQuestion.Question_Context_Type == (int)QuestionCollectionContextTypes.INTERACTIVE_VIDEO
                                                         select new QuestionItem()
                                                         {
                                                             questionId = interactiveQuestion.Question_Id,
                                                             questionObject = interactiveQuestion.Question_Definition
                                                         }).ToList();

            var questionIds = videoActivityDetails.interactiveQuestions.Select(q => q.questionId);

            videoActivityDetails.userAnsweredQuestionIds = (from userResponse in Db.Question_User_Responses
                                                            where userResponse.User_Id == userId &&
                                                                  questionIds.Contains(userResponse.Question_Id)
                                                            select userResponse.Question_Id).ToList();

            var usageAnalytics = JsonConvert.SerializeObject(videoActivityDetails.usageAnalytics);
            videoActivityDetails.learnerUsageAnalytics = !string.IsNullOrEmpty(usageAnalytics) ? passwordEncryptedAuthManager.GetEncryptedText(usageAnalytics) : "";

            return videoActivityDetails;
        }


        [HttpPost, Route("api/activity/submitInteractiveVideoResponse")]

        public bool submitInteractiveVideoResponse(InteractiveVideoResponse saveUserResponse)
        {
            try
            {
                var newResponse = Db.Question_User_Responses.Create();
                newResponse.Question_Id = saveUserResponse.questionId;
                newResponse.User_Id = saveUserResponse.userId;
                newResponse.User_Response = saveUserResponse.correctOption;
                newResponse.User_Response_MetaData = saveUserResponse.userResponseMetadata;
                newResponse.Updated_On = DateTime.UtcNow;
                Db.Question_User_Responses.Add(newResponse);
                Db.SaveChanges();

                return true;
            }
            catch (Exception e)
            {
                throw e;
            }
        }

        [HttpGet, Route("api/activity/fetchVideoActivityInteractiveQuestionAnalytics")]
        public InteractiveVideoActivityLearnerAnalyticsDetails fetchVideoActivityInteractiveQuestionAnalytics(int activityId)
        {
            try
            {
                var activityIds = new List<int> { activityId };
                var isMultiLanguageContentEnabled = DBEntityHelper.isMultiLanguageContentEnabled(Db);
                if (isMultiLanguageContentEnabled)
                {
                    activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, activityId));
                }
                ActivityLearnerAnalyticsDetails details = getActivityLearnerAnalyticsDetails(activityIds);

                var interactiveDetails = new InteractiveVideoActivityLearnerAnalyticsDetails(details);
                var interactiveQuestions = (from interactiveQuestion in Db.Question_Collection
                                            where interactiveQuestion.Question_Context_Id == activityId &&
                                                  interactiveQuestion.Question_Context_Type ==
                                                  (int)QuestionCollectionContextTypes.INTERACTIVE_VIDEO
                                            select new QuestionItem()
                                            {
                                                questionId = interactiveQuestion.Question_Id,
                                                questionObject = interactiveQuestion.Question_Definition
                                            }).ToList();

                var interactiveQuestionIds = interactiveQuestions.Select(q => q.questionId).ToList();
                var userResponses = (from questionUserResponse in Db.Question_User_Responses
                                     where interactiveQuestionIds.Contains(questionUserResponse.Question_Id)
                                     select new InteractiveUserResponseData
                                     {
                                         userId = questionUserResponse.User_Id,
                                         questionId = questionUserResponse.Question_Id,
                                         userMetaData = questionUserResponse.User_Response_MetaData
                                     }).ToList();

                var groupByQuestionCollection = userResponses.Select(s => new { id = s.questionId, s.userMetaData, s.userId }).GroupBy(s => s.id);
                var moduleDetail = (from moduleActivityMapping in Db.Module_Activities_Mapping
                                    where moduleActivityMapping.Activity_ID == activityId
                                    select new
                                    {
                                        moduleActivityMapping.Module_ID,
                                        moduleActivityMapping.Modules.Module_Type
                                    }).FirstOrDefault();
                var queryActivityUsers = (from moduleAudiende in Db.Module_Audiences
                                          where moduleAudiende.Module_ID == moduleDetail.Module_ID
                                          select moduleAudiende);

                var completionRecordsCount = (from activityCompletion in Db.Learner_Activity_Completion
                                              where activityIds.Contains(activityCompletion.Activity_Id)
                                              select activityCompletion).Count();

                interactiveDetails.interactiveQuestions = interactiveQuestions;
                interactiveDetails.learnersMetaDataGroupByQuestion = groupByQuestionCollection;
                interactiveDetails.userCount = isMultiLanguageContentEnabled ? completionRecordsCount : queryActivityUsers.Count();
                return interactiveDetails;
            }
            catch (Exception e)
            {
                throw e;
            }
        }

        [HttpGet, Route("api/activity/getVideoActivityAnalyticsByQuestion/{activityId}")]
        public List<Dictionary<string, string>> fetchVideoActivityInteractiveQuestionAnalyticsByQuestion(int activityId)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    string sqlQuery = @"GetVideoActivityInteractiveQuestionAnalytics";

                    using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                    {
                        DynamicParameters queryParameters = new DynamicParameters();
                        queryParameters.Add("@activityId", activityId);

                        return sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                    }
                }
            }
            catch (Exception e)
            {
                throw e;
            }
        }


        [HttpGet, Route("api/activity/getVideoActivityAnalytics/{activityId}")]
        public List<Dictionary<string, string>> getVideoActivityAnalytics(int activityId)
        {
            try
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    string sqlQuery = @"GetVideoAnalyticsDetails";
                    int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 5;
                    int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
                    var sortBy = Request.GetQueryString("sortby", "");
                    var order = Request.GetQueryString("order", "asc");
                    var activityStatus = Request.GetQueryString("activityStatus", "");
                    int timezoneOffsetInMins = int.TryParse(Request.GetQueryString("timeZoneOffsetInMins"), out timezoneOffsetInMins) ? timezoneOffsetInMins : -330;

                    using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                    {
                        DynamicParameters queryParameters = new DynamicParameters();
                        queryParameters.Add("@activityId", activityId);
                        queryParameters.Add("@offset", offset);
                        queryParameters.Add("@fetchCount", limit);
                        queryParameters.Add("@orderBy", sortBy);
                        queryParameters.Add("@orderByType", order);
                        queryParameters.Add("@activityStatus", activityStatus);
                        queryParameters.Add("@timezoneOffsetInMins", timezoneOffsetInMins);
                        queryParameters.Add("@isReport", false);

                        var analytics = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                        if (DBEntityHelper.isUserNameEncoded(dbPointer))
                        {
                            AppHelpers.DecodeEncryptedColumns<string>(analytics, new List<string> { "UserId" });
                        }
                        return analytics;
                    }
                }
            }
            catch (Exception e)
            {
                throw e;
            }
        }

        [HttpGet, Route("api/activity/getVideoActivityCompletionAnalytics/{activityId}/{moduleId}")]
        public dynamic getVideoActivityCompletionAnalytics(int activityId, int moduleId)
        {
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 5;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
            var sortBy = Request.GetQueryString("sortBy", "").Split('_');
            var order = Request.GetQueryString("order", "asc");
            var sortVal = sortBy.Last();
            var query = (from userMapping in Db.Module_Audiences
                         join umd in Db.User_Meta_Data on userMapping.User_Id equals umd.User_Id
                         join omdd in Db.Organisation_Meta_Data_Definitions on umd.Field_Id equals omdd.Field_ID
                         join udf in Db.User_Defined_Fields_List_Master on new { id = umd.Field_Id, value = umd.Field_Value } equals new { id = udf.Field_Id, value = udf.List_Item_Id.ToString() }
                         into udfFields
                         from udflist in udfFields.DefaultIfEmpty()
                         where userMapping.Module_ID == moduleId
                         group new { umd, omdd, udfFields }
                                      by new { userId, userMapping } into userAnalytics
                         select new
                         {
                             userAnalytics.Key.userMapping.User_Id,
                             userAnalytics.Key.userMapping,
                             userDefinedFields = userAnalytics.Select(u => new OrganizationMetaField
                             {
                                 fieldId = u.omdd.Field_ID,
                                 fieldType = u.omdd.Field_Type,
                                 fieldValue = u.omdd.Field_Type.Equals("list", StringComparison.OrdinalIgnoreCase)
                                             ? u.udfFields.FirstOrDefault().List_Item_Value
                                             : u.umd.Field_Value
                             }).ToList(),
                             orderByUDFField = userAnalytics
                                               .Where(u => u.omdd.Field_ID.ToString() == sortVal)
                                               .Select(u =>
                                                   u.omdd.Field_Type.Equals("list", StringComparison.OrdinalIgnoreCase)
                                                       ? u.udfFields.FirstOrDefault().List_Item_Value
                                                       : u.umd.Field_Value
                                               ).FirstOrDefault(),
                             user = userAnalytics.Key.userMapping.Users,
                             moduleType = userAnalytics.Key.userMapping.Modules.Module_Type,
                             audienceMeta = userAnalytics.Key.userMapping.Audience_Metadata,
                             learnerActivityAnalytics = userAnalytics.Key.userMapping.Users.Learner_Activity_Analytics.Where(a => a.Activity_Id == activityId),
                             activityCompletionDetails = userAnalytics.Key.userMapping.Users.Learner_Activity_Completion.Where(a => a.Activity_Id == activityId)
                         });

            var userDefinedFields = (from umd in Db.Organisation_Meta_Data_Definitions
                                     select new OrganizationMetaField
                                     {
                                         fieldId = umd.Field_ID,
                                         fieldName = umd.Field_Name,
                                         fieldType = umd.Field_Type
                                     }).ToList();
            var isAsc = order.Equals("asc", StringComparison.OrdinalIgnoreCase);
            //sort by columns
            switch (sortBy.First().ToLower())
            {
                case "udf":
                    query = isAsc ? query.OrderBy(d => d.orderByUDFField)
                                  : query.OrderByDescending(d => d.orderByUDFField);
                    break;
                case "nameofthestudent":
                    query = isAsc ? query.OrderBy(d => d.userMapping.Users.First_Name)
                                  : query.OrderByDescending(d => d.userMapping.Users.First_Name);
                    break;
                default:
                    query = isAsc ? query.OrderBy(d => d.userMapping.Users.First_Name)
                                  : query.OrderByDescending(d => d.userMapping.Users.First_Name);
                    break;
            }

            var moduleAudienceActivityDetails = query.Skip(offset).Take(limit).ToList();

            var participantList = new List<dynamic>();
            foreach (var student in moduleAudienceActivityDetails)
            {
                var isConfirmed = true;
                if (student.moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(student.audienceMeta);
                    isConfirmed = (audienceMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED);
                }
                if (isConfirmed)
                {
                    participantList.Add(new
                    {
                        participantId = student.user.User_Id,
                        participantDisplayName = student.user.Display_Name,
                        participantUniqueName = student.user.User_Name,
                        detailedAnalytics = student.learnerActivityAnalytics.Select(a => a.Meta_Data).ToList(),
                        lastViewedDate = student.learnerActivityAnalytics.Any() ?
                                AppHelpers.getDateInUTCFormatForClient(student.learnerActivityAnalytics.Max(a => a.Updated_On)) : null,
                        hasCompleted = student.activityCompletionDetails.Any() && student.activityCompletionDetails.First().Is_Complete,
                        completionDate = student.activityCompletionDetails.Any() && student.activityCompletionDetails.First().Is_Complete ?
                    AppHelpers.getDateInUTCFormatForClient(student.activityCompletionDetails.First().Completed_On) : null,
                        userDefinedFields = student.userDefinedFields
                    });
                }
            }


            var activityDetails = (from activityInfo in Db.Activities
                                   where activityInfo.Activity_ID == activityId
                                   select activityInfo).FirstOrDefault();
            var countQuery = (from userMapping in Db.Module_Audiences
                              where userMapping.Module_ID == moduleId
                              select new
                              {
                                  user = userMapping.Users,
                                  moduleType = userMapping.Modules.Module_Type,
                                  audienceMeta = userMapping.Audience_Metadata,
                                  learnerActivityAnalytics = userMapping.Users.Learner_Activity_Analytics.Where(a => a.Activity_Id == activityId),
                                  activityCompletionDetails = userMapping.Users.Learner_Activity_Completion.Where(a => a.Activity_Id == activityId)
                              });
            var totalCount = countQuery.Count();
            return new
            {
                totalCount,
                allParticipant = participantList,
                activityInfo = "",
                pageInfo = new { limit, offset },
                activityVolume = activityDetails.Activity_Volume,
                userDefinedFields
            };
        }

        private List<User> getUsersForActivity(int activityId)
        {
            var users = new List<User>();
            var moduleActivityUsers = (from moduleActivityMapping in Db.Module_Activities_Mapping
                                       where moduleActivityMapping.Activity_ID == activityId
                                       select new
                                       {
                                           moduleActivityMapping.Module_ID,
                                           moduleActivityMapping.Modules,
                                           moduleActivityMapping.Modules.Module_Audiences,
                                           users = moduleActivityMapping.Modules.Module_Audiences.Select(audience => new User
                                           {
                                               UserId = audience.Users.User_Id,
                                               FirstName = audience.Users.First_Name,
                                               LastName = audience.Users.Last_Name,
                                           }).ToList()
                                       }).FirstOrDefault();

            if (moduleActivityUsers != null && moduleActivityUsers.users.Any())
            {
                if (moduleActivityUsers.Modules.Module_Type == (int)ModuleTypes.CLASSROOM)
                {
                    foreach (var audience in moduleActivityUsers.Module_Audiences)
                    {
                        var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(audience.Audience_Metadata);
                        if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED)
                        {
                            var user = moduleActivityUsers.users.Where(a => a.UserId == audience.User_Id).FirstOrDefault();
                            users.Add(user);
                        }
                    }
                }
                else
                {
                    users.AddRange(moduleActivityUsers.users);
                }
            }

            return users;
        }

        [HttpGet, Route("api/activity/cloneActivity/{activityId}")]
        public int cloneActivity(int activityId)
        {
            return DBEntityHelper.cloneActivity(Db, activityId, userId, dbPointer, out _, out _);

            //TODO : need to uncomment once we found way to use same connection for both dapper and EF 
            //using (var transaction = Db.Database.BeginTransaction())
            //{
            //    try
            //    {
            //        int toActivity = DBEntityHelper.cloneActivity(Db, activityId, userId, dbPointer, out _, out _);
            //        transaction.Commit();
            //        return toActivity;
            //    }
            //    catch (Exception ex)
            //    {
            //        transaction.Rollback();
            //        LogHelper.logError($"error in cloning the activity with activityID - {activityId}", ex, null, dbPointer);
            //        throw;
            //    }

            //}
        }

        [HttpGet, Route("api/activity/getScormReport/{activityId}")]
        public ScormReportResponse GetScormReport(int activityId)
        {
            bool hasLearnerAnalytics = (from learnerActivityAnalytics in Db.Learner_Activity_Analytics
                                        where learnerActivityAnalytics.Activity_Id == activityId && learnerActivityAnalytics.Meta_Data != "" && learnerActivityAnalytics.Meta_Data.StartsWith("{\"cmi")
                                        select learnerActivityAnalytics.Activity_Id).Any();

            bool isOldScorm = (from learnerActivityAnalytics in Db.Learner_Activity_Analytics
                               where learnerActivityAnalytics.Activity_Id == activityId && learnerActivityAnalytics.Meta_Data.StartsWith("{\"cmi.core.")
                               select learnerActivityAnalytics.Activity_Id).Take(1).Any();

            if (hasLearnerAnalytics)
            {
                if (isOldScorm)
                {
                    ScormReportResponse response = GetReportByOldScorm(activityId);
                    return response;
                }
                else
                {
                    ScormReportResponse response = GetReportByUserNewScorm(activityId);
                    return response;
                }
            }
            return null;
        }

        public ScormReportResponse GetReportByUserNewScorm(int activityId)
        {
            var analyticsData = (from moduleAudience in Db.Module_Audiences
                                 join modules in Db.Modules on moduleAudience.Module_ID equals modules.Module_ID
                                 join users in Db.Users on moduleAudience.User_Id equals users.User_Id
                                 join moduleActivityMapping in Db.Module_Activities_Mapping on modules.Module_ID equals moduleActivityMapping.Module_ID
                                 join activities in Db.Activities on moduleActivityMapping.Activity_ID equals activities.Activity_ID
                                 join learnerActivityAnalytics in Db.Learner_Activity_Analytics on new { a = activities.Activity_ID, users.User_Id } equals new
                                 {
                                     a = learnerActivityAnalytics.Activity_Id,
                                     learnerActivityAnalytics.User_Id
                                 }
                                 join learnerActivityCompletion in Db.Learner_Activity_Completion on new { a = activities.Activity_ID, users.User_Id } equals new
                                 {
                                     a = learnerActivityCompletion.Activity_Id,
                                     learnerActivityCompletion.User_Id
                                 } into learnerActivityCompletionLeftJoin
                                 from learnerActivityCompletionData in learnerActivityCompletionLeftJoin.DefaultIfEmpty()
                                 where activities.Activity_ID == activityId && learnerActivityAnalytics.Meta_Data != "" && learnerActivityAnalytics.Meta_Data.StartsWith("{\"cmi")
                                 select new ScormRawData
                                 {
                                     userId = users.User_Id,
                                     userName = users.User_Name,
                                     firstName = users.First_Name,
                                     lastName = users.Last_Name,
                                     metaDataJson = learnerActivityAnalytics.Meta_Data,
                                     startDate = learnerActivityAnalytics.Start_Time,
                                     endDate = learnerActivityAnalytics.End_Time,
                                     completionDate = learnerActivityCompletionData != null ? learnerActivityCompletionData.Completed_On : null
                                 }).ToList();

            //var scormType = (from data in analyticsData
            //                 where data.metaData)

            var questionIds = (from data in analyticsData
                               where data.metaData != null
                               let interactions = data.metaData.interactions
                               from interaction in interactions
                               select interaction.id).Distinct().OrderBy(obj => obj).ToList();

            var reportByUser = GetReportByUser(analyticsData, questionIds);

            var reportByQuestions = GetReportByQuestions(analyticsData, questionIds);

            var reportByQuestionsDrill = GetReportByQuestionsDrill(analyticsData, questionIds);

            var response = new ScormReportResponse
            {
                scormDetailsByUser = reportByUser,
                scormDetailsByQuestion = reportByQuestions,
                scormQuestionsDrillDown = reportByQuestionsDrill
            };

            return response;
        }
        private List<ScormDetailsByUser> GetReportByUser(List<ScormRawData> analyticsData, List<string> questionIds)
        {
            var reportByUser = (from data in analyticsData
                                where data.metaData != null
                                group data by data.userId into grp
                                let g = grp.OrderBy(obj => obj.startDate)
                                let lastMetaData = (from orderedGroupData in g.ToList()
                                                    select orderedGroupData.metaData).Last()
                                select new ScormDetailsByUser
                                {
                                    userId = grp.Key,
                                    userName = g.First().userName,
                                    firstName = g.First().firstName,
                                    lastName = g.First().lastName,
                                    startDate = g.Select(obj => obj.startDate).Min(),
                                    endDate = g.First().completionDate != null ? g.First().completionDate.Value : g.Select(obj => obj.endDate).Max(),
                                    correctCount = (from questionId in questionIds
                                                    from groupData in g.ToList()
                                                    let interactions = groupData.metaData.interactions
                                                    from interaction in interactions
                                                    where interaction.id == questionId
                                                    && interaction.result == "correct"
                                                    select questionId).Distinct().Count(),
                                    isCompleted = (from groupData in g.ToList()
                                                   where groupData.metaData.completion_status.ToLower() == "completed" || groupData.metaData.completion_status.ToLower() == "passed"
                                                   select true
                                                 ).Any(),
                                    minScore = lastMetaData.minScore,
                                    maxScore = lastMetaData.maxScore,
                                    rawScore = lastMetaData.rawScore
                                }
                        ).ToList();
            int questionCount = questionIds.Count();
            reportByUser = reportByUser.Select(obj => { obj.quizResult = obj.correctCount.ToString() + "/" + questionCount.ToString(); return obj; }).ToList();

            return reportByUser;
        }
        private List<ScormDetailsByQuestion> GetReportByQuestions(List<ScormRawData> analyticsData, List<string> questionIds)
        {
            int counter = 1;
            var reportByQuestions = (from questionId in questionIds
                                     select new ScormDetailsByQuestion
                                     {
                                         Question = "Question " + counter++.ToString(),
                                         QuestionId = questionId,
                                         numberOfUsersAnswered = (from data in analyticsData
                                                                  where data.metaData != null
                                                                  group data by data.userId into grp
                                                                  let g = grp.OrderBy(obj => obj.startDate)
                                                                  from groupData in g.ToList()
                                                                  let interactions = groupData.metaData.interactions
                                                                  from interaction in interactions
                                                                  where interaction.id == questionId
                                                                  select groupData.userId).Distinct().Count(),
                                         numberAnsweredFirst = (from data in analyticsData
                                                                where data.metaData != null
                                                                group data by data.userId into grp
                                                                let g = grp.OrderBy(obj => obj.startDate)
                                                                let firstResponse = g.ToList().Last()
                                                                let interactions = firstResponse.metaData.interactions
                                                                from interaction in interactions
                                                                where interaction.id == questionId
                                                                && interaction.result == "correct"
                                                                select firstResponse.userId).Distinct().Count(),
                                         numberNotAnsweredOnFirst = (from data in analyticsData
                                                                     where data.metaData != null
                                                                     group data by data.userId into grp
                                                                     let g = grp.OrderBy(obj => obj.startDate)
                                                                     from groupData in g.Reverse().Skip(1).ToList()
                                                                     let interactions = groupData.metaData.interactions
                                                                     from interaction in interactions
                                                                     where interaction.id == questionId
                                                                     && interaction.result == "correct"
                                                                     select groupData.userId).Distinct().Count()
                                     }).ToList();
            return reportByQuestions;
        }

        private List<ScormQuestionsDrillDown> GetReportByQuestionsDrill(List<ScormRawData> analyticsData, List<string> questionIds)
        {
            int counterDrill = 1;
            var reportByQuestionsDrill = (from questionId in questionIds
                                          select new ScormQuestionsDrillDown
                                          {
                                              Question = "Question " + counterDrill++.ToString(),
                                              QuestionId = questionId,
                                              userDetail = (from data in analyticsData
                                                            where data.metaData != null
                                                            group data by data.userId into grp
                                                            let g = grp.OrderBy(obj => obj.startDate)
                                                            select new ScormUserDetailForQuestion
                                                            {
                                                                userId = grp.Key,
                                                                userName = g.First().userName,
                                                                firstName = g.First().firstName,
                                                                lastName = g.First().lastName,
                                                                attempts = (from groupData in g.ToList()
                                                                            let interactions = groupData.metaData.interactions
                                                                            from interaction in interactions
                                                                            where interaction.id == questionId
                                                                            select questionId).Count(),
                                                                result = (from groupData in g.ToList()
                                                                          let interactions = groupData.metaData.interactions
                                                                          from interaction in interactions
                                                                          where interaction.id == questionId
                                                                          && interaction.result == "correct"
                                                                          select "correct").FirstOrDefault() != null ? "Correct" :
                                                                          (from groupData in g.ToList()
                                                                           let interactions = groupData.metaData.interactions
                                                                           from interaction in interactions
                                                                           where interaction.id == questionId
                                                                            && interaction.result != "correct"
                                                                           select "correct").FirstOrDefault() != null ? "Wrong"
                                                                           : "N/A"
                                                            }).ToList()
                                          }).ToList();

            return reportByQuestionsDrill;
        }
        public ScormReportResponse GetReportByOldScorm(int activityId)
        {
            var analyticsData = (from moduleAudience in Db.Module_Audiences
                                 join modules in Db.Modules on moduleAudience.Module_ID equals modules.Module_ID
                                 join users in Db.Users on moduleAudience.User_Id equals users.User_Id
                                 join moduleActivityMapping in Db.Module_Activities_Mapping on modules.Module_ID equals moduleActivityMapping.Module_ID
                                 join activities in Db.Activities on moduleActivityMapping.Activity_ID equals activities.Activity_ID
                                 join learnerActivityAnalytics in Db.Learner_Activity_Analytics on new { a = activities.Activity_ID, users.User_Id } equals new
                                 {
                                     a = learnerActivityAnalytics.Activity_Id,
                                     learnerActivityAnalytics.User_Id
                                 }
                                 where activities.Activity_ID == activityId && learnerActivityAnalytics.Meta_Data != "" && learnerActivityAnalytics.Meta_Data.StartsWith("{\"cmi")
                                 select new ScormRawDataOld
                                 {
                                     userId = users.User_Id,
                                     userName = users.User_Name,
                                     firstName = users.First_Name,
                                     lastName = users.Last_Name,
                                     metaDataJson = learnerActivityAnalytics.Meta_Data,
                                     startDate = learnerActivityAnalytics.Start_Time,
                                     endDate = learnerActivityAnalytics.End_Time
                                 }).ToList();

            var questionIds = (from data in analyticsData
                               where data.metaData != null
                               from metaData in data.metaData
                               where metaData.Key.Contains("cmi.interactions") && metaData.Key.Contains(".id") && !metaData.Key.Contains(".objectives")
                               select metaData.Value).Distinct().OrderBy(obj => obj).ToList();


            var reportByUser = GetReportByUserOld(analyticsData, questionIds);

            var reportByQuestions = GetReportByQuestionsOld(analyticsData, questionIds);

            var reportByQuestionsDrill = GetReportByQuestionsDrillOld(analyticsData, questionIds);

            var response = new ScormReportResponse
            {
                scormDetailsByUser = reportByUser,
                scormDetailsByQuestion = reportByQuestions,
                scormQuestionsDrillDown = reportByQuestionsDrill
            };

            return response;
        }

        private List<ScormDetailsByUser> GetReportByUserOld(List<ScormRawDataOld> analyticsData, List<string> questionIds)
        {
            var reportByUser = (from data in analyticsData
                                where data.metaData != null
                                group data by data.userId into grp
                                let g = grp.OrderBy(obj => obj.startDate)
                                select new ScormDetailsByUser
                                {
                                    userId = grp.Key,
                                    userName = g.First().userName,
                                    firstName = g.First().firstName,
                                    lastName = g.First().lastName,
                                    startDate = g.Select(obj => obj.startDate).Min(),
                                    endDate = g.Select(obj => obj.endDate).Max(),
                                    correctCount = (from questionId in questionIds
                                                    from data in g.ToList()
                                                    from metaData in data.metaData
                                                    where metaData.Key.Contains("cmi.interactions") && metaData.Key.Contains(".id")
                                                    && !metaData.Key.Contains(".objectives") && metaData.Value == questionId
                                                    && data.metaData["cmi.interactions." + metaData.Key.Split('.').ToList()[2] + ".result"] == "correct"
                                                    select questionId).Distinct().Count(),
                                    isCompleted = (from data in g.ToList()
                                                   from metaData in data.metaData
                                                   where metaData.Key == "cmi.core.lesson_status" && metaData.Value.ToLower() == "completed" || metaData.Key == "cmi.core.lesson_status" && metaData.Value.ToLower() == "passed"
                                                   select true
                                                 ).Any()
                                }
                          ).ToList();

            int questionCount = questionIds.Count();
            reportByUser = reportByUser.Select(obj => { obj.quizResult = obj.correctCount.ToString() + "/" + questionCount.ToString(); return obj; }).ToList();
            return reportByUser;
        }

        private List<ScormDetailsByQuestion> GetReportByQuestionsOld(List<ScormRawDataOld> analyticsData, List<string> questionIds)
        {
            int counter = 1;
            var reportByQuestions = (from questionId in questionIds
                                     select new ScormDetailsByQuestion
                                     {
                                         Question = "Question " + counter++.ToString(),
                                         QuestionId = questionId,
                                         numberOfUsersAnswered = (from data in analyticsData
                                                                  where data.metaData != null
                                                                  group data by data.userId into grp
                                                                  let g = grp.OrderBy(obj => obj.startDate)
                                                                  from groupData in g.ToList()
                                                                  from metaData in groupData.metaData
                                                                  where metaData.Value == questionId
                                                                  select groupData.userId).Distinct().Count(),
                                         numberAnsweredFirst = (from data in analyticsData
                                                                where data.metaData != null
                                                                group data by data.userId into grp
                                                                let g = grp.OrderBy(obj => obj.startDate)
                                                                let firstResponse = g.ToList().Last()
                                                                from metaData in firstResponse.metaData
                                                                where metaData.Value == questionId
                                                                && firstResponse.metaData["cmi.interactions." + metaData.Key.Split('.').ToList()[2] + ".result"] == "correct"
                                                                select firstResponse.userId).Distinct().Count(),
                                         numberNotAnsweredOnFirst = (from data in analyticsData
                                                                     where data.metaData != null
                                                                     group data by data.userId into grp
                                                                     let g = grp.OrderBy(obj => obj.startDate)
                                                                     from groupData in g.Reverse().Skip(1).ToList()
                                                                     from metaData in groupData.metaData
                                                                     where metaData.Value == questionId
                                                                     && groupData.metaData["cmi.interactions." + metaData.Key.Split('.').ToList()[2] + ".result"] == "correct"
                                                                     select groupData.userId).Distinct().Count()
                                     }).ToList();

            return reportByQuestions;
        }

        private List<ScormQuestionsDrillDown> GetReportByQuestionsDrillOld(List<ScormRawDataOld> analyticsData, List<string> questionIds)
        {
            int counterDrill = 1;
            var reportByQuestionsDrill = (from questionId in questionIds
                                          select new ScormQuestionsDrillDown
                                          {
                                              Question = "Question " + counterDrill++.ToString(),
                                              QuestionId = questionId,
                                              userDetail = (from data in analyticsData
                                                            where data.metaData != null
                                                            group data by data.userId into grp
                                                            let g = grp.OrderBy(obj => obj.startDate)
                                                            select new ScormUserDetailForQuestion
                                                            {
                                                                userId = grp.Key,
                                                                userName = g.First().userName,
                                                                firstName = g.First().firstName,
                                                                lastName = g.First().lastName,
                                                                attempts = (from groupData in g.ToList()
                                                                            from metaData in groupData.metaData
                                                                            where metaData.Value == questionId
                                                                            select questionId).Count(),
                                                                result = (from groupData in g.ToList()
                                                                          from metaData in groupData.metaData
                                                                          where metaData.Value == questionId
                                                                          && groupData.metaData["cmi.interactions." + metaData.Key.Split('.').ToList()[2] + ".result"] == "correct"
                                                                          select "correct").FirstOrDefault() != null ? "Correct" :
                                                                          (from groupData in g.ToList()
                                                                           from metaData in groupData.metaData
                                                                           where metaData.Value == questionId
                                                                           && groupData.metaData["cmi.interactions." + metaData.Key.Split('.').ToList()[2] + ".result"] != "correct"
                                                                           select "correct").FirstOrDefault() != null ? "Wrong"
                                                                           : "N/A"
                                                            }).ToList()
                                          }).ToList();

            return reportByQuestionsDrill;
        }


        [IsUserAllowedtoViewActivity]
        [HttpGet, Route("api/activity/downloadActivity/{activityId}")]
        public dynamic downloadActivity(int activityId)
        {
            int userContext = (int)UserContexts.LEARNER;
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            var userContextStr = Request.GetQueryString("userContext");
            List<int> allowedUserContexts = new List<int>() { (int)UserContexts.LEARNER, (int)UserContexts.SKILLMASTER };
            if (int.TryParse(userContextStr, out int parsedUserContext))
            {
                userContext = parsedUserContext;
            }
            if (!allowedUserContexts.Contains(userContext))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Invalid Login");
            }
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<dynamic>(HostedModuleConstants.ACTIVITY_API_URL, $"{HttpContext.Current.Request.Path}");
                return hostedModuleResponse;
            }
            ModuleActivityInfoWithUserContext activityInfo = DBModuleEntityHelper.getActivityInfo(Db, activityId, userId, userContext);
            DBEntityHelper.saveDownloadLog(Db, new UserResourceDownloadLogEntity
            {
                userId = userId,
                downloadContextId = activityId,
                downloadContextType = activityInfo.activityTypeId == (int)ActivityTypes.DIGITALWHITEBOARD ?
                    (int)DownloadContextTypes.DOCUMENT : (int)DownloadContextTypes.VIDEO
            });

            // Get the document URL
            var fileUrl = activityInfo.sharedAccessUrl;
            var sharedAccessUrl = AppHelpers.getIoHelper().getSharedAccessUrl(fileUrl);
            if (AppHelpers.isVideoServiceAsset(fileUrl))
            {
                sharedAccessUrl = AppHelpers.getIoHelper().getVideoFromVideoService(fileUrl, dbPointer, 900, true, true).videoUrl;
            }
            return new { sharedAccessUrl = sharedAccessUrl };

        }

        [IsFileDownloadable]
        [HttpGet, Route("api/fileattachment/downloadAttachment/{attachmentId}")]
        public HttpResponseMessage downloadFileAttachment(int attachmentId, bool isSkyDive = false)
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);

            var attachmentRecord = DBEntityHelper.GetAttachmentDetails(attachmentId, isSkyDive, dbPointer);

            if (attachmentRecord == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No Document_Activity exists with Activity Id: {attachmentId}");
            }

            DBEntityHelper.saveDownloadLog(Db, new UserResourceDownloadLogEntity
            {
                userId = userId,
                downloadContextId = attachmentRecord.downloadContextId,
                downloadContextType = (int)DownloadContextTypes.ASSIGNMENT
            });

            // Get the document URL
            var fileUrl = attachmentRecord.originalFileUrl;

            //Downlaod file as stream and set as response content
            response.Content = new StreamContent(AppHelpers.getIoHelper().getFileAsStream(fileUrl, dbPointer));

            // Extract the filename to se on the header
            var fileName = fileUrl.Substring(fileUrl.LastIndexOf("/", StringComparison.Ordinal) + 1);
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };

            return response;
        }

        [HttpGet, Route("api/activity/getScormDetailsForActivity")]
        public dynamic GetScormDetailsForActivity(int activityId)
        {
            var moduleId = Request.GetQueryString("moduleId");
            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                var hostedModulesHelper = new MOOCPartnerActionsManager(moduleId, dbPointer, userId, accessTokenString);
                var hostedModuleResponse = hostedModulesHelper.checkAndDelegateRequest<dynamic>(HostedModuleConstants.ACTIVITY_API_URL, $"{HttpContext.Current.Request.Path}?activityId={activityId}");
                return hostedModuleResponse;
            }

            int scormUserCount = (from learnerActivityAnalytics in Db.Learner_Activity_Analytics
                                  where learnerActivityAnalytics.Activity_Id == activityId && learnerActivityAnalytics.Meta_Data != "" && learnerActivityAnalytics.Meta_Data.StartsWith("{\"cmi")
                                  select learnerActivityAnalytics.User_Id).Distinct().Count();

            bool isOldScorm = (from learnerActivityAnalytics in Db.Learner_Activity_Analytics
                               where learnerActivityAnalytics.Activity_Id == activityId && learnerActivityAnalytics.Meta_Data.StartsWith("{\"cmi.core.")
                               select learnerActivityAnalytics.Activity_Id).Any();

            return new
            {
                scormUserCount = scormUserCount,
                isOldScorm = isOldScorm
            };
        }


        [HttpGet, Route("api/activity/getScormReportByUserForActivity")]
        public dynamic GetScormReportByUserForActivity([FromUri(Name = "")] ScromAnalyticsByUserQueryParams request)
        {
            var activityIds = new List<int> { request.activityId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, request.activityId));
            }
            string sqlQuery = @"GetScormReportByUser";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                string udfFilterJson = DBEntityHelper.getUdfFilterJson(request.fieldId, request.fieldValue);
                queryParameters.Add("@activityIds", JsonConvert.SerializeObject(activityIds));
                queryParameters.Add("@offSet", request.offset > 0 ? (object)request.offset : null);
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@fetchCount", request.limit > 0 ? (object)request.limit : null);
                queryParameters.Add("@orderBy", !string.IsNullOrEmpty(request.sortBy) ? (object)request.sortBy : null);
                queryParameters.Add("@orderType", !string.IsNullOrEmpty(request.order) ? (object)request.order : null);
                queryParameters.Add("@isReport", request.isReport);
                queryParameters.Add("@userName", !string.IsNullOrEmpty(request.userName) ? (object)request.userName : null);
                queryParameters.Add("@firstName", !string.IsNullOrEmpty(request.firstName) ? (object)request.firstName : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@lastName", !string.IsNullOrEmpty(request.lastName) ? (object)request.lastName : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@email", !string.IsNullOrEmpty(request.email) ? (object)request.email : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@userNameEncrypted", !string.IsNullOrEmpty(request.userName) ? (object)request.userName : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@emailEncrypted", !string.IsNullOrEmpty(request.email) ? (object)request.email : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@udfFilterJson", !string.IsNullOrEmpty(udfFilterJson) ? (object)udfFilterJson : null);
                queryParameters.Add("@searchText", !string.IsNullOrEmpty(request.searchText) ? (object)request.searchText : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@searchTextEncrypted", !string.IsNullOrEmpty(request.searchText) ? (object)request.searchText : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@userStatus", request.userStatus != null ? (object)request.userStatus : null);
                queryParameters.Add("@batchIdsJson", request.batchId != null ? (object)JsonConvert.SerializeObject(request.batchId.Split(',').Select(a=> int.Parse(a)).ToList()) : null);
                queryParameters.Add("@completionStatus", request.completionStatus != null ? (object)request.completionStatus : null);
                queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);

                var scormDetailsByUserList = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();
                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                {
                    AppHelpers.DecodeEncryptedColumns<object>(scormDetailsByUserList, new List<string> { "userName" });
                }
                int? totalUserCount = queryParameters.Get<int?>("@totalCount");

                return new
                {
                    pageInfo = new { request.limit, request.offset, totalUserCount },
                    data = scormDetailsByUserList
                };
            }
        }

        [HttpGet, Route("api/activity/getScormReportByQuestions")]
        public List<ScormDetailsByQuestion> GetScormReportByQuestions([FromUri(Name = "")] ScromAnalyticsByUserQueryParams request)
        {
            var activityIds = new List<int> { request.activityId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, request.activityId));
            }
            string sqlQuery = @"GetScormReportByQuestions";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                string udfFilterJson = DBEntityHelper.getUdfFilterJson(request.fieldId, request.fieldValue);

                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@userName", !string.IsNullOrEmpty(request.userName) ? (object)request.userName : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@firstName", !string.IsNullOrEmpty(request.firstName) ? (object)request.firstName : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@lastName", !string.IsNullOrEmpty(request.lastName) ? (object)request.lastName : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@email", !string.IsNullOrEmpty(request.email) ? (object)request.email : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@userNameEncrypted", !string.IsNullOrEmpty(request.userName) ? (object)request.userName : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@emailEncrypted", !string.IsNullOrEmpty(request.email) ? (object)request.email : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@udfFilterJson", !string.IsNullOrEmpty(udfFilterJson) ? (object)udfFilterJson : null);
                queryParameters.Add("@userStatus", request.userStatus != null ? (object)request.userStatus : null);
                queryParameters.Add("@batchIdsJson", request.batchId != null ? (object)JsonConvert.SerializeObject(request.batchId.Split(',').Select(a => int.Parse(a)).ToList()) : null);
                queryParameters.Add("@activityIds", JsonConvert.SerializeObject(activityIds));
                var reportByQuestions = sqlConnection.Query<ScormDetailsByQuestion>(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).ToList();

                return reportByQuestions;
            }
        }

        [HttpGet, Route("api/activity/getScormReportByQuestionsByUser")]
        public List<ScormQuestionsDrillDown> GetScormReportByQuestionsByUser(int activityId)
        {
            string sqlQuery = @"GetScormReportByQuestionsByUser @activityId,@adminUserId";

            SqlParameter activityIdParameter = new SqlParameter("@activityId", activityId);
            SqlParameter adminUserIdParameter = new SqlParameter("@adminUserId", userId);

            object[] parameters = new object[] { activityIdParameter, adminUserIdParameter };
            Db.Database.CommandTimeout = 180;
            var reportByQuestions = Db.Database.SqlQuery<ScormQuestionsDrillDown>(sqlQuery, parameters).ToList();

            foreach (var reportByQuestion in reportByQuestions)
            {
                reportByQuestion.userDetail = JsonConvert.DeserializeObject<List<ScormUserDetailForQuestion>>(reportByQuestion.userDetailJson);
            }

            return reportByQuestions;
        }

        [HttpPost, Route("api/activity/downloadScormReportByUserForActivity")]
        public HttpResponseMessage DownloadScormReportByUserForActivity(ScormExportRequest request)
        {
            string ipAddress = AppHelpers.GetClientIp(HttpContext.Current.Request);
            if (!AppHelpers.canDownloaadFromIPAddress(Db, ipAddress))
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Download is not allowed from IP {ipAddress}", prohibitedIpAccess = true }), Encoding.UTF8, "application/json")
                });
            }
            var activityIds = new List<int> { request.activityId };
            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                activityIds.AddRange(DBEntityHelper.getSameGroupActivityIds(dbPointer, request.activityId));
            }
            string sqlQuery = @"GetScormReportByUser";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@activityIds", string.Join(",", activityIds));
                queryParameters.Add("@offset", null);
                queryParameters.Add("@fetchCount", null);
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@fieldId", null);
                queryParameters.Add("@fieldValue", null);
                queryParameters.Add("@userFilter", null);
                queryParameters.Add("@orderBy", null);
                queryParameters.Add("@orderByType", null);
                queryParameters.Add("@isReport", true);
                queryParameters.Add("@getTotalUserCount", false);
                queryParameters.Add("@totalUserCount", dbType: DbType.Int32, direction: ParameterDirection.Output);

                var scormDetailsByUserList = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(request.timezoneOffsetInMins);
                if (scormDetailsByUserList != null && scormDetailsByUserList.Count > 0)
                {
                    foreach (var scormDetailsByUser in scormDetailsByUserList)
                    {
                        scormDetailsByUser["Start Date"] = formatTimeToLocalTimeZone(scormDetailsByUser["Start Date"]);
                        scormDetailsByUser["End Date"] = formatTimeToLocalTimeZone(scormDetailsByUser["End Date"]);
                        if (request.contentLanguages.Any())
                        {
                            var activityLanguage = request.contentLanguages.Where(a => a.lang == scormDetailsByUser["Language"]).FirstOrDefault();
                            if (activityLanguage != null)
                            {
                                scormDetailsByUser["Language"] = activityLanguage.display;
                            }
                        }
                    }
                    var exportRequest = new ExportToExcelRequest();
                    exportRequest.data = scormDetailsByUserList;
                    exportRequest.workSheetName = "Scorm Report By User";
                    exportRequest.summary = new Dictionary<string, string>();
                    return AppHelpers.GenerateExcel(exportRequest);
                }
                else
                {
                    HttpResponseMessage response =
                            new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent("No Records Found") };

                    return response;
                }
            }
        }

        [HttpPost, Route("api/activity/video/upload/token")]
        public VideoUploadMeta GetTokenForVideoUpload(VideoUploadMeta videoMeta)
        {
            return VideoServiceHelper.GetTokenForVideoUpload(videoMeta.fileName, dbPointer);
        }

        [HttpPost, Route("api/activity/video/upload/complete")]
        public VideoUploadFileInfo CompleteVideoUpload(VideoUploadFileInfo videoUploadFileInfo)
        {
            var videoFileInfo = VideoServiceHelper.CompleteFileUpload(videoUploadFileInfo, dbPointer);
            FileOperationsContext context = FileOperationsContext.getContext(videoUploadFileInfo.contextId, (ContextTypes)videoUploadFileInfo.contextType, Db, userId, 0);
            if (context == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Context not found for Id {videoUploadFileInfo.contextId}");
            }

            context.clearEarlierActivities(Db, videoUploadFileInfo.attachmentId);
            var fileIdentifier = AppHelpers.getVideoAssetIdFromVideoId(videoFileInfo.videoId,dbPointer);
            var attachmentId = videoUploadFileInfo.attachmentId;
            attachmentId = context.insertOriginalFileDetails(
                Db,
                videoUploadFileInfo.contextId,
                userId,
                Path.GetExtension(videoFileInfo.fileName),
                fileIdentifier,
                videoUploadFileInfo.attachmentId
            );
            context.createDocumentPage(Db, videoUploadFileInfo.contextId, fileIdentifier, "{}", attachmentId);

            Db.SaveChanges();

            return new VideoUploadFileInfo
            {
                attachmentId = videoUploadFileInfo.attachmentId,
                contextId = videoUploadFileInfo.contextId,
                contextType = videoUploadFileInfo.contextType,
                videoUrl = videoFileInfo.videoUrl,
                fileName = videoFileInfo.fileName
            };
        }

        [HttpGet, Route("api/activity/getYouTubeVideoMetaData/{activityId}/{videoId}")]
        public String GetYouTubeAPIKey(int activityId, string videoId)
        {
            if (!AccessHelper.isUserSkillMasterforModule(activityId, userId, dbPointer))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "User is not allowed to access the YouTubeAPIKey");
            }
            var webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json"
                },
                Encoding = Encoding.UTF8
            };
            var youtubeAPIKey = CustomConfigurationProvider.AppSettings("YouTubeAPIKey");
            var GoogleAPIURLForYouTube = CustomConfigurationProvider.AppSettings("GoogleAPIURLForYouTube") + $"?part=snippet,contentDetails&id={videoId}&key={youtubeAPIKey}";
            string response = webClient.DownloadString(GoogleAPIURLForYouTube);
            return response;
        }

        [HttpPost, Route("api/activity/markActivityCompletionForUsers/{activityId}")]
        public bool markActivityCompletionForUsers(int activityId, List<int> userIds)
        {
            DBEntityHelper.markActivityCompletionForUsers(Db, activityId, userIds, dbPointer, accessTokenString);
            return true;
        }

    }
}
