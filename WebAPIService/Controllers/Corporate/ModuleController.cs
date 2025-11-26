using Amazon;
using Amazon.SimpleEmail;
using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Extensions;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Models;
using DisprzLibrary;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;
using RestSharp;
using System;
using System.Collections.Generic;
using System.Data;
using System.Data.Entity;
using System.Data.SqlClient;
using System.Dynamic;
using System.Globalization;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using System.Web.Http.Description;
using System.Web.Routing;
using Unity;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Authorization.Skill;
using WebApiService.AppClasses.Authorization.User;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Helpers.DateHelpers;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using WebApiService.AppClasses.Helpers.mooc;
using WebApiService.AppClasses.Notification;
using WebApiService.AppClasses.Notification.emailtemplatehandlers;
using WebApiService.AppClasses.Observables;
using WebApiService.AppClasses.SMS;
using WebApiService.AppClasses.WhatsApp;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.Corporate.Calendar;
using WebApiService.DTOs.Corporate.Versioning;
using WebApiService.DTOs.FileAttachment;
using WebApiService.DTOs.K12;
using WebApiService.DTOs.LearnerWallet;
using WebApiService.DTOs.LearntronIntegration;
using WebApiService.DTOs.LiveAPI;
using WebApiService.DTOs.MyJourney;
using WebApiService.DTOs.Notification;
using WebApiService.DTOs.OrganisationalAnalytics;
using WebApiService.DTOs.SMS;
using WebApiService.DTOs.SSO;
using WebApiService.DTOs.WebHook;
using WebApiService.Errors;
using WebApiService.Models;
using WebApiService.Models.UserSession;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using ClientEntitlements = DisprzCommonLibrary.Models.ClientEntitlements;
using EmailTypePreference = DisprzCommonLibrary.Models.EmailTypePreference;
using NativeApps = DisprzCommonLibrary.Models.NativeApps;
using WebApiService.AppClasses.Helpers.TypeHandler;
using WebApiServiceExtensions = DisprzCommonLibrary.Extensions.EncodingExtensions;
using DisprzEventCore.Utils;
using System.Configuration;
using DisprzEventCore.Enums;
using WebApiService.AppClasses.Constants;
using WebApiService.DTOs.Activity;
using Newtonsoft.Json.Linq;

namespace WebApiService.Controllers.Corporate
{
    [ApiExplorerSettings(IgnoreApi = true)]
    [SkilltronAuthFilter]
    public class ModuleController : AppApiController
    {
        readonly IDapperHelper _dapperHelper;
        readonly ISqlFileHelper _sqlFileHelper;
        public ModuleController(IDapperHelper dapperHelper, ISqlFileHelper sqlFileHelper)
        {
            _dapperHelper = dapperHelper;
            _sqlFileHelper = sqlFileHelper;
        }
        [HttpPost, Route("api/module/createLiveModule")]
        public SkillModuleRequest createLiveModule(SkillModuleRequest moduleEntity)
        {
            DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, moduleEntity.learnerIds, moduleEntity.skillId, accessTokenString);
            var presenterId = moduleEntity.fetchPresenterId();
            var skillInfo = (from s in Db.Skills
                             where s.Skill_ID == moduleEntity.skillId
                             select new
                             {
                                 skill = s,
                                 skillUserRecordsOfPresenter = s.Skill_Users_Mapping.Where(a => a.User_Id == presenterId).ToList()
                             }).FirstOrDefault();

            if (skillInfo == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Skill with skillId {moduleEntity.skillId} does not exist.");
            }

            var skill = skillInfo.skill;
            moduleEntity.lessonId = 0; //First create the module with lesson id as zero and later update with either the lesson id or API Live Session Id

            moduleEntity.moduleId = DBEntityHelper.createModule(moduleEntity, Db, userId);
            moduleEntity.discoverabilityData.moduleId = moduleEntity.moduleId;
            DBModuleEntityHelper.saveDiscoverabilitySettings(Db, moduleEntity.discoverabilityData);

            if (moduleEntity.learnerIds == null) // moduleEntity.learnerIds comes as null, when nothing is sent from client-side
            {
                moduleEntity.learnerIds = new List<int>();
            }

            // Check for presenter and record a flag if needed
            var learnerPresenterEncountered = false;

            if (presenterId != 0 && userId != presenterId) // If this module is created by me and someone else is presenter
            {
                var isPresenterUnderSkillAsLearner = checkIfPresenterHasOnlyLearnerRole(skillInfo.skillUserRecordsOfPresenter, presenterId);
                // If so, add his id to moduleEntity.learnerIds, if it does not already have it, so that he can get
                // added as a Module_Audience, with below code flow
                if (isPresenterUnderSkillAsLearner && !moduleEntity.learnerIds.Contains(presenterId))
                {
                    moduleEntity.learnerIds.Add(presenterId);
                    learnerPresenterEncountered = true;
                }

            }
            var module = Db.Modules.Find(moduleEntity.moduleId);
            if (string.IsNullOrEmpty(moduleEntity.description))
                moduleEntity.description = module.Module_Description;
            var learnersToInvite = new LiveModuleLearnerDetails();
            // Map learners to this new module
            if (moduleEntity.learnerIds.Count > 0)
            {
                learnersToInvite = DBEntityHelper.updateLearnerMappingUnderModule(Db, new LiveModuleLearners
                {
                    skillId = moduleEntity.skillId,
                    moduleId = moduleEntity.moduleId,
                    learnerIds = moduleEntity.learnerIds,
                    moduleEnrollmentType = (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT,
                    dbPointer = dbPointer
                }, DateTime.UtcNow, moduleEntity.fetchLiveModuleDate() ?? DateTime.UtcNow, true); // DateTime.UtcNow is just a fallback

                // Remove presenter from learnersToInvite, if needed, since he need not be notified
                if (learnerPresenterEncountered && learnersToInvite.newUsers.Contains(presenterId))
                {
                    learnersToInvite.newUsers = learnersToInvite.newUsers.Where(l => l != presenterId).ToList();
                }

                // In-App Notification for live module scheduled.
                var metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(moduleEntity.metaInformation);
                DateTime scheduledDate = metaInfoObject.scheduledDate.ToUniversalTime();

                var ioHelper = AppHelpers.getIoHelper();
                var imageUrl = (!string.IsNullOrEmpty(module.Module_Image_URL)) ? ioHelper.getAbsoluteUrl(module.Module_Image_URL, false) : ioHelper.getAbsoluteUrl(skill.Skill_Image_URL, false);

                var eventData = new LiveModuleScheduledEventData()
                {
                    moduleName = moduleEntity.name,
                    skillName = skill.Skill_Name,
                    skillImageUrl = skill.Skill_Image_URL,
                    scheduledDate = scheduledDate,
                    programId = skill.Program_Id
                };
                eventData.PrepareAndInsertNotifications<LiveModuleScheduledEventData>(learnersToInvite.newUsers,
                    moduleEntity.moduleId, dbPointer, accessTokenString);
            }

            // Create the Live_Module_Configuration for the new Live Module
            var accessConfigForLiveModuleRequest = new LiveModuleAccessConfiguration
            {
                liveModuleId = moduleEntity.moduleId,
                availabilityStatus = (int)AvailabilityStatus.ANYTIME,
                accessibilityStatus = moduleEntity.isReplayAccessible
                    ? (int)AccessibilityStatus.ALL_LEARNERS
                    : (int)AccessibilityStatus.NOT_ACCESSIBLE,
                isModuleVisibleToNewLearners = moduleEntity.isModuleVisibleToNewLearners
            };
            saveLiveModuleAccessConfiguration(accessConfigForLiveModuleRequest);

            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            if (module != null)
            {
                var metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(moduleEntity.metaInformation);
                DateTime scheduledDate = metaInfoObject.scheduledDate.ToUniversalTime();
                var presenterUser = Db.Users.Find(presenterId);
                var liveSession = LiveMicroServiceHelper.createLiveSession(new LiveClassCreationRequest
                {
                    className = moduleEntity.name,
                    // ReSharper disable once PossibleNullReferenceException
                    userName = presenterUser.User_Name,
                    userPreferredLanguage = presenterUser.User_Preferred_Language,
                    displayName = $"{presenterUser.First_Name} {presenterUser.Last_Name}",
                    dbPointer = dbPointer,
                    scheduledDate = scheduledDate,
                    durationinMinutes = metaInfoObject.sessionDuration,
                    isAVRequired = true,
                    surveyTemplateId = this.getSurveyTemplateId(dbPointer),
                    logoIdentifier = moduleEntity.logoIdentifier
                }, accessTokenString);
                module.Module_LessonId = liveSession.sessionId;
                metaInfoObject.guestUrl = liveSession.guestUrl;
                metaInfoObject.scheduledDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(scheduledDate);
                module.Module_Metadata = JsonConvert.SerializeObject(metaInfoObject);
                moduleEntity.metaInformation = module.Module_Metadata;
                Db.SaveChanges();
                moduleEntity.lessonId = module.Module_LessonId;

                if (learnersToInvite.newUsers != null)
                {
                    var participants = (from dbParticipants in Db.Module_Audiences
                                        where dbParticipants.Module_ID == moduleEntity.moduleId
                                        && learnersToInvite.newUsers.Contains(dbParticipants.User_Id)
                                        select new LiveSessionParticipant
                                        {
                                            participantDisplayName = dbParticipants.Users.Display_Name,
                                            participantEmail = dbParticipants.Users.Email,
                                            userId = dbParticipants.User_Id,
                                            participantUniqueName = dbParticipants.Users.User_Name

                                        }).ToList();
                    if (participants.Count > 0)
                    {
                        DBEntityHelper.addParticipantsAndSendInvitesToLiveSessionInThread(participants, liveSession.sessionId,
                            dbPointer, learnersToInvite.newUsers.ToArray(), moduleEntity, (int)EmailTemplateTypes.LEARNER_LIVE_SESSION_INVITE, currUser, accessTokenString);
                    }
                }


            }
            if (presenterId != 0)
            {
                DBEntityHelper.sendLiveModuleInvitesInThread(new List<int> { presenterId }.ToArray(), moduleEntity, (int)EmailTemplateTypes.PRESENTER_LIVE_SESSION_INVITE, dbPointer, currUser, accessTokenString);
            }

            var moderators = moduleEntity.fetchModeratorsIds();

            if (moderators.Count() > 0)
            {
                string emptyString = "";
                var moderatorList = (from users in Db.Users
                                     where moderators.Contains(users.User_Id)
                                     select new LiveSessionParticipant
                                     {
                                         participantDisplayName = users.Display_Name,
                                         participantUniqueName = users.User_Name,
                                         userId = users.User_Id,
                                         participantEmail = !String.IsNullOrEmpty(users.Email) ? users.Email : emptyString
                                     }).ToList();
                LiveMicroServiceHelper.addModeratorstoSession(moderatorList, module.Module_ID, dbPointer, accessTokenString);

                DBEntityHelper.sendLiveModuleInvitesInThread(moderators.ToArray(), moduleEntity, (int)EmailTemplateTypes.MODERATOR_LIVE_SESSION_INVITE, dbPointer, currUser, accessTokenString);
            }

            IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleCreate(dbPointer, moduleEntity.moduleId));

            return moduleEntity;
        }


        public bool checkIfPresenterHasOnlyLearnerRole(List<Skill_Users_Mapping> skillUserMappings, int presenterId)
        {
            var isPresenterUnderSkillAsLearner = false;
            //Check the presenter has skill master role in the skill
            var isPresenterUnderSkillAsSkillMaster = skillUserMappings.Any(
                skillUser => skillUser.User_Id == presenterId &&
                             skillUser.User_Context_Id == (int)SkillEngagementTypes.SKILLMASTER);

            //if not check the role and add them to audience
            if (!isPresenterUnderSkillAsSkillMaster)
            {
                // check if presenter is a learner under this skill
                isPresenterUnderSkillAsLearner = skillUserMappings.Any(
                skillUser => skillUser.User_Id == presenterId &&
                             skillUser.User_Context_Id == (int)SkillEngagementTypes.LEARNER);
            }
            return isPresenterUnderSkillAsLearner;
        }

        [HttpGet, Route("api/module/getMissedModulesDetail")]
        public List<LearnerDetailedModuleInfo> getMissedModulesDetail()
        {
            var isContentRetirementEnabled = AppHelpers.IsContentRetirementEnabled(Db);
            var modulesList = new List<LearnerDetailedModuleInfo>();

            DateTime fromDate;
            DateTime toDate;
            DateTime? fromTimePeriod = DateTime.TryParse(Request.GetQueryString("fromTimePeriod"), out fromDate) ? (DateTime?)fromDate : null;
            DateTime? toTimePeriod = DateTime.TryParse(Request.GetQueryString("toTimePeriod"), out toDate) ? (DateTime?)toDate : null;
            bool isTimePeriodFilterApplied = fromTimePeriod.HasValue && toTimePeriod.HasValue;

            var allInCompleteModules = (from moduleAudience in Db.Module_Audiences.Include("Modules")
                                        where moduleAudience.User_Id == userId && !moduleAudience.Is_Complete &&
                                        (!isTimePeriodFilterApplied ||
                                        (moduleAudience.Published_On > fromTimePeriod &&
                                        moduleAudience.Published_On < toTimePeriod)) &&
                                        (((moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.SELFPACED) ||
                                         ((moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED) && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                                         (moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE) ||
                                         (isContentRetirementEnabled && moduleAudience.Modules.Module_Type == (int)ModuleTypes.MOOC)))
                                        select new
                                        {
                                            moduleAudience,
                                            moduleInfo = moduleAudience.Modules,
                                            skillInfo = moduleAudience.Modules.Skills,
                                            modulePrerequisites = moduleAudience.Modules.Module_Prerequisites,
                                            metaInformation = moduleAudience.Modules.Module_Metadata,
                                            activities = moduleAudience.Modules.Module_Activities_Mapping.Select(a => new ModuleActivity
                                            {
                                                activityId = a.Activities.Activity_ID,
                                                activityType = a.Activities.Activity_Type_ID,
                                                volume = a.Activities.Activity_Volume ?? 0,
                                                isMandatory = a.Activities.Is_Mandatory
                                            }),
                                            liveModuleConfiguration = moduleAudience.Modules.Live_Module_Configuration
                                        }).ToList();
            var liveModuleCompletionThresholdValue = DBEntityHelper.getLiveModuleCompletionThreshold(Db);
            var classroomModuleIds = allInCompleteModules.Where(a => a.moduleInfo.Module_Type == (int)ModuleTypes.CLASSROOM).Select(a => a.moduleInfo.Module_ID).ToList();

            var classroomBatches = new List<ModuleBatch>();
            var isAllSessionAttendanceImportant = false;
            if (classroomModuleIds.Any())
            {
                classroomBatches = (from batch in Db.Module_Batches
                                    where classroomModuleIds.Contains(batch.Module_Id)
                                    select new ModuleBatch
                                    {
                                        batchId = batch.Batch_Id,
                                        batchName = batch.Batch_Name,
                                        batchStartDate = batch.Batch_Start_Date,
                                        batchEndDate = batch.Batch_End_Date,
                                        batchStatus = batch.Batch_Status,
                                        batchMetaData = batch.Batch_MetaData,
                                        iltBatchSessions = batch.Batch_Sessions.Select(a => new ILTBatchSession
                                        {
                                            moduleSessionRecordId = a.Module_SessionRecord_Id
                                        }).ToList()
                                    }).ToList();

                var moduleConfiguration = AppHelpers.getPlatformModuleConfiguration(Db);
                if (moduleConfiguration != null)
                {
                    isAllSessionAttendanceImportant = moduleConfiguration.ClassroomModuleConfig.ConsiderAllSessionAttendanceForBatchCompletion;
                }
            }
            var isMissedModulesFilteredInToDo = AppHelpers.excludeMissedModules(Db);
            foreach (var module in allInCompleteModules)
            {
                var canIncludeModule = false;
                var canAccess = true;
                ModuleBatch batchDetail = null;

                switch (module.moduleInfo.Module_Type)
                {
                    case (int)ModuleTypes.SELFPACED:
                        if (isContentRetirementEnabled && Convert.ToBoolean(module.moduleInfo.Is_Retired) && module.moduleInfo.Removed_On != null && (DateTime.UtcNow - (DateTime)module.moduleInfo.Removed_On).TotalDays > 0)
                        {
                            canIncludeModule = true;
                            canAccess = false;
                        }
                        else if (isMissedModulesFilteredInToDo) // New setting which filtering out past due dated modules in To-Do. So we are including those in missed module
                        {
                            canIncludeModule = module.moduleAudience.Completion_Due_Date < DateTime.UtcNow ;
                        }
                        else if (!String.IsNullOrEmpty(module.metaInformation))
                        {
                            var moduleMetaData = JsonConvert.DeserializeObject<ClassRoomMetaData>(module.metaInformation);
                            if (moduleMetaData != null && moduleMetaData.isDueLockNeeded && (DateTime.UtcNow - (DateTime)module.moduleAudience.Completion_Due_Date).TotalMinutes > 0)
                            {
                                canIncludeModule = true;
                            }
                        }
                        if (module.moduleInfo.Module_Type == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(module.moduleInfo.Module_Metadata))
                        {
                            var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(module.metaInformation);
                            canAccess = (!moduleMeta.isDueLockNeeded || (moduleMeta.isDueLockNeeded && DateTime.UtcNow < module.moduleAudience.Completion_Due_Date));
                        }
                        break;
                    case (int)ModuleTypes.MOOC:
                        if (isContentRetirementEnabled && Convert.ToBoolean(module.moduleInfo.Is_Retired) && module.moduleInfo.Removed_On != null && (DateTime.UtcNow - (DateTime)module.moduleInfo.Removed_On).TotalDays > 0)
                        {
                            canIncludeModule = true;
                            canAccess = false;
                        }
                        break;
                    case (int)ModuleTypes.LIVE:
                        if (!String.IsNullOrEmpty(module.metaInformation))
                        {
                            try
                            {
                                var liveModuleMetaData = JsonConvert.DeserializeObject<ModuleMetaData>(module.metaInformation);
                                if (liveModuleMetaData.isExternalProvider())
                                {
                                    canIncludeModule = module.moduleInfo.Module_State == (int)ModuleStates.PUBLISHED && module.moduleAudience.Completion_Percentage < liveModuleCompletionThresholdValue;
                                }
                                else
                                {
                                    canIncludeModule = (module.moduleInfo.Module_State == (int)ModuleStates.PUBLISHED && !liveModuleMetaData.recordSession && module.moduleAudience.Completion_Percentage < liveModuleCompletionThresholdValue); // Removed Draft state modules as per DIS-8224
                                }
                            }
                            catch (Exception ex)
                            {
                                canIncludeModule = false;
                            }
                        }
                        break;
                    case (int)ModuleTypes.CLASSROOM:
                        if (!String.IsNullOrEmpty(module.metaInformation))
                        {
                            var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(module.moduleAudience.Audience_Metadata);

                            batchDetail = (from batch in classroomBatches
                                           where batch.batchId == audienceMeta.batchId
                                           select batch).FirstOrDefault();
                            var moduleAudienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(module.moduleAudience.Audience_Metadata);
                            if (batchDetail != null && batchDetail.batchStatus == (int)ModuleStates.COMPLETED && audienceMeta.participantMode != (int)AudienceEnrollmentMode.WAITING)
                            {
                                var isUserMarkedAsPresent = false;
                                var participationLog = JsonConvert.DeserializeObject<ParticipantLogRequest>(module.moduleAudience.Participation_Log);
                                if (participationLog.sessionParticipationLog.Any())
                                {
                                    var currentBatchSessionIds = batchDetail.iltBatchSessions.Select(a => a.moduleSessionRecordId).ToList();
                                    var currentBatchSessionLogs = participationLog.sessionParticipationLog.Where(log => currentBatchSessionIds.Contains(log.sessionId)).ToList();

                                    isUserMarkedAsPresent = participationLog.isLearnerPresentInSessions(participationLog.sessionParticipationLog, isAllSessionAttendanceImportant);
                                }
                                else if (participationLog.attendance == 0)
                                {
                                    isUserMarkedAsPresent = true;
                                }
                                if (!isUserMarkedAsPresent)
                                {
                                    canIncludeModule = true;
                                }
                            }
                        }
                        break;
                }

                var modulePublishedOn = module.moduleAudience.Published_On; // For SP, MOOC and ILT take this date when it was assigned to learner
                if (module.moduleInfo.Module_Type == (int)ModuleTypes.LIVE && module.moduleInfo.Module_Publish_Date != null)
                {
                    modulePublishedOn = (DateTime)module.moduleInfo.Module_Publish_Date; // When the live session happened
                }

                if (canIncludeModule)
                {
                    var learnerRecord = new LearnerDetailedModuleInfo
                    {
                        moduleId = module.moduleInfo.Module_ID,
                        enrollmentType = module.moduleAudience.Enrollment_Type,
                        skillId = module.moduleInfo.Skill_ID,
                        name = module.moduleInfo.Module_Name,
                        description = module.moduleInfo.Module_Description,
                        skillName = module.skillInfo.Skill_Name,
                        activityCount = module.moduleInfo.Module_Activity_Count,
                        batchInfo = batchDetail,
                        moduleType = module.moduleInfo.Module_Type,
                        metaInformation = module.metaInformation,
                        lessonId = module.moduleInfo.Module_LessonId,
                        isAccessible = canAccess,
                        estimatedTime = module.moduleInfo.Module_Est_Time,
                        audienceMeta = module.moduleAudience.Audience_Metadata,
                        participationLog = module.moduleAudience.Participation_Log,
                        moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(module.moduleInfo.Module_Image_URL, false),
                        isComplete = module.moduleAudience.Is_Complete,
                        state = module.moduleInfo.Module_State,
                        moduleDueDate = AppHelpers.getDateInUTCFormatForClient(module.moduleAudience.Completion_Due_Date),
                        publishDate = modulePublishedOn,
                        completionPercentage = module.moduleAudience.Completion_Percentage,
                        isRetired = module.moduleInfo.Is_Retired,
                        removedOn = module.moduleInfo.Removed_On
                    };
                    modulesList.Add(learnerRecord);
                }

            }
            var ioHelper = AppHelpers.getIoHelper();
            var moduleOverridePoints = DBModuleEntityHelper.getLeaderBoardOverRideRecordsForModules(dbPointer, modulesList.Select(a => a.moduleId).ToList());
            modulesList.ForEach(result =>
            {
                result.moduleImageUrl = ioHelper.getAbsoluteUrl(result.moduleImageUrl, false);
                var skillModule = new SkillModule { moduleType = result.moduleType };
                var modulePointOverride = moduleOverridePoints.Where(a => a.entityId == result.moduleId && a.eventName == skillModule.getLeaderboardEventNameByType()).FirstOrDefault();
                if (modulePointOverride != null)
                {
                    result.moduleLeaderboardPoints = modulePointOverride;
                }
            });

            return modulesList;
        }

        [HttpGet, Route("api/module/getCompletedModulesDetail")]
        public async Task<List<LearnerDetailedModuleInfo>> getCompletedModulesDetail()
        {
            bool getCompletedModules = bool.TryParse(Request.GetQueryString("getCompletedModules"), out getCompletedModules) ? getCompletedModules : true;
            int programId = int.TryParse(Request.GetQueryString("programId"), out programId) ? programId : 0;
            int programCategoryId = int.TryParse(Request.GetQueryString("programCategoryId"), out programCategoryId) ? programCategoryId : 0;
            int skillId = int.TryParse(Request.GetQueryString("skillId"), out skillId) ? skillId : 0;
            int moduleType = int.TryParse(Request.GetQueryString("moduleType"), out moduleType) ? moduleType : 0;
            string moduleTagName = Request.GetQueryString("moduleTagName");
            bool isVersionEnabled = AppHelpers.IsVersionEnabled(dbPointer);

            DateTime fromDate;
            DateTime toDate;
            DateTime? fromTimePeriod = DateTime.TryParse(Request.GetQueryString("fromTimePeriod"), out fromDate) ? (DateTime?)fromDate : null;
            DateTime? toTimePeriod = DateTime.TryParse(Request.GetQueryString("toTimePeriod"), out toDate) ? (DateTime?)toDate : null;
            bool isTimePeriodFilterApplied = fromTimePeriod.HasValue && toTimePeriod.HasValue;

            /*var ioHelper = AppHelpers.getIoHelper();
            // Main query to get all modules and Learners under this skill
            // this query is optimised by using inclulde of entity framework to prefetch needed information.
            var modulesAndUsers = Db.Skills.Include("Skill_Users_Mapping")
                                      .FirstOrDefault(s => s.Skill_ID.Equals(skillId));*/
            var allSkillModulesQuery = (from moduleAudience in Db.Module_Audiences
                                        where moduleAudience.User_Id == userId
                                         && (!isTimePeriodFilterApplied
                                         || (getCompletedModules
                                          ? (moduleAudience.Is_Complete && moduleAudience.Completed_On >= fromTimePeriod && moduleAudience.Completed_On <= toTimePeriod)
                                          : (moduleAudience.Published_On >= fromTimePeriod && moduleAudience.Published_On <= toTimePeriod))
                                          ) && (!getCompletedModules || moduleAudience.Is_Complete)
                                        select new
                                        {
                                            moduleAudience,
                                            moduleInfo = moduleAudience.Modules,
                                            skillInfo = moduleAudience.Modules.Skills,
                                            modulePrerequisites = moduleAudience.Modules.Module_Prerequisites,
                                            metaInformation = moduleAudience.Modules.Module_Metadata,
                                            activities = moduleAudience.Modules.Module_Activities_Mapping.Select(a => new ModuleActivity
                                            {
                                                activityId = a.Activities.Activity_ID,
                                                activityType = a.Activities.Activity_Type_ID,
                                                volume = a.Activities.Activity_Volume ?? 0
                                            }),
                                            liveModuleConfiguration = moduleAudience.Modules.Live_Module_Configuration
                                        });

            if (skillId > 0)
            {
                allSkillModulesQuery = allSkillModulesQuery.Where(module => module.moduleInfo.Skill_ID == skillId);
            }
            if (programId > 0)
            {
                allSkillModulesQuery = allSkillModulesQuery.Where(module => module.skillInfo.Program_Id == programId);
            }
            if (programCategoryId > 0)
            {
                allSkillModulesQuery = (from m in allSkillModulesQuery
                                        join p in Db.Programs on m.skillInfo.Program_Id equals p.Program_Id
                                        where p.Program_Category_Id == programCategoryId
                                        select m);
            }
            if (moduleType > 0)
            {
                allSkillModulesQuery = allSkillModulesQuery.Where(module => module.moduleInfo.Module_Type == moduleType);
            }
            if (!String.IsNullOrEmpty(moduleTagName))
            {
                allSkillModulesQuery = (from m in allSkillModulesQuery
                                        join moduleTag in Db.Module_Tag_Mapping on m.moduleInfo.Module_ID equals moduleTag.Module_Id
                                        join tag in Db.Module_Tags on moduleTag.Tag_Id equals tag.Tag_Id
                                        where tag.Tag_Name == moduleTagName
                                        select m);
            }

            var allSkillModules = allSkillModulesQuery.ToList();
            var isLiveModulesAvailable = allSkillModules.Where(module => module.moduleInfo.Module_Type == (int)ModuleTypes.LIVE).Any();
            var isClassRoomModulesAvailable = allSkillModules.Where(module => module.moduleInfo.Module_Type == (int)ModuleTypes.CLASSROOM).Any();
            var modulesList = new List<LearnerDetailedModuleInfo>();
            LiveClassConfig liveClassConfig = null;
            if (isLiveModulesAvailable)
            {
                liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
            }
            var moduleIds = allSkillModules.Select(a => a.moduleInfo.Module_ID).ToList();
            var moduleBatches = new List<ModuleBatch>();
            var classroomModuleBatchesWithOnlyDraftStatus = new List<ClassroomModulesWithBatchStatus>();
            if (isClassRoomModulesAvailable)
            {
                classroomModuleBatchesWithOnlyDraftStatus = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetClassroomBatchStatus), queries =>
                {
                    return _dapperHelper.QueryList<ClassroomModulesWithBatchStatus>(queries, new { userId }, dbPointer).Where(a => !a.hasPublishedBatch).ToList();
                });

                allSkillModules = allSkillModules.Where(module => !classroomModuleBatchesWithOnlyDraftStatus.Any(draftBatch => draftBatch.moduleId == module.moduleInfo.Module_ID)).ToList();

                moduleBatches = (from batch in Db.Module_Batches
                                 where moduleIds.Contains(batch.Module_Id)
                                 select new ModuleBatch
                                 {
                                     batchId = batch.Batch_Id,
                                     batchName = batch.Batch_Name,
                                     batchStartDate = batch.Batch_Start_Date,
                                     batchEndDate = batch.Batch_End_Date,
                                     batchStatus = batch.Batch_Status,
                                     batchMetaData = batch.Batch_MetaData
                                 }).ToList();
            }

            List<int> allPreRequisiteModuleIds = new List<int>();
            allSkillModules.ForEach(skm =>
            {
                allPreRequisiteModuleIds.AddRange(skm.modulePrerequisites.GetProperties(m => m.Prerequesite_Module_Id));
            });
            var completedPreRequisites = new List<ModuleAudience>();
            if (allPreRequisiteModuleIds.Any())
            {
                completedPreRequisites.AddRange(_sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetCompletedModules), queries =>
                {
                    return _dapperHelper.QueryList<ModuleAudience>(queries, new { moduleIds = JsonConvert.SerializeObject(allPreRequisiteModuleIds), userId }, dbPointer);
                }));

                if (isVersionEnabled)
                {
                    var preRequisiteModuleDetails = await DBModuleEntityHelper.GetPrerequisiteModuleDetails(allPreRequisiteModuleIds, userId, dbPointer);

                    allPreRequisiteModuleIds.ForEach(async preReqModulId =>
                    {
                        var moduleAudience = preRequisiteModuleDetails.Where(a => a.moduleId == preReqModulId).FirstOrDefault();
                        int parentModuleId = moduleAudience.parentModuleId;
                        bool isAnyPreRequisiteVersionsCompleted = await DBModuleEntityHelper.IsAnyModuleVersionCompleted(parentModuleId, userId, dbPointer);


                        if (isAnyPreRequisiteVersionsCompleted)
                        {
                            var preReqModule = new ModuleAudience
                            {
                                isCompleted = moduleAudience.isComplete,
                                moduleId = moduleAudience.moduleId
                            };
                            completedPreRequisites.Add(preReqModule);
                        }
                    });
                }

            }
            Dictionary<int?, List<AssociatedSkillInfo>> disprzSkillToSkillInfo = new Dictionary<int?, List<AssociatedSkillInfo>>();
            var isMultiSkilltaggingEnabled = AppHelpers.IsMultiSkillTaggingEnabled(Db);
            if (isMultiSkilltaggingEnabled)
            {
                // Grouping all skill id column by module id to avoid data fetch within the forloop for performance 
                var allSkillIds = allSkillModules.Where(i => IsValidJson(i.moduleInfo.All_Skill_Ids)).Select(j => JsonConvert.DeserializeObject<List<int?>>(j.moduleInfo.All_Skill_Ids)).SelectMany(k => k);
                if (allSkillIds.Any())
                {
                    disprzSkillToSkillInfo = Db.Skills.Where(s => allSkillIds.Contains(s.Disprz_Skill_Id)).AsEnumerable().GroupBy(y => y.Disprz_Skill_Id)
                    .ToDictionary(d => d.Key, d => d.Select(k=> new AssociatedSkillInfo
                    {
                        SkillId = k.Skill_ID,
                        SkillName = k.Skill_Name
                    }).ToList());
                }
            }
            foreach (var module in allSkillModules)
            {
                // Ignore SelfPaced modules that are in DRAFT state and REOPENED state
                var isSelfPacedModule = module.moduleInfo.Module_Type == (int)ModuleTypes.SELFPACED;
                var isClassRoomModule = module.moduleInfo.Module_Type == (int)ModuleTypes.CLASSROOM;
                var isMoocModule = module.moduleInfo.Module_Type == (int)ModuleTypes.MOOC;
                var moduleStatus = module.moduleInfo.Module_State;
                var isLiveModule = module.moduleInfo.Module_Type == (int)ModuleTypes.LIVE;
                if (isSelfPacedModule && moduleStatus != (int)ModuleStates.PUBLISHED && moduleStatus != (int)ModuleStates.REPUBLISHED)
                {
                    continue;
                }
                var preRequisiteModuleIds = module.modulePrerequisites.GetProperties(m => m.Prerequesite_Module_Id);
                preRequisiteModuleIds = preRequisiteModuleIds.Except(completedPreRequisites.Select(a => a.moduleId)).ToList();
                var preRequisiteModules =
                    allSkillModules.Where(m => preRequisiteModuleIds.Contains(m.moduleInfo.Module_ID))
                        .Select(m => new BasicModuleInfo
                        {
                            moduleId = m.moduleInfo.Module_ID,
                            name = m.moduleInfo.Module_Name
                        }).ToList();

                var activities = new List<ModuleActivity>();
                if (isSelfPacedModule || isClassRoomModule)
                {
                    activities.AddRange(module.activities);
                }

                DateTime? dueDateForLearner = module.moduleAudience.Completion_Due_Date;
                DateTime? startedOn = module.moduleAudience.Started_On;
                var isInWaitlist = false;
                var batchDetail = new ModuleBatch();
                if (isClassRoomModule)
                {
                    var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(module.moduleAudience.Audience_Metadata);
                    if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.WAITING)
                    {
                        isInWaitlist = true;
                    }
                    batchDetail = (from batch in moduleBatches
                                   where batch.batchId == audienceMeta.batchId
                                   select batch).FirstOrDefault();
                    if (getCompletedModules && batchDetail != null && batchDetail.batchStatus == (int)ModuleStates.COMPLETED && !String.IsNullOrEmpty(module.moduleAudience.Participation_Log))
                    {
                        var isUserMarkedAsPresent = false;
                        var participationLog = JsonConvert.DeserializeObject<ParticipantLogRequest>(module.moduleAudience.Participation_Log);
                        if (participationLog.sessionParticipationLog.Any())
                        {
                            participationLog.sessionParticipationLog.ForEach(sessionLog =>
                            {
                                if (sessionLog.attendance == 0)
                                {
                                    isUserMarkedAsPresent = true;
                                }
                            });
                        }
                        else if (participationLog.attendance == 0)
                        {
                            isUserMarkedAsPresent = true;
                        }
                        if (!isUserMarkedAsPresent)
                        {
                            continue;
                        }
                    }
                    if (batchDetail != null)
                    {
                        batchDetail.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchStartDate);
                        batchDetail.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchEndDate);
                    }
                }
                var liveModuleConfigRecord = module.liveModuleConfiguration.FirstOrDefault();
                var modulePublishedOn = module.moduleAudience.Published_On; // For SP, MOOC and ILT take this date when it was assigned to learner
                if (module.moduleInfo.Module_Type == (int)ModuleTypes.LIVE && module.moduleInfo.Module_Publish_Date != null)
                {
                    modulePublishedOn = (DateTime)module.moduleInfo.Module_Publish_Date; // When the live session happened
                }
                var learnerSkillModule = new LearnerDetailedModuleInfo
                {
                    moduleId = module.moduleInfo.Module_ID,
                    enrollmentType = module.moduleAudience.Enrollment_Type,
                    skillId = module.moduleInfo.Skill_ID,
                    name = module.moduleInfo.Module_Name,
                    description = module.moduleInfo.Module_Description,
                    skillName = module.skillInfo.Skill_Name,
                    publishDate = modulePublishedOn,
                    startedOn = AppHelpers.getDateInUTCFormatForClient(startedOn),
                    moduleDueDate = AppHelpers.getDateInUTCFormatForClient(dueDateForLearner),
                    completedOn = AppHelpers.getDateInUTCFormatForClient(module.moduleAudience.Completed_On),
                    completedActivitiesCount = activities.Count,
                    activityCount = module.moduleInfo.Module_Activity_Count,
                    moduleType = module.moduleInfo.Module_Type,
                    isInWaitlist = isInWaitlist,
                    canViewReplay = canUserViewReplay(module.moduleAudience, liveModuleConfigRecord),
                    preRequisiteModules = preRequisiteModules,
                    metaInformation = module.metaInformation,
                    lessonId = module.moduleInfo.Module_LessonId,
                    estimatedTime = module.moduleInfo.Module_Est_Time,
                    completionPercentage = module.moduleAudience.Completion_Percentage,
                    audienceMeta = module.moduleAudience.Audience_Metadata,
                    participationLog = module.moduleAudience.Participation_Log,
                    activities = activities,
                    isAccessible = true,
                    moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(module.moduleInfo.Module_Image_URL, false),
                    batchInfo = batchDetail,
                    isComplete = module.moduleAudience.Is_Complete,
                    state = module.moduleInfo.Module_State,
                    isEnrolledAlready = true,
                    moduleCost = module.moduleInfo.Module_Cost,
                    versionName = module.moduleInfo.Version_Name,
                    versionNumber = module.moduleInfo.Version_Number,
                    parentModuleId = module.moduleInfo.Parent_Module_Id,
                    isRetired = module.moduleInfo.Is_Retired,
                    removedOn = module.moduleInfo.Removed_On
                };
                if (isMultiSkilltaggingEnabled && IsValidJson(module.moduleInfo.All_Skill_Ids))
                {
                    var dSkillIds = JsonConvert.DeserializeObject<List<int?>>(module.moduleInfo.All_Skill_Ids);
                    learnerSkillModule.allSkills = dSkillIds.Where(i => i.HasValue && disprzSkillToSkillInfo.ContainsKey(i.Value)).SelectMany(j => disprzSkillToSkillInfo[j.Value]).ToList();
                }
                if (isLiveModule)
                {
                    learnerSkillModule.liveClassConfig = liveClassConfig;
                }

                modulesList.Add(learnerSkillModule);
            }
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            modulesList = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules<LearnerDetailedModuleInfo>(modulesList, Db, currUser);

            var ioHelper = AppHelpers.getIoHelper();
            var allCompetencyLevels = DBEntityHelper.getCompetencyLevels(Db);
            modulesList.ForEach(result =>
            {
                result.moduleImageUrl = ioHelper.getAbsoluteUrl(result.moduleImageUrl, false);
            });
            return modulesList;
        }
        private bool IsValidJson(string jsonString)
        {
            if(string.IsNullOrEmpty(jsonString))
            {
                return false;
            }
            try
            {
                JToken.Parse(jsonString);
                return true;
            }
            catch
            {
                return false;
            }

        }
        [HttpPost, Route("api/module/importUserForModule/{moduleId}/{skillId}")] //Request body contains binary data and URL params are used for business logic.
        public async Task<HttpResponseMessage> importUserForModule(int moduleId, int skillId, int batchId = 0, bool canReturnInvalidUsers = false)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            List<UserWithMetaData> response = new List<UserWithMetaData>();
            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            AppHelpers.validateMultiExtension(fileName);
            string[] fileDetails = fileName.Split('.');
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Import))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            try
            {
                var userNames = new List<string>();
                var userEmailIds = new List<string>();
                var uploadedUserDetails = new List<UserBaseClass>();
                var invalidUsersList = new List<Dictionary<string, object>>();
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string userID = dr["User ID"].ToString().TrimStart().TrimEnd().ToLower();
                    userNames.Add(dr["User ID"].ToString().TrimStart().TrimEnd().ToLower());
                    string emailId = dr["User Email"].ToString().TrimStart().TrimEnd().ToLower();
                    if (string.IsNullOrEmpty(userID) && !string.IsNullOrEmpty(emailId))
                    {
                        userEmailIds.Add(dr["User Email"].ToString().TrimStart().TrimEnd().ToLower());
                    }
                    uploadedUserDetails.Add(
                        new UserBaseClass
                        {
                            //If UserName is available, then emailId will be ignored and the users matching the UserName will be retrived.
                            //If UserName is not available, then the users matching the emailId will be retrived.
                            UserName = userID,
                            Email = (string.IsNullOrEmpty(userID)) ? emailId : ""
                        }
                    );
                }

                var moduleType = (from module in Db.Modules
                                  where module.Module_ID == moduleId
                                  select module.Module_Type).FirstOrDefault();

                List<UserInformation> userdetails = DBEntityHelper.getUserInfoFromDetails(dbPointer, uploadedUserDetails.Select(u => u.UserName).ToList(), uploadedUserDetails.Select(u => u.Email).ToList());
                var filterModuleUsers = true;
                if (moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    var isMultiBatchSupported = DBEntityHelper.isMultiBatchSupportAvailable(Db);
                    filterModuleUsers = !isMultiBatchSupported;
                }
                if (canReturnInvalidUsers)
                {
                    invalidUsersList = DBModuleEntityHelper.GetInvalidUserWithReasonByUserDetail(
                        Db,
                        dbPointer,
                        userId,
                        moduleId,
                        userNames,
                        userEmailIds,
                        userdetails,
                        batchId
                    );
                }
                var users = DBEntityHelper.GetUserDetailsForImport(Db, new UserDetailsForImportRequest
                {
                    UserIds = userdetails.Select(s => s.userId).ToList(),
                    AdminUserId = userId,
                    ModuleId = moduleId,
                    FilterModuleUsers = filterModuleUsers,
                    ForAllUsers = false,
                    BatchId = batchId
                });
                if (users.Any())
                    response.AddRange(users.ToUserWithMetaData().ToList());
                if (invalidUsersList.Any())
                {
                    invalidUsersList.ForEach((user) =>
                    {
                        var invalidUserWithReasonCode = new UserWithMetaData
                        {
                            UserName = user.TryGetValue("userName", out object userName) ? userName?.ToString() : null,
                            ReasonCode = user.TryGetValue("reasonCode", out object reasonCode) ? Convert.ToInt32(reasonCode) : 0,
                            userFullName = user.TryGetValue("userFullName", out object userFullName) ? userFullName?.ToString() : null,
                            Email = user.TryGetValue("email", out object email) ? email?.ToString() : null

                        };

                        response.Add(invalidUserWithReasonCode);
                    });
                }

                if (response.Any())
                    AppHelpers.MarkUnmappedUsersWithSkill(Db, response, skillId);
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }
            var ioHelper = AppHelpers.getIoHelper();
            response.ForEach(u => u.ProfilePic = ioHelper.getAbsoluteUrl(u.ProfilePic, false));
            foreach (var learner in response)
            {
                var profileDocumentLink = "";
                if (!string.IsNullOrEmpty(learner.userProfileLinks))
                {
                    var userProfileLink = new UserProfileUrlInfo(learner.userProfileLinks);
                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
                }
                learner.consumableProfileLink = profileDocumentLink;
            }
            return Request.CreateResponse(HttpStatusCode.OK,
            JsonConvert.SerializeObject(response, new JsonSerializerSettings
            {
                ContractResolver = new CamelCasePropertyNamesContractResolver()
            }));
        }

        [HttpPost, Route("api/module/{moduleId}/skill/{skillId}/mooc-import-users")]
        public async Task<HttpResponseMessage> ImportUsersForMoocModule(int moduleId, int skillId)
        {

            var response = new List<UserWithMetaData>();
            DisprzError error = null;
            var dataset = await AppHelpers.ValidateAndReadExcelFileFromHttpContentAsync(Db, Request.Content);
            var invalidUsersList = new List<Dictionary<string, object>>();
            try
            {
                var userNames = new List<string>();
                var userEmailIds = new List<string>();

                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    //If UserName is available, then emailId will be ignored and the users matching the UserName will be retrived.
                    //If UserName is not available, then the users matching the emailId will be retrived.
                    string userID = dr["User ID"].ToString().TrimStart().TrimEnd().ToLower();
                    string emailId = dr["User Email"].ToString().TrimStart().TrimEnd().ToLower();
                    if (!string.IsNullOrEmpty(userID))
                    {
                        userNames.Add(userID);
                    }
                    else if (!string.IsNullOrEmpty(emailId))
                    {
                        userEmailIds.Add(emailId);
                    }
                }

                var userdetails = DBEntityHelper.getUserInfoFromDetails(dbPointer, userNames, userEmailIds);
                var moocProviderId = DBEntityHelper.GetMoocProviderId(Db, moduleId);
                invalidUsersList = DBModuleEntityHelper.GetInvalidUserWithReasonByUserDetail(
                    Db,
                    dbPointer,
                    userId,
                    moduleId,
                    userNames,
                    userEmailIds,
                    userdetails
                );

                if (invalidUsersList.Any())
                {
                    invalidUsersList.ForEach((user) =>
                    {
                        var invalidUserWithReasonCode = new UserWithMetaData
                        {
                            UserName = user.TryGetValue("userName", out object userName) ? userName?.ToString() : null,
                            ReasonCode = user.TryGetValue("reasonCode", out object reasonCode) ? Convert.ToInt32(reasonCode) : 0,
                            userFullName = user.TryGetValue("userFullName", out object userFullName) ? userFullName?.ToString() : null,
                            Email = user.TryGetValue("email", out object email) ? email?.ToString() : null
                        };
                        response.Add(invalidUserWithReasonCode);
                    });
                }

                if (DBEntityHelper.IsContentPermissionsEnabled(Db) && moocProviderId > 0)
                {
                    var validUsers = (from moocUser in Db.MoocProviders_Users_View.Where(w => w.ProviderId == moocProviderId.ToString())
                                      join user in userdetails.Select(s => s.userId)
                                      on moocUser.UserId equals user
                                      select user).ToList();

                    if (!validUsers.Any())
                        error = APIResponseErrors.DIS_Module_001;
                    else if (validUsers.Count() != userdetails.Count())
                        error = APIResponseErrors.DIS_Module_002;

                    userdetails = userdetails.Where(w => validUsers.Contains(w.userId)).ToList();
                }

                var invalidUserIds = invalidUsersList.Select(user => user["userId"]).ToList();

                var users = DBEntityHelper.GetUserDetailsForImport(Db, new UserDetailsForImportRequest
                {
                    UserIds = userdetails.Where(s => !invalidUserIds.Contains(s.userId)).Select(s => s.userId).ToList(),
                    AdminUserId = userId,
                    ModuleId = moduleId,
                    FilterModuleUsers = true,
                    ForAllUsers = false,
                    BatchId = 0
                });

                if (users.Any())
                {
                    response.AddRange(users.ToUserWithMetaData().ToList());
                    AppHelpers.MarkUnmappedUsersWithSkill(Db, response, skillId);
                }
            }
            catch (Exception ex)
            {
                throw APIResponseErrors.DynamicMessage(ex.Message).CustomException(HttpStatusCode.BadRequest);
            }

            return Request.CreateResponse(HttpStatusCode.OK, new
            {
                Error = error,
                Users = response
            });
        }

        [HttpGet, Route("api/module/getPointsEarnedForModule")]
        public ModuleCompletionPoints getPointsEarnedForModule()
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;

            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule)
            {
                return DBModuleEntityHelper.getHostedModuleCompletionPoints(moduleId, dbPointer, userId);
            }

            return DBModuleEntityHelper.getModuleCompletionPoints(moduleId, dbPointer, userId);
        }

        [HttpPost, Route("api/module/importBatchesAndUsersForModule/{moduleId}/{skillId}")] //Request body contains binary data and URL params are used for business logic.
        public async Task<HttpResponseMessage> importBatchesAndUsersForModule(int moduleId, int skillId)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var response = new List<MultiBatchWithUsers>() { };
            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            AppHelpers.validateMultiExtension(fileName);
            string[] fileDetails = fileName.Split('.');
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Import))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            try
            {
                var userNames = new List<string>();
                var trainerEmailIds = new List<string>();
                var learnerEmailIds = new List<string>();
                var userEmailIds = new List<string>();

                // Check whether the user is a trainer-cum-restricted-admin and restrict the user set to allow
                var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);

                var isRestrictedAdmin = currentUser.isSkillMaster() && currentUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
                List<string> batchNamesInExcel = new List<string>() { };
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    batchNamesInExcel.Add($"Batch {dr["Batch Number"].ToString().Trim().ToLower()}");
                    userEmailIds.Add(dr["Learner Email"].ToString().Trim().ToLower());
                    userEmailIds.Add(dr["Instructor Email"].ToString().Trim().ToLower());
                }
                var users = isRestrictedAdmin ? Db.getAdminRestrictedUsers(userId) : Db.Users.AsQueryable();
                var userSet = (from user in users
                               where userEmailIds.Contains(user.Email.Trim().ToLower())
                               select user).ToList();
                var existingBatchParticipantEmails = (from audience in Db.Module_Audiences
                                                      where audience.Module_ID == moduleId && audience.Modules.Skill_ID == skillId
                                                      select audience.Users.Email).Distinct().ToList();


                //Getting the batchNames for existing batches
                var existingCompletedBatchNames = (from batch in Db.Module_Batches
                                                   where batch.Module_Id == moduleId &&
                                                   batchNamesInExcel.Contains(batch.Batch_Name.Trim())
                                                   && batch.Batch_Status == (int)ModuleStates.COMPLETED
                                                   select batch.Batch_Name.Trim().ToLower()).ToList();

                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string batchName = $"Batch {dr["Batch Number"].ToString().Trim().ToLower()}";
                    string xlStartTime = dr["Start Time(HH:mm)"].ToString();
                    DateTime xlStartDate = DateTime.ParseExact(dr["Start Date(MM-dd-yyyy)"].ToString(), "MM-dd-yyyy", CultureInfo.InvariantCulture);
                    string stringFromDate = $"{xlStartDate.ToString("MM/dd/yyyy")} {xlStartTime}:00";
                    DateTime parsedFromDate = DateTime.ParseExact(stringFromDate, "MM/dd/yyyy HH:mm:ss", null);
                    DateTime xlEndDate = DateTime.ParseExact(dr["End Date(MM-dd-yyyy)"].ToString(), "MM-dd-yyyy", CultureInfo.InvariantCulture);
                    string xlEndTime = dr["End Time(HH:mm)"].ToString();
                    string stringEndDate = $"{xlEndDate.ToString("MM/dd/yyyy")} {xlEndTime}:00";
                    DateTime parsedEndDate = DateTime.ParseExact(stringEndDate, "MM/dd/yyyy HH:mm:ss", null);
                    string costPerLearner = dr["Cost per Learner"].ToString().Trim().ToLower();
                    string capacity = dr["Capacity (0 for no limit)"].ToString().Trim().ToLower();
                    string venue = dr["Venue"].ToString().Trim().ToLower();
                    string learnerEmail = dr["Learner Email"].ToString().Trim().ToLower();
                    string trainerEmail = dr["Instructor Email"].ToString().Trim().ToLower();
                    DateTime currentDate = DateTime.Now;

                    if (parsedFromDate > parsedEndDate || parsedEndDate < currentDate)
                    {
                        continue;
                    }

                    var batchRecord = response.Where(a => a.batchName.Trim().Equals(batchName)).FirstOrDefault();
                    if (batchRecord == null)
                    {
                        batchRecord = new MultiBatchWithUsers
                        {
                            moduleId = moduleId,
                            batchName = $"Batch {dr["Batch Number"].ToString().Trim().ToLower()}",
                            venue = dr["Venue"].ToString().Trim().ToLower(),
                            costPerLearner = String.IsNullOrEmpty(costPerLearner) ? 0 : Int32.Parse(costPerLearner),
                            capacity = String.IsNullOrEmpty(capacity) ? 0 : Int32.Parse(capacity),
                            batchStartDate = parsedFromDate,
                            batchEndDate = parsedEndDate
                        };
                        response.Add(batchRecord);
                    }
                    else
                    {
                        batchRecord.venue = (string.IsNullOrEmpty(batchRecord.venue)) ? venue : batchRecord.venue;
                        batchRecord.costPerLearner = (batchRecord.costPerLearner == 0) ? String.IsNullOrEmpty(costPerLearner) ? 0 : Int32.Parse(costPerLearner) : batchRecord.costPerLearner;
                        batchRecord.capacity = (batchRecord.capacity == 0) ? String.IsNullOrEmpty(capacity) ? 0 : Int32.Parse(costPerLearner) : batchRecord.capacity;
                    }

                    if (existingCompletedBatchNames.Contains(batchName))
                    {
                        batchRecord.isComplete = true;
                    }

                    if (!string.IsNullOrEmpty(trainerEmail))
                    {
                        var instructorRecord = batchRecord.batchInstructors.Where(a => a.Email.Equals(trainerEmail)).FirstOrDefault();
                        if (instructorRecord == null)
                        {
                            var userRecord = (from user in userSet
                                              where (trainerEmail.Equals(user.Email) && user.User_Status != (int)UserStatus.INACTIVE)
                                              select new ModuleBatchInstructor()
                                              {
                                                  userFullName = user.Display_Name,
                                                  UserId = user.User_Id,
                                                  instructorId = user.User_Id,
                                                  Email = user.Email,
                                                  moduleId = moduleId
                                              }).FirstOrDefault();
                            batchRecord.batchInstructors.Add(userRecord);
                        }
                    }
                    if (!string.IsNullOrEmpty(learnerEmail))
                    {
                        var participantRecord = batchRecord.batchParticipants.Where(a => a.emailId.Equals(learnerEmail)).FirstOrDefault();
                        Boolean isLearnerAlreadyPresentInAnotherBatch = existingBatchParticipantEmails.Contains(learnerEmail);
                        if (participantRecord == null)
                        {
                            if (!isLearnerAlreadyPresentInAnotherBatch)
                            {
                                var userRecord = (from user in userSet
                                                  where (learnerEmail.Equals(user.Email) && user.User_Status != (int)UserStatus.INACTIVE)
                                                  select new ClassRoomAudienceDetail()
                                                  {
                                                      userFullName = user.Display_Name,
                                                      UserId = user.User_Id,
                                                      participantId = user.User_Id,
                                                      moduleId = moduleId,
                                                      emailId = user.Email
                                                  }).FirstOrDefault();
                                batchRecord.batchParticipants.Add(userRecord);
                                existingBatchParticipantEmails.Add(learnerEmail);
                            }
                            else
                            {
                                batchRecord.importErrorInfos.Add(new BatchImportErrorInfo()
                                {
                                    errorCode = "USER_ALREADY_PRESENT",
                                    data = new
                                    {
                                        learnerEmail
                                    }
                                });
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                //return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, "One or more records in your excel is invalid or doesn't follow the format, Please ensure that you follow the exact format.");
            }
            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }
        //Validating the presenter to plan/start a session for a live module
        // For ILT adding dynamically the presenter whoever starts the session first, either module author or one of the instructors present in the module
        private dynamic validateAndGetSessionInfo(int moduleId, int batchId, bool isDeliver)
        {
            string gameinarSessionId = "";
            var moduleInfo = (from modules in Db.Modules
                              where modules.Module_ID == moduleId
                              select new
                              {
                                  modules
                              }).FirstOrDefault();
            if (moduleInfo == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Module Id does not exist");
            }
            if (moduleInfo.modules.Module_Type == (int)ModuleTypes.LIVE)
            {
                var moduleMeta = JsonConvert.DeserializeObject<ModuleMetaData>(moduleInfo.modules.Module_Metadata);
                if (moduleMeta.sessionPresenterId == userId)
                {
                    if (isDeliver)
                    {
                        moduleMeta.gameinarDetails.isDelivered = true;
                        moduleInfo.modules.Module_Metadata = JsonConvert.SerializeObject(moduleMeta);
                    }
                    gameinarSessionId = moduleMeta.gameinarDetails.gameinarSessionId;
                }
                else
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Module presenter is not valid");
                }
            }
            else if (moduleInfo.modules.Module_Type == (int)ModuleTypes.CLASSROOM)
            {
                var batchInfo = (from moduleBatches in Db.Module_Batches
                                 where moduleBatches.Module_Id == moduleId && moduleBatches.Batch_Id == batchId
                                 select moduleBatches).FirstOrDefault();
                if (batchInfo != null)
                {
                    var batchMetaInfo = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchInfo.Batch_MetaData);
                    gameinarSessionId = batchMetaInfo.gameinarDetails.gameinarSessionId;
                    if (batchMetaInfo.gameinarDetails.sessionPresenterUserId == userId)
                    {
                        if (isDeliver)
                        {
                            batchMetaInfo.gameinarDetails.isDelivered = true;
                            batchInfo.Batch_MetaData = JsonConvert.SerializeObject(batchMetaInfo);
                        }
                    }
                    else
                    {
                        var moduleBatchInstructors = (from batchInstructors in Db.Module_Batch_Instructors
                                                      where batchInstructors.Module_Id == moduleId && batchInstructors.Batch_Id == batchId
                                                      select batchInstructors).ToList();
                        var isLoggedInUserPresentInILTModule = moduleBatchInstructors.Any(a => a.Instructor_User_Id == userId);
                        if (isLoggedInUserPresentInILTModule || moduleInfo.modules.Module_Author == userId)
                        {
                            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                            GameinarHelper.updatePresenterandGetUrls(currUser.UserName, $"{currUser.FirstName} {currUser.LastName}", batchMetaInfo.gameinarDetails.gameinarSessionId, Db, dbPointer);
                            batchMetaInfo.gameinarDetails.sessionPresenterUserName = currUser.UserName;
                            batchMetaInfo.gameinarDetails.sessionPresenterUserId = currUser.UserId;
                            if (isDeliver)
                            {
                                batchMetaInfo.gameinarDetails.isDelivered = true;
                                batchInfo.Batch_MetaData = JsonConvert.SerializeObject(batchMetaInfo);
                            }
                        }
                        else
                        {
                            throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Batch presenter is not valid");
                        }
                    }


                }
                else
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Batch not found");
                }
            }

            return new { skillId = moduleInfo.modules.Skill_ID, gameinarSessionId = gameinarSessionId };
        }
        [HttpGet, Route("api/module/startGameinarSession")]
        public GameinarSessionInfo startGameinarSession(int moduleId, int batchId, string gameinarSessionId)
        {
            var sessionInfo = validateAndGetSessionInfo(moduleId, batchId, true);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var urls = GameinarHelper.getGameinarJoinUrlFromMetaData(sessionInfo.gameinarSessionId, currUser.UserName,
                            $"{currUser.FirstName} {currUser.DisplayName}", "live", Db, dbPointer);
            Db.SaveChanges();
            return new GameinarSessionInfo { skillId = sessionInfo.skillId, urlInfo = urls };
        }
        [HttpGet, Route("api/module/prepareGameinarSession")]
        public GameinarSessionInfo prepareGameinarSession(int moduleId, int batchId, string gameinarSessionId)
        {
            var sessionInfo = validateAndGetSessionInfo(moduleId, batchId, false);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var urls = GameinarHelper.getGameinarJoinUrlFromMetaData(sessionInfo.gameinarSessionId, currUser.UserName,
                            $"{currUser.FirstName} {currUser.DisplayName}", "prepare", Db, dbPointer);
            return new GameinarSessionInfo { skillId = sessionInfo.skillId, urlInfo = urls };
        }

        [HttpGet, Route("api/module/joinGameinarSession")]
        public GameinarSessionInfo joinGameinarSession(int moduleId, int batchId, string gameinarSessionId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var participant = new LiveSessionParticipant
            {
                participantDisplayName = currUser.FirstName + " " + currUser.LastName,
                participantEmail = currUser.Email,
                participantUniqueName = currUser.UserName
            };
            GameinarHelper.addParticipantstoSession(new List<LiveSessionParticipant> { participant }, gameinarSessionId, Db, dbPointer);
            var urls = GameinarHelper.getGameinarJoinUrlFromMetaData(gameinarSessionId, currUser.UserName,
                            $"{currUser.FirstName} {currUser.DisplayName}", "live", Db, dbPointer);
            return new GameinarSessionInfo { urlInfo = urls };
        }

        [HttpGet, Route("api/module/getDisprzLiveV2BasicModuleInfo")]
        public DisprzLiveV2BasicModuleInfo getDisprzLiveV2BasicModuleInfo(int moduleId, bool forTrainer)
        {
            DisprzLiveV2BasicModuleInfo basicInfo = new DisprzLiveV2BasicModuleInfo();
            dynamic moduleInfo = null;
            if (forTrainer)
            {
                moduleInfo = (from modules in Db.Modules
                              where modules.Module_ID == moduleId
                              select new
                              {
                                  modules.Module_Metadata,
                                  modules.Module_State,
                                  modules.Skill_ID
                              }).FirstOrDefault();

            }
            else
            {
                moduleInfo = (from moduleAudience in Db.Module_Audiences
                              where moduleAudience.Module_ID == moduleId
                              && moduleAudience.User_Id == userId
                              select new
                              {
                                  moduleAudience.Modules.Module_Metadata,
                                  moduleAudience.Modules.Module_State,
                                  moduleAudience.Audience_Metadata,
                                  moduleAudience.Modules.Skill_ID
                              }).FirstOrDefault();

                if (!string.IsNullOrEmpty(moduleInfo.Audience_Metadata))
                {
                    var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(moduleInfo.Audience_Metadata);
                    basicInfo.isSurveyAnswered = audienceMeta.webhookResponse != null;

                }
            }
            if (!string.IsNullOrEmpty(moduleInfo.Module_Metadata))
            {
                var moduleMeta = JsonConvert.DeserializeObject<ModuleMetaData>(moduleInfo.Module_Metadata);
                basicInfo.moduleMeta = moduleMeta;
                basicInfo.skillId = moduleInfo.Skill_ID;
                basicInfo.moduleState = moduleInfo.Module_State;
            }

            return basicInfo;

        }

        [HttpGet, Route("api/module/getModuleBatchInfo")]
        public GmeinarBasicBatchInfo getModuleBatchInfo(int moduleId, int batchId)
        {
            GmeinarBasicBatchInfo basicInfo = new GmeinarBasicBatchInfo();
            dynamic batchMetaInfo = null;
            batchMetaInfo = (from batches in Db.Module_Batches
                             where batches.Module_Id == moduleId && batches.Batch_Id == batchId
                             select new
                             {
                                 batches.Batch_MetaData,
                                 batches.Batch_Status,
                                 batches.Batch_Id
                             }).FirstOrDefault();
            if (batchMetaInfo != null)
            {
                basicInfo.moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchMetaInfo.Batch_MetaData);

            }
            return basicInfo;

        }
        [HttpGet, Route("api/module/sendLiveModuleInvite/{moduleId}")]
        public bool sendLiveModuleInvite(int moduleId)
        {
            var moduleEntity = (from liveModule in Db.Modules
                                where liveModule.Module_ID == moduleId
                                select new SkillModuleRequest
                                {
                                    moduleId = moduleId,
                                    skillId = liveModule.Skill_ID,
                                    lessonId = liveModule.Module_LessonId,
                                    name = liveModule.Module_Name,
                                    learnerIds = (from moduleAudience in liveModule.Module_Audiences
                                                  join user in Db.getActiveUsers() on moduleAudience.User_Id equals user.User_Id
                                                  select moduleAudience.User_Id).ToList(),
                                    metaInformation = liveModule.Module_Metadata,
                                    providerMeetingId = liveModule.Provider_Meeting_Id,
                                    description = liveModule.Module_Description
                                }).FirstOrDefault();

            if (!string.IsNullOrEmpty(moduleEntity.metaInformation))
            {
                ModuleMetaData metaData = JsonConvert.DeserializeObject<ModuleMetaData>(moduleEntity.metaInformation);
                moduleEntity.moduleCourseType = metaData.moduleCourseType;
            }

            var presenter = moduleEntity.fetchPresenterId();
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            DBEntityHelper.sendLiveModuleInvitesInThread(new List<int> { presenter }.ToArray(), moduleEntity, (int)EmailTemplateTypes.PRESENTER_LIVE_SESSION_INVITE, dbPointer, currUser, accessTokenString);

            var moderators = moduleEntity.fetchModeratorsIds();

            if (moderators.Count > 0)
            {
                DBEntityHelper.sendLiveModuleInvitesInThread(moderators.ToArray(), moduleEntity, (int)EmailTemplateTypes.MODERATOR_LIVE_SESSION_INVITE, dbPointer, currUser, accessTokenString);
            }
            if (moduleEntity.learnerIds.Count > 0)
            {
                DBEntityHelper.sendLiveModuleInvitesInThread(moduleEntity.learnerIds.ToArray(), moduleEntity, (int)EmailTemplateTypes.LEARNER_LIVE_SESSION_INVITE, dbPointer, currUser, accessTokenString);
            }
            return true;
        }

        private int getSurveyTemplateId(string dbPointer)
        {
            switch (dbPointer.ToLowerInvariant())
            {
                case "dev":
                    return 3;
                case "motilaloswal":
                case "probaseline":
                case "myacademy":
                    return 1;
                default:
                    return 0;
            }

        }
        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/module/updateModuleMeta")]
        public bool updateModuleMeta(SkillModuleRequest moduleEntity)
        {
            var moduleToUpdate = (from module in Db.Modules where module.Module_ID == moduleEntity.moduleId select module).FirstOrDefault();
            if (moduleToUpdate != null)
            {
                var isCertificateStatusUpdated = DBEntityHelper.IsCertificateStatusUpdated(moduleToUpdate.Module_Metadata, moduleEntity.metaInformation);
                moduleToUpdate.Module_Metadata = moduleEntity.metaInformation;
                moduleToUpdate.Updated_On = DateTime.UtcNow;
                Db.SaveChanges();

                // Push certificate creation event if new isCertificateStatusUpdated is true
                if (isCertificateStatusUpdated)
                {
                    DBEntityHelper.pushCertificateCreationEventToQueue(dbPointer, moduleToUpdate.Module_ID, (int)UserCertificateTypes.INTERNAL_MODULE);
                }
                return true;
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No module exists with Module Id: {moduleEntity.moduleId}");
            }
        }

        [HttpGet, Route("api/module/getLearnerySurveyTemplate/{moduleId}/{surveyId}")]
        public List<SurveyTemplate> getLearnerySurveyTemplate(int moduleId, string surveyId)
        {
            var moduleName = (from module in Db.Modules
                              where module.Module_ID == moduleId
                              select module.Module_Name).FirstOrDefault();
            List<SurveyTemplate> template = new List<SurveyTemplate>();
            var webhookParams = new WebhookParams
            {
                dbPointer = dbPointer,
                entityId = moduleId,
                shareEntityId = moduleId,
                userId = userId
            };
            string encryptedParams = CryptoHelper.Encrypt(webhookParams);
            template.Add(new SurveyTemplate
            {
                surveyId = surveyId,
                feedbackName = moduleName,
                contextType = (int)EvaluationContextTypes.MODULE,
                previewUrl = string.Format("{0}{1}?token={2}", CustomConfigurationProvider.AppSettings("TypeFormWebUrl"), surveyId, encryptedParams)

            });
            return template;
        }

        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/module/updateLiveModule")]
        public async Task<bool> updateLiveModule(SkillModuleUpdateRequest moduleEntity)
        {
            var result = await update(moduleEntity);
            if (result)
            {
                var audienceHavingReplayAccessInitially = (from moduleAudience in Db.Module_Audiences
                                                           where moduleAudience.Module_ID.Equals(moduleEntity.moduleId)
                                                               && moduleAudience.Is_Replay_Accessible == true
                                                           select moduleAudience.User_Id).ToList();

                if (moduleEntity.learnerIds == null) // moduleEntity.learnerIds comes as null, when nothing is sent from client-side
                {
                    moduleEntity.learnerIds = new List<int>();
                }
                var presenterId = moduleEntity.fetchPresenterId();
                var learnerPresenterEncountered = false;
                if (presenterId != 0)
                {
                    var presenterUser = Db.Users.Find(presenterId);
                    var metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(moduleEntity.metaInformation);
                    var liveSession = LiveMicroServiceHelper.updateLiveSession(new LiveClassCreationRequest
                    {
                        className = moduleEntity.name,
                        sessionId = (int)moduleEntity.lessonId,
                        // ReSharper disable once PossibleNullReferenceException
                        userName = presenterUser.User_Name,
                        displayName = $"{presenterUser.First_Name} {presenterUser.Last_Name}",
                        dbPointer = dbPointer,
                        scheduledDate = metaInfoObject.scheduledDate,
                        durationinMinutes = metaInfoObject.sessionDuration,
                        isAVRequired = true,
                        canExtend = metaInfoObject.terminateSessionAt == null,
                        canRecord = metaInfoObject.recordSession,
                        surveyTemplateId = this.getSurveyTemplateId(dbPointer),
                        logoIdentifier = moduleEntity.logoIdentifier
                    }, accessTokenString);

                    // Check for presenter and record a flag if needed
                    if (userId != presenterId) // If this module is created by me and someone else is presenter
                    {
                        var skillUsers = (from s in Db.Skill_Users_Mapping
                                          where s.Skill_ID == moduleEntity.skillId && s.User_Id == presenterId
                                          select s).ToList();
                        var isPresenterUnderSkillAsLearner = checkIfPresenterHasOnlyLearnerRole(skillUsers, presenterId);

                        // If so, add his id to moduleEntity.learnerIds, if it does not already have it, so that he can get
                        // added as a Module_Audience, with below code flow
                        if (isPresenterUnderSkillAsLearner && !moduleEntity.learnerIds.Contains(presenterId))
                        {
                            moduleEntity.learnerIds.Add(presenterId);
                            learnerPresenterEncountered = true;
                        }
                    }
                }
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                // Map learners to this new module
                if (moduleEntity.learnerIds.Count > 0)
                {
                    DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, moduleEntity.learnerIds, moduleEntity.skillId, accessTokenString);
                    var learnersToInvite = DBEntityHelper.updateLearnerMappingUnderModule(Db, new LiveModuleLearners
                    {
                        skillId = moduleEntity.skillId,
                        moduleId = moduleEntity.moduleId,
                        learnerIds = moduleEntity.learnerIds,
                        moduleEnrollmentType = (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT,
                        dbPointer = dbPointer
                    }, DateTime.UtcNow, moduleEntity.fetchLiveModuleDate() ?? DateTime.UtcNow); // DateTime.UtcNow is just a fallback

                    // Remove presenter from learnersToInvite, if needed, since he need not be notified
                    if (learnerPresenterEncountered)
                    {
                        if (learnersToInvite.newUsers.Contains(presenterId))
                        {
                            learnersToInvite.newUsers = learnersToInvite.newUsers.Where(l => l != presenterId).ToList();
                        }
                        if (learnersToInvite.existingUsers.Contains(presenterId))
                        {
                            learnersToInvite.removedUsers = learnersToInvite.existingUsers.Where(l => l == presenterId).ToList();
                        }
                    }
                    if (learnersToInvite.removedUsers.Any())
                    {
                        var removedParticipants = (from dbParticipants in Db.Users
                                                   where learnersToInvite.removedUsers.Contains(dbParticipants.User_Id)
                                                   select new LiveSessionParticipant
                                                   {
                                                       participantDisplayName = dbParticipants.Display_Name,
                                                       participantEmail = dbParticipants.Email,
                                                       userId = dbParticipants.User_Id,
                                                       participantUniqueName = dbParticipants.User_Name
                                                   }).ToList();
                        if (removedParticipants.Count > 0)
                        {
                            DBEntityHelper.removeParticipantsAndSendInvitesFromLiveSessionInThread(removedParticipants, (int)moduleEntity.lessonId, (int)LiveSessionEngagementTypes.ATTENDEE,
                                dbPointer, learnersToInvite.removedUsers.ToArray(), moduleEntity, (int)EmailTemplateTypes.LEARNER_LIVE_SESSION_DELETE, currUser, accessTokenString);
                        }

                    }
                    if (learnersToInvite.existingUsers.Any())
                    {
                        var updatedUsers = learnersToInvite.existingUsers;
                        if (learnersToInvite.removedUsers.Any())
                        {
                            updatedUsers = learnersToInvite.existingUsers.Except(learnersToInvite.removedUsers).ToList();
                        }
                        DBEntityHelper.sendLiveModuleInvitesInThread(updatedUsers.ToArray(), moduleEntity, (int)EmailTemplateTypes.LEARNER_LIVE_SESSION_UPDATE, dbPointer, currUser, accessTokenString);
                    }
                    if (learnersToInvite.newUsers.Any())
                    {

                        var participants = (from dbParticipants in Db.Users
                                            where learnersToInvite.newUsers.Contains(dbParticipants.User_Id)
                                            select new LiveSessionParticipant
                                            {
                                                participantDisplayName = dbParticipants.Display_Name,
                                                participantEmail = dbParticipants.Email,
                                                userId = dbParticipants.User_Id,
                                                participantUniqueName = dbParticipants.User_Name

                                            }).ToList();
                        if (participants.Count > 0)
                        {
                            DBEntityHelper.addParticipantsAndSendInvitesToLiveSessionInThread(participants, (int)moduleEntity.lessonId,
                                dbPointer, learnersToInvite.newUsers.ToArray(), moduleEntity, (int)EmailTemplateTypes.LEARNER_LIVE_SESSION_INVITE, currUser, accessTokenString);
                        }

                        // In-App notification for live module scheduled.
                        var metaInfoObject = System.Web.Helpers.Json.Decode(moduleEntity.metaInformation);
                        DateTime scheduledDate = DateTime.Parse(metaInfoObject.scheduledDate, null, DateTimeStyles.RoundtripKind);
                        var skill = Db.Skills.FirstOrDefault(s => s.Skill_ID == moduleEntity.skillId);
                        var eventData = new LiveModuleScheduledEventData()
                        {
                            moduleName = moduleEntity.name,
                            skillName = skill.Skill_Name,
                            skillImageUrl = skill.Skill_Image_URL,
                            scheduledDate = scheduledDate,
                            programId = skill.Program_Id
                        };
                        eventData.PrepareAndInsertNotifications<LiveModuleScheduledEventData>(learnersToInvite.newUsers, moduleEntity.moduleId, dbPointer, accessTokenString);
                    }
                }

                // Update replay access for live module audience since, new users may have been added
                DBEntityHelper.updateReplayAccessStatusForLiveModuleAudience(moduleEntity.moduleId, null, audienceHavingReplayAccessInitially, Db);

                IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, moduleEntity.moduleId));
            }

            return result;
        }
        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/module/create")]
        public int create(SkillModuleRequest moduleEntity)
        {
            if (moduleEntity.moduleImageUrl.IsValidUrl() && moduleEntity.moduleType != (int)ModuleTypes.MOOC)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
            }
            AppHelpers.ValidateRequestforFormulaInjection(moduleEntity);
            var moduleId = DBEntityHelper.createModule(moduleEntity, Db, userId);
            moduleEntity.discoverabilityData.moduleId = moduleId;
            DBModuleEntityHelper.saveDiscoverabilitySettings(Db, moduleEntity.discoverabilityData);
            AppHelpers.GetDynamicLinkHelper().GenerateModuleShareableLink(moduleId, Db.DbPointer);
            IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleCreate(dbPointer, moduleId));
            return moduleId;
        }

        [HttpGet, Route("api/module/getPotentialPreRequisiteModules")]
        public dynamic getPotentialPreRequisiteModules()
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            var potentialPrereqModules = (from module in Db.Modules
                                          where module.Module_ID != moduleId
                                          && (module.Module_State == (int)ModuleStates.PUBLISHED
                                          || module.Module_State == (int)ModuleStates.REPUBLISHED)
                                          && (module.Module_Type == (int)ModuleTypes.SELFPACED
                                          || module.Module_Type == (int)ModuleTypes.MOOC)
                                          select new
                                          {
                                              module.Module_Name,
                                              module.Module_State,
                                              module.Module_ID,
                                              prerequisiteModuleIds = module.Module_Prerequisites.Select(a => a.Prerequesite_Module_Id).ToList()
                                          }).ToList();

            return potentialPrereqModules.Where(a => !a.prerequisiteModuleIds.Contains(moduleId)).Select(module => new
            {
                moduleId = module.Module_ID,
                name = module.Module_Name,
                state = module.Module_State
            }).ToList();
        }

        #region moduleListing

        [IsUserSkillMasterforSkill]
        [HttpGet, Route("api/module/getSkillDetailsSummaryForSkillMaster/{skillId}")]
        public List<SkillMasterDetailedModuleInfo> getSkillDetailsSummaryForSkillMaster(int skillId)
        {
            // Main query to get all modules and Learners under this skill
            // this query is optimised by using inclulde of entity framework to prefetch needed information.
            /*var modulesAndLearners = Db.Skills.Include("Skill_Users_Mapping")
                                      .FirstOrDefault(s => s.Skill_ID.Equals(skillId));*/

            /*var myModuleIdsAsLearner = (from moduleAudience in Db.Module_Audiences
                                        where moduleAudience.User_Id == userId
                                        select moduleAudience.Module_ID); // trainer can be a learner on the skill */
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            var allSkillModules = (from module in Db.Modules
                                   join accessibility in Db.Skill_Master_Modules_Accessibility_View
                                   on module.Module_ID equals accessibility.Module_Id
                                   where accessibility.Skill_Id == skillId && accessibility.User_Id == userId
                                   /*where module.Skill_ID == skillId &&
                                       !myModuleIdsAsLearner.Contains(module.Module_ID)*/
                                   select new
                                   {
                                       moduleInfo = module,
                                       skillCourseId = module.Skills.Skill_CourseId,
                                       user = new
                                       {
                                           firstName = module.Users.First_Name,
                                           lastName = module.Users.Last_Name,
                                           userId = module.Users.User_Id
                                       },
                                       allLearnersCount = module.Module_Audiences.Count(),
                                       completedLearnerCount = (module.Module_Type == (int)ModuleTypes.LIVE) ? module.Module_Audiences.Where(audience => (audience.Is_Complete || audience.Audience_Metadata != null)).Count() : module.Module_Audiences.Count(audience => audience.Is_Complete),
                                       activities = module.Module_Activities_Mapping.Select(a => new ModuleActivity
                                       {
                                           activityId = a.Activities.Activity_ID,
                                           activityType = a.Activities.Activity_Type_ID,
                                           metaInformation = a.Activities.Activity_Meta_Information,
                                           estimatedDuration = a.Activities.Estimated_Duration,
                                           volume = a.Activities.Activity_Volume ?? 0
                                       }),
                                       modulePrerequisites = module.Module_Prerequisites,
                                       moduleTagMappings = module.Module_Tag_Mapping,
                                       modulebatches = module.Module_Batches,
                                       moduleUdfMapping = module.Module_User_Defined_Field_Associations
                                   }).ToList();


            var modulesList = new List<SkillMasterDetailedModuleInfo>();
            var liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
            var ioHelper = AppHelpers.getIoHelper();

            var moduleIds = allSkillModules.Where(p => p.moduleInfo.Module_Type == (int)ModuleTypes.LIVE && ((p.moduleInfo.Module_LessonId != null && p.moduleInfo.Module_LessonId > 0) || !string.IsNullOrEmpty(p.moduleInfo.Provider_Meeting_Id))).Select(p => (int)p.moduleInfo.Module_ID).ToList();
            var liveSessionEndTimeDetail = new List<LiveSessionEndTime>();
            if (moduleIds.Count > 0)
            {
                liveSessionEndTimeDetail = LiveMicroServiceHelper.getEndTimeForLiveSessions(moduleIds, dbPointer, accessTokenString);
            }
            foreach (var module in allSkillModules)
            {
                var preRequisiteModuleIds = module.modulePrerequisites.GetProperties(m => m.Prerequesite_Module_Id);
                var preRequisiteModules =
                    allSkillModules.Where(m => preRequisiteModuleIds.Contains(m.moduleInfo.Module_ID))
                        .Select(m => new BasicModuleInfo
                        {
                            moduleId = m.moduleInfo.Module_ID,
                            name = m.moduleInfo.Module_Name
                        }).ToList();

                var activities = new List<ModuleActivity>();
                if (module.moduleInfo.Module_Type == (int)ModuleTypes.SELFPACED)
                {
                    activities.AddRange(module.activities);
                }

                var moduleTagMappings = (from moduleTagMap in module.moduleTagMappings
                                         select new ModuleTag
                                         {
                                             tagId = moduleTagMap.Tag_Id,
                                             tagName = moduleTagMap.Module_Tags.Tag_Name,
                                             isPrimary = moduleTagMap.Module_Tags.Is_Primary
                                         }).ToList();
                var moduleUdfMappings = (from moduleudfMap in module.moduleUdfMapping
                                         select new UserDefinedFieldListItem
                                         {
                                             fieldId = moduleudfMap.Field_Id,
                                             listItemId = moduleudfMap.List_Item_Id
                                         }).ToList();
                var discoverabilitySettings = new DiscoverabilitySettings
                {
                    moduleId = module.moduleInfo.Module_ID,
                    competencyLevel = module.moduleInfo.Target_Competency_Level,
                    isSelfEnrollmentAllowed = module.moduleInfo.Allow_Self_Enrollment,
                    searchKeyWords = module.moduleInfo.Search_Keywords,
                    moduleTags = moduleTagMappings,
                    udfValues = moduleUdfMappings
                };


                var moduleInfo = new SkillMasterDetailedModuleInfo
                {
                    moduleId = module.moduleInfo.Module_ID,
                    moduleType = module.moduleInfo.Module_Type,
                    moduleDueDate = AppHelpers.getDateInUTCFormatForClient(module.moduleInfo.Module_Due_Date),
                    estimatedTime = module.moduleInfo.Module_Est_Time,
                    state = module.moduleInfo.Module_State,
                    author = module.moduleInfo.Module_Author,
                    authorUserId = module.moduleInfo.Module_Author,
                    lessonId = module.moduleInfo.Module_LessonId,
                    authorName = module.user.firstName + " " + module.user.lastName,
                    name = module.moduleInfo.Module_Name,
                    description = module.moduleInfo.Module_Description,
                    activityCount = module.moduleInfo.Module_Activity_Count,
                    metaInformation = module.moduleInfo.Module_Metadata,
                    publishDate = AppHelpers.getDateInUTCFormatForClient(module.moduleInfo.Module_Publish_Date ?? module.moduleInfo.Updated_On), // Since Module_Publish_Date is NULLABLE
                    moduleImageUrl = !String.IsNullOrEmpty(module.moduleInfo.Module_Image_URL) ?
                        ioHelper.getAbsoluteUrl(module.moduleInfo.Module_Image_URL, false) : "",
                    preRequisiteModules = preRequisiteModules,
                    activities = activities,
                    liveClassConfig = liveClassConfig,
                    completedLearnersCount = module.completedLearnerCount,
                    allLearnersCount = module.allLearnersCount,
                    skillId = module.skillCourseId,
                    discoverabilityData = discoverabilitySettings
                };
                if (module.moduleInfo.Module_Type == (int)ModuleTypes.LIVE)
                {
                    var sessionEndTimeRecord = liveSessionEndTimeDetail.FirstOrDefault(p => p.liveSessionId == moduleInfo.lessonId);
                    moduleInfo.liveSessionEndTime = sessionEndTimeRecord != null ? AppHelpers.getDateInUTCFormatForClient(sessionEndTimeRecord.sessionEndTime) : null;
                }
                if (module.moduleInfo.Module_Type == (int)ModuleTypes.CLASSROOM)
                {
                    moduleInfo.moduleBatches = (from batch in module.modulebatches
                                                select new ModuleBatch
                                                {
                                                    batchEndDate = batch.Batch_End_Date,
                                                    batchId = batch.Batch_Id,
                                                    batchMetaData = batch.Batch_MetaData,
                                                    batchName = batch.Batch_Name,
                                                    batchStartDate = batch.Batch_Start_Date,
                                                    batchStatus = batch.Batch_Status
                                                }).ToList();

                    moduleInfo.moduleBatches.ForEach(batch =>
                    {
                        batch.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batch.batchStartDate);
                        batch.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batch.batchEndDate);
                    });
                }
                modulesList.Add(moduleInfo);
            }

            var allMoocModules = modulesList.Where(m => m.moduleType.Equals((int)ModuleTypes.MOOC))
                .ToList();

            /*if (allMoocModules.Any())
            {
                var moocSearchResult = new List<ModuleSearchingResult>();
                foreach (var module in allMoocModules)
                {
                    moocSearchResult.Add(new ModuleSearchingResult
                    {
                        lessonId = (int)module.lessonId,
                        moduleId = module.moduleId,
                        moduleType = (int)ModuleTypes.MOOC
                    });
                }
                modulesList =
                    DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules(modulesList, Db, sessionIdentity.User);
                foreach (var mooc in moocSearchResult)
                {
                    var individualMooc = allMoocModules.FirstOrDefault(m => m.moduleId == mooc.moduleId);
                    if (individualMooc != null) //it will not be null any point of time.
                    {
                        individualMooc.moocPartnerId = mooc.moocPartnerId;
                        individualMooc.moocCourseProviderName = mooc.moocCourseProviderName;
                        individualMooc.enrollmentUrl = mooc.enrollmentUrl;
                    }

                }

            }*/
            modulesList = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules(modulesList, Db, currUser);
            // The part below does not seem to be used any longer on client-side
            /*foreach (var user in modulesAndLearners.Skill_Users_Mapping)
            {
                if (user.User_Context_Id == (int)SkillEngagementTypes.LEARNER)
                {
                    skillDetailsSummary.users.Add(user.User_Id);
                }
            }*/
            return modulesList;
        }

        /*[IsUserLearnerforSkill]*/ //need this for exploration. Verify later
        [HttpGet, Route("api/module/getSkillDetailsSummaryForLearner/{skillId}")]
        public List<LearnerDetailedModuleInfo> getSkillDetailsSummaryForLearner(int skillId)
        {
            try{
                    var isContentRetirementEnabled = AppHelpers.IsContentRetirementEnabled(Db);
                    var isMultiSkillTaggingEnabled = AppHelpers.IsMultiSkillTaggingEnabled(Db);
                    string disprzSkillId = Db.Skills
                          .Where(s => s.Skill_ID == skillId)
                          .Select(s => s.Disprz_Skill_Id)
                          .FirstOrDefault()
                          ?.ToString();
                    string sortOrder = Request.GetQueryString("sortOrder");
                    var baseQuery = Db.Module_Audiences.Where(moduleAudience => moduleAudience.User_Id == userId);

                    // Apply skill filtering
                    if (isMultiSkillTaggingEnabled && !string.IsNullOrEmpty(disprzSkillId))
                    {
                        var getModuleRecordsForReclassifiedSkill = DBModuleEntityHelper.GetModuleRecordsForReclassifiedSkill(skillId, userId, dbPointer);

                        baseQuery = baseQuery.Where(moduleAudience =>
                            (moduleAudience.Modules.All_Skill_Ids).Contains(disprzSkillId) ||getModuleRecordsForReclassifiedSkill.Contains(moduleAudience.Module_ID));
                    }
                    else
                    {
                        baseQuery = baseQuery.Where(moduleAudience =>
                            moduleAudience.Modules.Skill_ID == skillId);
                    }

                    // Apply content retirement logic
                    if (isContentRetirementEnabled)
                    {
                        baseQuery = baseQuery.Where(moduleAudience =>
                            !(moduleAudience.Modules.Is_Retired ?? false) ||
                            moduleAudience.Modules.Removed_On == null ||
                            DbFunctions.DiffDays(DateTime.UtcNow, (DateTime)moduleAudience.Modules.Removed_On) >= 0);
                    }
                   var allSkillModules = (from moduleAudience in baseQuery
                                       select new
                                       {
                                           moduleInfo = moduleAudience.Modules,
                                            moduleUdfMappings = moduleAudience.Modules.Module_User_Defined_Field_Associations.Select(moduleudfMap => new UserDefinedFieldListItem
                                            {
                                                fieldId = moduleudfMap.Field_Id,
                                                listItemId = moduleudfMap.List_Item_Id
                                            }).ToList(),
                                            moduleTagMappings = moduleAudience.Modules.Module_Tag_Mapping.Select(moduleTagMap => new ModuleTag
                                            {
                                                tagId = moduleTagMap.Tag_Id,
                                                tagName = moduleTagMap.Module_Tags.Tag_Name,
                                                isPrimary = moduleTagMap.Module_Tags.Is_Primary
                                            }).ToList(),
                                            moduleAttributeValues = moduleAudience.Modules.Module_Attribute_Values.Select(moduleAttributeVal => new ModuleAttributeValue
                                            {
                                                moduleId = moduleAttributeVal.Module_Id,
                                                attributeValue = moduleAttributeVal.Attribute_Value,
                                                attributeId = moduleAttributeVal.Attribute_Id,
                                                attributeName = moduleAttributeVal.Module_Attribute_Definitions.Attribute_Name,
                                            }).ToList(),
                                            skillInfo = moduleAudience.Modules.Skills,
                                            modulePrerequisites = moduleAudience.Modules.Module_Prerequisites,
                                            metaInformation = moduleAudience.Modules.Module_Metadata,
                                            activities = moduleAudience.Modules.Module_Activities_Mapping.Select(a => new ModuleActivity
                                            {
                                                activityId = a.Activities.Activity_ID,
                                                activityType = a.Activities.Activity_Type_ID,
                                                mappingMetadata = a.Mapping_Meta_Data,
                                                volume = a.Activities.Activity_Volume ?? 0
                                            }),
                                            completedLearnerCount = moduleAudience.Modules.Module_Audiences.Count(audience => audience.Is_Complete),
                                            liveModuleConfiguration = moduleAudience.Modules.Live_Module_Configuration,
                                            moduleAudience
                                        }).ToList();
                    var orderedModules = allSkillModules.OrderBy(m => m.moduleInfo.Module_Order).OrderBy(m => m.moduleInfo.Module_Name.ToLower().Trim());
                    switch (sortOrder)
                    {
                        case "dueDate":
                            allSkillModules = orderedModules.OrderBy(m => m.moduleAudience.Completion_Due_Date).ToList();
                            break;
                        case "enrollmentDate":
                            allSkillModules = orderedModules.OrderBy(m => m.moduleAudience.Published_On).ToList();
                            break;
                        case "recentlyAccessed":
                            allSkillModules = orderedModules.OrderByDescending(m => m.moduleAudience.Last_Accessed_On).ToList();
                            break;
                        case "dueDateDesc":
                            allSkillModules = orderedModules.OrderByDescending(m => m.moduleAudience.Completion_Due_Date).ToList();
                            break;
                        case "enrollmentDateDesc":
                            allSkillModules = orderedModules.OrderByDescending(m => m.moduleAudience.Published_On).ToList();
                            break;
                        default:
                            allSkillModules = orderedModules.ToList();
                            break;
                    }
                    var prerequisiteModuleIds = new List<int>();

                allSkillModules.ForEach(module =>
                {
                    if (module.moduleInfo.Module_Type == (int)ModuleTypes.SELFPACED)
                    {
                        prerequisiteModuleIds.AddRange(module.modulePrerequisites.Select(a => a.Prerequesite_Module_Id).ToList());
                    }
                });

                var allPreRequisiteModules = new List<PreRequisiteModuleDetails>();

                if (prerequisiteModuleIds.Any())
                {
                    allPreRequisiteModules = DBModuleEntityHelper.GetPrerequisiteModuleCompletionStatus(prerequisiteModuleIds, userId, dbPointer);

                }

                var modulesList = new List<LearnerDetailedModuleInfo>();
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                LiveClassConfig liveModuleConfig = null;
                var moduleIds = allSkillModules.Where(p => p.moduleInfo.Module_Type == (int)ModuleTypes.LIVE)
                    .Where(p => (p.moduleInfo.Module_LessonId != null && p.moduleInfo.Module_LessonId > 0) || p.moduleInfo.Provider_Meeting_Id != "")
                    .Select(p => p.moduleInfo.Module_ID).ToList();
                var liveSessionRecordingStatus = new List<LiveSessionRecordingStatus>();
                var liveModuleCompletionThresholdValue = DBEntityHelper.getLiveModuleCompletionThreshold(Db);
                if (moduleIds.Count > 0)
                {
                    liveModuleConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
                    liveSessionRecordingStatus = LiveMicroServiceHelper.getLiveSessionRecordingStatus(moduleIds, dbPointer, accessTokenString);
                }
                foreach (var module in allSkillModules)
                {
                    // Ignore SelfPaced modules that are in DRAFT state and REOPENED state
                    var isSelfPacedModule = module.moduleInfo.Module_Type == (int)ModuleTypes.SELFPACED;
                    var isClassRoomModule = module.moduleInfo.Module_Type == (int)ModuleTypes.CLASSROOM;
                    var isMoocModule = module.moduleInfo.Module_Type == (int)ModuleTypes.MOOC;
                    var moduleStatus = module.moduleInfo.Module_State;
                    if (isSelfPacedModule && moduleStatus != (int)ModuleStates.PUBLISHED && moduleStatus != (int)ModuleStates.REPUBLISHED)
                    {
                        continue;
                    }

                    if (isClassRoomModule && moduleStatus != (int)ModuleStates.PUBLISHED && moduleStatus != (int)ModuleStates.COMPLETED)
                    {
                        continue;
                    }


                    // The call to DBEntityHelper.getPeerDetails will return a List of Integers.
                    // First would be peerCount, second would be peerAheadCount, third would be completedActivitiescount
                    List<int> moduleSummary = isSelfPacedModule
                        ? DBEntityHelper.getPeerDetails(Db, module.moduleInfo.Module_ID, userId)
                        : new List<int> { 0, 0, 0 };
                    double completedActivitiesCount = moduleSummary[2];
                    var activityIds = module.activities.Select(a => a.activityId).ToList();
                    if (isSelfPacedModule && module.moduleInfo.Module_Activity_Count == 1)
                    {
                        if (completedActivitiesCount == 0)
                        {
                            var learnerAnalyticsRecords = (from learnerAnalytics in Db.Learner_Activity_Analytics where activityIds.Contains(learnerAnalytics.Activity_Id) && learnerAnalytics.User_Id == userId select learnerAnalytics).Any();
                            if (learnerAnalyticsRecords)
                            {
                                completedActivitiesCount = 0.5; // Assigning a non-zero value to this property for client-side consumption.
                            }
                        }
                    }

                    if (isMoocModule)
                    {
                        module.moduleInfo.Module_Activity_Count = 1;
                        completedActivitiesCount = module.moduleAudience.Completion_Percentage / 100;
                    }



                    var preRequisiteModuleIds = module.modulePrerequisites.GetProperties(m => m.Prerequesite_Module_Id);
                    var uncompletedPreRequistesModules = new List<BasicModuleInfo>();
                    preRequisiteModuleIds.ForEach(preReqModulId =>
                    {
                        var noncompletedModule = allPreRequisiteModules.Where(a => a.moduleId == preReqModulId && !a.isComplete).FirstOrDefault();

                        if (noncompletedModule != null)
                        {
                            uncompletedPreRequistesModules.Add(new BasicModuleInfo
                            {
                                name = noncompletedModule.moduleName,
                                moduleId = noncompletedModule.moduleId
                            });
                        }
                    });

                    var activities = new List<ModuleActivity>();
                    if (isSelfPacedModule || isClassRoomModule)
                    {
                        activities.AddRange(module.activities);
                    }

                    DateTime? dueDateForLearner = module.moduleAudience.Completion_Due_Date;
                    var isInWaitlist = false;
                    var batchDetail = new ModuleBatch();
                    if (isClassRoomModule)
                    {
                        var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(module.moduleAudience.Audience_Metadata);
                        if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.WAITING)
                        {
                            isInWaitlist = true;
                            if (moduleStatus == (int)ModuleStates.COMPLETED)
                            {
                                continue;
                            }
                        }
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
                        if (batchDetail != null && batchDetail.batchStatus == (int)ModuleStates.DRAFT)
                        {
                            continue;
                        }
                        if (batchDetail != null)
                        {
                            batchDetail.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchStartDate);
                            batchDetail.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchEndDate);
                        }
                    }
                    var liveModuleConfigRecord = module.liveModuleConfiguration.FirstOrDefault();

                    var modulePublishedOn = module.moduleAudience.Published_On; // For SP, MOOC and ILT take this date when it was assigned to learner
                    if (module.moduleInfo.Module_Type == (int)ModuleTypes.LIVE && module.moduleInfo.Module_Publish_Date != null)
                    {
                        modulePublishedOn = (DateTime)module.moduleInfo.Module_Publish_Date; // When the live session happened
                    }
                    var learnerSkillModule = new LearnerDetailedModuleInfo
                    {
                        moduleId = module.moduleInfo.Module_ID,
                        discoverabilityData = new DiscoverabilitySettings
                        {
                            moduleId = module.moduleInfo.Module_ID,
                            competencyLevel = module.moduleInfo.Target_Competency_Level,
                            isSelfEnrollmentAllowed = module.moduleInfo.Allow_Self_Enrollment,
                            moduleTags = module.moduleTagMappings,
                            searchKeyWords = module.moduleInfo.Search_Keywords,
                            udfValues = module.moduleUdfMappings,
                            moduleAttributeValues = module.moduleAttributeValues
                        },
                        programId = module.skillInfo.Program_Id,
                        enrollmentType = module.moduleAudience.Enrollment_Type,
                        skillId = module.moduleInfo.Skill_ID,
                        name = module.moduleInfo.Module_Name,
                        description = module.moduleInfo.Module_Description,
                        skillName = module.skillInfo.Skill_Name,
                        publishDate = AppHelpers.getDateInUTCFormatForClient(modulePublishedOn),
                        moduleDueDate = AppHelpers.getDateInUTCFormatForClient(dueDateForLearner),
                        completedOn = AppHelpers.getDateInUTCFormatForClient(module.moduleAudience.Completed_On),
                        startedOn = AppHelpers.getDateInUTCFormatForClient(module.moduleAudience.Started_On),
                        completedActivitiesCount = completedActivitiesCount,
                        activityCount = module.moduleInfo.Module_Activity_Count,
                        moduleType = module.moduleInfo.Module_Type,
                        peersAheadCount = moduleSummary[1],
                        peersCount = moduleSummary[0],
                        isInWaitlist = isInWaitlist,
                        canViewReplay = canUserViewReplay(module.moduleAudience, liveModuleConfigRecord),
                        preRequisiteModules = uncompletedPreRequistesModules,
                        metaInformation = module.metaInformation,
                        completedLearnersCount = module.completedLearnerCount,
                        lessonId = module.moduleInfo.Module_LessonId,
                        estimatedTime = module.moduleInfo.Module_Est_Time,
                        audienceMeta = module.moduleAudience.Audience_Metadata,
                        participationLog = module.moduleAudience.Participation_Log,
                        activities = activities,
                        moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(module.moduleInfo.Module_Image_URL, false),
                        batchInfo = batchDetail,
                        isComplete = module.moduleAudience.Is_Complete,
                        state = module.moduleInfo.Module_State,
                        completionPercentage = module.moduleAudience.Completion_Percentage,
                        isEnrolledAlready = (module.moduleAudience != null),
                        moduleCost = module.moduleInfo.Module_Cost,
                        isRetired = module.moduleInfo.Is_Retired,
                        removedOn = module.moduleInfo.Removed_On,
                        versionName = module.moduleInfo.Version_Name,
                        versionNumber = module.moduleInfo.Version_Number,
                        isMappedUnderJourney = DBEntityHelper.isLearnerAndModuleMappedToJourney(userId, module.moduleInfo.Module_ID, Db)
                    };

                    var isAccessible = true;
                    if (learnerSkillModule.moduleType == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(learnerSkillModule.metaInformation))
                    {
                        var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(learnerSkillModule.metaInformation);
                        isAccessible = (!moduleMeta.isDueLockNeeded || (moduleMeta.isDueLockNeeded && DateTime.UtcNow < learnerSkillModule.moduleDueDate) || learnerSkillModule.isComplete);
                    }

                    var isRetired = module.moduleInfo.Removed_On != null && (DateTime.UtcNow - (DateTime)module.moduleInfo.Removed_On).TotalDays >= 0;
                    if (isContentRetirementEnabled && isAccessible && (learnerSkillModule.moduleType == (int)ModuleTypes.SELFPACED || learnerSkillModule.moduleType == (int)ModuleTypes.MOOC) && isRetired)
                    {
                        isAccessible = false;
                    }

                    learnerSkillModule.isAccessible = isAccessible;

                    if (module.moduleInfo.Module_Type == (int)ModuleTypes.LIVE)
                    {
                        var recordingData = liveSessionRecordingStatus.FirstOrDefault(p => p.liveSessionId == module.moduleInfo.Module_LessonId);
                        learnerSkillModule.liveClassConfig = liveModuleConfig;// DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
                        learnerSkillModule.isRecordingAvailable = learnerSkillModule.completionPercentage < liveModuleCompletionThresholdValue && recordingData != null && recordingData.isRecordingAvailable;
                    }
                    modulesList.Add(learnerSkillModule);
                }

                modulesList = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules<LearnerDetailedModuleInfo>(modulesList, Db, currUser);

                var ioHelper = AppHelpers.getIoHelper();
                modulesList.ForEach(result =>
                {
                    result.moduleImageUrl = ioHelper.getAbsoluteUrl(result.moduleImageUrl, false);
                });
                return modulesList;
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error Occurred in getSkillDetailsSummaryForLearner API.", ex, new { skillId, userId }, dbPointer);
                throw;
            }
        }

        #endregion

        [HttpGet, Route("api/module/getSkillDetailsSummaryForExplore/{skillId}")]
        public List<LearnerDetailedModuleInfo> getSkillDetailsSummaryForExplore(int skillId)
        {
            var isContentRetirementEnabled = AppHelpers.IsContentRetirementEnabled(Db);
            var allowedModuleStates = new List<int> { (int)ModuleStates.PUBLISHED, (int)ModuleStates.REPUBLISHED };
            var allSkillModules = (from module in Db.Modules.Include("Module_Tag_Mapping")
                                   where module.Skill_ID == skillId &&
                                       module.Allow_Self_Enrollment &&
                                       allowedModuleStates.Contains(module.Module_State)
                                   select new
                                   {
                                       moduleInfo = module,
                                       activities = module.Module_Activities_Mapping.Select(a => new ModuleActivity
                                       {
                                           activityId = a.Activities.Activity_ID,
                                           activityType = a.Activities.Activity_Type_ID,
                                           volume = a.Activities.Activity_Volume ?? 0
                                       })
                                   }).ToList();

            var modulesList = new List<LearnerDetailedModuleInfo>();
            foreach (var module in allSkillModules)
            {
                var isSelfPacedModule = module.moduleInfo.Module_Type == (int)ModuleTypes.SELFPACED;
                var activities = new List<ModuleActivity>();
                if (isSelfPacedModule)
                {
                    activities.AddRange(module.activities);
                }

                var learnerSkillModule = new LearnerDetailedModuleInfo(module.moduleInfo)
                {
                    metaInformation = module.moduleInfo.Module_Metadata,
                    activities = activities,
                    skillName = module.moduleInfo.Skills.Skill_Name,
                    discoverabilityData = new DiscoverabilitySettings
                    {
                        isSelfEnrollmentAllowed = module.moduleInfo.Allow_Self_Enrollment,
                        competencyLevel = module.moduleInfo.Target_Competency_Level,
                        searchKeyWords = module.moduleInfo.Search_Keywords,
                        moduleTags = module.moduleInfo.Module_Tag_Mapping.Select(tag => new ModuleTag
                        {
                            tagId = tag.Module_Tags.Tag_Id,
                            tagName = tag.Module_Tags.Tag_Name,
                            isPrimary = tag.Module_Tags.Is_Primary
                        }).ToList()
                    },
                    versionNumber = module.moduleInfo.Version_Number,
                    versionName = module.moduleInfo.Version_Name,
                    parentModuleId = module.moduleInfo.Parent_Module_Id
                };
                if (module.moduleInfo.Module_Type == (int)ModuleTypes.LIVE)
                {
                    learnerSkillModule.liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
                }

                var isAccessible = true;
                if (learnerSkillModule.moduleType == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(learnerSkillModule.metaInformation))
                {
                    var moduleMeta = !string.IsNullOrEmpty(learnerSkillModule.metaInformation) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(learnerSkillModule.metaInformation) : new ClassRoomMetaData();
                    isAccessible = (!moduleMeta.isDueLockNeeded || (moduleMeta.isDueLockNeeded && DateTime.UtcNow < learnerSkillModule.moduleDueDate) || learnerSkillModule.isComplete);
                }

                var isRetired = module.moduleInfo.Removed_On != null && (DateTime.UtcNow - (DateTime)module.moduleInfo.Removed_On).TotalDays >= 0;
                if (isContentRetirementEnabled && isAccessible && (learnerSkillModule.moduleType == (int)ModuleTypes.SELFPACED || learnerSkillModule.moduleType == (int)ModuleTypes.MOOC) && isRetired)
                {
                    isAccessible = false;
                }

                learnerSkillModule.isAccessible = isAccessible;

                modulesList.Add(learnerSkillModule);
            }

            if (modulesList.Any()) // Filter out the modulesList by module discoverability for this user
            {

                var modulesForFilteringOperation = modulesList.Select(m => new ModuleSearchingResult
                {
                    moduleId = m.moduleId,
                    discoverabilityData = m.discoverabilityData,
                    metaInformation = m.metaInformation
                }).ToList();
                var userDiscoverableModules = DBEntityHelper.filterOutPerDiscoverabilitySettings(Db, modulesForFilteringOperation, userId);
                var userDiscoverableModuleIds = userDiscoverableModules.Select(m => m.moduleId);
                modulesList = modulesList.Where(m => userDiscoverableModuleIds.Contains(m.moduleId)).ToList();
            }
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            modulesList = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules<LearnerDetailedModuleInfo>(modulesList, Db, currUser);

            return modulesList;
        }

        #region All Skill Modules For calendar list view

        [HttpGet, Route("api/module/getAllSkillDetailsSummaryForSkillMaster")]
        public List<SkillMasterDetailedModuleInfo> getAllSkillDetailsSummaryForSkillMaster()
        {

            var learnerDetailedModuleInfo = new List<SkillMasterDetailedModuleInfo>();
            // Get all skills for this user
            var allSkills = (from skillUserMapping in Db.Skill_Users_Mapping
                             where skillUserMapping.User_Id.Equals(userId) &&
                                   skillUserMapping.User_Context_Id.Equals((int)SkillEngagementTypes.SKILLMASTER)
                             select new
                             {
                                 skillUserMapping.Skills.Skill_ID,
                                 skillUserMapping.Skills.Skill_Name
                             }).ToList();

            // TODO: This is a slightly expensive way to retrieve all the Data for each skill
            foreach (var skill in allSkills)
            {
                var skillDetails = this.getSkillDetailsSummaryForSkillMaster(skill.Skill_ID);
                skillDetails.ForEach(m =>
                {
                    m.skillId = skill.Skill_ID;
                    m.skillName = skill.Skill_Name;
                });
                learnerDetailedModuleInfo.AddRange(skillDetails);
            }

            return learnerDetailedModuleInfo;
        }

        [HttpGet, Route("api/module/getAllSkillDetailsSummaryForLearner")]
        public List<LearnerDetailedModuleInfo> getAllSkillDetailsSummaryForLearner()
        {
            var modulesList = new List<LearnerDetailedModuleInfo>();

            // Get all skills for this user
            var allSkills = (from skillUserMapping in Db.Skill_Users_Mapping
                             where skillUserMapping.User_Id.Equals(userId) &&
                                   skillUserMapping.User_Context_Id.Equals((int)SkillEngagementTypes.LEARNER)
                             select new
                             {
                                 skillUserMapping.Skills.Skill_ID,
                                 skillUserMapping.Skills.Skill_Name
                             }).ToList();

            // TODO: This is a slightly expensive way to retrieve all the Data for each skill
            foreach (var skill in allSkills)
            {
                var skillDetails = this.getSkillDetailsSummaryForLearner(skill.Skill_ID);
                skillDetails.ForEach(m =>
                {
                    m.skillId = skill.Skill_ID;
                    m.skillName = skill.Skill_Name;
                });
                modulesList.AddRange(skillDetails);
            }

            return modulesList;
        }

        #endregion

        [HttpGet, Route("api/module/getModuleDetailsSummaryForLearner/{moduleId}")]
        public LearnerSkillModule getModuleDetailsSummaryForLearner(int moduleId)
        {

            var ioHelper = AppHelpers.getIoHelper();
            var module = Db.Modules.Include("Module_Audiences").FirstOrDefault(s => s.Module_ID == moduleId);

            var audienceRecord = module.Module_Audiences.FirstOrDefault(m => m.Module_ID == module.Module_ID && m.User_Id == userId);

            // The call to DBEntityHelper.getPeerDetails will return a List of Integers.
            // First would be peerCount, second would be peerAheadCount, third would be completedActivitiescount
            List<int> moduleSummary = module.Module_Type == (int)ModuleTypes.SELFPACED
                ? DBEntityHelper.getPeerDetails(Db, module.Module_ID, userId)
                : new List<int> { 0, 0, 0 };

            // TODO: Is this okay?
            var preRequisiteModuleIds = module.Module_Prerequisites.GetProperties(m => m.Prerequesite_Module_Id);
            var preRequisiteModules =
                Db.Modules.Where(m => preRequisiteModuleIds.Contains(m.Module_ID))
                    .Select(m => new SkillModule
                    {
                        moduleId = m.Module_ID,
                        name = m.Module_Name
                    }).ToList();

            DateTime? dueDateForLearner = audienceRecord.Completion_Due_Date;

            var liveModuleConfigRecord = module.Live_Module_Configuration.FirstOrDefault();
            var learnerSkillModule = new LearnerSkillModule(module)
            {
                completionDueDate = dueDateForLearner,
                completedActivitiesCount = moduleSummary[2],
                peersAheadCount = moduleSummary[1],
                peersCount = moduleSummary[0],
                canViewReplay = canUserViewReplay(audienceRecord, liveModuleConfigRecord),
                preRequisiteModules = preRequisiteModules,
                skillCourseId = module.Skills.Skill_CourseId
            };

            return learnerSkillModule;

        }

        [HttpGet, Route("api/module/getPreRequisiteModuleDetails")]
        public List<LearnerDetailedModuleInfo> getPreRequisiteModuleDetails()
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            var preRequisiteModuleIds = (from module in Db.Module_Prerequisites
                                         where module.Module_Id == moduleId
                                         select module.Prerequesite_Module_Id).ToList();
            return DBModuleEntityHelper.getUserModulesDetail(preRequisiteModuleIds, userId, dbPointer);
        }

        [HttpGet, Route("api/module/getModuleDetailsSummaryForSkillMaster/{moduleId}")]
        public SkillModule getModuleDetailsSummaryForSkillMaster(int moduleId)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var module = (from moduleRecord in Db.Modules
                          join provider in Db.Content_Providers_Modules_View on moduleRecord.Module_ID equals provider.Module_ID
                          join program in Db.Programs on moduleRecord.Skills.Program_Id equals program.Program_Id
                          where moduleRecord.Module_ID == moduleId
                          select new
                          {
                              module = moduleRecord,
                              moocPartnerId = provider.Provider_Id,
                              completedCount = moduleRecord.Module_Audiences.Count(a=> a.Is_Complete),
                              allCount = moduleRecord.Module_Audiences.Count(),
                              moduleUdfMappings = moduleRecord.Module_User_Defined_Field_Associations.Select(moduleudfMap => new UserDefinedFieldListItem
                              {
                                  fieldId = moduleudfMap.Field_Id,
                                  listItemId = moduleudfMap.List_Item_Id
                              }).ToList(),
                              moduleTagMappings = moduleRecord.Module_Tag_Mapping.Select(moduleTagMap => new ModuleTag
                              {
                                  tagId = moduleTagMap.Tag_Id,
                                  tagName = moduleTagMap.Module_Tags.Tag_Name,
                                  isPrimary = moduleTagMap.Module_Tags.Is_Primary
                              }).ToList(),
                              moduleAttributes = moduleRecord.Module_Attribute_Values.Select(attribute => new ModuleAttributeValue
                              {
                                  attributeId = attribute.Attribute_Id,
                                  attributeName = attribute.Module_Attribute_Definitions.Attribute_Name,
                                  attributeValue = attribute.Attribute_Value
                              }).ToList(),
                              skillUserMappingCount = moduleRecord.Skills.Skill_Learners_Count,
                              modulePrerequisites = moduleRecord.Module_Prerequisites,
                              moduleActivitiesMapping = moduleRecord.Module_Activities_Mapping,
                              programId = program.Program_Id,
                              programType = program.Program_Type,
                              skillName = moduleRecord.Skills.Skill_Name,
                              skillCourseId = moduleRecord.Skills.Skill_CourseId,
                              user = moduleRecord.Users,
                              isAccessible = moduleRecord.Skills.Skill_Users_Mapping.Any(s => s.User_Id.Equals(userId) && s.User_Context_Id.Equals((int)SkillEngagementTypes.SKILLMASTER))
                                              || moduleRecord.Skills.Skill_Created_By.Equals(userId),
                              programName = program.Program_Name
                          }).FirstOrDefault();

            DateTime? endTimeForSession = null;
            string recordingUrl = "";
            bool isVersionEnabled = AppHelpers.IsVersionEnabled(dbPointer);
            List<VersionDetail> versionlist = new List<VersionDetail>();
            if (isVersionEnabled && module.module.Module_Type == (int)ModuleTypes.SELFPACED && module.module.Parent_Module_Id != null)
            {
                versionlist = DBModuleEntityHelper.GetAvailableVersionsOfModule((int)module.module.Parent_Module_Id, dbPointer, userId);
            }
            if (module.module.Module_Type == (int)ModuleTypes.LIVE)
            {
                var endTimeForLiveSession = LiveMicroServiceHelper.getEndTimeForLiveSessions(new List<int> { module.module.Module_ID }, dbPointer, accessTokenString);
                var endTimeRecord = endTimeForLiveSession.FirstOrDefault(p => ((p.liveSessionId > 0 && p.liveSessionId == module.module.Module_LessonId) || p.moduleId == module.module.Module_ID));
                if (endTimeRecord != null)
                {
                    endTimeForSession = endTimeRecord.sessionEndTime;
                }
            }
            var imageUrl = !String.IsNullOrEmpty(module.module.Module_Image_URL) ?
                    ioHelper.getAbsoluteUrl(module.module.Module_Image_URL, false) : "";
            if (module.module.Module_Type == (int)ModuleTypes.MOOC)
            {
                var moocCatelog = (from moocCourse in Db.MOOC_Course_Catalog where moocCourse.MOOC_Course_ID == module.module.Module_LessonId select moocCourse).FirstOrDefault();
                if (moocCatelog != null)
                {
                    imageUrl = moocCatelog.Course_Poster_Image;
                }
            }
            var moduleAttachments = new List<FileAttachment>();
            var batchInfo = new ModuleBatch();
            if (module.module.Module_Type == (int)ModuleTypes.CLASSROOM)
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

            var preRequisiteModuleIds = module.modulePrerequisites.GetProperties(m => m.Prerequesite_Module_Id);
            var preRequisiteModules =
                Db.Modules.Where(m => preRequisiteModuleIds.Contains(m.Module_ID))
                    .Select(m => new SkillModule
                    {
                        moduleId = m.Module_ID,
                        name = m.Module_Name,
                        versionNumber = (int)m.Version_Number,
                        latestVersionId = (int)m.Latest_Version_Id
                    }).ToList();

            var discoverabilitySettings = new DiscoverabilitySettings
            {
                moduleId = module.module.Module_ID,
                competencyLevel = module.module.Target_Competency_Level,
                isSelfEnrollmentAllowed = module.module.Allow_Self_Enrollment,
                moduleTags = module.moduleTagMappings,
                searchKeyWords = module.module.Search_Keywords,
                udfValues = module.moduleUdfMappings,
                moduleAttributeValues = module.moduleAttributes
            };

            var learnerWalletApplicationSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.LEARNING_WALLET_CONFIGURATION, Db);
            var learnerWalletSettingObject = JsonConvert.DeserializeObject<LearningWalletConfiguration>(learnerWalletApplicationSetting.Setting_Value);
            var moduleInfo = new BasicModuleInfo { moduleId = module.module.Module_ID };
            if (learnerWalletSettingObject.enabled)
            {
                var partnerId = 0;
                if (module.module.Module_Type == (int)ModuleTypes.MOOC)
                {
                    var moocCatalog = (from moocCourse in Db.MOOC_Course_Catalog
                                       where moocCourse.MOOC_Course_ID == module.module.Module_LessonId
                                       select new
                                       {
                                           moocPartnerId = moocCourse.Partner_ID
                                       }).FirstOrDefault();
                    if (moocCatalog != null)
                    {
                        partnerId = moocCatalog.moocPartnerId;
                    }
                }
                else if (module.module.Module_Type == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(module.module.Module_Metadata))
                {
                    var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(module.module.Module_Metadata);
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
                moduleInfo = DBModuleEntityHelper.populateModulePrice(new BasicModuleInfo { moduleId = module.module.Module_ID, moduleType = module.module.Module_Type, moocPartnerId = partnerId }, providerModulePricings);
            }

            var clientEntitlements = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.CLIENT_ENTITLEMENTS, Db);
            var isContentPermissionsEnabled = JsonConvert.DeserializeObject<ClientEntitlements>(clientEntitlements.Setting_Value).WebEntitlements.IsContentPermissionsEnabled;
            if (isContentPermissionsEnabled && (module.module.Module_LessonId.HasValue && module.module.Module_LessonId > 0))
            {
                discoverabilitySettings.contentPermissionUdfValues = DBModuleEntityHelper.getUDFValuesForMoocPartner(dbPointer, module.moocPartnerId);
            }
            var moocPartnerMeta = DBModuleEntityHelper.getModuleProviderMetaData(Db, module.module.Module_Metadata);
            VersionDetail versionDetail = new VersionDetail();

            if (isVersionEnabled && module.module.Version_Number != null)
            {
                var metaData = !string.IsNullOrEmpty(module.module.Module_Metadata) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(module.module.Module_Metadata) : new ClassRoomMetaData();
                versionDetail = new VersionDetail
                {
                    moduleId = module.module.Module_ID,
                    versionName = module.module.Version_Name,
                    versionNumber = (int)module.module.Version_Number,
                    parentModuleId = (int)module.module.Parent_Module_Id,
                    versionModuleState = (int)module.module.Module_State,
                    isVersionReopened = metaData.isReopened
                };
            }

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

            var result = new SkillModule
            {
                moduleId = module.module.Module_ID,
                skillId = module.module.Skill_ID,
                moduleType = module.module.Module_Type,
                moduleDueDate = AppHelpers.getDateInUTCFormatForClient(module.module.Module_Due_Date),
                preModuleCount = module.moduleActivitiesMapping.Count(m => m.Mapping_Type == (int)ActivityMappingTypes.PRE_MODULE),
                postModuleCount = module.moduleActivitiesMapping.Count(m => m.Mapping_Type == (int)ActivityMappingTypes.POST_MODULE),
                materialCount = module.moduleActivitiesMapping.Count(m => m.Mapping_Type == (int)ActivityMappingTypes.TRAINING_MATERIAL),
                estimatedTime = module.module.Module_Est_Time,
                state = module.module.Module_State,
                batchInfo = batchInfo,
                author = module.module.Module_Author,
                lessonId = module.module.Module_LessonId,
                autoPublish = module.module.Module_Auto_Publish,
                authorUserId = module.user.User_Id,
                authorName = module.user.Display_Name,
                name = module.module.Module_Name,
                description = module.module.Module_Description,
                activityCount = module.module.Module_Activity_Count,
                attachments = moduleAttachments,
                moduleImageUrl = imageUrl,
                versionDetail = versionDetail,
                versionList = versionlist,
                metaInformation = module.module.Module_Metadata,
                providerMeta = moocPartnerMeta,
                publishDate = AppHelpers.getDateInUTCFormatForClient(module.module.Module_Publish_Date),
                preRequisiteModules = preRequisiteModules,
                preRequisiteCount = preRequisiteModules.Count(),
                skillLearnerCount = module.skillUserMappingCount,
                moduleRemedials = module.module.Module_Remedial_Courses.Select(moduleRecord => new SkillModule
                {
                    moduleId = moduleRecord.Remedial_Module_Id,
                    name = moduleRecord.Modules1.Module_Name // Modules1 is the Reference of remedial module
                }).ToList(),
                skillName = module.skillName,
                programId = module.programId,
                programType = module.programType,
                programName = module.programName,
                liveSessionEndTime = AppHelpers.getDateInUTCFormatForClient(endTimeForSession),
                skillCourseId = module.skillCourseId,
                discoverabilityData = discoverabilitySettings,
                moduleCompletionDays = module.module.Module_Completion_Days,
                modulePrice = moduleInfo.modulePrice,
                rewardPoint = moduleInfo.rewardPoint,
                providerMeetingId = module.module.Provider_Meeting_Id,
                isAccessible = module.isAccessible,
                recordingUrl = recordingUrl,
                moocPartnerId = module.moocPartnerId,
                completedLearnersCount = module.completedCount,
                allLearnersCount = module.allCount,
                moduleCost = module.module.Module_Cost,
                skillUserDetails = skillUserDetails,
            };


            var moduleLeaderboardPoints = DBModuleEntityHelper.getLeaderBoardOverRideRecord(dbPointer, result);
            result.moduleLeaderboardPoints = moduleLeaderboardPoints;
            return result;
        }

        private bool canUserViewReplay(Module_Audiences audienceRecord, Live_Module_Configuration liveModuleConfigRecord)
        {
            if (liveModuleConfigRecord == null)
            {
                return true;
            }
            else
            {
                if (liveModuleConfigRecord.Replay_Accessibility_Status == 3)
                {
                    return false;
                }
                else
                {
                    if (liveModuleConfigRecord.Replay_Availability_Status == 1)
                    {
                        return audienceRecord.Is_Replay_Accessible ?? false;
                    }
                    else
                    {
                        var canAccessNow = liveModuleConfigRecord.Available_From <= DateTime.UtcNow &&
                            DateTime.UtcNow <= liveModuleConfigRecord.Available_Until;
                        return (audienceRecord.Is_Replay_Accessible ?? false) && canAccessNow;
                    }
                }
            }
        }

        #region Module update and publish flow
        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/module/update")]
        public async Task<bool> update(SkillModuleUpdateRequest moduleRequest)
        {
            if (moduleRequest.moduleId == 0)
            {
                return false;
            }
            if (moduleRequest.moduleImageUrl.IsValidUrl() && moduleRequest.moduleType != (int)ModuleTypes.MOOC)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
            }
            AppHelpers.ValidateRequestforFormulaInjection(moduleRequest);
            List<Modules> modules = new List<Modules>();
            bool isVersionEnabled = AppHelpers.IsVersionEnabled(dbPointer);

            //If Versioning is enabled the filter out modules based on parentmoduleId
            if (isVersionEnabled && moduleRequest.versionDetail.parentModuleId != null && moduleRequest.versionDetail.parentModuleId != 0)
            {
                modules = Db.Modules.Where(m => m.Parent_Module_Id.HasValue && m.Parent_Module_Id.Value == moduleRequest.versionDetail.parentModuleId).ToList();
            }
            else //fetch all the modules
            {
                modules = Db.Modules.Where(m => m.Module_ID == moduleRequest.moduleId).ToList();
            }

            if (!modules.Any())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No module exists with Module Id: {moduleRequest.moduleId}");
            }

            var moduleIds = modules.Select(a => a.Module_ID).ToList();

            var moduleMeta = (!string.IsNullOrEmpty(moduleRequest.metaInformation)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleRequest.metaInformation) : new ClassRoomMetaData();

            await DBEntityHelper.UpdateModuleDetails(moduleRequest, moduleIds, dbPointer);

            foreach (var module in modules)
            {
                if (moduleRequest.evaluationId > 0 && (!module.Module_Name.Equals(moduleRequest.name) || !module.Module_Description.Equals(moduleRequest.description)))
                {
                    moduleRequest.name = !module.Module_Name.Equals(moduleRequest.name) ? moduleRequest.name : "";
                    moduleRequest.description = !module.Module_Description.Equals(moduleRequest.description) ? moduleRequest.description : "";
                    DBModuleEntityHelper.updateEvaluationNameAndDescription(dbPointer, accessTokenString, moduleRequest.name, moduleRequest.description, moduleRequest.moduleId);
                }

                if (!String.IsNullOrEmpty(module.Module_Image_URL))
                {

                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(module.Module_Image_URL, false, false);
                    if (module.Module_Image_URL.EndsWith(".png"))
                    {
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(module.Module_Image_URL.Replace(".png", "_Poster.png"), false, false);
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(module.Module_Image_URL.Replace(".png", "_Poster_Mobile.png"), false, false);
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(module.Module_Image_URL.Replace(".png", "_th.png"), false, false);
                    }
                    else
                    {
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(module.Module_Image_URL.Replace(".jpg", "_Poster.jpg"), false, false);
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(module.Module_Image_URL.Replace(".jpg", "_Poster_Mobile.jpg"), false, false);
                        AppHelpers.getIoHelper().deleteFilesFromBlobPath(module.Module_Image_URL.Replace(".jpg", "_th.jpg"), false, false);
                    }

                    module.Module_Image_URL = "";
                }

                if (!String.IsNullOrEmpty(moduleRequest.moduleImageUrl) && !moduleRequest.moduleImageUrl.StartsWith("http"))
                {
                    module.Module_Image_URL = moduleRequest.moduleImageUrl;
                }

                Db.SaveChanges();
            }



            //Below flow will be executed only if module is versioned and has more than one moduleId which is version
            if (isVersionEnabled && moduleRequest.moduleType == (int)ModuleTypes.SELFPACED && moduleMeta.versionSetting.isVersionEnabled && moduleIds.Count > 1)

            {
                var maxVersionModuleId = await DBModuleEntityHelper.GetMaxVersionModuleIdAsync((int)moduleRequest.versionDetail.parentModuleId, dbPointer);
                moduleIds = new List<int>() { maxVersionModuleId };
            }

            IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onModuleBulkUpdate(dbPointer, moduleIds));

            return true;
        }

        [HttpGet, Route("api/module/delete/{moduleId}")]
        public async Task<bool> delete(int moduleId)
        {
            if (DBEntityHelper.isModuleMappedToJourney(moduleId, Db, (int)JourneyTypes.PERSONALISED))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.MethodNotAllowed, "MODULE_MAPPED_IN_ADAPTIVE_JOURNEY", "This Module is part of a journey");
            }
            if (DBEntityHelper.isModuleMappedToJourney(moduleId, Db, (int)JourneyTypes.NORMAL))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.MethodNotAllowed, "MODULE_MAPPED_IN_STANDARD_JOURNEY", "This Module is part of a journey");
            }
            bool isVersionEnabled = AppHelpers.IsVersionEnabled(dbPointer);

            //notify on before module delete
            IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onBeforeModuleDelete(dbPointer, moduleId));
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            // If the latest module version is deleted set the azure index to previous module version
            // Fetch the current module version details
            var versionDetail = new VersionDetail();
            bool isPreviousVersionAvailable = false;
            int previousVersionModuleId = 0;
            if (isVersionEnabled)
            {
                versionDetail = await DBModuleEntityHelper.GetModuleVersionDetailAsync(moduleId, dbPointer);
                isPreviousVersionAvailable = versionDetail.parentModuleId != null && versionDetail.versionNumber != null && versionDetail.versionNumber - 1 > 0;
                if (isPreviousVersionAvailable)
                {
                    int parentModuleId = (int)versionDetail.parentModuleId;
                    int versionNumber = (int)versionDetail.versionNumber - 1;
                    previousVersionModuleId = await DBModuleEntityHelper.GetModuleVersionIdAsync(parentModuleId, versionNumber, dbPointer);

                    await DBModuleEntityHelper.UpdateMaxVersionOfModule(moduleId, parentModuleId, previousVersionModuleId, dbPointer);

                    DBModuleEntityHelper.CheckAndUpdatePrerequisiteModules(moduleId, previousVersionModuleId, dbPointer);
                }
            }

            await DBEntityHelper.deleteModuleById(Db, currUser, dbPointer, moduleId, accessTokenString);

            Db.SaveChanges();

            if (isVersionEnabled && isPreviousVersionAvailable && previousVersionModuleId > 0)
            {
                // If previous module versions are available then get the previous module Id and update the azure index.
                UnityConfig.GetConfiguredContainer().Resolve<IModuleEvents>("azureIndexerActions").onModuleCreate(dbPointer, previousVersionModuleId);
                await SearchHelper.AddOrUpdateModuleToIndexAsync(previousVersionModuleId, dbPointer, accessTokenString);
            }

            return true;
        }

        [HttpPost, Route("api/module/updatePublishSettings")]
        public bool updatePublishSettings(ModulePublishRequest request)
        {
            var module = Db.Modules.Find(request.moduleId);
            if (module == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No module exists with Module Id: {request.moduleId}");
            }

            var moduleMeta = (!string.IsNullOrEmpty(module.Module_Metadata)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(module.Module_Metadata) : null;
            if (moduleMeta != null)
            {
                if (moduleMeta.isDueLockNeeded)
                {
                    if (module.Module_Due_Date != request.moduleDueDate)
                    {
                        var moduleAudiences = (from moduleAudience in Db.Module_Audiences where moduleAudience.Module_ID == module.Module_ID select moduleAudience).ToList();
                        if (moduleAudiences.Count > 0)
                        {
                            foreach (var audience in moduleAudiences)
                            {
                                audience.Completion_Due_Date = request.moduleDueDate;
                                audience.Updated_On = DateTime.UtcNow;
                            }
                        }
                    }
                }
            }

            DateTime modifiedDate = DateTime.UtcNow;

            module.Module_Auto_Publish = request.autoPublish;
            module.Module_Due_Date = request.moduleDueDate;
            module.Updated_On = modifiedDate;

            // Delete the existing prerequisites
            Db.Module_Prerequisites.RemoveRange(module.Module_Prerequisites);

            // Update Prerequisite module details
            foreach (int moduleId in request.prerequisiteModuleIds)
            {
                var prerequisiteModule = Db.Module_Prerequisites.Create();
                prerequisiteModule.Module_Id = request.moduleId;
                prerequisiteModule.Prerequesite_Module_Id = moduleId;
                prerequisiteModule.Updated_On = modifiedDate;
                Db.Module_Prerequisites.Add(prerequisiteModule);
            }

            // Delete the existing RemedialModules
            if (module.Module_Remedial_Courses.Any())
            {
                Db.Module_Remedial_Courses.RemoveRange(module.Module_Remedial_Courses);
            }

            //Update Remedial module details
            if (request.moduleRemedials.Any())
            {
                foreach (int moduleId in request.moduleRemedials)
                {
                    var remedialModule = Db.Module_Remedial_Courses.Create();
                    remedialModule.Module_Id = request.moduleId;
                    remedialModule.Remedial_Module_Id = moduleId;
                    remedialModule.Updated_On = module.Module_Publish_Date ?? DateTime.UtcNow;
                    Db.Module_Remedial_Courses.Add(remedialModule);
                }
            }


            Db.SaveChanges();
            return true;
        }

        [HttpPost, Route("api/module/reOpen/{moduleId}")]
        public async Task<int> reOpen(int moduleId, ModuleReopenRequest request)
        {
            var module = Db.Modules.Find(moduleId);
            var ioHelper = AppHelpers.getIoHelper();
            int changedState = (int)ModuleStates.REOPENED; // Default
            if (module == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid Module Id");
            }
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@moduleId", moduleId);
                Db.Database.CommandTimeout = 600;
                changedState = sqlConnection.Query<int>("ReopenModule @moduleId", queryParameters).FirstOrDefault();
            }
            var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(module.Module_Metadata);
            moduleMeta.isReopened = true;
            module.Module_Metadata = JsonConvert.SerializeObject(moduleMeta);
            Db.SaveChanges();
            await NotificationService.RemoveAllNotifications(dbPointer, moduleId, (int)NotificationEventTypes.SELFPACEDPUBLISHED, accessTokenString);
            await DBEntityHelper.OnModuleReopenAddMessageAsync(moduleId, moduleMeta.moduleCourseType, module.Module_Author, dbPointer);

            if (request.ActivitiesIdsParsed.Any())
            {
                DBEntityHelper.UpdateActivityParsedMeta(request.ActivitiesIdsParsed, ActivityParsingStatus.IN_PARSING_QUEUE.ToString(), dbPointer);
            }

            IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, moduleId));
            return changedState;
        }

        [HttpGet, Route("api/module/rePublish/{moduleId}")]
        public async Task<bool> rePublish(int moduleId)
        {
            var module = Db.Modules.Find(moduleId);
            var ioHelper = AppHelpers.getIoHelper();
            if (module == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid Module Id");
            }

            if (DBEntityHelper.isMultiLanguageContentEnabled(Db))
            {
                await DBModuleEntityHelper.checkInvalidActivitiesAndDelete(dbPointer, moduleId, accessTokenString);
                DBModuleEntityHelper.updateSelfPacedModuleEstimatedDuration(dbPointer, moduleId);
            }

            var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(module.Module_Metadata);
            moduleMeta.isReopened = false;
            module.Module_Metadata = JsonConvert.SerializeObject(moduleMeta);

            module.Module_State = (int)ModuleStates.REPUBLISHED;
            module.Updated_On = DateTime.UtcNow;

            //// Find all Assessments under this module and mark them as Published
            //var activityIdsUnderModule = (from activity in Db.Module_Activities_Mapping
            //                              where activity.Module_ID.Equals(moduleId)
            //                              select activity.Activity_ID).ToList();
            //DBEntityHelper.pubishAssessments(Db, activityIdsUnderModule, module.Module_Publish_Date);// This will happen on user submission

            Db.SaveChanges();


            List<int> moduleAudienceIds = (from moduleAudience in Db.Module_Audiences where moduleAudience.Module_ID == moduleId && !moduleAudience.Is_Complete select moduleAudience.User_Id).ToList();
            if (moduleAudienceIds.Any())
            {
                var imageUrl = (!string.IsNullOrEmpty(module.Module_Image_URL)) ? ioHelper.getAbsoluteUrl(module.Module_Image_URL, false) : ioHelper.getAbsoluteUrl(module.Skills.Skill_Image_URL, false);
                var versionInfo = DBEntityHelper.getModuleVersionInfoForEmail(dbPointer, module.Version_Number, module.Module_Metadata);
                var eventData = new SelfpacedPublishedEventData()
                {
                    moduleName = $"{module.Module_Name}{versionInfo}",
                    skillName = module.Skills.Skill_Name,
                    skillImageUrl = imageUrl,
                    programId = module.Skills.Program_Id
                };
                eventData.PrepareAndInsertNotifications<SelfpacedPublishedEventData>(moduleAudienceIds, module.Module_ID, dbPointer, accessTokenString);
            }

            if (module.Module_State != (int)ModuleStates.DRAFT && module.Module_Type == (int)ModuleTypes.SELFPACED)
            {
                // Check if the module is mapped to an e-signature and retrieve the signature ID.
                var signatureId = await DBModuleEntityHelper.CheckForESignatureMappedAsync(moduleId, dbPointer);
                if (signatureId is Guid guid && guid != Guid.Empty)
                {
                    // This recompute will check for esignature and update the module completion if any mandantory activity added.
                    await DBModuleEntityHelper.recomputeModuleAndSkillAnalyticsInThread(dbPointer, module.Module_ID, module.Skill_ID, userId);
                }
            }

            IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, moduleId));
            //Once the Module is Re-Published with the changes, This Method updates to Journeys.
            DBEntityHelper.UpdateModuleChangesToJourney(moduleId, dbPointer, true, accessTokenString);

            //publish evaluation for learners
            DBModuleEntityHelper.RunEvaluationForModule(Db, dbPointer, accessTokenString, module);

            await DBEntityHelper.OnModuleRepublishAddMessageAsync(moduleId, moduleMeta.moduleCourseType, module.Module_Author, dbPointer);

            return true;
        }

        [HttpPost, Route("api/module/addNewLearnersToModule")]
        public async Task<bool> addNewLearnersToModule(ModulePublishRequest request)
        {
            return await DBEntityHelper.addUsersToSelfpacedModule(dbPointer, request, accessTokenString, true, false);
        }

        [HttpPost, Route("api/module/addNewLearnersToModuleInThread")]
        public async Task<bool> addNewLearnersToModuleInThread(ModulePublishRequest request)
        {
            TaskWithContext.Run(async () =>
            {
                await DBEntityHelper.addUsersToSelfpacedModule(dbPointer, request, accessTokenString);
            });
            return true;
        }



        [HttpPost, Route("api/module/addNewLearnersToMoocModule")]
        public async Task<bool> addNewLearnersToMoocModule(ModulePublishRequest request)
        {
            request.selectedLearnerIds = EnrollToPartnerCourse(request);

            if (request.selectedLearnerIds.Count == 0)
            {
                return false;
            }

            await DBEntityHelper.publishMoocModuleToUsers(dbPointer, request, accessTokenString);
            return true;
        }

        [HttpPost, Route("api/module/addNewLearnersToMoocModuleInThread")]
        public async Task<bool> addNewLearnersToMoocModuleInThread(ModulePublishRequest request)
        {
            var eventConfig = AppHelpers.getEventConfig();
            var data = new
            {
                modulePublishdata = request,
                accessTokenString = accessTokenString
            };
            try
            {
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", EventConstants.ENROLL_LEARNERS_TO_MOOC_MODULE, null, data,
                        new MessageContext(dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI)
                );
                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while adding new learners to mooc module ", e, data, dbPointer);
                throw e;
            }
            return true;
        }

        private List<int> EnrollToPartnerCourse(ModulePublishRequest request)
        {
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                var moduleRecord = db.Modules.Find(request.moduleId);

                if (moduleRecord == null)
                {
                    throw AppHelpers.generateHttpException(HttpStatusCode.NotFound, "Module not found.");
                }

                List<int> failedUserIDsForPartnerEnrollment = new List<int>();
                //ToDo: Remove this for loop once we have support to have push bulk users api at hosted module service.
                // Enroll user to the module on the MOOC Partner side
                for (int i = 0; i < request.selectedLearnerIds.Count; i++)
                {
                    try
                    {
                        var helper = new MOOCPartnerActionsManager(request.moduleId.ToString(), dbPointer, request.selectedLearnerIds[i], accessTokenString);
                        helper.enrollUserToPartnerCourse();
                    }
                    catch (Exception e)
                    {
                        LogHelper.logError($"Push enrollment of user to the partner course failed on Partner API.", e,
                            new { request.moduleId, userId = request.selectedLearnerIds[i] }, dbPointer);
                        failedUserIDsForPartnerEnrollment.Add(request.selectedLearnerIds[i]);
                    }
                }

                return request.selectedLearnerIds.Except(failedUserIDsForPartnerEnrollment).ToList();
            }
        }


        [HttpPost, Route("api/module/pushModulesToLearner")]
        public async Task<List<int>> pushModulesToLearner(ModulePublishToLearners request)
        {
            request.dbPointer = dbPointer;
            return await DBModuleEntityHelper.pushModulesToLearner(request);
        }

        [HttpPost, Route("api/module/publishToReportees")]
        public async Task<bool> publishToReportees(ModulePublishRequest request)
        {
            var moduleDetails = (from module in Db.Modules
                                 where module.Module_ID == request.moduleId
                                 select new
                                 {
                                     skillId = module.Skill_ID,
                                     moduleId = module.Module_ID,
                                     moduleType = module.Module_Type,
                                     moduleDueDate = module.Module_Due_Date,
                                 }).FirstOrDefault();
            if (moduleDetails == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"{request.moduleId} is an Invalid Module Id");
            }

            // Assign reportees to the module's skill if not already mapped, excluding moduleDetails.moduleId
            DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, request.selectedLearnerIds,
                moduleDetails.skillId, accessTokenString, true, new List<int> { moduleDetails.moduleId });

            // Fabricate a publish request for this module
            request.toAllLearnersUnderSkill = false;
            request.additionalLearnerIds = new List<int>();
            request.prerequisiteModuleIds = new List<int>();
            request.moduleEnrollmentType = (int)ModuleEnrollmentTypes.MANAGER_ENROLLED;
            request.moduleDueDate = DateTime.UtcNow.AddDays(5); // Assumption here

            var result = false;

            if (moduleDetails.moduleType == (int)ModuleTypes.SELFPACED)
            {
                result = await addNewLearnersToModuleInThread(request);
            }
            else
            {
                result = await addNewLearnersToMoocModuleInThread(request);

            }

            return result;
        }



        [HttpPost, Route("api/module/publish")]
        public async Task<bool> publish(ModulePublishRequest request)
        {
            var moduleDetails = (from module in Db.Modules
                                 where module.Module_ID == request.moduleId
                                 select new
                                 {
                                     module,
                                     modulePrerequisites = module.Module_Prerequisites.ToList(),
                                     moduleRemidials = module.Module_Remedial_Courses.ToList(),
                                     skill = module.Skills
                                 }).FirstOrDefault();
            var ioHelper = AppHelpers.getIoHelper();
            if (moduleDetails == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"{request.moduleId} is an Invalid Module Id");
            }

            // Setting Published details on the Module
            DateTime publishedDate = request.publishDate == null ? DateTime.UtcNow :
                Convert.ToDateTime(request.publishDate).ToUniversalTime();
            int moduleCompletionDate = moduleDetails.module.Module_Completion_Days > 0 ? moduleDetails.module.Module_Completion_Days : 5;
            DateTime moduleDueDate = request.moduleDueDate == null ? DateTime.UtcNow.AddDays(moduleCompletionDate) : Convert.ToDateTime(request.moduleDueDate).ToUniversalTime();

            moduleDetails.module.Module_Auto_Publish = request.autoPublish;
            moduleDetails.module.Module_Completion_Days = 0; // This column will be phased out\
            moduleDetails.module.Module_State = (moduleDetails.module.Module_State == (int)ModuleStates.REOPENED) ?
                (int)ModuleStates.REPUBLISHED : (int)ModuleStates.PUBLISHED;
            moduleDetails.module.Module_Publish_Date = publishedDate;
            moduleDetails.module.Module_Due_Date = moduleDueDate;
            moduleDetails.module.Updated_On = publishedDate;

            // Update these learners as audience under this Module
            LiveModuleLearners learners = new LiveModuleLearners
            {
                moduleId = request.moduleId,
                skillId = moduleDetails.module.Skill_ID,
                learnerIds = new List<int>(),
                moduleEnrollmentType = request.moduleEnrollmentType,
                dbPointer = dbPointer
            };
            if (request.toAllLearnersUnderSkill)
            {

                var allSkillUserIds = (from skillUser in Db.Skill_Users_Mapping
                                       where skillUser.Skill_ID == moduleDetails.module.Skill_ID &&
                                           skillUser.User_Context_Id == (int)UserContexts.LEARNER &&
                                           skillUser.Users.User_Status != (int)UserStatus.INACTIVE // Count only active users for module push
                                       select skillUser.User_Id).ToList();
                learners.learnerIds.AddRange(allSkillUserIds);
            }
            else
            {
                DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, request.selectedLearnerIds, moduleDetails.module.Skill_ID, accessTokenString);
                learners.learnerIds.AddRange(request.selectedLearnerIds);
            }
            learners.learnerIds.AddRange(request.additionalLearnerIds);
            // Check and remove module author from learners.learnerIds
            if (learners.learnerIds.Contains(moduleDetails.module.Module_Author))
            {
                learners.learnerIds.Remove(moduleDetails.module.Module_Author);
            }
            // Check and remove any assignment evaluators
            var assignmentEvaluatorsInModule = DBEntityHelper.getAssignmentEvaluatorsInModule(dbPointer, request.moduleId);
            if (assignmentEvaluatorsInModule.Any())
            {
                learners.learnerIds = learners.learnerIds.Except(assignmentEvaluatorsInModule).ToList();
            }
            var learnersToInvite = DBEntityHelper.publishToLearners(Db, learners, publishedDate, moduleDueDate);

            var moduleInfo = moduleDetails.module;
            var moduleSkillInfo = moduleDetails.skill;
            var imageUrl = (!string.IsNullOrEmpty(moduleInfo.Module_Image_URL)) ? ioHelper.getAbsoluteUrl(moduleInfo.Module_Image_URL, false) : ioHelper.getAbsoluteUrl(moduleSkillInfo.Skill_Image_URL, false);
            // Send Published notification to the learners
            await DBEntityHelper.TriggerSelfpaceModuleEmailNotification(dbPointer, learnersToInvite.newUsers, new SkillModule
            {
                name = moduleInfo.Module_Name,
                publishDate = publishedDate,
                moduleId = request.moduleId,
                skillId = moduleInfo.Skill_ID,
                moduleType = moduleInfo.Module_Type,
                description = moduleInfo.Module_Description,
                moduleDueDate = request.moduleDueDate,
                versionNumber = moduleInfo.Version_Number ?? 1,
                metaInformation = moduleInfo.Module_Metadata
            }, moduleSkillInfo.Skill_Name, imageUrl, (int)EmailTemplateTypes.LEARNER_MODULE_PUBLISHED_INTIMATION, request.moduleEnrollmentType, userId);

            //// Find all Assessments under this module and mark them as Published
            //var assessmentActivityTypes = new List<int> { (int)ActivityTypes.QUIZ, (int)ActivityTypes.ASSIGNMENT };
            //var activityIdsUnderModule = (from activity in Db.Module_Activities_Mapping
            //                              where activity.Module_ID.Equals(request.moduleId) &&
            //                                  assessmentActivityTypes.Contains(activity.Activities.Activity_Type_ID)
            //                              select activity.Activity_ID).ToList();
            // DBEntityHelper.pubishAssessments(Db, activityIdsUnderModule, moduleDetails.module.Module_Publish_Date); // This will happen on user submission

            // Delete the existing prerequisites
            if (moduleDetails.modulePrerequisites.Any())
            {
                Db.Module_Prerequisites.RemoveRange(moduleDetails.module.Module_Prerequisites);
            }
            //Update Prerequisite module details
            if (request.prerequisiteModuleIds.Any())
            {
                foreach (int moduleId in request.prerequisiteModuleIds)
                {
                    var prerequisiteModule = Db.Module_Prerequisites.Create();
                    prerequisiteModule.Module_Id = request.moduleId;
                    prerequisiteModule.Prerequesite_Module_Id = moduleId;
                    prerequisiteModule.Updated_On = moduleDetails.module.Module_Publish_Date ?? DateTime.UtcNow;
                    Db.Module_Prerequisites.Add(prerequisiteModule);
                }
            }
            // Delete the existing RemedialModules
            if (moduleDetails.moduleRemidials.Any())
            {
                Db.Module_Remedial_Courses.RemoveRange(moduleDetails.moduleRemidials);
            }

            //Update Remedial module details
            if (request.moduleRemedials.Any())
            {
                foreach (int moduleId in request.moduleRemedials)
                {
                    var remedialModule = Db.Module_Remedial_Courses.Create();
                    remedialModule.Module_Id = request.moduleId;
                    remedialModule.Remedial_Module_Id = moduleId;
                    remedialModule.Updated_On = moduleDetails.module.Module_Publish_Date ?? DateTime.UtcNow;
                    Db.Module_Remedial_Courses.Add(remedialModule);
                }
            }

            Db.SaveChanges();

            if (moduleDetails.module.Module_Type == (int)ModuleTypes.SELFPACED)
            {
                var versionInfo = DBEntityHelper.getModuleVersionInfoForEmail(dbPointer, moduleDetails.module.Version_Number, moduleDetails.module.Module_Metadata);
                // notification for selfpaced module published.
                var eventData = new SelfpacedPublishedEventData()
                {
                    moduleName = $"{moduleDetails.module.Module_Name}{versionInfo}",
                    skillName = moduleDetails.skill.Skill_Name,
                    skillImageUrl = imageUrl,
                    programId = moduleDetails.skill.Program_Id
                };
                eventData.PrepareAndInsertNotifications<SelfpacedPublishedEventData>(learners.learnerIds, moduleDetails.module.Module_ID, dbPointer, accessTokenString);
            }

            IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, moduleDetails.module.Module_ID));

            return true;
        }

        private void sendIntimationofEnrollmentToTrainer(int skillId, ClassroomEmailNotifications emailNotificationContent)
        {
            var recipients = (from skillMapping in Db.Skill_Users_Mapping
                              join userRoleInfo in Db.User_Roles
                                on skillMapping.Skill_User_Role_Name equals userRoleInfo.User_Role_Name
                              where skillMapping.Skill_ID == skillId &&
                                 (int)SkillLevelPermissionTypes.ADD_CLASSROOM_MODULES == userRoleInfo.User_Role_Permission_Id
                              select skillMapping).ToList();
            var orgInfo = (from dbOrgInfo in Db.Organization_Information
                           select new
                           {
                               dbOrgInfo.Email_Title,
                               dbOrgInfo.Email_From_Address
                           }).First();
            var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.CLASSROOM_MODULE_LEARNER_SELF_ENROL_NOTIFICATION, Db);
            EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);
            using (var awsEmailClient = new AmazonSimpleEmailServiceClient(RegionEndpoint.USWest2))
            {
                Parallel.ForEach(recipients, recipient =>
                {
                    if (recipient.Users.Email != "")
                    {
                        emailNotificationContent.trainerFirstName = recipient.Users.First_Name;
                        emailNotificationContent.trainerLastName = recipient.Users.Last_Name;
                        emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients {
                   displayName =  $"{recipient.Users.First_Name} {recipient.Users.Last_Name}",
                                      emailAddress = recipient.Users.Email
                } }, emailNotificationContent, dbPointer);
                    }

                });
            }
        }

        // TODO: This method and the above sendLiveModuleInvites() has repetitive code.
        private async Task sendLiveModuleStartedIntimationAsync(int[] userIds, SkillModuleRequest module, EmailTypePreference emailTypePreference)
        {
            //send email to the new users and should we update the removed user with some email?
            var emailTypePrefs = DBEntityHelper.getEmailTypePreferenceVariants(emailTypePreference.EmailTypeId, Db);
            var queryableNewUsers = userIds.AsQueryable();
            var learners = (from user in Db.Users
                            where queryableNewUsers.Contains(user.User_Id)
                            select user).ToList();
            var skill = Db.Skills.Find(module.skillId);
            var skillName = skill.Skill_Name;

            var skillImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(skill.Skill_Image_URL, false);

            var terminologyMaster = initTerminology(Db);
            var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;

            var orgInfo = (from dbOrgInfo in Db.Organization_Information
                           select new
                           {
                               dbOrgInfo.Email_Title,
                               dbOrgInfo.Email_From_Address
                           }).First();
            // TODO: Combine this with the previous line query

            var moduleUrl = module.getLearnerJoinUrl(dbPointer, clientUrl);

            Parallel.ForEach(learners, learner =>
            {
                var emailTypePref = JsonConvert.DeserializeObject<EmailTypePreference>(JsonConvert.SerializeObject(emailTypePrefs.FirstOrDefault()));
                var userLangVariant = emailTypePrefs.Where(a => a.LanguageCode == learner.User_Preferred_Language).FirstOrDefault();

                if (userLangVariant != null)
                {
                    emailTypePref.TemplateFilePath = userLangVariant.TemplateFilePath;
                    emailTypePref.EmailHeaderText = userLangVariant.EmailHeaderText;
                    emailTypePref.EmailSubject = userLangVariant.EmailSubject;
                    emailTypePref.EmailFooterText = userLangVariant.EmailFooterText;
                }
                EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);
                var emailId = learner.Email;
                if (String.IsNullOrEmpty(emailId))
                {
                    return;
                }
                emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients
                {
                    emailAddress = emailId,
                    displayName = $"{learner.First_Name} {learner.Last_Name}"
                }}, new LearnerLiveSessionIntimationData
                {
                    skillName = skillName,
                    joinSessionUrl = moduleUrl,
                    learnerName = $"{learner.First_Name} {learner.Last_Name}",
                    liveModuleName = module.name,
                    skillImageUrl = skillImageUrl,
                    courseTypeName = terminologyMaster.curateText("{term_skill_short_1}", learner.User_Preferred_Language),
                    moduleTerminology = terminologyMaster.curateText("{term_live_module_1}", learner.User_Preferred_Language)
                }, dbPointer);
            });
            if (learners.Count > 0 && AppHelpers.isSMSNotificationsEnabled(Db))
            {
                List<LiveModuleStartSmsInfo> liveModuleStartSmsList = new List<LiveModuleStartSmsInfo>();
                learners.ForEach(learner =>
                {
                    if (!string.IsNullOrEmpty(learner.Mobile_Number))
                    {
                        var smsInfo = new LiveModuleStartSmsInfo
                        {
                            userId = learner.User_Id,
                            mobileNumber = learner.Mobile_Number,
                            firstName = learner.First_Name,
                            lastName = learner.Last_Name,
                            moduleName = module.name,
                            sessionUrl = moduleUrl
                        };
                        liveModuleStartSmsList.Add(smsInfo);
                    }
                });
                await SmsHelper.sendSmsAsync(dbPointer, liveModuleStartSmsList.Cast<dynamic>().ToList(), SMSType.LIVE_MODULE_STARTED_FOR_ATTENDEE);
            }
        }

        #endregion

        [HttpGet, Route("api/module/getLearnersForModule/{moduleId}")]
        public List<AuthenticatedUser> getLearnersForModule(int moduleId)
        {
            var users = (from mapping in Db.Module_Audiences
                         join mappedUser in Db.Users
                             on mapping.User_Id equals mappedUser.User_Id
                         where mapping.Module_ID.Equals(moduleId)
                         && mappedUser.User_Status != (int)UserStatus.GUEST
                         select new
                         {
                             mappedUser.User_Id,
                             mappedUser.First_Name,
                             mappedUser.Last_Name,
                             mappedUser.User_Name,
                             mappedUser.Profile_Pic
                         }).ToList();
            return users.Select(user => new AuthenticatedUser
            {
                UserId = user.User_Id,
                UserName = user.User_Name,
                FirstName = user.First_Name,
                LastName = user.Last_Name,
                UserImage = user.Profile_Pic
            }).ToList();
        }

        #region Live Module keys events / actions
        [HttpGet, Route("api/module/launchActivity/{activityId}")]
        public bool launchActivity(int activityId)
        {
            DBEntityHelper.pubishAssessments(Db, new List<int> { activityId }, DateTime.UtcNow);
            Db.SaveChanges();
            return true;
        }
        [HttpGet, Route("api/module/startLiveModule/{moduleId}")]
        public async Task<bool> startLiveModule(int moduleId)
        {
            // Sending email to live module invitees on class start
            var moduleWithActivities = (from module in Db.Modules
                                        where module.Module_ID == moduleId
                                        select new
                                        {
                                            module,
                                            learnersToInvite = module.Module_Audiences.Select(a => a.User_Id),
                                            activityIds = module.Module_Activities_Mapping.Select(a => a.Activity_ID)
                                        }).FirstOrDefault();
            DBEntityHelper.pubishAssessments(Db, moduleWithActivities.activityIds.ToList(), DateTime.UtcNow);
            if (moduleWithActivities == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"{moduleId} is an Invalid Module Id");
            }
            moduleWithActivities.module.Module_Publish_Date = DateTime.UtcNow;
            moduleWithActivities.module.Module_State = (int)ModuleStates.PUBLISHED;
            Db.SaveChanges();
            if (moduleWithActivities.learnersToInvite.Count() > 0)
            {
                var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.LEARNER_LIVE_SESSION_STARTED_INTIMATION, Db);
                if ((bool)emailTypePref.IsEnabled)
                {
                    this.sendLiveModuleStartedIntimationAsync(moduleWithActivities.learnersToInvite.ToArray(), new SkillModuleRequest
                    {
                        moduleId = moduleId,
                        moduleType = moduleWithActivities.module.Module_Type,
                        metaInformation = moduleWithActivities.module.Module_Metadata,
                        skillId = moduleWithActivities.module.Skill_ID,
                        lessonId = moduleWithActivities.module.Module_LessonId,
                        name = moduleWithActivities.module.Module_Name
                    }, emailTypePref);
                }

                // Remove live class scheduled notifications for all participants
                await NotificationService.RemoveAllNotifications(dbPointer, moduleId, (int)NotificationEventTypes.LIVESCHEDULED, accessTokenString);

                this.notifyLiveModuleStart(moduleId); // Trigger Push Notifications
            }
            return true;
        }

        [HttpGet, Route("api/module/continueLiveModule/{moduleId}")]
        public bool continueLiveModule(int moduleId)
        {
            // Sending email to live module invitees on class start
            var moduleWithActivities = (from module in Db.Modules
                                        where module.Module_ID == moduleId
                                        select new
                                        {
                                            module,
                                            learnersToInvite = module.Module_Audiences.Select(a => a.User_Id),
                                            activityIds = module.Module_Activities_Mapping.Select(a => a.Activity_ID)
                                        }).FirstOrDefault();
            DBEntityHelper.pubishAssessments(Db, moduleWithActivities.activityIds.ToList(), DateTime.UtcNow);
            if (moduleWithActivities == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"{moduleId} is an Invalid Module Id");
            }

            Db.SaveChanges();
            return true;
        }

        [HttpGet, Route("api/module/notifyLiveModuleStart")]
        public bool notifyLiveModuleStart(int moduleId)
        {

            var learnersToNotify = (from moduleAudience in Db.Module_Audiences
                                    where moduleAudience.Module_ID.Equals(moduleId)
                                    select moduleAudience.User_Id).ToList();
            if (learnersToNotify.Count() > 0)
            {
                var liveModuleStartNotifications = DBEntityHelper.getLiveModuleStartedNotifications(Db, new List<int> { moduleId });
                var liveModuleStartNotification = liveModuleStartNotifications.First();
                List<Notifications> learnerNotifications = new List<Notifications>();
                learnersToNotify.ForEach(learnerId => learnerNotifications.Add(new Notifications
                {
                    User_Id = learnerId,
                    Event_Type = liveModuleStartNotification.eventType, // i.e. (int) NotificationEventTypes.LIVEMODULESTARTED
                    Entity_Id = liveModuleStartNotification.entityId,
                    Updated_On = liveModuleStartNotification.UpdatedOn,
                    Event_Data = JsonConvert.SerializeObject(liveModuleStartNotification.eventData)
                }));

                //NotificationService service = new NotificationService();
                //service.buildNotificationAndSend(learnerNotifications, Db, dbPointer);
                NotificationService.SendPushNotifications(dbPointer, accessTokenString, learnerNotifications);
            }
            return true;
        }

        [HttpGet, Route("api/module/joinLiveModule/{moduleId}")]
        public bool joinLiveModule(int moduleId)
        {
            //var moduleAudience = (from modAudience in Db.Module_Audiences
            //                      where modAudience.Module_ID.Equals(moduleId) && modAudience.User_Id.Equals(userId)
            //                      select modAudience).FirstOrDefault();

            //if (moduleAudience == null)
            //{
            //    throw new Exception(
            //        $"User {sessionIdentity.User.UserName} not mapped to this module or module id {moduleId} is invalid");
            //}
            return true;
        }

        [HttpPost, Route("api/module/getModulesByLessonIds")]
        public List<AdministratorSkillModule> getModulesByLessonIds(List<int?> lessonIds)
        {
            var modules = (from module in Db.Modules
                           where lessonIds.Contains(module.Module_LessonId)
                           select new
                           {
                               module,
                               module.Skills
                           }).ToList();

            var modulesList = new List<AdministratorSkillModule>();
            modules.ForEach(m => modulesList.Add(new AdministratorSkillModule(m.module)
            {
                skillCourseId = m.Skills.Skill_CourseId,
                skillDetails = new SkillInfo
                {
                    name = m.Skills.Skill_Name,
                    skillId = m.Skills.Skill_ID,
                    imageUrl = m.Skills.Skill_Image_URL
                }
            }));

            return modulesList;
        }

        [HttpPost, Route("api/module/getLearnerAttendanceStatus")]
        public LearnerAttendanceStatus[] getLearnerAttendanceStatus(LearnerAttendanceStatus[] attendanceStatusRequest)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            SessionParticipationDetail request = new SessionParticipationDetail
            {
                participantUniqueName = currUser.UserName,
                participantUserId = currUser.UserId,
                sessionDetails = new List<SessionDetailData>()
            };
            foreach (var attendance in attendanceStatusRequest)
            {
                request.sessionDetails.Add(new SessionDetailData
                {
                    liveSessionId = attendance.lessonId,
                    moduleId = attendance.moduleId
                });

            }
            var attendanceResponse = LiveMicroServiceHelper.getLearnerAttedanceStatus(request, dbPointer, accessTokenString);
            foreach (var attendance in attendanceStatusRequest)
            {
                SessionDetailData detail = attendanceResponse.sessionDetails.FirstOrDefault(s => ((s.liveSessionId > 0 && s.liveSessionId == attendance.lessonId) || s.moduleId == attendance.moduleId));
                if (detail != null)
                {
                    attendance.isAttended = detail.isAttended;
                    attendance.isLiveNow = detail.isLiveNow;
                    attendance.duration = detail.duration;
                }
            }
            return attendanceStatusRequest;
        }

        [HttpPost, Route("api/module/getLiveSessionDetails")]
        public LearnerAttendanceStatus[] getLiveSessionDetails(LearnerAttendanceStatus[] attendanceStatusRequest)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            SessionParticipationDetail request = new SessionParticipationDetail
            {
                participantUniqueName = currUser.UserName,
                sessionDetails = new List<SessionDetailData>()
            };
            foreach (var attendance in attendanceStatusRequest)
            {
                request.sessionDetails.Add(new SessionDetailData
                {
                    liveSessionId = attendance.lessonId
                });

            }
            var response = LiveMicroServiceHelper.getLiveSessionDuration(request, dbPointer, accessTokenString);
            foreach (var attendance in attendanceStatusRequest)
            {
                SessionDetailData detail = response.sessionDetails.FirstOrDefault(s => s.liveSessionId == attendance.lessonId);
                if (detail != null)
                {
                    attendance.duration = detail.duration;
                }
            }
            return attendanceStatusRequest;
        }

        [HttpGet, Route("api/module/getLiveModuleAttendanceDetails/{moduleId}")]
        public LiveClassAttendanceInformation getLiveModuleAttendanceDetails(int moduleId)
        {
            var moduleDetails = (from module in Db.Modules
                                 where module.Module_ID == moduleId &&
                                     module.Module_Type == (int)ModuleTypes.LIVE &&
                                     module.Module_State == (int)ModuleStates.PUBLISHED
                                 select new
                                 {
                                     liveClassId = (int)module.Module_LessonId,
                                     classDescription = module.Module_Name,
                                     moduleMetadata = module.Module_Metadata,
                                     topicName = "",
                                     lessonName = "",
                                     courseName = module.Skills.Skill_Name,
                                     deliveredOn = (DateTime)module.Module_Publish_Date,
                                     providerMeetingId = module.Provider_Meeting_Id
                                 }).FirstOrDefault();

            var moduleMetadataObject = !string.IsNullOrEmpty(moduleDetails.moduleMetadata) ? JsonConvert.DeserializeObject<ModuleMetaData>(moduleDetails.moduleMetadata) : null;

            var classAttendenceInfo = new LiveClassAttendanceInformation
            {
                liveClassId = moduleDetails.liveClassId,
                classDescription = moduleDetails.classDescription,
                topicName = moduleDetails.topicName,
                lessonName = moduleDetails.lessonName,
                courseName = moduleDetails.courseName,
                deliveredOn = moduleDetails.deliveredOn
            };

            classAttendenceInfo.classDurationLogs = new List<SessionDeliveryLog>();

            var attendanceSessionParticipants = (from moduleAudience in Db.Module_Audiences
                                                 where moduleAudience.Module_ID == moduleId
                                                 select new SessionParticipant
                                                 {
                                                     UserId = moduleAudience.Users.User_Id,
                                                     UserName = moduleAudience.Users.User_Name,
                                                     FirstName = moduleAudience.Users.First_Name,
                                                     LastName = moduleAudience.Users.Last_Name,
                                                     Email = moduleAudience.Users.Email,
                                                     audienceMetadata = moduleAudience.Audience_Metadata
                                                 }).ToList();

            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            if (attendanceSessionParticipants != null && attendanceSessionParticipants.Count > 0 && isUserNameEncoded)
            {
                WebApiServiceExtensions.Decode(attendanceSessionParticipants, obj => obj.UserName);
            }
            classAttendenceInfo.sessionParticipants = attendanceSessionParticipants;


            var sessionAnalyticsFromApi = LiveMicroServiceHelper.getSessionAnalytics(moduleId,
                dbPointer, accessTokenString);

            var sessionRecordingViews = LiveMicroServiceHelper.getSessionRecordingViews(moduleId, dbPointer, accessTokenString);
            classAttendenceInfo.recordingDuration = sessionRecordingViews.recordingDuration;

            foreach (var sessionanalytics in sessionAnalyticsFromApi)
            {
                classAttendenceInfo.classDurationLogs.Add(new SessionDeliveryLog
                {
                    sessionDeliveryId = sessionanalytics.sessionNo,
                    durationLog = new SessionDurationLog
                    {
                        startTime = AppHelpers.getDateInUTCFormatForClient(sessionanalytics.startTime),
                        endTime = AppHelpers.getDateInUTCFormatForClient(sessionanalytics.endTime)
                    }
                });
            }
            if (sessionRecordingViews.recordingViews != null && sessionRecordingViews.recordingViews.Count > 0)
            {
                foreach (var sessionParticipants in classAttendenceInfo.sessionParticipants)
                {
                    sessionParticipants.recordingViews = sessionRecordingViews.recordingViews.Where(views => views.uniqueName.Equals(sessionParticipants.UserName, StringComparison.InvariantCultureIgnoreCase)).ToList();
                }
            }

            var sessionDetail = sessionAnalyticsFromApi.FirstOrDefault();
            classAttendenceInfo.batchName = "";
            if (sessionDetail != null)
            {
                classAttendenceInfo.deliveredBy =
                    $"{sessionDetail.instructorFirstName} {sessionDetail.instructorLastName}";
            }
            else
            {
                if (moduleMetadataObject != null)
                {
                    classAttendenceInfo.deliveredBy = moduleMetadataObject.sessionPresenterName;
                }
            }
            foreach (var sessionanalytics in sessionAnalyticsFromApi)
            {
                foreach (var participant in sessionanalytics.participants)
                {
                    var studentParticipant = classAttendenceInfo.sessionParticipants.FirstOrDefault(s =>
                        s.UserName.Equals(participant.participantUniqueName,
                            StringComparison.InvariantCultureIgnoreCase));

                    if (studentParticipant == null)
                    {
                        var participantUniqueName = participant.participantUniqueName;
                        if (isUserNameEncoded)
                        {
                            participantUniqueName = participant.participantUniqueName.Decode();
                        }
                        studentParticipant = new SessionParticipant
                        {
                            UserId = 0,
                            UserName = participantUniqueName,
                            FirstName = participant.participantDisplayName,
                            LastName = "",
                            isGuest = true,
                            participationLogs = new List<SessionParticipationLog>(), // TODO: To be populated from API
                            recordingViews = sessionRecordingViews.recordingViews.Where(views => views.uniqueName.Equals(participant.participantUniqueName, StringComparison.InvariantCultureIgnoreCase)).ToList()
                        };
                        classAttendenceInfo.guestCount += 1;
                        classAttendenceInfo.sessionParticipants.Add(studentParticipant);
                    }
                    if (participant.durationInfos.Count == 0)
                    {
                        continue;
                    }
                    var sessionParticipationLog = new SessionParticipationLog
                    {
                        sessionDeliveryId = sessionanalytics.sessionNo
                    };
                    foreach (var participantLog in participant.durationInfos)
                    {
                        sessionParticipationLog.participationDurationLogs.Add(new SessionDurationLog
                        {
                            startTime = AppHelpers.getDateInUTCFormatForClient(participantLog.startTime),
                            endTime = AppHelpers.getDateInUTCFormatForClient(participantLog.endTime)
                        });
                    }
                    studentParticipant.participationLogs.Add(sessionParticipationLog);
                }
            }

            classAttendenceInfo.deliveredOn = AppHelpers.getDateInUTCFormatForClient(classAttendenceInfo.deliveredOn) ??
                                          classAttendenceInfo.deliveredOn;
            classAttendenceInfo.studentCount = classAttendenceInfo.sessionParticipants.Count;


            return classAttendenceInfo;
        }

        #endregion


        [HttpGet, Route("api/module/getLiveModuleConfig")]
        public object getLiveModuleConfig()
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var liveSessionIds = (from dbModules in Db.Modules
                                  join moduleMapping in Db.Module_Audiences
                                      on dbModules.Module_ID equals moduleMapping.Module_ID
                                  where moduleMapping.User_Id.Equals(userId) &&
                                        dbModules.Module_Type == (int)ModuleTypes.LIVE
                                  select new
                                  {
                                      batchId = dbModules.Module_ID,
                                      liveSessionId = dbModules.Module_LessonId
                                  }).ToList();
            var liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
            var upcomingSessions = LiveMicroServiceHelper.getUpComingSessions(dbPointer, accessTokenString, currUser.UserName, currUser.UserId);

            return new
            {
                liveBatches = liveSessionIds,
                upcomingSessions,
                myBatches = new List<int>(),
                apiSocketServerUrl = liveClassConfig.communicationServerUrl
            };
        }


        [HttpPost, Route("api/module/saveLiveModuleAccessConfiguration")]
        public bool saveLiveModuleAccessConfiguration(LiveModuleAccessConfiguration request)
        {
            // Find the liveModuleConfiguration record for request.liveModuleId
            var liveModuleConfiguration = (from configRecord in Db.Live_Module_Configuration
                                           where configRecord.Live_Module_Id.Equals(request.liveModuleId)
                                           select configRecord).FirstOrDefault();

            // If it does not exist, create one
            if (liveModuleConfiguration == null)
            {
                liveModuleConfiguration = Db.Live_Module_Configuration.Create();
                liveModuleConfiguration.Live_Module_Id = request.liveModuleId;
                Db.Live_Module_Configuration.Add(liveModuleConfiguration);
            }

            // Update the config record
            liveModuleConfiguration.Replay_Accessibility_Status = request.accessibilityStatus;
            liveModuleConfiguration.Replay_Availability_Status = request.availabilityStatus;
            if (!String.IsNullOrEmpty(request.availableFrom))
            {
                liveModuleConfiguration.Available_From = Convert.ToDateTime(request.availableFrom).ToUniversalTime();
            }
            if (!String.IsNullOrWhiteSpace(request.availableUntil))
            {
                liveModuleConfiguration.Available_Until = Convert.ToDateTime(request.availableUntil).ToUniversalTime();
            }
            liveModuleConfiguration.Updated_On = DateTime.UtcNow;

            // Update the Auto_Publish flag on the Live Module, if needed
            var currLiveModule = Db.Modules.Find(request.liveModuleId);
            if (currLiveModule.Module_Auto_Publish != request.isModuleVisibleToNewLearners)
            {
                currLiveModule.Module_Auto_Publish = request.isModuleVisibleToNewLearners;
                currLiveModule.Updated_On = DateTime.UtcNow;
            }
            Db.SaveChanges();

            // Update audience info
            DBEntityHelper.updateReplayAccessStatusForLiveModuleAudience(request.liveModuleId, request.accessibilityStatus, request.audience, Db);

            return true;
        }

        [HttpGet, Route("api/module/getLiveModuleAccessConfiguration/{liveModuleId}")]
        public LiveModuleAccessConfiguration getLiveModuleAccessConfiguration(int liveModuleId)
        {
            var config = new LiveModuleAccessConfiguration
            {
                liveModuleId = liveModuleId,
                isModuleVisibleToNewLearners = Db.Modules.Find(liveModuleId).Module_Auto_Publish // TODO: Move this single query
            };

            // Find the liveModuleConfiguration record for liveModuleId
            var replayAccessConfig = (from module in Db.Modules
                                      where module.Module_ID.Equals(liveModuleId)
                                      select new
                                      {
                                          liveModuleConfiguration = module.Live_Module_Configuration,
                                          audience = module.Module_Audiences
                                      }).FirstOrDefault();
            if (replayAccessConfig != null)
            {
                if (replayAccessConfig.liveModuleConfiguration.Count == 1)
                {
                    var configRecord = replayAccessConfig.liveModuleConfiguration.First();
                    config.accessibilityStatus = configRecord.Replay_Accessibility_Status;
                    config.availabilityStatus = configRecord.Replay_Availability_Status;
                    if (configRecord.Available_From != null)
                    {
                        config.availableFrom = Convert.
                            ToDateTime(configRecord.Available_From).ToString("MM/dd/yyyy HH:mm", CultureInfo.InvariantCulture);
                    }
                    if (configRecord.Available_Until != null)
                    {
                        config.availableUntil = Convert.
                            ToDateTime(configRecord.Available_Until).ToString("MM/dd/yyyy HH:mm", CultureInfo.InvariantCulture);
                    }
                }

                if (config.accessibilityStatus == (int)AccessibilityStatus.SELECTED_LEARNERS && replayAccessConfig.audience.Count > 1)
                {
                    config.audience.AddRange(replayAccessConfig.audience.Where(a => a.Is_Replay_Accessible == true).Select(a => a.User_Id));
                }
            }

            return config;
        }

        [HttpGet, Route("api/module/getModuleCompletionAnalytics/{moduleId}")]
        public dynamic getModuleCompletionAnalytics(int moduleId)
        {
            var moduleCompletionDetail = (from audience in Db.Module_Audiences
                                          join moduleActivity in Db.Module_Activities_Mapping on audience.Module_ID equals moduleActivity.Module_ID
                                          join learnerActivityAnalytics in Db.Learner_Activity_Analytics on new { activityId = moduleActivity.Activity_ID, userId = audience.User_Id } equals new { activityId = learnerActivityAnalytics.Activity_Id, userId = learnerActivityAnalytics.User_Id }
                                          into analyticsCollection
                                          from analytics in analyticsCollection.DefaultIfEmpty()
                                          where audience.Module_ID == moduleId
                                          select new
                                          {
                                              audience = audience,
                                              user = audience.Users,
                                              activityAnalytics = analytics
                                          }).ToList();

            moduleCompletionDetail = moduleCompletionDetail.DistinctBy(a => a.audience.User_Id).ToList();
            var completionList = new List<dynamic>();
            foreach (var moduleCompletion in moduleCompletionDetail)
            {
                var startedOn = DateTime.UtcNow;
                if (moduleCompletion.activityAnalytics != null)
                {
                    var analyticsRecords = moduleCompletionDetail.Where(a => a.activityAnalytics != null && a.activityAnalytics.User_Id == moduleCompletion.audience.User_Id).Select(b => b.activityAnalytics).ToList();
                    startedOn = (DateTime)AppHelpers.getDateInUTCFormatForClient(analyticsRecords.Select(a => a.Start_Time).Min());
                }
                completionList.Add(new
                {
                    userId = moduleCompletion.audience.User_Id,
                    moduleId = moduleId,
                    userName = moduleCompletion.user.User_Name,
                    userFullName = moduleCompletion.user.Display_Name,
                    enrolledOn = AppHelpers.getDateInUTCFormatForClient(moduleCompletion.audience.Published_On),
                    enrollmentType = moduleCompletion.audience.Enrollment_Type,
                    moduleDueDate = AppHelpers.getDateInUTCFormatForClient(moduleCompletion.audience.Completion_Due_Date),
                    completedOn = AppHelpers.getDateInUTCFormatForClient(moduleCompletion.audience.Completed_On),
                    completionPercentage = moduleCompletion.audience.Completion_Percentage,
                    startTime = (moduleCompletion.activityAnalytics != null) ? startedOn.ToString() : null,
                    startedOn = startedOn
                });
            }
            return completionList;
        }

        [HttpGet, Route("api/module/{moduleId}/users/analytics")]
        public dynamic getModuleCompletionAnalytics_v2(int moduleId, int moduleTypeId = 0)
        {

            var startTime = DateTime.Now;
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 20;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
            int userStatus = int.TryParse(Request.GetQueryString("userStatus"), out userStatus) ? userStatus : 0;
            var sortBy = Request.GetQueryString("sortBy", "").ToLower().Trim().Split(' ');
            var order = Request.GetQueryString("order", "asc");
            var details = bool.Parse(Request.GetQueryString("details", "true"));
            int moduleType = (moduleTypeId == 0) ? Convert.ToInt32(Request.GetQueryString("moduleType")) : moduleTypeId;

            var completionStatus = (ModuleCompletionStates)Enum.Parse(typeof(ModuleCompletionStates), Request.GetQueryString("completionStatus", "-1"));
            var searchReq = new UserSearchRequest
            {
                firstName = Request.GetQueryString("firstName"),
                lastName = Request.GetQueryString("lastName"),
                userId = Request.GetQueryString("userId"),
                email = Request.GetQueryString("email"),
                searchString = Request.GetQueryString("searchString"),
                userFieldFilters = AppHelpers.getUdfFiltersFromQueryString(Request.GetMatchingQueryStrings("(udf_).*"))
            };
            AudienceAnalyticsRequest request = new AudienceAnalyticsRequest
            {
                limit = limit,
                completionStatus = completionStatus,
                details = details,
                moduleId = moduleId,
                moduleType = moduleType,
                offset = offset,
                userStatus = userStatus,
                order = order,
                sortBy = sortBy,
                userSearchRequest = searchReq
            };
            var result = DBModuleEntityHelper.getModuleCompletionAnalytics(request, Db, userId);
            return result;
        }

        [HttpPost, Route("api/module/{moduleId}/users/analytics/export")]
        public HttpResponseMessage exportModuleAnalytics(int moduleId, List<ExcelField> excelColumns)
        {
            string ipAddress = AppHelpers.GetClientIp(HttpContext.Current.Request);
            if (!AppHelpers.canDownloaadFromIPAddress(Db, ipAddress))
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Download is not allowed from IP {ipAddress}", prohibitedIpAccess = true }), Encoding.UTF8, "application/json")
                });
            }

            var moduleName = Request.GetQueryString("moduleName");
            int.TryParse(Request.GetQueryString("timezoneOffsetInMins"), out int timezoneOffsetInMins);
            var moduleType = Convert.ToInt32(Request.GetQueryString("moduleType"));
            //get records from getModuleCompletionAnalytics_v2
            Db.Database.CommandTimeout = 5 * 60;
            dynamic data = this.getModuleCompletionAnalytics_v2(moduleId, moduleType);

            var fieldValues = new List<Dictionary<string, string>>();
            //format for export

            var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(timezoneOffsetInMins);

            foreach (var module in data.results)
            {
                var dict = new RouteValueDictionary(module);
                dynamic userDefinedFields = dict["userDefinedFields"];
                dict.Remove("userDefinedFields");
                switch ((ModuleEnrollmentTypes)dict["enrollmentType"])
                {
                    case ModuleEnrollmentTypes.PUSH_ENROLLMENT:
                        dict["enrollmentType"] = "PUSH";
                        break;
                    case ModuleEnrollmentTypes.SELF_ENROLLED:
                        dict["enrollmentType"] = "SELF";
                        break;
                    case ModuleEnrollmentTypes.MANAGER_ENROLLED:
                        dict["enrollmentType"] = "MANAGER";
                        break;
                }

                dict["moduleName"] = moduleName;
                dict["startedOn"] = formatTimeToLocalTimeZone(dict["startedOn"]);
                dict["completedOn"] = formatTimeToLocalTimeZone(dict["completedOn"]);
                dict["enrolledOn"] = formatTimeToLocalTimeZone(dict["enrolledOn"]);
                dict["moduleDueDate"] = formatTimeToLocalTimeZone(dict["moduleDueDate"]);
                foreach (var field in userDefinedFields)
                {
                    if (field.fieldValue != null)
                    {
                        dict[field.fieldId.ToString()] = field.fieldValue.ToString();
                    }
                }
                fieldValues.Add(dict.ToDictionary(d => d.Key, d =>
                {
                    if (d.Value == null)
                    {
                        return "";
                    }
                    return d.Value.ToString();
                }));
            }

            //call exportDataToExcel method and return response
            return AppHelpers.exportDataToExcel(new ExportToExcelRequest
            {
                excelFields = excelColumns,
                data = fieldValues,
                workSheetName = "Sheet_1"
            }, false, dbPointer);
        }

        [HttpGet, Route("api/module/getLiveSessionUrl")]
        public LiveSession getLiveSessionUrl(int moduleId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            var liveSession = LiveMicroServiceHelper.getPresenterUrls(moduleId, currUser.UserId, currUser.UserName,
                $"{currUser.FirstName} {currUser.LastName}", dbPointer, accessTokenString);
            return liveSession;
        }

        //This api is specific to disprz live v2 for preparing live session
        [HttpGet, Route("api/module/getLiveSessionPrepareUrl")]
        public LiveSession getLiveSessionPrepareUrl(int moduleId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            var liveSession = LiveMicroServiceHelper.getPresenterUrlForMode(moduleId, currUser.UserId, currUser.UserName,
                 $"{currUser.FirstName} {currUser.LastName}", "prepare", dbPointer, accessTokenString);
            return liveSession;
        }

        //This api is specific to disprz live v2 for session replay
        [HttpGet, Route("api/module/getLiveSessionReplayUrl")]
        public LiveSession getLiveSessionReplayUrl(int moduleId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            var liveSession = LiveMicroServiceHelper.getPresenterUrlForMode(moduleId, currUser.UserId, currUser.UserName,
                 $"{currUser.FirstName} {currUser.LastName}", "replay", dbPointer, accessTokenString);
            return liveSession;
        }

        //This api is specific to disprz live v2 for running test drive
        [HttpGet, Route("api/module/getLiveSessionTestUrl")]
        public LiveSession getLiveSessionTestUrl(int moduleId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            var liveSession = LiveMicroServiceHelper.getPresenterUrlForMode(moduleId, currUser.UserId, currUser.UserName,
                 $"{currUser.FirstName} {currUser.LastName}", "test", dbPointer, accessTokenString);
            return liveSession;
        }

        [HttpGet, Route("api/module/getJoinUrlByModuleId")]
        public LiveClassJoiningDetails getJoinUrlByModuleId(int moduleId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            return new LiveClassJoiningDetails
            {
                liveClassUrl = LiveMicroServiceHelper.getJoinUrl(moduleId, currUser.UserName,
                    userId, dbPointer, accessTokenString)

            };
        }

        [HttpGet, Route("api/module/getJoinUrl/{liveSessionId}")]
        public LiveClassJoiningDetails getJoinUrl(int liveSessionId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var moduleId = (from module in Db.Modules
                            where module.Module_Type == (int)ModuleTypes.LIVE &&
                               liveSessionId == module.Module_LessonId
                            select module.Module_ID).FirstOrDefault();
            return new LiveClassJoiningDetails
            {

                liveClassUrl = LiveMicroServiceHelper.getJoinUrl(moduleId, currUser.UserName,
                    userId, dbPointer, accessTokenString)

            };
        }


        [HttpGet, Route("api/module/getLiveModuleJoiningDetail/{moduleId}/{isModerator}")]
        public LiveModuleJoiningDetail getLiveModuleJoiningDetail(int moduleId, bool isModerator)
        {
            var liveModuleDetail = (from liveModule in Db.Modules
                                    join program in Db.Programs on liveModule.Skills.Program_Id equals program.Program_Id
                                    where liveModule.Module_ID == moduleId
                                    select new LiveModuleJoiningDetail
                                    {
                                        sessionId = liveModule.Module_LessonId,
                                        moduleId = liveModule.Module_ID,
                                        skillName = liveModule.Skills.Skill_Name,
                                        programName = program.Program_Name,
                                        moduleName = liveModule.Module_Name,
                                        liveModuleMeta = liveModule.Module_Metadata
                                    }).FirstOrDefault();
            var metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(liveModuleDetail.liveModuleMeta);
            liveModuleDetail.instructorName = metaInfoObject.sessionPresenterName;
            if (isModerator && metaInfoObject.sessionPresenterId == userId)
            {
                liveModuleDetail.disallowPresenterFromModerating = true;
            }
            else
            {
                liveModuleDetail.liveModuleUrl = getModeratorJoinUrl(moduleId);
            }
            return liveModuleDetail;
        }

        public string getModeratorJoinUrl(int moduleId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            return LiveMicroServiceHelper.addModeratortoSessions(new LiveSessionParticipant
            {
                participantUniqueName = currUser.UserName,
                userId = currUser.UserId,
                participantDisplayName = $"{currUser.FirstName} {currUser.LastName}"
            }, moduleId, dbPointer, accessTokenString);
        }

        [HttpGet, Route("api/module/getToDoList")]
        public List<LearnerPendingModuleInfo> getToDoList()
        {
            var completionReports = (from moduleAudience in Db.Module_Audiences
                                     join learnerSummary in Db.Learner_Module_Summary on
                                    new { userId = moduleAudience.User_Id, moduleId = moduleAudience.Module_ID } equals
                                    new { userId = learnerSummary.User_Id, moduleId = learnerSummary.Module_Id }
                                    into learnerSummaryCollection
                                     from learnerSummaryRecord in learnerSummaryCollection.DefaultIfEmpty()
                                     where moduleAudience.User_Id == userId &&
                                       (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED ||
                                        (moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                                        (moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE)) &&
                                      !moduleAudience.Is_Complete
                                     select new
                                     {
                                         moduleAudience = new ModuleAudience
                                         {
                                             moduleId = moduleAudience.Module_ID,
                                             enrollmentType = moduleAudience.Enrollment_Type,
                                             audienceMeta = moduleAudience.Audience_Metadata,
                                             participationLog = moduleAudience.Participation_Log,
                                             completionPercentage = moduleAudience.Completion_Percentage,
                                             isCompleted = moduleAudience.Is_Complete,
                                             completionDueDate = moduleAudience.Completion_Due_Date,
                                             publishedDate = moduleAudience.Published_On
                                         },
                                         module = new SkillModule
                                         {
                                             moduleType = moduleAudience.Modules.Module_Type,
                                             lessonId = moduleAudience.Modules.Module_LessonId,
                                             moduleId = moduleAudience.Modules.Module_ID,
                                             name = moduleAudience.Modules.Module_Name,
                                             activityCount = moduleAudience.Modules.Module_Activity_Count,
                                             metaInformation = moduleAudience.Modules.Module_Metadata,
                                             moduleDueDate = moduleAudience.Modules.Module_Due_Date,
                                             state = moduleAudience.Modules.Module_State,
                                             skillId = moduleAudience.Modules.Skill_ID,
                                             description = moduleAudience.Modules.Module_Description,
                                             autoPublish = moduleAudience.Modules.Module_Auto_Publish,
                                             imageUrl = moduleAudience.Modules.Module_Image_URL
                                         },
                                         modulePreRequisites = moduleAudience.Modules.Module_Prerequisites.Select(obj => new ModulePrerequisites { PrerequesiteModuleId = obj.Prerequesite_Module_Id, ModuleId = obj.Module_Id }),
                                         activities = moduleAudience.Modules.Module_Activities_Mapping.Select(a => new ModuleActivity
                                         {
                                             activityId = a.Activity_ID,
                                         }),
                                         moduleSkill = new SkillInfo
                                         {
                                             programId = moduleAudience.Modules.Skills.Program_Id,
                                             name = moduleAudience.Modules.Skills.Skill_Name
                                         },
                                         Completed_Activities = learnerSummaryRecord != null ? learnerSummaryRecord.Completed_Activities : 0
                                     }).ToList();

            if (!completionReports.Any())
            {
                return new List<LearnerPendingModuleInfo>();
            }

            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);

            // Look up  relevant MOOC course data
            var relevantMoocCourseIds = completionReports
                .Where(record => record.module.moduleType == (int)ModuleTypes.MOOC)
                .Select(record => record.module.lessonId).ToList();
            var relevantMoocCourses = (from moocCourse in Db.MOOC_Course_Catalog
                                       where relevantMoocCourseIds.Contains(moocCourse.MOOC_Course_ID)
                                       select new { moocCourse.MOOC_Course_ID, moocCourse.Course_Url, moocCourse.MOOC_Partners.Partner_Name, moocCourse.Partner_ID, moocCourse.Course_Meta_Data, moocCourse.Course_Poster_Image, moocCourse.MOOC_Partners.Meta_Data, moocCourse.Partner_Course_ID })
                .ToList();
            var hostName = relevantMoocCourses.Any() ? Db.Organization_Information.First().Client_Url : "";

            var liveSessionIds = completionReports.Where(p => p.module.moduleType == (int)ModuleTypes.LIVE)
                .Where(p => p.module.lessonId != null && p.module.lessonId > 0)
                .Select(p => p.module.lessonId ?? 0).ToList();
            var liveSessionRecordingStatus = new List<LiveSessionRecordingStatus>();
            if (liveSessionIds.Count > 0)
            {
                liveSessionRecordingStatus = LiveMicroServiceHelper.getLiveSessionRecordingStatus(liveSessionIds, dbPointer, accessTokenString);
            }
            var distinctcompletionReports = completionReports.DistinctBy(a => a.moduleAudience.moduleId).ToList();
            List<LearnerPendingModuleInfo> reportList = new List<LearnerPendingModuleInfo>();
            foreach (var report in distinctcompletionReports)
            {
                var recordingAvailable = false;
                var preRequisiteModuleIds = report.modulePreRequisites.GetProperties(m => m.PrerequesiteModuleId);
                var preRequisiteModules =
                    distinctcompletionReports.Where(m => preRequisiteModuleIds.Contains(m.module.moduleId))
                        .Select(m => new BasicModuleInfo
                        {
                            moduleId = m.module.moduleId,
                            name = m.module.name
                        }).ToList();
                var canIncludeModule = false;
                var isInWaitlist = false;

                int moocPartnerId = 0;
                double completedActivitiesCount = report.Completed_Activities;
                string moocCourseProviderName = "", moocCourseUrl = "", partnerRedirectUrl = ""; var batchDetail = new ModuleBatch();
                switch (report.module.moduleType)
                {
                    case (int)ModuleTypes.SELFPACED:
                        var activityIds = report.activities.Select(a => a.activityId).ToList();
                        if (report.module.activityCount == 1)
                        {
                            var learnerAnalyticsRecords = (from learnerAnalytics in Db.Learner_Activity_Analytics
                                                           where activityIds.Contains(learnerAnalytics.Activity_Id) &&
                                                           learnerAnalytics.User_Id == userId
                                                           select learnerAnalytics).Any();
                            if (learnerAnalyticsRecords)
                            {
                                completedActivitiesCount = 0.5; // Assigning a non-zero value to this property for client-side consumption.
                            }
                        }
                        var module_id = report.module.moduleId;
                        canIncludeModule = true;
                        if (!string.IsNullOrEmpty(report.module.metaInformation))
                        {
                            var moduleMetaData = JsonConvert.DeserializeObject<ClassRoomMetaData>(report.module.metaInformation);
                            if (moduleMetaData != null && moduleMetaData.isDueLockNeeded && (report.module.moduleDueDate != null && (DateTime.UtcNow - (DateTime)report.module.moduleDueDate).TotalDays > 0))
                            {
                                canIncludeModule = false;
                            }
                        }
                        break;
                    case (int)ModuleTypes.LIVE:
                        var recordingData = liveSessionRecordingStatus.FirstOrDefault(p => p.liveSessionId == report.module.lessonId);
                        recordingAvailable = recordingData != null && recordingData.isRecordingAvailable;
                        var liveModuleMetaData = new ModuleMetaData();
                        if (!string.IsNullOrEmpty(report.module.metaInformation))
                        {
                            try
                            {
                                liveModuleMetaData = JsonConvert.DeserializeObject<ModuleMetaData>(report.module.metaInformation); //fail for new live modules if module creation is still in progress
                                canIncludeModule = ((report.module.state == (int)ModuleStates.PUBLISHED && liveModuleMetaData.recordSession) || (report.module.state == (int)ModuleStates.DRAFT && (DateTime.UtcNow - liveModuleMetaData.scheduledDate).TotalMinutes < 60));
                            }
                            catch (Exception ex)
                            {
                                canIncludeModule = false;
                            }
                        }
                        else
                        {
                            canIncludeModule = false;
                        }

                        break;
                    case (int)ModuleTypes.MOOC:
                        canIncludeModule = true;
                        var moocCourse = relevantMoocCourses.First(c => c.MOOC_Course_ID == report.module.lessonId);
                        report.module.activityCount = 1;
                        completedActivitiesCount = report.moduleAudience.completionPercentage / 100;
                        moocCourseProviderName = moocCourse.Partner_Name;
                        moocPartnerId = moocCourse.Partner_ID;
                        report.module.imageUrl = moocCourse.Course_Poster_Image;
                        var moocUrls = SkillModule.getMoocModuleUrlForUser(hostName, currUser, moocCourse.Course_Url, (MoocPartners)moocCourse.Partner_ID, moocCourse.Course_Meta_Data, moocCourse.Meta_Data, moocCourse.Partner_Course_ID);
                        moocCourseUrl = moocUrls.redirectUrl;
                        partnerRedirectUrl = moocUrls.partnerRedirectUrl;
                        break;
                    case (int)ModuleTypes.CLASSROOM:
                        var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(report.moduleAudience.audienceMeta);
                        canIncludeModule = true;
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
                            batchDetail.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchStartDate);
                            batchDetail.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchEndDate);
                        }
                        var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(report.module.metaInformation);
                        if (!string.IsNullOrEmpty(report.moduleAudience.audienceMeta) && (batchDetail != null && batchDetail.batchStatus == (int)ModuleStates.COMPLETED) && moduleMeta.surveyId != "")
                        {
                            var moduleAudienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(report.moduleAudience.audienceMeta);
                            if (!string.IsNullOrEmpty(report.moduleAudience.participationLog))
                            {
                                var partcipationLog = JsonConvert.DeserializeObject<ParticipantLogRequest>(report.moduleAudience.participationLog);
                                var isUserMarkedAsPresent = false;
                                if (partcipationLog.sessionParticipationLog.Any())
                                {
                                    partcipationLog.sessionParticipationLog.ForEach(sessionLog =>
                                    {
                                        if (sessionLog.attendance == 0)
                                        {
                                            isUserMarkedAsPresent = true;
                                        }
                                    });
                                }
                                else if (partcipationLog.attendance == 0)
                                {
                                    isUserMarkedAsPresent = true;
                                }
                                if (string.IsNullOrEmpty(moduleAudienceMeta.webhookResponse) && isUserMarkedAsPresent)
                                {
                                    canIncludeModule = true;
                                    // Classroom survey To-Do Item added separately here
                                    //var reportRecord = new LearnerPendingModuleInfo
                                    //{
                                    //    moduleId = report.moduleAudience.Module_ID,
                                    //    skillId = report.module.Skill_ID,
                                    //    activityCount = report.module.Module_Activity_Count,
                                    //    moduleType = report.module.Module_Type,
                                    //    description = report.module.Module_Description,
                                    //    name = report.module.Module_Name,
                                    //    state = report.module.Module_State,
                                    //    participationLog = report.moduleAudience.Participation_Log,
                                    //    programId = report.module.Skills.Program_Id,
                                    //    skillName = report.module.Skills.Skill_Name,
                                    //    lessonId = report.module.Module_LessonId,
                                    //    liveClassConfig = liveClassConfig,
                                    //    batchInfo = batchDetail,
                                    //    moocCourseProviderName = moocCourseProviderName,
                                    //    enrollmentUrl = moocCourseUrl,
                                    //    moduleDueDate = report.moduleAudience.Completion_Due_Date,
                                    //    publishDate = report.moduleAudience.Published_On,
                                    //    isMandatory = report.module.Module_Auto_Publish,
                                    //    moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(report.module.Module_Image_URL, false)
                                    //};
                                    //reportList.Add(reportRecord);
                                }
                                else
                                {
                                    canIncludeModule = false;
                                }
                            }
                        }
                        else if (batchDetail != null && batchDetail.batchStatus != (int)ModuleStates.COMPLETED)
                        {
                            canIncludeModule = true;
                        }
                        else if (batchDetail != null && batchDetail.batchStatus == (int)ModuleStates.COMPLETED)
                        {
                            if (!string.IsNullOrEmpty(report.moduleAudience.participationLog))
                            {
                                var partcipationLog = JsonConvert.DeserializeObject<ParticipantLogRequest>(report.moduleAudience.participationLog);
                                var isUserMarkedAsPresent = false;
                                if (partcipationLog.sessionParticipationLog.Any())
                                {
                                    partcipationLog.sessionParticipationLog.ForEach(sessionLog =>
                                    {
                                        if (sessionLog.attendance == 0)
                                        {
                                            isUserMarkedAsPresent = true;
                                        }
                                    });
                                }
                                else if (partcipationLog.attendance == 0)
                                {
                                    isUserMarkedAsPresent = true;
                                }
                                if (!isUserMarkedAsPresent)
                                {
                                    canIncludeModule = false;
                                }
                            }
                        }


                        if (!string.IsNullOrEmpty(report.moduleAudience.audienceMeta) && canIncludeModule)
                        {
                            if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.WAITING)
                            {
                                isInWaitlist = true;
                            }
                        }

                        break;
                }

                if (canIncludeModule)
                {
                    var reportRecord = new LearnerPendingModuleInfo
                    {
                        moduleId = report.moduleAudience.moduleId,
                        skillId = report.module.skillId,
                        enrollmentType = report.moduleAudience.enrollmentType,
                        audienceMeta = report.moduleAudience.audienceMeta,
                        activityCount = report.module.activityCount,
                        moduleType = report.module.moduleType,
                        description = report.module.description,
                        name = report.module.name,
                        completedActivitiesCount = completedActivitiesCount,
                        state = report.module.state,
                        programId = report.moduleSkill.programId,
                        skillName = report.moduleSkill.name,
                        participationLog = report.moduleAudience.participationLog,
                        completionPercentage = report.moduleAudience.completionPercentage,
                        lessonId = report.module.lessonId,
                        batchInfo = batchDetail,
                        metaInformation = report.module.metaInformation,
                        liveClassConfig = liveClassConfig,
                        isInWaitlist = isInWaitlist,
                        moocCourseProviderName = moocCourseProviderName,
                        enrollmentUrl = moocCourseUrl,
                        partnerRedirectUrl = partnerRedirectUrl,
                        preRequisiteModules = preRequisiteModules,
                        moocPartnerId = moocPartnerId,
                        isRecordingAvailable = recordingAvailable,
                        isComplete = report.moduleAudience.isCompleted,
                        moduleDueDate = AppHelpers.getDateInUTCFormatForClient(report.moduleAudience.completionDueDate),
                        publishDate = report.moduleAudience.publishedDate,
                        isMandatory = report.module.autoPublish,
                        moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(report.module.imageUrl, false)
                    };
                    var isAccessible = true;
                    if (reportRecord.moduleType == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(reportRecord.metaInformation))
                    {
                        var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(reportRecord.metaInformation);
                        isAccessible = (!moduleMeta.isDueLockNeeded || (moduleMeta.isDueLockNeeded && DateTime.UtcNow < reportRecord.moduleDueDate) || reportRecord.isComplete);
                    }
                    reportRecord.isAccessible = isAccessible;
                    reportList.Add(reportRecord);
                }
            }
            reportList = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules(reportList, Db, currUser);
            return reportList;
        }


        [HttpGet, Route("api/module/getMoocPartners")]
        public List<MoocPartner> getMoocPartners()
        {
            var moocPartners = (from moocPartner in Db.MOOC_Partners
                                select new MoocPartner
                                {
                                    partnerId = moocPartner.Partner_Id,
                                    partnerName = moocPartner.Partner_Name,
                                    partnerMeta = moocPartner.Meta_Data
                                }).ToList();
            var moocPartnerRecords = new List<MoocPartner>();
            moocPartners.ForEach(moocPartner =>
            {
                if (!string.IsNullOrEmpty(moocPartner.partnerMeta))
                {
                    var moocMetaObject = JsonConvert.DeserializeObject<LiveProviderConfig>(moocPartner.partnerMeta);
                    // GoOne modules cannot be created manually
                    if (!moocMetaObject.isGoOneModule)
                    {
                        moocPartner.partnerMeta = JsonConvert.SerializeObject(moocMetaObject);
                        moocPartnerRecords.Add(moocPartner);
                    }
                }
                else
                {
                    moocPartnerRecords.Add(moocPartner);
                }
            });
            return moocPartnerRecords;
        }

        [HttpGet, Route("api/module/getAllProviders")]
        public List<MoocPartner> getAllProviders()
        {
            var allProviders = (from moocPartner in Db.MOOC_Partners
                                select new MoocPartner
                                {
                                    partnerId = moocPartner.Partner_Id,
                                    partnerName = moocPartner.Partner_Name,
                                    partnerMeta = moocPartner.Meta_Data
                                }).ToList();
            if (ArtifactEntityHelper.isArtifactEnabled(Db))
            {
                allProviders.AddRange((from artifactProvider in Db.Constants_Artifact_Providers
                                       select new MoocPartner
                                       {
                                           partnerId = artifactProvider.Provider_Id,
                                           partnerName = artifactProvider.Provider_Type + " - " + artifactProvider.Provider_Name
                                       }).ToList());
            }
            return allProviders;
        }

        [HttpGet, Route("api/module/getSurveyTemplates/{templateType}")]
        public List<SurveyTemplate> getSuveyTemplates(int templateType)
        {
            var templates = (from template in Db.Feedback_Collection
                             where template.Feedback_Context_Type == templateType
                             select new SurveyTemplate
                             {
                                 feedbackId = template.Feedback_Id,
                                 surveyId = template.Survey_Id,
                                 evaluationId = template.Evaluation_Id,
                                 feedbackName = template.Feedback_Name
                             }).ToList();

            if (templateType != (int)FeedbackContextTypes.SELFPACED_MODULE)
            {
                templates.ForEach(a =>
                {
                    a.previewUrl = string.Format("{0}{1}?__dangerous-disable-submissions", CustomConfigurationProvider.AppSettings("TypeFormWebUrl"), a.surveyId);
                });
            }
            return templates;
        }



        /*private List<Dictionary<string, string>> packageAsUserList(List<UserWithMetaData> usersWithMetaData)
        {
            List<Dictionary<string, string>> usersList = new List<Dictionary<string, string>>();
            if (!usersWithMetaData.Any())
            {
                return usersList;
            }
            var orgMetaDatas = (from orgMeta in Db.Organisation_Meta_Data_Definitions
                                select new OrganizationMetaField
                                {
                                    fieldId = orgMeta.Field_ID,
                                    fieldName = orgMeta.Field_Name
                                }).ToList();

            foreach (var learner in usersWithMetaData)
            {
                var profileDocumentLink = "";
                if (!String.IsNullOrEmpty(learner.userProfileLinks))
                {
                    var userProfileLink = new UserProfileUrlInfo(learner.userProfileLinks);
                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
                }
                var userInfo = new Dictionary<string, string>
                {
                    {"userId", learner.UserId.ToString()},
                    {"userFullName", learner.FirstName + " " + learner.LastName},
                    {"userName", learner.UserName},
                    {"roleName", learner.RoleName },
                    {"contexts", learner.contexts },
                    {"userEmail", learner.Email},
                    {"profileDocumentLink", profileDocumentLink }
                };
                foreach (var metaData in learner.userMetaDataItems)
                {
                    userInfo.Add(getMetaFieldName(orgMetaDatas, metaData.Field_Id), metaData.Field_Value);
                }
                usersList.Add(userInfo);
            }
            return usersList;
        }

        private string getMetaFieldName(List<OrganizationMetaField> metaDetails, int fieldId)
        {
            foreach (var meta in metaDetails)
            {
                if (meta.fieldId == fieldId)
                    return meta.fieldName.Replace(" ", "_");
            }
            return "";
        }*/

        #region Training Calendar

        [HttpGet, Route("api/module/getTrainingCalendarDetailsForSkillMaster")]
        public List<TrainingModuleItem> getTrainingCalendarDetailsForSkillMaster()
        {
            return getTrainingCalendarDetailsForSkillMaster(false);
        }

        private List<TrainingModuleItem> getTrainingCalendarDetailsForSkillMaster(bool fetchOnlyUpComing)
        {
            var moduleDetailsList = (from skillUsers in Db.Skill_Users_Mapping
                                     join modules in Db.Modules on skillUsers.Skill_ID equals modules.Skill_ID
                                     where skillUsers.User_Id.Equals(userId) &&
                                         skillUsers.User_Context_Id.Equals((int)SkillEngagementTypes.SKILLMASTER)
                                     select
                                         new
                                         {
                                             ModuleId = modules.Module_ID,
                                             ModuleName = modules.Module_Name,
                                             SkillId = modules.Skills.Skill_ID,
                                             SkillName = skillUsers.Skills.Skill_Name,
                                             SkillImageUrl = skillUsers.Skills.Skill_Image_URL,
                                             // StartDate = DbFunctions.AddDays((modules.Module_Publish_Date.HasValue ? modules.Module_Publish_Date.Value : modules.Updated_On), modules.Module_Completion_Days).Value,
                                             //  StartDate = (modules.Module_Due_Date.HasValue ? modules.Module_Due_Date.Value : modules.Updated_On),
                                             ModuleMetaData = modules.Module_Metadata,
                                             ModuleType = modules.Module_Type,
                                             Description = modules.Module_Description,
                                             modules.Module_Due_Date,
                                             modules.Updated_On,
                                             modules.Module_Metadata,
                                             modules.Module_State
                                         }).ToList();

            var modulesList = new List<Object>();
            foreach (var moduleDetail in moduleDetailsList)
            {
                DateTime? startDate = null;
                if (moduleDetail.ModuleType == (int)ModuleTypes.SELFPACED && (moduleDetail.Module_State == (int)ModuleStates.PUBLISHED || moduleDetail.Module_State == (int)ModuleStates.REPUBLISHED))
                {
                    startDate = moduleDetail.Module_Due_Date.Value;
                }
                else if (moduleDetail.ModuleType == (int)ModuleTypes.LIVE)
                {
                    if (moduleDetail.Module_State == (int)ModuleStates.DRAFT)
                    {
                        startDate = fetchLiveModuleDate(moduleDetail.Module_Metadata) ?? moduleDetail.Updated_On;
                    }
                    else
                    {
                        startDate = moduleDetail.Updated_On;
                    }
                }

                if (startDate != null)
                {
                    modulesList.Add(new
                    {
                        moduleDetail.ModuleId,
                        moduleDetail.ModuleName,
                        moduleDetail.SkillId,
                        moduleDetail.SkillName,
                        moduleDetail.SkillImageUrl,
                        moduleDetail.ModuleMetaData,
                        moduleDetail.ModuleType,
                        moduleDetail.Description,
                        StartDate = startDate
                    });
                }
            }

            return getTrainingModuleItems(modulesList);
        }


        [HttpGet, Route("api/module/getTrainingCalendarDetailsForLearner")]
        public List<TrainingModuleItem> getTrainingCalendarDetailsForLearner()
        {
            //   var today = DateTime.UtcNow;
            var moduleDetailsList = (from modules in Db.Modules
                                     join
                                        module_audiences in Db.Module_Audiences on modules.Module_ID equals module_audiences.Module_ID
                                     where module_audiences.User_Id.Equals(userId) &&
                                     ((modules.Module_Type.Equals((int)ModuleTypes.SELFPACED) && (modules.Module_State.Equals((int)ModuleStates.PUBLISHED) || modules.Module_State.Equals((int)ModuleStates.REPUBLISHED))) ||
                                     (modules.Module_Type.Equals((int)ModuleTypes.LIVE) && modules.Module_State.Equals((int)ModuleStates.DRAFT)))
                                     select
                                         new
                                         {
                                             ModuleId = modules.Module_ID,
                                             ModuleName = modules.Module_Name,
                                             SkillId = modules.Skills.Skill_ID,
                                             SkillName = modules.Skills.Skill_Name,
                                             SkillImageUrl = modules.Skills.Skill_Image_URL,
                                             StartDate = module_audiences.Completion_Due_Date,
                                             ModuleMetaData = modules.Module_Metadata,
                                             ModuleType = modules.Module_Type,
                                             Description = modules.Module_Description
                                         }).ToList();

            return getTrainingModuleItems(moduleDetailsList);
        }

        [HttpGet, Route("api/module/getTrainingCalendarDetailsForAdministrator/{fieldId}/{fieldValue}")]
        public object getTrainingCalendarDetailsForAdministrator(int fieldId = -1, string fieldValue = "all")
        {
            return getTrainingCalendarDetailsForAdministrator(fieldId, fieldValue, false);
        }

        private object getTrainingCalendarDetailsForAdministrator(int fieldId, string fieldValue, bool fetchOnlyUpcoming)
        {
            dynamic moduleDetailsList;

            // -2 is assigned for roles to get role based filter and from skill usermapping table.
            if (fieldId == -2)
            {
                moduleDetailsList = (from modules in GetModuleItems(fetchOnlyUpcoming)
                                     join skillUserMapping in Db.Skill_Users_Mapping on modules.Skill_ID equals skillUserMapping.Skill_ID
                                     where skillUserMapping.Skill_User_Role_Name == fieldValue || (fieldValue == "All" && !string.IsNullOrEmpty(skillUserMapping.Skill_User_Role_Name))
                                     select
                                        new
                                        {
                                            ModuleId = modules.Module_ID,
                                            ModuleName = modules.Module_Name,
                                            SkillId = modules.Skills.Skill_ID,
                                            SkillName = modules.Skills.Skill_Name,
                                            SkillImageUrl = modules.Skills.Skill_Image_URL,
                                            StartDate = DbFunctions.AddDays((modules.Module_Publish_Date.HasValue ? modules.Module_Publish_Date.Value : modules.Updated_On), modules.Module_Completion_Days).Value,
                                            ModuleMetaData = modules.Module_Metadata,
                                            ModuleType = modules.Module_Type,
                                            Description = modules.Module_Description
                                        }).Distinct().ToList();
            }
            else if (fieldId == -1 && fieldValue == "all")
            {
                moduleDetailsList = (from modules in GetModuleItems(fetchOnlyUpcoming)
                                     select
                                        new
                                        {
                                            ModuleId = modules.Module_ID,
                                            ModuleName = modules.Module_Name,
                                            SkillId = modules.Skills.Skill_ID,
                                            SkillName = modules.Skills.Skill_Name,
                                            SkillImageUrl = modules.Skills.Skill_Image_URL,
                                            StartDate = DbFunctions.AddDays((modules.Module_Publish_Date.HasValue ? modules.Module_Publish_Date.Value : modules.Updated_On), modules.Module_Completion_Days).Value,
                                            ModuleMetaData = modules.Module_Metadata,
                                            ModuleType = modules.Module_Type,
                                            Description = modules.Module_Description
                                        }).ToList();
            }
            else
            {
                moduleDetailsList = (from user_meta in Db.User_Meta_Data
                                     join
                                         module_audiences in Db.Module_Audiences on user_meta.User_Id equals module_audiences.User_Id
                                     join
                                         modules in GetModuleItems(fetchOnlyUpcoming) on module_audiences.Module_ID equals modules.Module_ID
                                     where user_meta.Field_Id.Equals(fieldId) && (user_meta.Field_Value.Equals(fieldValue) || (fieldValue == "All" && !string.IsNullOrEmpty(user_meta.Field_Value)))
                                     select modules).Distinct().Select(modules => new
                                     {
                                         ModuleId = modules.Module_ID,
                                         ModuleName = modules.Module_Name,
                                         SkillId = modules.Skills.Skill_ID,
                                         SkillName = modules.Skills.Skill_Name,
                                         SkillImageUrl = modules.Skills.Skill_Image_URL,
                                         StartDate = DbFunctions.AddDays((modules.Module_Publish_Date.HasValue ? modules.Module_Publish_Date.Value : modules.Updated_On), modules.Module_Completion_Days).Value,
                                         ModuleMetaData = modules.Module_Metadata,
                                         ModuleType = modules.Module_Type,
                                         Description = modules.Module_Description
                                     }).ToList();
            }

            //prepare dropdown for organizationMeta field.
            var organizationMetaField = new List<OrganizationMetaField>();

            organizationMetaField.Add(new OrganizationMetaField() { fieldId = -1, fieldValue = "All fields" });
            var items = (from metadata in Db.Organisation_Meta_Data_Definitions
                         select new OrganizationMetaField()
                         {
                             fieldId = metadata.Field_ID,
                             fieldValue = metadata.Field_Name
                         }).ToList();
            organizationMetaField.AddRange(items);
            // adding -2 and roles for skill user mapping filter.
            organizationMetaField.Add(new OrganizationMetaField() { fieldId = -2, fieldValue = "Roles" });

            //prepare dropdown for organizationmeta field values.
            var organizationMetaValues = new List<Object>();
            organizationMetaValues.Add(new { fieldId = "all", fieldValue = "All values" });

            if (fieldId == -2)
            {
                var valueItems = Db.User_Roles.Select(s => s.User_Role_Name).Distinct().Select(s => new
                {
                    fieldId = s,
                    fieldValue = s
                }).ToList();
                organizationMetaValues.AddRange(valueItems);
            }
            else
            {
                var valueItems = (from usermeta in Db.User_Meta_Data
                                  where usermeta.Field_Value != "" && usermeta.Field_Id == fieldId
                                  select usermeta.Field_Value).Distinct().Select(s => new
                                  {
                                      fieldId = s,
                                      fieldValue = s
                                  }).ToList();
                organizationMetaValues.AddRange(valueItems);
            }

            return new
            {
                organizationMetaField = organizationMetaField,
                selectedBreakdownFieldId = fieldId,
                selectedBreakdownFieldValue = fieldValue,
                organizationMetaValues = organizationMetaValues,
                modules = getTrainingModuleItems(moduleDetailsList)
            };
        }

        private DateTime? fetchLiveModuleDate(string metaInformation)
        {
            if (String.IsNullOrEmpty(metaInformation))
            {
                return null;
            }

            var metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(metaInformation);
            return metaInfoObject.scheduledDate.ToUniversalTime();
        }


        //        [HttpGet, Route("api/module/getAllTrainingCalendarDetailsForSkillMaster")]
        //        public List<TrainingModuleItem> getAllTrainingCalendarDetailsForSkillMaster()
        //        {
        //            return getTrainingCalendarDetailsForSkillMaster(false);
        //        }

        // Returns upcoming modules for skill master and admin.
        // For live modules it should be in drat state and
        // for selfpaced modules publish date + completiondays should be greater than today.s
        private IQueryable<Modules> GetModuleItems(bool fetchOnlyUpComing = true)
        {
            var today = DateTime.UtcNow;
            return Db.Modules.Where(module =>
                (module.Module_Type.Equals((int)ModuleTypes.SELFPACED) &&
                 (module.Module_State.Equals((int)ModuleStates.PUBLISHED) || module.Module_State.Equals((int)ModuleStates.REPUBLISHED)) &&
                 (!fetchOnlyUpComing || (DbFunctions.AddDays((module.Module_Publish_Date.HasValue ? module.Module_Publish_Date.Value : module.Updated_On), module.Module_Completion_Days) >= today && fetchOnlyUpComing))
                ) ||
                (module.Module_Type.Equals((int)ModuleTypes.LIVE) && module.Module_State.Equals((int)ModuleStates.DRAFT))
            );
        }

        //expected input for the method is list of item with below properties.
        //public int ModuleId { get; set; }
        //public string ModuleName { get; set; }
        //public string SkillName { get; set; }
        //public DateTime StartDate { get; set; }
        //public string ModuleMetaData { get; set; }
        //public int ModuleType { get; set; }
        //public string SkillImageUrl{get;set;}
        //public string Description{get;set;}
        private List<TrainingModuleItem> getTrainingModuleItems(dynamic moduleDetailsList)
        {
            var today = DateTime.UtcNow;
            var ioHelper = AppHelpers.getIoHelper();
            var traningModuleItems = new List<TrainingModuleItem>();

            foreach (var moduleDetail in moduleDetailsList)
            {
                var item = new TrainingModuleItem
                {
                    name = moduleDetail.ModuleName,
                    moduleId = moduleDetail.ModuleId,
                    moduleType = (int)moduleDetail.ModuleType,
                    imageUrl = ioHelper.getAbsoluteUrl(moduleDetail.SkillImageUrl, false),
                    description = moduleDetail.Description,
                    skillName = moduleDetail.SkillName,
                    skillId = moduleDetail.SkillId
                };
                if (item.moduleType.Equals((int)ModuleTypes.SELFPACED))
                {
                    item.startDate = item.endDate = moduleDetail.StartDate.ToString("MM/dd/yyyy HH:mm", CultureInfo.InvariantCulture);
                }
                else if (!string.IsNullOrEmpty(moduleDetail.ModuleMetaData))
                {
                    ModuleMetaData metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(moduleDetail.ModuleMetaData);
                    DateTime dateTime = metaInfoObject.scheduledDate;
                    // if (dateTime >= today
                    // {
                    item.startDate = dateTime.ToString("MM/dd/yyyy HH:mm", CultureInfo.InvariantCulture);
                    double minutes;
                    if (Double.TryParse(Convert.ToString(metaInfoObject.sessionDuration), out minutes))
                    {
                        item.endDate = dateTime.AddMinutes(minutes).ToString("MM/dd/yyyy HH:mm", CultureInfo.InvariantCulture);
                    }
                    else
                    {
                        item.endDate = item.startDate;
                    }
                    /*}
                    else
                    {
                        continue;
                    }*/
                }
                traningModuleItems.Add(item);
            }
            return traningModuleItems.OrderByDescending(s => s.startDate).ToList();
        }

        #endregion



        #region Self-enrollment

        [HttpPost, Route("api/module/pushMoocModule")]
        public async Task<bool> pushMoocModule(SkillModuleRequest skillModuleRequest, [FromUri] bool isJourneyMode = false)
        {
            var moduleRecord = Db.Modules.Find(skillModuleRequest.moduleId);

            if (moduleRecord == null)
            {
                throw AppHelpers.generateHttpException(HttpStatusCode.NotFound, "Module not found.");
            }

            // Enroll user to the module on the MOOC Partner side
            try
            {
                var helper = new MOOCPartnerActionsManager(skillModuleRequest.moduleId.ToString(), dbPointer, userId, accessTokenString);
                helper.enrollUserToPartnerCourse();
            }
            catch (Exception e)
            {
                LogHelper.logError($"Push Enrollment of user to the partner course failed on Partner API.", e,
                    new { skillModuleRequest.moduleId, userId }, dbPointer);
                throw AppHelpers.getHttpException(HttpStatusCode.InternalServerError, "PARTNER_COURSE_ENROLLMENT", "Push enrollment of user to the partner course failed on Partner API");
            }

            var request = new UserSkillsMappingRequest
            {
                userId = userId,
                userContext = (int)UserContexts.LEARNER,
                skills = new List<SkillMappingRequest>{ new SkillMappingRequest
                {
                    skillId = moduleRecord.Skill_ID,
                    competencyLevel = 0
                } }
            };
            DBEntityHelper.mapSpecificSkillsToUser(request, Db, dbPointer, accessTokenString); // This call if check and then map only if needed

            DBModuleEntityHelper.assignMoocModule(dbPointer, skillModuleRequest.moduleId, userId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, accessTokenString, isJourneyMode);
            await DBEntityHelper.updateModuleChangesToJourneyByUsers(skillModuleRequest.moduleId, dbPointer, new List<int> { userId });
            IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onModuleUpdate(dbPointer, skillModuleRequest.moduleId));
            return true;
        }

        [HttpGet, Route("api/module/enrolltoMoocModule/{moduleId}")]
        public object enrolltoMoocModule(int moduleId)
        {
            if (!DBEntityHelper.isModuleInJourneyUnLocked(userId, moduleId, Db))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "MODULE_LOCKED_IN_JOURNEY", $"Module locked in journey");
            }
            // Enroll user to the module on the MOOC Partner side
            try
            {
                var helper = new MOOCPartnerActionsManager(moduleId.ToString(), dbPointer, userId, accessTokenString);
                helper.enrollUserToPartnerCourse();
            }
            catch (Exception e)
            {
                LogHelper.logError($"Enrollment of user to the partner course failed on Partner API.", e,
                    new { moduleId, userId }, dbPointer);
                throw AppHelpers.getHttpException(HttpStatusCode.InternalServerError, "PARTNER_COURSE_ENROLLMENT", "Enrollment of user to the partner course failed on Partner API");
            }

            var assignedMoocModule = DBModuleEntityHelper.assignMoocModule(dbPointer, moduleId, userId, (int)ModuleEnrollmentTypes.SELF_ENROLLED, accessTokenString);
            IOCContainer
                    .getAll<IUserEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleEnroll(userId, dbPointer, moduleId, ModuleTypes.MOOC, new
                    {
                        moduleId,
                        accessTokenString,
                        meta = new
                        {
                            moduleType = (int)ModuleTypes.MOOC
                        }
                    }));
            return assignedMoocModule;
        }

        [HttpPost, Route("api/module/pushSelfPacedModule")]
        public async Task<bool> pushSelfPacedModule(SkillModuleRequest skillModuleRequest, [FromUri] bool isJourneyMode = false)
        {
            var moduleRecord = Db.Modules.Find(skillModuleRequest.moduleId);
            var request = new UserSkillsMappingRequest
            {
                userId = userId,
                userContext = (int)UserContexts.LEARNER,
                skills = new List<SkillMappingRequest>{ new SkillMappingRequest
                {
                    skillId = moduleRecord.Skill_ID,
                    competencyLevel = 0
                } }
            };
            DBEntityHelper.mapSpecificSkillsToUser(request, Db, dbPointer, accessTokenString); // This call if check and then map only if needed

            var result = await DBModuleEntityHelper.assignSelfpacedModule(dbPointer, skillModuleRequest.moduleId, userId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, accessTokenString, isJourneyMode, skillModuleRequest.enrollmentDate);
            DBModuleEntityHelper.addEvaluationAudiences(dbPointer, accessTokenString, skillModuleRequest.moduleId, new List<int>() { userId });
            if (result)
            {
                IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, skillModuleRequest.moduleId));
                //Update assignment count to Journey once module is assigned to a user
                await DBEntityHelper.updateModuleChangesToJourneyByUsers(skillModuleRequest.moduleId, dbPointer, new List<int>() { userId });
            }
            return result;
        }


        [HttpGet, Route("api/module/enrolltoSelfPacedModule/{moduleId}")]
        public async Task<dynamic> enrolltoSelfPacedModule(int moduleId)
        {
            if (!AccessHelper.canUserSelfEnrollToSPModule(moduleId))
            {
                return new { errorCode = (int)ModuleAccessabilityErrors.EVALUATORS_NOT_ALLOWED_TO_SELFENROLL };
            }
            if (!await DBModuleEntityHelper.isSelfEnrolledAllowedForAModule(moduleId, dbPointer))
            {
                return new { errorCode = (int)ModuleAccessabilityErrors.SELF_ENROLLMENT_NOT_ALLOWED };
            }
            if (!DBEntityHelper.isModuleInJourneyUnLocked(userId, moduleId, Db))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "MODULE_LOCKED_IN_JOURNEY", $"Module locked in journey");
            }
            var enrollMentStatus = await DBModuleEntityHelper.assignSelfpacedModule(dbPointer, moduleId, userId, (int)ModuleEnrollmentTypes.SELF_ENROLLED, accessTokenString);
            DBModuleEntityHelper.addEvaluationAudiences(dbPointer, accessTokenString, moduleId, new List<int> { userId });
            //Updating to Journey if user is self enrolled to the module
            await DBEntityHelper.updateModuleChangesToJourneyByUsers(moduleId, dbPointer, new List<int> { userId });
            IOCContainer
                .getAll<IUserEvents>()
                .ToList()
                .ForEach(s => s.onModuleEnroll(userId, dbPointer, moduleId, ModuleTypes.SELFPACED, new
                {
                    moduleId,
                    accessTokenString,
                    meta = new
                    {
                        moduleType = (int)ModuleTypes.SELFPACED
                    }
                }));
            //Add audit log for module enrollment, if enrollment status is true.
            var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
            var moduleName = DBEntityHelper.getModuleName(moduleId, dbPointer);
            var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
            if (enrollMentStatus)
            {
                var auditlogEvent = AuditLogEvents.MODULEENROLLMENT;
                var auditRequest = new
                {
                    auditEvent = auditlogEvent.ToString(),
                    auditLogInfo = new
                    {
                        moduleId = moduleId,
                        userId = userId,
                        actionDetail = $"User enrolled himself/herself to {terminology.module} - {moduleName}",
                        moduleName = Regex.Replace(moduleName.ToLower(), @"\s", "")
                    },
                    performedBy = userId,
                    performedByName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : ""),
                    performedOn = DateTime.UtcNow,
                    dbPointer,
                    uniqueIdentifier = null as string
                };
                AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
            }
            return enrollMentStatus;
        }


        [HttpPost, Route("api/module/pushLiveModule")]
        public bool pushLiveModule(SkillModuleRequest enrollmentRequest, [FromUri] bool isJourneyMode = false)
        {
            var moduleRecord = Db.Modules.Find(enrollmentRequest.moduleId);
            var request = new UserSkillsMappingRequest
            {
                userId = userId,
                userContext = (int)UserContexts.LEARNER,
                skills = new List<SkillMappingRequest>{ new SkillMappingRequest
                {
                    skillId = moduleRecord.Skill_ID,
                    competencyLevel = 0
                } }
            };
            DBEntityHelper.mapSpecificSkillsToUser(request, Db, dbPointer, accessTokenString); // This call if check and then map only if needed

            DBModuleEntityHelper.assignLiveClass(dbPointer, enrollmentRequest.moduleId, userId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, enrollmentRequest.logoIdentifier, accessTokenString, isJourneyMode);

            IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onModuleUpdate(dbPointer, enrollmentRequest.moduleId));
            return true;
        }

        [HttpPost, Route("api/module/enrolltoLiveModule")]
        public async Task<LiveClassConfig> enrolltoLiveModule(SkillModuleRequest enrollmentRequest)
        {
            if (!DBEntityHelper.isModuleInJourneyUnLocked(userId, enrollmentRequest.moduleId, Db))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "MODULE_LOCKED_IN_JOURNEY", $"Module locked in journey");
            }
            var canlearnerAddedToLiveModuleResponse = LiveMicroServiceHelper.canlearnerAddedToLiveModule(enrollmentRequest.moduleId, userId, dbPointer, accessTokenString);
            if (!canlearnerAddedToLiveModuleResponse.canAdded)
            {
                throw new HttpResponseException(new HttpResponseMessage
                {
                    Content = new StringContent(canlearnerAddedToLiveModuleResponse.errorMessage),
                    StatusCode = HttpStatusCode.InternalServerError
                });
            }
            var assignedLiveModule = DBModuleEntityHelper.assignLiveClass(dbPointer, enrollmentRequest.moduleId, userId, (int)ModuleEnrollmentTypes.SELF_ENROLLED, enrollmentRequest.logoIdentifier, accessTokenString);
            //updating to journey if Live module is self enrolled by user
            await DBEntityHelper.updateModuleChangesToJourneyByUsers(enrollmentRequest.moduleId, dbPointer, new List<int> { userId });
            IOCContainer
                .getAll<IUserEvents>()
                .ToList()
                .ForEach(s => s.onModuleEnroll(userId, dbPointer, enrollmentRequest.moduleId, ModuleTypes.LIVE, new
                {
                    enrollmentRequest.moduleId,
                    accessTokenString,
                    meta = new
                    {
                        moduleType = (int)ModuleTypes.LIVE
                    }
                }));
            return assignedLiveModule;
        }

        [HttpGet, Route("api/module/getReporteesForModuleEnrollment/{moduleId}")]
        public dynamic getReporteesForModuleEnrollment(int moduleId)
        {
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            // Get all direct reportees under current user for each manager type
            var allLearners = (from reportee in Db.User_Managers
                               where reportee.Manager_Id == userId &&
                                     reportee.Users1.User_Status == (int)UserStatus.ACTIVE &&
                                   reportee.Users1.User_Contexts.Contains(((int)UserContexts.LEARNER).ToString())
                               select reportee).ToList();

            var assignmentEvaluatorsInModule = DBEntityHelper.getAssignmentEvaluatorsInModule(dbPointer, moduleId);
            if (assignmentEvaluatorsInModule.Any())
            {
                allLearners = allLearners.Where(l => !assignmentEvaluatorsInModule.Contains(l.User_Id)).ToList();
            }

            var userListWithMeta = allLearners.Select(reportee => new UserWithMetaData
            {
                UserId = reportee.Users1.User_Id,
                userMetaDataItems = reportee.Users1.User_Meta_Data.ToList(),
                UserName = reportee.Users1.User_Name,
                FirstName = reportee.Users1.First_Name,
                LastName = reportee.Users1.Last_Name,
                Email = reportee.Users1.Email,
                userStatus = reportee.Users1.User_Status

            }).ToList();

            List<Dictionary<string, string>> reporteesList = DBEntityHelper.packageAsUserList(dbPointer, userListWithMeta, Db);

            // For each reportee mark whether or not he/she is already enrolled to the module
            var allLearnerIds = allLearners.Select(l => l.User_Id).ToList();
            var enrolledUserIds = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetEnrolledUserIds), queries =>
            {
                return _dapperHelper.QueryList<int>(queries, new { batchId, moduleId }, dbPointer);
            });
            var moduleBatchInstructors = DBEntityHelper.getILTBatchInstructors(dbPointer, moduleId);
            reporteesList.ForEach(reportee =>
            {
                var reporteeUserId = Convert.ToInt32(reportee["userId"]);
                reportee["managerType"] = allLearners.Where(a => a.Users1.User_Id == Convert.ToInt32(reportee["userId"])).FirstOrDefault().Manager_Type_Id.ToString();
                reportee["isAlreadyEnrolled"] = enrolledUserIds.Contains(reporteeUserId).ToString();
                reportee["isBatchInstructor"] = moduleBatchInstructors.Contains(reporteeUserId).ToString();
            });

            if (DBEntityHelper.isUserNameEncoded(dbPointer))
            {
                AppHelpers.DecodeEncryptedColumns<string>(reporteesList, new List<string> { "userName" });
            }

            var managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db);

            return new { reporteeList = reporteesList, managerTypeDefinitions = managerTypeDefinitions };
        }

        #endregion

        private int getCountUnderEnrollment(List<Module_Audiences> moduleAudiences, int type)
        {
            var moduleAudienceMeta = moduleAudiences.Select(a => new
            {
                userId = a.User_Id,
                meta = JsonConvert.DeserializeObject<AudienceMetaInfo>(a.Audience_Metadata)
            }).ToList();

            var participantCount = moduleAudienceMeta.Where(b => b.meta.participantMode == type).Count();
            return participantCount;
        }


        [HttpGet, Route("api/module/getModuleAudiences/{moduleId}")]
        public List<Dictionary<string, string>> getModuleAudiences(int moduleId)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var moduleRecord = Db.Modules.Find(moduleId);
            var users = (from mapping in Db.Module_Audiences
                         where mapping.Module_ID.Equals(moduleId)
                         select new ClassRoomAudienceDetail
                         {
                             FirstName = mapping.Users.First_Name,
                             LastName = mapping.Users.Last_Name,
                             ProfilePic = mapping.Users.Profile_Pic,
                             Email = mapping.Users.Email,
                             UserId = mapping.Users.User_Id,
                             UserName = mapping.Users.User_Name,
                             userProfileLinks = mapping.Users.User_Profile_Links,
                             userMetaDataItems = mapping.Users.User_Meta_Data.ToList(),
                             metaInfo = mapping.Audience_Metadata
                         }).ToList();
            var participantsList = new List<UserWithMetaData>();
            foreach (var participant in users)
            {
                participant.ProfilePic = ioHelper.getAbsoluteUrl(participant.ProfilePic, false);
                if (moduleRecord.Module_Type == (int)ModuleTypes.CLASSROOM)
                {
                    var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(participant.metaInfo);
                    if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED)
                    {
                        participantsList.Add(participant);
                    }
                }
                else
                {
                    participantsList.Add(participant);
                }
            }
            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, participantsList, Db);
            return usersList;
        }


        [HttpGet, Route("api/module/getModuleAudienceList")]
        public dynamic getModuleAudienceList()
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            var moduleAudiences = (from moduleAudience in Db.Classroom_Module_Users
                                   where moduleAudience.Module_Id == moduleId
                                   && (batchId == 0 || moduleAudience.batch_id == batchId)
                                   select new ModuleAudience
                                   {
                                       moduleId = moduleAudience.Module_Id,
                                       userId = moduleAudience.User_Id
                                   }).ToList();

            var invitees = (from invitee in Db.Module_Nomination_Invitees
                            where (invitee.Batch_Id == batchId || batchId == 0)
                            && invitee.Module_Id == moduleId
                            select invitee.User_Id).ToList();
            return new
            {
                audiences = moduleAudiences,
                invitees
            };
        }

        [HttpGet, Route("api/module/getUpcomingModules")]
        public ModuleCalendarDTO getUpcomingModules()
        {
            List<int> accessibleModuleIds = new List<int>();
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                string sqlQuery = "GetUpcomingModuleIdsForUser";
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@userId", userId);
                accessibleModuleIds = sqlConnection.Query<int>(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).ToList();
            }
            var upcomingModules = new List<ModuleSearchingResult>();
            LiveClassConfig liveClassConfig = null;
            if (accessibleModuleIds.Count > 0)
            {
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                upcomingModules = (
                    from module in Db.Modules
                    where accessibleModuleIds.Contains(module.Module_ID)
                    select new ModuleSearchingResult
                    {
                        lessonId = module.Module_LessonId,
                        metaInformation = module.Module_Metadata,
                        description = module.Module_Description,
                        isEnrolledInSkill = module.Skills.Skill_Users_Mapping.Any(m => m.User_Id == userId && m.User_Context_Id == (int)UserContexts.LEARNER),
                        moduleId = module.Module_ID,
                        name = module.Module_Name,
                        preRequisiteCount = module.Module_Prerequisites.Count(),
                        moduleType = module.Module_Type,
                        skillId = module.Skill_ID,
                        skillName = module.Skills.Skill_Name,
                        moduleDueDate = module.Module_Due_Date,
                        moduleCost = module.Module_Cost,
                        discoverabilityData = new DiscoverabilitySettings
                        {
                            isSelfEnrollmentAllowed = module.Allow_Self_Enrollment,
                            competencyLevel = module.Target_Competency_Level,
                            searchKeyWords = module.Search_Keywords,
                            moduleTags = module.Module_Tag_Mapping.Select(tag => new ModuleTag
                            {
                                tagId = tag.Module_Tags.Tag_Id,
                                tagName = tag.Module_Tags.Tag_Name,
                                isPrimary = tag.Module_Tags.Is_Primary
                            }).ToList(),
                            udfValues = module.Module_User_Defined_Field_Associations.Select(moduleudfMap => new UserDefinedFieldListItem
                            {
                                fieldId = moduleudfMap.Field_Id,
                                listItemId = moduleudfMap.List_Item_Id
                            }).ToList()
                        }
                    }
                ).ToList();
                upcomingModules.ForEach(r => { r.moduleDueDate = AppHelpers.getDateInUTCFormatForClient(r.moduleDueDate); });
                upcomingModules = DBEntityHelper.curateSearchResults(Db, currUser, upcomingModules);
                if (upcomingModules.Any(m => m.moduleType == (int)ModuleTypes.LIVE))
                {
                    liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
                }
            }
            var moduleList = new List<LearnerModuleCalendarDTO>();
            foreach (var module in upcomingModules)
            {
                if (module.moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    var batches = module.classRoomBatches;
                    var upcomingBatches = new List<ModuleBatch>();
                    foreach (var batch in batches)
                    {
                        if ((batch.batchStatus != (int)ModuleStates.COMPLETED && batch.batchStatus != (int)ModuleStates.DRAFT) && !string.IsNullOrEmpty(batch.batchMetaData))
                        {
                            var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batch.batchMetaData);
                            if (!batchMeta.isNominationBatch)
                            {
                                if (batchMeta.registrationClosingDate != null)
                                {
                                    if (batchMeta.registrationClosingDate > DateTime.UtcNow)
                                    {
                                        upcomingBatches.Add(batch);
                                    }
                                }
                                else if (batch.batchStartDate > DateTime.UtcNow)
                                {
                                    upcomingBatches.Add(batch);
                                }
                            }
                        }
                    }
                    if (upcomingBatches.Any())
                    {
                        upcomingBatches.ForEach(batch =>
                        {
                            batch.batchName = $"{module.name} - {batch?.batchName}";
                            moduleList.Add(new LearnerModuleCalendarDTO
                            {
                                audienceMeta = module.audienceMeta,
                                discoverabilityData = module.discoverabilityData,
                                lessonId = module.lessonId,
                                liveClassConfig = module.liveClassConfig,
                                metaInformation = module.metaInformation,
                                isEnrolledInSkill = module.isEnrolledInSkill,
                                moduleDate = batch.batchStartDate.HasValue ? (DateTime)AppHelpers.getDateInUTCFormatForClient(batch.batchStartDate) : (DateTime)AppHelpers.getDateInUTCFormatForClient(DateTime.UtcNow),
                                batchInfo = batch,
                                moduleDescription = module.description,
                                moduleId = module.moduleId,
                                modulePrice = module.modulePrice,
                                moduleName = module.name,
                                moduleType = module.moduleType,
                                skillId = module.skillId,
                                skillName = module.skillName,
                                moduleCost = module.moduleCost
                            });
                        });
                    }
                }
                else if (module.moduleType == (int)ModuleTypes.LIVE && !string.IsNullOrEmpty(module.metaInformation))
                {
                    var metaInfoObject = JsonConvert.DeserializeObject<dynamic>(module.metaInformation);
                    if (metaInfoObject.scheduledDate == null)
                    {
                        continue;
                    }
                    DateTime retrievedDate = (DateTime)metaInfoObject.scheduledDate;
                    DateTime scheduledDate = retrievedDate.ToUniversalTime();
                    if (scheduledDate > DateTime.UtcNow)
                    {
                        moduleList.Add(new LearnerModuleCalendarDTO
                        {
                            audienceMeta = module.audienceMeta,
                            discoverabilityData = module.discoverabilityData,
                            lessonId = module.lessonId,
                            liveClassConfig = liveClassConfig,
                            metaInformation = module.metaInformation,
                            isEnrolledInSkill = module.isEnrolledInSkill,
                            moduleDate = module.moduleDueDate.HasValue ? (DateTime)module.moduleDueDate : DateTime.UtcNow,
                            moduleDescription = module.description,
                            moduleId = module.moduleId,
                            moduleName = module.name,
                            moduleType = module.moduleType,
                            skillId = module.skillId,
                            skillName = module.skillName,
                            moduleCost = module.moduleCost
                        });
                    }
                }
            }
            return new ModuleCalendarDTO
            {
                moduleItems = moduleList,
                managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db)
            };
        }
        [HttpGet, Route("api/module/getAllMyModulesForTrainerCalendar")]
        public ModuleCalendarDTO getAllMyModulesForTrainerCalendar(DateTime? startDate = null, DateTime? endDate = null)
        {
            var presenterModuleIds = (from moduleTrainerView in Db.Module_Trainers_View
                                      join module in Db.Modules on moduleTrainerView.Module_Id equals module.Module_ID
                                      where moduleTrainerView.Trainer_Id == userId && module.Module_Type == (int)ModuleTypes.LIVE
                                      select moduleTrainerView.Module_Id).ToList();

            var trainerModules = DBModuleEntityHelper.getTrainerCalendarModules(Db, presenterModuleIds, startDate, endDate);

            LiveClassConfig liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
            trainerModules.ForEach(record =>
            {
                if (record.moduleType == (int)ModuleTypes.LIVE)
                {
                    record.liveClassConfig = liveClassConfig;
                    record.publishDate = AppHelpers.getDateInUTCFormatForClient(record.publishDate);
                }
            });
            return new ModuleCalendarDTO
            {
                moduleItems = trainerModules
            };
        }

        //For Handling in mobile
        [HttpPost, Route("api/module/getAllModulesForLearnerCalendar")]
        public ModuleCalendarDTO getAllModulesForLearnerCalendar(List<int> learnerUserIds)
        {
            return getAllModulesForLearnerCalendar(new CalendarRequestDTO
            {
                userIds = learnerUserIds
            });
        }

        [HttpPost, Route("api/module/learners/calendar-modules")]
        public ModuleCalendarDTO getAllModulesForLearnerCalendar(CalendarRequestDTO calendarRequest)
        {
            if (!calendarRequest.userIds.Any())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "UserIds not found in the request");
            }
            if (!DBModuleEntityHelper.doesUserhasAccesstoReportee(userId, calendarRequest.userIds, Db))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User Does not have access to the given userIds");
            }
            var publishedModuleStates = new List<int>
            {
                (int) ModuleStates.PUBLISHED,
                (int) ModuleStates.REPUBLISHED,
            };

            var learnerModules = DBModuleEntityHelper.getLearnerCalendarModules(Db, calendarRequest.userIds, calendarRequest.startDate, calendarRequest.endDate);

            var ioHelper = AppHelpers.getIoHelper();
            var batchIds = new List<int>();
            learnerModules.ForEach(module =>
            {
                if (module.moduleType == (int)ModuleTypes.CLASSROOM && !string.IsNullOrEmpty(module.audienceMeta))
                {
                    var audienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(module.audienceMeta);
                    if (audienceMeta.additionalBatches.Any())
                    {
                        audienceMeta.additionalBatches.ForEach(batch =>
                        {
                            batchIds.Add(batch.batchId);
                        });
                    }
                    batchIds.Add(audienceMeta.batchId);
                }
            });

            var isFilter = calendarRequest.startDate != null && calendarRequest.endDate != null ? true : false;

            var batches = (from batch in Db.Module_Batches
                           where batchIds.Contains(batch.Batch_Id)
                           && batch.Batch_Status != (int)ModuleStates.DRAFT
                           select new CalendarModuleBatch
                           {
                               batchId = batch.Batch_Id,
                               moduleId = batch.Module_Id,
                               batchName = batch.Batch_Name,
                               batchStartDate = batch.Batch_Start_Date,
                               batchEndDate = batch.Batch_End_Date,
                               batchStatus = batch.Batch_Status,
                               batchMetaData = batch.Batch_MetaData
                           }).ToList();

            var batchesWithoutNomination = new List<CalendarModuleBatch>();
            var sessionsOfBatches = new List<ILTBatchSession>();
            batches.ForEach(batch =>
            {
                if (!string.IsNullOrEmpty(batch.batchMetaData))
                {
                    var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batch.batchMetaData);
                    if (!batchMeta.isNominationBatch)
                    {
                        batch.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batch.batchStartDate);
                        batch.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batch.batchEndDate);
                        batchesWithoutNomination.Add(batch);
                    }
                }
            });
            if (batchesWithoutNomination.Any())
            {
                var filteredBatchIds = batchesWithoutNomination.Select(a => a.batchId).ToList();
                sessionsOfBatches = (from session in Db.Batch_Sessions
                                     join batchId in filteredBatchIds on
                                     session.Batch_id equals
                                     batchId
                                     select new ILTBatchSession
                                     {
                                         moduleId = session.Module_Id,
                                         moduleSessionRecordId = session.Module_SessionRecord_Id,
                                         batchId = session.Batch_id,
                                         sessionName = session.Session_Name,
                                         sessionStartDate = session.Session_Start_Date,
                                         sessionEndDate = session.Session_End_Date
                                     }).ToList();

                if (sessionsOfBatches.Any())
                {
                    sessionsOfBatches.ForEach(session =>
                    {
                        session.sessionStartDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionStartDate);
                        session.sessionEndDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionEndDate);
                    });
                }
            }

            var additionalModulesToBeAdded = new List<LearnerModuleCalendarDTO>();
            learnerModules.ForEach(record =>
            {
                record.userImageUrl = ioHelper.getAbsoluteUrl(record.userImageUrl, false);
                if (record.moduleType == (int)ModuleTypes.CLASSROOM && !string.IsNullOrEmpty(record.audienceMeta))
                {
                    var audienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(record.audienceMeta);

                    var sessionsOfBatch = sessionsOfBatches.Where(a => a.batchId == audienceMeta.batchId).ToList();
                    if (sessionsOfBatch.Any())
                    {
                        sessionsOfBatch.ForEach(session =>
                        {
                            var additionalModule = JsonConvert.DeserializeObject<LearnerModuleCalendarDTO>(JsonConvert.SerializeObject(record));
                            var batchInfo = JsonConvert.DeserializeObject<CalendarModuleBatch>(JsonConvert.SerializeObject((from batch in batchesWithoutNomination where batch.batchId == session.batchId select batch).FirstOrDefault()));
                            batchInfo.batchName = $"{batchInfo.batchName} - {session.sessionName}";
                            batchInfo.batchStartDate = session.sessionStartDate;
                            batchInfo.batchEndDate = session.sessionEndDate;
                            batchInfo.batchId = session.batchId;
                            batchInfo.sessionId = session.moduleSessionRecordId;
                            additionalModule.batchInfo = batchInfo;
                            additionalModulesToBeAdded.Add(additionalModule);
                        });
                    }
                    else
                    {
                        var batchInfo = (from batch in batchesWithoutNomination where batch.batchId == audienceMeta.batchId select batch).FirstOrDefault();
                        if (batchInfo != null)
                        {
                            record.batchInfo = batchInfo;
                            batchInfo.batchName = $"{record.moduleName} - {batchInfo?.batchName}";
                        }
                    }

                    if (audienceMeta.additionalBatches.Any())
                    {
                        audienceMeta.additionalBatches.ForEach(addtionalBatch =>
                        {
                            sessionsOfBatch = sessionsOfBatches.Where(a => a.batchId == addtionalBatch.batchId).ToList();
                            if (sessionsOfBatch.Any())
                            {
                                sessionsOfBatch.ForEach(session =>
                                {
                                    var additionalModule = JsonConvert.DeserializeObject<LearnerModuleCalendarDTO>(JsonConvert.SerializeObject(record));
                                    var batchInfo = JsonConvert.DeserializeObject<CalendarModuleBatch>(JsonConvert.SerializeObject((from batch in batchesWithoutNomination where batch.batchId == session.batchId select batch).FirstOrDefault()));
                                    batchInfo.batchName = $"{batchInfo.batchName} - {session.sessionName}";
                                    batchInfo.batchStartDate = session.sessionStartDate;
                                    batchInfo.batchEndDate = session.sessionEndDate;
                                    batchInfo.batchId = session.batchId;
                                    batchInfo.sessionId = session.moduleSessionRecordId;
                                    additionalModule.batchInfo = batchInfo;
                                    additionalModulesToBeAdded.Add(additionalModule);
                                });
                            }
                            else
                            {
                                var batchInfo = (from batch in batchesWithoutNomination where batch.batchId == addtionalBatch.batchId select batch).FirstOrDefault();
                                var additionalModule = JsonConvert.DeserializeObject<LearnerModuleCalendarDTO>(JsonConvert.SerializeObject(record));
                                if (batchInfo != null)
                                {
                                    additionalModule.batchInfo = batchInfo;
                                    batchInfo.batchName = $"{additionalModule.moduleName} - {batchInfo?.batchName}";
                                }
                                additionalModulesToBeAdded.Add(additionalModule);
                            }
                        });
                    }
                }
                record.moduleImageUrl = ioHelper.getAbsoluteUrl(record.moduleImageUrl, false);
            });

            if (additionalModulesToBeAdded.Any())
            {
                learnerModules.AddRange(additionalModulesToBeAdded);
            }

            // Getting Other modules and Classroom module if only it has a batch
            learnerModules = learnerModules.Where(a => (a.moduleType != (int)ModuleTypes.CLASSROOM || a.batchInfo != null)).ToList();
            LiveClassConfig liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
            learnerModules.ForEach(record =>
            {
                if (record.moduleType == (int)ModuleTypes.LIVE)
                {
                    record.liveClassConfig = liveClassConfig;
                    record.publishDate = AppHelpers.getDateInUTCFormatForClient(record.publishDate);
                }
            });

            return new ModuleCalendarDTO
            {
                moduleItems = learnerModules,
                managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db)
            };
        }

        // For handling Mobile side
        [HttpPost, Route("api/module/getInstructorClassroomModules")]
        public ModuleCalendarDTO getInstructorClassroomModules(List<int> instructorIds)
        {
            return getInstructorClassroomModules(new CalendarRequestDTO
            {
                userIds = instructorIds,
            });
        }

        [HttpPost, Route("api/module/instructors/ilt-modules")]
        public ModuleCalendarDTO getInstructorClassroomModules(CalendarRequestDTO calendarRequest)
        {
            if (!calendarRequest.userIds.Any())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "UserIds not found in the request");
            }
            if (!DBModuleEntityHelper.doesUserhasAccesstoReportee(userId, calendarRequest.userIds, Db))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User Does not have access to the given userIds");
            }

            var modules = DBModuleEntityHelper.getInstructorILTModules(Db, calendarRequest.userIds, calendarRequest.startDate, calendarRequest.endDate);

            var additionalEntriesToAdd = new List<LearnerModuleCalendarDTO>();
            var entriesToBeDeleted = new List<LearnerModuleCalendarDTO>();

            modules.ForEach(module =>
            {
                module.batchInfo.batchStartDate = AppHelpers.getDateInUTCFormatForClient(module.batchInfo.batchStartDate);
                module.batchInfo.batchEndDate = AppHelpers.getDateInUTCFormatForClient(module.batchInfo.batchEndDate);

                if (module.batchInfo.iltBatchSessions.Any(a => a.moduleSessionRecordId > 0))
                {
                    entriesToBeDeleted.Add(module);
                    module.batchInfo.iltBatchSessions.ForEach(session =>
                    {
                        session.sessionStartDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionStartDate);
                        session.sessionEndDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionEndDate);
                        var additionalModule = JsonConvert.DeserializeObject<LearnerModuleCalendarDTO>(JsonConvert.SerializeObject(module));
                        var batchInfo = JsonConvert.DeserializeObject<ModuleBatch>(JsonConvert.SerializeObject(module.batchInfo));
                        batchInfo.batchName = $"{batchInfo.batchName} - {session.sessionName}";
                        batchInfo.batchStartDate = session.sessionStartDate;
                        batchInfo.batchEndDate = session.sessionEndDate;
                        batchInfo.batchId = session.moduleSessionRecordId;
                        batchInfo.iltBatchSessions = new List<ILTBatchSession>(); // removing session entry since the parent itself a session
                        additionalModule.batchInfo = batchInfo;
                        additionalEntriesToAdd.Add(additionalModule);
                    });
                }
                else
                {
                    module.batchInfo.batchName = $"{module.moduleName} - {module.batchInfo.batchName}";
                }
            });

            if (entriesToBeDeleted.Any())
            {
                var batchIds = entriesToBeDeleted.Select(a => a.batchInfo.batchId).ToList();
                modules = modules.Where(a => !batchIds.Contains(a.batchInfo.batchId)).ToList();
            }

            if (additionalEntriesToAdd.Any())
            {
                modules.AddRange(additionalEntriesToAdd);
            }

            return new ModuleCalendarDTO
            {
                moduleItems = modules,
                managerTypeDefinitions = DBEntityHelper.getManagerTypeDefinitions(Db)
            };
        }


        [HttpGet, Route("api/module/getSkillHavingPermission/{toCheckPermissionId}/{userContext}")]
        public List<SkillCreationRequest> getSkillHavingPermission(int toCheckPermissionId, int userContext)
        {
            var skillCollection = (from skillMapping in Db.Skill_Users_Mapping
                                   join programItem in Db.Programs
                                       on skillMapping.Skills.Program_Id equals programItem.Program_Id
                                   where skillMapping.User_Id == userId && skillMapping.User_Context_Id == userContext
                                   select new SkillCreationRequest
                                   {
                                       skillId = skillMapping.Skill_ID,
                                       name = skillMapping.Skills.Skill_Name,
                                       skillUserRoleName = skillMapping.Skill_User_Role_Name,
                                       programId = skillMapping.Skills.Program_Id,
                                       programName = programItem.Program_Name,
                                       programType = programItem.Program_Type
                                   }).ToList();

            var skillRoleNameCollection = skillCollection.Select(s => s.skillUserRoleName).ToList();

            List<AppLevelRole> modulePermissions = DBEntityHelper.getRolesForUserContext(Db, userContext)
                .Where(skillRoleInfo =>
                     skillRoleNameCollection.Contains(skillRoleInfo.roleName)).ToList();


            List<string> rolesHavingPermission = new List<string>();

            foreach (var rolePermission in modulePermissions)
            {
                var permissionsIds = rolePermission.permissions.Select(p => p.permissionId).ToList();

                if (permissionsIds.Contains(toCheckPermissionId))
                {
                    rolesHavingPermission.Add(rolePermission.roleName);
                }
            }

            skillCollection = skillCollection.Where(s => rolesHavingPermission.Contains(s.skillUserRoleName)).ToList();
            return skillCollection;
        }


        [HttpGet, Route("api/module/cloneModuleToNewSkill")]
        public async Task<CloneModuleResponse> cloneModuleToNewSkill(int fromSkillId, int toSkillId, int moduleId)
        {
            string versioningQueryString = Request.GetQueryString("versioning");
            bool isVersionCreation = false;
            if (!string.IsNullOrEmpty(versioningQueryString) && AppHelpers.IsVersionEnabled(dbPointer))
            {
                bool.TryParse(versioningQueryString, out isVersionCreation);
            }


            return await DBModuleEntityHelper.cloneModuleToNewSkill(Db, toSkillId, moduleId, userId, accessTokenString, isVersionCreation);
        }

        private void cloneAttachedSurvey(int sourceModuleId, int destinationModuleId)
        {
            try
            {
                string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                var moduleEvaluationDetail = DBModuleEntityHelper.getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { sourceModuleId });
                if (moduleEvaluationDetail.Any())
                {
                    var evaluationDetailOfModule = moduleEvaluationDetail.Where(a => a.evaluationEntityId == sourceModuleId).FirstOrDefault();
                    if (evaluationDetailOfModule != null)
                    {
                        evaluationApiUrl = $"{evaluationApiUrl}api/evaluation/CloneSurveyToNewModule?sourceEntityId={sourceModuleId}&destinationEntityId={destinationModuleId}";
                        using (var webclient = new WebClient())
                        {
                            webclient.Headers.Add("Content-Type", "application/json");
                            webclient.Headers.Add("Access-Token", accessTokenString);
                            var response = webclient.DownloadString(evaluationApiUrl);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"End-of-module standalone survey cloning failed.", ex, new { sourceModule = sourceModuleId, destinationModule = destinationModuleId }, dbPointer);
            }
        }

        [HttpGet, Route("api/module/getAssignmentEvaluatorsNotInDestinationSkill")]
        public List<MinimalisticUser> getAssignmentEvaluatorsNotInDestinationSkill(int moduleId, int toSkillId)
        {
            var trainersNotInDestinationSkill = new List<MinimalisticUser>();
            var evaluatorIds = DBEntityHelper.getAssignmentEvaluatorsInModule(dbPointer, moduleId);
            if (evaluatorIds.Any())
            {
                trainersNotInDestinationSkill = (
                    from user in Db.Users
                    join skillUser in Db.Skill_Users_Mapping
                        on new { userId = user.User_Id, skillId = toSkillId }
                        equals new { userId = skillUser.User_Id, skillId = skillUser.Skill_ID } into joinedUsers
                    from leftJoinUsers in joinedUsers.Where(su => su.User_Context_Id == (int)UserContexts.SKILLMASTER).DefaultIfEmpty()
                    where leftJoinUsers == null &&
                        evaluatorIds.Contains(user.User_Id)
                    select new MinimalisticUser
                    {
                        UserId = user.User_Id,
                        UserName = user.User_Name,
                        FirstName = user.First_Name,
                        LastName = user.Last_Name
                    }).ToList();
            }

            return trainersNotInDestinationSkill;
        }

        [HttpGet, Route("api/module/checkLearnerDifferenceAndTriggerModuleMove/{fromSkillId}/{toSkillId}/{moduleId}")]
        public async Task<List<int>> checkLearnerDifferenceAndTriggerModuleMove(int fromSkillId, int toSkillId, int moduleId)
        {
            var learnerNotPartOfToSkill = this.calculateDiffLearners(moduleId, toSkillId);
            if (learnerNotPartOfToSkill.Count == 0)
            {
                await MoveSelfpacedModuleToNewSkill(fromSkillId, toSkillId, moduleId);
            }
            return learnerNotPartOfToSkill;
        }

        [HttpGet, Route("api/module/proceedToEnrollLearners/{fromSkillId}/{toSkillId}/{moduleId}")]
        public async Task<bool> proceedToEnrollLearners(int fromSkillId, int toSkillId, int moduleId)
        {
            var learnerNotPartOfToSkill = this.calculateDiffLearners(moduleId, toSkillId);
            DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, learnerNotPartOfToSkill, toSkillId, accessTokenString);
            // Include logic to add emoty records for n users into LSkAnalytis under toSkillId
            var now = DateTime.UtcNow;
            List<Learner_Skill_Analytics> toAddRecords = new List<Learner_Skill_Analytics>();

            foreach (var learnerId in learnerNotPartOfToSkill)
            {
                var toAddRow = Db.Learner_Skill_Analytics.Create();
                toAddRow.Skill_Id = toSkillId;
                toAddRow.User_Id = learnerId;
                toAddRow.Completed_Activities_Count = 0;
                toAddRow.Completed_Activities_Percentage = 0;
                toAddRow.Cumulative_Time_Spent = 0;
                toAddRow.Updated_On = now;
                toAddRow.Completed_Modules_Count = 0;
                toAddRow.Completed_Modules_Percentage = 0;
                toAddRecords.Add(toAddRow);
            }

            Db.Learner_Skill_Analytics.AddRange(toAddRecords);
            Db.SaveChanges();

            await MoveSelfpacedModuleToNewSkill(fromSkillId, toSkillId, moduleId);
            return true;
        }

        [HttpGet, Route("api/module/copyLiveModule/{moduleId}")]
        public SkillModuleRequest copyLiveModule(int moduleId)
        {
            SkillModuleRequest moduleEntity = null;

            var moduleRecord = (from module in Db.Modules
                                where module.Module_ID == moduleId
                                select new
                                {
                                    module,
                                    moduleActivitiesMapping = module.Module_Activities_Mapping,
                                    moduleUdfMapping = module.Module_User_Defined_Field_Associations.Select(moduleudfMap => new UserDefinedFieldListItem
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
                                }).FirstOrDefault();
            if (moduleRecord != null)
            {
                DateTime currentDate = DateTime.UtcNow;
                currentDate = new DateTime(currentDate.Year, currentDate.Month, currentDate.Day, currentDate.Hour, currentDate.Minute, 0, 0, DateTimeKind.Utc); // setting seconds and milliseconds to zero.
                currentDate = currentDate.AddMinutes((currentDate.Minute % 5 == 0 ? 0 : 5 - currentDate.Minute % 5) + 30); //rounding off to 5minute interval and adding 30minutes time to the actual live module
                var metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(moduleRecord.module.Module_Metadata);
                metaInfoObject.learnerCount = 0;
                metaInfoObject.guestUrl = String.Empty;
                metaInfoObject.surveyId = "";
                metaInfoObject.scheduledDate = currentDate;
                moduleEntity = new SkillModuleRequest
                {
                    name = moduleRecord.module.Module_Name,
                    topicName = moduleRecord.module.Module_Name,
                    author = moduleRecord.module.Module_Author,
                    description = moduleRecord.module.Module_Description,
                    discoverabilityData = new DiscoverabilitySettings
                    {
                        isSelfEnrollmentAllowed = moduleRecord.module.Allow_Self_Enrollment,
                        competencyLevel = moduleRecord.module.Target_Competency_Level,
                        moduleTags = moduleRecord.moduleTags,
                        searchKeyWords = moduleRecord.module.Search_Keywords,
                        udfValues = moduleRecord.moduleUdfMapping
                    },
                    isModuleVisibleToNewLearners = moduleRecord.module.Module_Auto_Publish,
                    moduleImageUrl = "",
                    skillId = moduleRecord.module.Skill_ID,
                    moduleType = moduleRecord.module.Module_Type,
                    metaInformation = JsonConvert.SerializeObject(metaInfoObject),
                    estimatedTime = moduleRecord.module.Module_Est_Time
                };

                var newModuleId = DBEntityHelper.createModule(moduleEntity, Db, userId);
                moduleEntity.discoverabilityData.moduleId = newModuleId;
                DBModuleEntityHelper.saveDiscoverabilitySettings(Db, moduleEntity.discoverabilityData);

                var presenterId = moduleEntity.fetchPresenterId();


                var presenterUser = Db.Users.Find(presenterId);

                var copiedModule = Db.Modules.Find(newModuleId);

                var skillModule = new SkillModule { moduleType = moduleRecord.module.Module_Type, moduleImageUrl = moduleRecord.module.Module_Image_URL };

                copiedModule.Module_Image_URL = skillModule.cloneModuleImages();

                copiedModule.Module_Activity_Count = moduleRecord.module.Module_Activities_Mapping.Count;

                foreach (var activity in moduleRecord.module.Module_Activities_Mapping)
                {
                    var assignmentEvaluatorsPresent = false;
                    var activityId = DBEntityHelper.cloneActivity(Db, activity.Activity_ID, userId, dbPointer, out assignmentEvaluatorsPresent, out _);
                    var existingMappingDetail = moduleRecord.moduleActivitiesMapping.Where(a => a.Activity_ID == activity.Activity_ID).FirstOrDefault();

                    var moduleActivityMapping = Db.Module_Activities_Mapping.Create();
                    moduleActivityMapping.Activity_ID = activityId;
                    moduleActivityMapping.Updated_On = DateTime.UtcNow;
                    moduleActivityMapping.Mapping_Type = existingMappingDetail.Mapping_Type;
                    moduleActivityMapping.Module_ID = newModuleId;
                    moduleActivityMapping.Activity_Order = existingMappingDetail.Activity_Order; // Setting by default
                    Db.Module_Activities_Mapping.Add(moduleActivityMapping);
                }

                Db.SaveChanges();

                var liveSession = LiveMicroServiceHelper.executeSession((int)moduleRecord.module.Module_ID, copiedModule.Module_ID, new List<LiveSessionParticipant>(), dbPointer,
                   currentDate, metaInfoObject.sessionDuration, presenterUser.User_Name, $"{presenterUser.First_Name} {presenterUser.Last_Name}", accessTokenString);
                var iframeSettings = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.OPEN_LIVE_CLASS_IN_IFRAME, Db);
                bool newLiveModuleExperience = iframeSettings != null && Convert.ToBoolean(iframeSettings.Setting_Value);
                if (newLiveModuleExperience)
                {
                    GuestSession guestSession = new GuestSession();
                    guestSession.clientIdentifier = dbPointer;
                    guestSession.moduleId = copiedModule.Module_ID;
                    guestSession.liveSessionId = liveSession.sessionId;
                    var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
                    var guestUrl = $"/l/module/join/livesession/{liveSession.sessionId}/{AppHelpers.EncodeTo64(JsonConvert.SerializeObject(guestSession))}";
                    metaInfoObject.guestUrl = AppHelpers.GetDynamicLinkHelper().GetDeviceNeutralUrl(guestUrl, clientUrl, dbPointer);
                }
                else
                {
                    metaInfoObject.guestUrl = liveSession.guestUrl;
                }

                copiedModule.Module_LessonId = liveSession.sessionId;
                metaInfoObject.copiedFromModuleId = moduleId;
                copiedModule.Module_Metadata = JsonConvert.SerializeObject(metaInfoObject);
                moduleEntity.metaInformation = copiedModule.Module_Metadata;
                moduleEntity.lessonId = copiedModule.Module_LessonId;
                moduleEntity.moduleId = newModuleId;
                Db.SaveChanges();

                IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleCreate(dbPointer, newModuleId));
            }


            return moduleEntity;
        }

        ///TODO need to check with jaffer whether this api is used, if not we need to remove the participant id
        [HttpGet, Route("api/module/unmapPariticipantFromModule/{moduleId}/{participantId}")]
        public async Task<bool> unmapPariticipantFromModule(int moduleId, int participantId)
        {
            var userSkillMaster = AccessHelper.canSkillmasterAccessModule(moduleId);
            if (userId != participantId && !userSkillMaster)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is a not Skillmaster for this module");
            }
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            await DBEntityHelper.unmapUserFromModule(moduleId, participantId, Db, dbPointer, currUser, accessTokenString, (int)UnEnrollmentContexts.LEARNER_UNENROLL);
            IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onModuleUpdate(dbPointer, moduleId));
            return true;
        }
        [HttpGet, Route("api/module/moveSelfpacedModuleToNewSkill/{fromSkillId}/{toSkillId}/{moduleId}")]
        public async Task<bool> MoveSelfpacedModuleToNewSkill(int fromSkillId, int toSkillId, int moduleId)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var moduleData = Db.Modules.Find(moduleId);
            moduleData.Skill_ID = toSkillId;
            var moduleMeta = (!string.IsNullOrEmpty(moduleData.Module_Metadata)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleData.Module_Metadata) : new ClassRoomMetaData();
            moduleMeta.fromSkillId = fromSkillId;
            moduleData.Module_Metadata = JsonConvert.SerializeObject(moduleMeta);

            var skillInfo = Db.Skills.Find(toSkillId);
            var fromSkillInfo = Db.Skills.Find(fromSkillId);
            var programInfo = Db.Programs.Find(skillInfo?.Program_Id);

            var skillIds = string.IsNullOrWhiteSpace(moduleData.All_Skill_Ids)
                ? new List<int>()
                : JsonConvert.DeserializeObject<List<int>>(moduleData.All_Skill_Ids) ?? new List<int>();

            int newSkillId = skillInfo?.Disprz_Skill_Id ?? 0;
            int oldSkillId = fromSkillInfo?.Disprz_Skill_Id ?? 0;
            bool isSkillFamily = programInfo?.Program_Type == (int)ProgramTypes.SKILL_FAMILY;

            if (newSkillId > 0)
            {
                if (isSkillFamily && oldSkillId > 0 && skillIds.Contains(oldSkillId))
                    skillIds[skillIds.IndexOf(oldSkillId)] = newSkillId;
                else
                    skillIds = new List<int> { newSkillId };
            }
            else
            {
                if (isSkillFamily && oldSkillId > 0)
                    skillIds.Remove(oldSkillId);
                else
                    skillIds.Clear();
            }

            moduleData.All_Skill_Ids = JsonConvert.SerializeObject(skillIds);

            skillInfo.Skill_Modules_Count = skillInfo.Skill_Modules_Count + 1;

            fromSkillInfo.Skill_Modules_Count = fromSkillInfo.Skill_Modules_Count - 1;
            try
            {
                var imageUrl = string.IsNullOrEmpty(moduleData.Module_Image_URL) ? ioHelper.getAbsoluteUrl(skillInfo.Skill_Image_URL, false) : ioHelper.getAbsoluteUrl(moduleData.Module_Image_URL, false);
                if (moduleData.Module_Type == (int)ModuleTypes.SELFPACED)
                {
                    var toUpdateNotification = NotificationService.GetNotifications(dbPointer, accessTokenString, moduleId, (int)NotificationEventTypes.SELFPACEDPUBLISHED);
                    foreach (var item in toUpdateNotification)
                    {
                        SelfpacedPublishedEventData eventData = JsonConvert.DeserializeObject<SelfpacedPublishedEventData>(item.eventData);
                        eventData.skillName = skillInfo.Skill_Name;
                        eventData.skillImageUrl = imageUrl;
                        eventData.programId = skillInfo.Program_Id;
                        item.eventData = JsonConvert.SerializeObject(eventData);
                        NotificationService.UpdateNotifications(dbPointer, accessTokenString, item);
                    }
                }
                else if (moduleData.Module_Type == (int)ModuleTypes.MOOC)
                {
                    var toUpdateNotification = NotificationService.GetNotifications(dbPointer, accessTokenString, moduleId, (int)NotificationEventTypes.MOOC_MODULE_PUBLISHED);
                    foreach (var item in toUpdateNotification)
                    {
                        MoocModulePublishedEventData eventData = JsonConvert.DeserializeObject<MoocModulePublishedEventData>(item.eventData);
                        eventData.skillName = skillInfo.Skill_Name;
                        eventData.skillImageUrl = imageUrl;
                        eventData.programId = skillInfo.Program_Id;
                        item.eventData = JsonConvert.SerializeObject(eventData);
                        NotificationService.UpdateNotifications(dbPointer, accessTokenString, item);
                    }
                }
            }
            catch (Exception e)
            {
                LogHelper.logError("Error in fetching notifications on Module Move", e);
            }

            Db.SaveChanges();

            // Update Skill analytics tables for from and to Skills
            DBEntityHelper.updateLearnerSkillAnalyticsForSkill(dbPointer, fromSkillId);
            DBEntityHelper.updateLearnerSkillAnalyticsForSkill(dbPointer, toSkillId);
            if (fromSkillInfo != null && skillInfo != null)
            {
                var auditlogEvent = AuditLogEvents.MODULEMOVE;
                var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
                var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                var auditRequest = new
                {
                    auditEvent = auditlogEvent.ToString(),
                    auditLogInfo = new
                    {
                        moduleId = moduleId,
                        sourceSkillId = fromSkillId,
                        destinationSkillId = toSkillId,
                        actionDetail = $"{terminology.module} - {moduleData.Module_Name} moved from {fromSkillInfo.Skill_Name} to {skillInfo.Skill_Name}",
                        moduleName = Regex.Replace(moduleData.Module_Name.ToLower(), @"\s", ""),
                        sourceSkillName = Regex.Replace(fromSkillInfo.Skill_Name.ToLower(), @"\s", ""),
                        destinationSkillName = Regex.Replace(skillInfo.Skill_Name.ToLower(), @"\s", ""),
                    },
                    performedBy = userId,
                    performedByName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : ""),
                    performedOn = DateTime.UtcNow,
                    dbPointer,
                    uniqueIdentifier = null as string
                };
                await AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
            }

            IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onModuleMove(dbPointer, moduleId));

            var data = new
            {
                performedBy = userId,
                fromSkillId,
                toSkillId,
                moduleId
            };
            await DBEntityHelper.PublishEventMessagesAsync(CloudEventTypes.MODULE_MOVED_TO_NEW_SKILL,dbPointer, new List<dynamic> { data }, userId, errorString: $"Error while publishing event for module movement from skill : {fromSkillId} to skill {toSkillId}");
            return true;
        }

        // TODO: This API method could be removed
        [HttpGet, Route("api/module/updateModuleSummary/{skillId}")]
        public bool updateModuleSummary(int skillId)
        {
            return DBEntityHelper.updateLearnerSkillAnalyticsForSkill(dbPointer, skillId);
        }

        [HttpGet, Route("api/module/proceedToDeleteLearnerData/{fromSkillId}/{toSkillId}/{moduleId}")]
        public async Task<bool> proceedToDeleteLearnerData(int fromSkillId, int toSkillId, int moduleId)
        {
            var learnerNotPartOfToSkill = this.calculateDiffLearners(moduleId, toSkillId);
            unenrollUsersFromModule(new ModuleChangeRequest { moduleId = moduleId, userIds = learnerNotPartOfToSkill });
            // recompute Learner_Skill_Analytics
            await MoveSelfpacedModuleToNewSkill(fromSkillId, toSkillId, moduleId);
            Db.SaveChanges();
            return true;
        }


        public List<int> calculateDiffLearners(int moduleId, int toSkillId)
        {
            var moduleAudienceCollection = (from moduleLearner in Db.Module_Audiences
                                            where moduleLearner.Module_ID == moduleId
                                            select moduleLearner.User_Id).ToList();

            var toSkillLearnerCollection = (from skillMapping in Db.Skill_Users_Mapping
                                            where skillMapping.Skill_ID == toSkillId && (skillMapping.User_Context_Id == (int)UserContexts.LEARNER)
                                            select skillMapping.User_Id).ToList();
            // to-do B minus  A
            var learnerNotPartOfToSkill = moduleAudienceCollection.Except(toSkillLearnerCollection).ToList();

            return learnerNotPartOfToSkill;
        }


        [HttpPost, Route("api/module/unenrollUsersFromModule")]
        public bool unenrollUsersFromModule(ModuleChangeRequest moduleChangeRequest)
        {

            bool notifyLearners = bool.TryParse(Request.GetQueryString("notifyLearners"), out notifyLearners) ? notifyLearners : true;
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            var userSkillMaster = AccessHelper.canSkillmasterAccessModule(moduleChangeRequest.moduleId);
            //if there is more than one userid then the request is sent by a skillmaster
            if (moduleChangeRequest.userIds.Count > 1 && !userSkillMaster)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is a not Skillmaster for this module");
            }
            else if (moduleChangeRequest.userIds.Count == 1 && moduleChangeRequest.userIds[0] != userId &&
                     !userSkillMaster)
            {
                // if the user id is only one, The learner can unenroll only him, if the user id is not current user then it should be skillmaster
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is a not Skillmaster for this module");
            }
            DBModuleEntityHelper.removeLearnerModuleProgress(dbPointer, moduleChangeRequest.moduleId, moduleChangeRequest.userIds, accessTokenString, currUser, (int)UnEnrollmentContexts.TRAINER_UNENROLL, true);

            TaskWithContext.Run(async () =>
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    var moduleNotificationTypes = new List<int> { (int)NotificationEventTypes.SELFPACEDPUBLISHED, (int)NotificationEventTypes.MODULE_DUEDATE_CHANGE, (int)NotificationEventTypes.MODULE_PROGRESS_RESET, (int)NotificationEventTypes.MODULE_UNENROLL };

                    foreach (var userId in moduleChangeRequest.userIds)
                    {
                        await NotificationService.RemoveNotification(dbPointer, userId, moduleChangeRequest.moduleId, moduleNotificationTypes, accessTokenString);

                        var userEventSubscribers = IOCContainer.getAll<IUserEvents>().ToList();
                        foreach (var userEventSubscriber in userEventSubscribers)
                        {
                            await userEventSubscriber.onModuleUnEnroll(userId, dbPointer, moduleChangeRequest.moduleId, ModuleTypes.SELFPACED, null);
                        }
                    }
                    IOCContainer
                        .getAll<IModuleEvents>()
                        .ToList()
                        .ForEach(s => s.onModuleUpdate(dbPointer, moduleChangeRequest.moduleId));
                    if (notifyLearners)
                    {
                        DBEntityHelper.sendModuleChangesNotification(clientDb, dbPointer, moduleChangeRequest, (int)NotificationEventTypes.MODULE_UNENROLL, (int)EmailTemplateTypes.MODULE_UNENROLL, accessTokenString);
                    }
                    await DBEntityHelper.updateModuleChangesToJourneyByUsers(moduleChangeRequest.moduleId, dbPointer, moduleChangeRequest.userIds, true, accessTokenString);
                }
            });
            return true;
        }

        [HttpPost, Route("api/module/importUsersForBulkUnenrollFromModule")]
        public async Task<HttpResponseMessage> importUsersForBulkUnenrollFromModule(int moduleId)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var usersToUnenroll = new List<UserWithMetaData>();
            var uploadedUsersCount = 0;
            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(usersToUnenroll));
                // The file might be corrupt or empty so return empty users list
            }
            AppHelpers.validateMultiExtension(fileName);
            string[] fileDetails = fileName.Split('.');
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Import))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(usersToUnenroll));
                // The file might be corrupt or empty so return empty users list
            }
            try
            {
                var userObjectsInExcel = new List<UserInfo>();
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string userName = dr["User ID"].ToString().TrimStart().TrimEnd().ToLower();
                    string email = dr["User Email"].ToString().TrimStart().TrimEnd().ToLower();
                    var userInfo = new UserInfo
                    {
                        //If UserName is available, then emailId will be ignored and the users matching the UserName will be retrived.
                        //If UserName is not available, then the users matching the emailId will be retrived.
                        UserName = userName,
                        Email = (string.IsNullOrEmpty(userName)) ? email : ""
                    };
                    userObjectsInExcel.Add(userInfo);
                }
                uploadedUsersCount = userObjectsInExcel.Count;

                var users = new List<Users>();
                List<UserInformation> userdetails = DBEntityHelper.getUserInfoFromDetails(dbPointer, userObjectsInExcel.Select(u => u.UserName).ToList(), userObjectsInExcel.Select(u => u.Email).ToList());
                using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                {
                    DynamicParameters queryParameters = new DynamicParameters();
                    queryParameters.Add("@userIds", string.Join(",", userdetails.Select(u => u.userId)));
                    queryParameters.Add("@adminUserId", userId);
                    queryParameters.Add("@moduleId", 0);
                    queryParameters.Add("@filterModuleUsers", false);
                    queryParameters.Add("@forAllUsers", true);
                    users = sqlConnection.Query<Users>("GetUserDetailsForImport @userIds,@adminUserId,@moduleId,@filterModuleUsers,@forAllUsers", queryParameters, commandTimeout: 600).DistinctBy(a => a.User_Id).ToList();
                }

                var existingUserIds = users.Select(a => a.User_Id).ToList();

                var userIdsInModule = (from moduleLearner in Db.Module_Audiences
                                       where moduleLearner.Module_ID == moduleId
                                       select moduleLearner.User_Id).ToList();

                foreach (var userId in existingUserIds)
                {
                    var isDuplicateRecord = usersToUnenroll.Any(a => a.UserId == userId);
                    if (isDuplicateRecord)
                    {
                        continue;
                    }

                    var userInModule = userIdsInModule.Any(x => x == userId);

                    var userRecord = users.Find(x => (x.User_Id) == userId);

                    var userInfo = new UserWithMetaData
                    {
                        UserName = userRecord.User_Name,
                        UserId = userRecord.User_Id,
                        FirstName = userRecord.First_Name,
                        LastName = userRecord.Last_Name,
                        Email = userRecord.Email,
                        userFullName = userRecord.Display_Name,
                        userProfileLinks = userRecord.User_Profile_Links,
                        userStatus = 1
                    };

                    if (userRecord is null || !userInModule)
                    {
                        userInfo.userStatus = 2;
                    }

                    usersToUnenroll.Add(userInfo);
                }

            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }
            var ioHelper = AppHelpers.getIoHelper();
            usersToUnenroll.ForEach(u => u.ProfilePic = ioHelper.getAbsoluteUrl(u.ProfilePic, false));
            foreach (var learner in usersToUnenroll)
            {
                var profileDocumentLink = "";
                if (!string.IsNullOrEmpty(learner.userProfileLinks))
                {
                    var userProfileLink = new UserProfileUrlInfo(learner.userProfileLinks);
                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
                }
                learner.consumableProfileLink = profileDocumentLink;
            }
            if (usersToUnenroll != null && usersToUnenroll.Count > 0 && DBEntityHelper.isUserNameEncoded(dbPointer))
            {
                WebApiServiceExtensions.Decode(usersToUnenroll, obj => obj.UserName);
            }
            var response = new
            {
                usersToUnenroll,
                uploadedUsersCount
            };
            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }

        [HttpPost, Route("api/module/unenrollUsersFromModuleAsynch")]
        public bool unenrollUsersFromModuleAsynch(ModuleChangeRequest moduleChangeRequest)
        {
            bool notifyLearners = bool.TryParse(Request.GetQueryString("notifyLearners"), out notifyLearners) ? notifyLearners : false;   //by default as notification not go to learners
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            var userSkillMaster = AccessHelper.canSkillmasterAccessModule(moduleChangeRequest.moduleId);
            //if there is more than one userid then the request is sent by a skillmaster
            if (moduleChangeRequest.userIds.Count > 1 && !userSkillMaster)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is a not Skillmaster for this module");
            }
            else if (moduleChangeRequest.userIds.Count == 1 && moduleChangeRequest.userIds[0] != userId &&
                     !userSkillMaster)
            {
                // if the user id is only one, The learner can unenroll only him, if the user id is not current user then it should be skillmaster
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is a not Skillmaster for this module");
            }

            TaskWithContext.Run(async () =>
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    DBModuleEntityHelper.removeLearnerModuleProgress(dbPointer, moduleChangeRequest.moduleId, moduleChangeRequest.userIds, accessTokenString, currUser, (int)UnEnrollmentContexts.TRAINER_UNENROLL, true);

                    var moduleNotificationTypes = new List<int> { (int)NotificationEventTypes.SELFPACEDPUBLISHED, (int)NotificationEventTypes.MODULE_DUEDATE_CHANGE, (int)NotificationEventTypes.MODULE_PROGRESS_RESET, (int)NotificationEventTypes.MODULE_UNENROLL };

                    foreach (var userId in moduleChangeRequest.userIds)
                    {
                        await NotificationService.RemoveNotification(dbPointer, userId, moduleChangeRequest.moduleId, moduleNotificationTypes, accessTokenString);
                    }
                    IOCContainer
                        .getAll<IModuleEvents>()
                        .ToList()
                        .ForEach(s => s.onModuleUpdate(dbPointer, moduleChangeRequest.moduleId));
                    if (notifyLearners)
                    {
                        DBEntityHelper.sendModuleChangesNotification(Db, dbPointer, moduleChangeRequest, (int)NotificationEventTypes.MODULE_UNENROLL, (int)EmailTemplateTypes.MODULE_UNENROLL, accessTokenString);
                    }
                    await DBEntityHelper.updateModuleChangesToJourneyByUsers(moduleChangeRequest.moduleId, dbPointer, moduleChangeRequest.userIds);

                }
            });
            DBEntityHelper.callModuleRelatedWebhook(new List<int>(), moduleChangeRequest.userIds, moduleChangeRequest.moduleId, dbPointer, ModuleTypes.SELFPACED);
            return true;
        }


        [HttpPost, Route("api/module/resetUserModuleProgressAsynch")]
        public bool resetUserModuleProgressAsynch(ModuleChangeRequest moduleChangeRequest)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var moduleToReset = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleInfo), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<SkillModuleInfoDto>(queries, new { moduleChangeRequest.moduleId }, dbPointer);
            });
            if (moduleToReset?.moduleType != (int)ModuleTypes.SELFPACED)
            {
                throw AppHelpers.generateHttpException(HttpStatusCode.NotAcceptable, "Module Reset is not allowed for this module");
            }
            bool notifyLearners = bool.TryParse(Request.GetQueryString("notifyLearners"), out notifyLearners) ? notifyLearners : false;   //by default as notification not go to learners
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            var userSkillMaster = AccessHelper.canSkillmasterAccessModule(moduleChangeRequest.moduleId);
            //if there is more than one userid then the request is sent by a skillmaster
            if (moduleChangeRequest.userIds.Count > 1 && !userSkillMaster)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is a not Skillmaster for this module");
            }
            else if (moduleChangeRequest.userIds.Count == 1 && moduleChangeRequest.userIds[0] != userId &&
                     !userSkillMaster)
            {
                // if the user id is only one, The learner can unenroll only him, if the user id is not current user then it should be skillmaster
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is a not Skillmaster for this module");
            }

            TaskWithContext.Run(async () =>
            {
                DBModuleEntityHelper.resetLearnerModuleProgress(dbPointer, moduleChangeRequest.moduleId, moduleChangeRequest.userIds, accessTokenString, currUser);
                await DBEntityHelper.updateModuleChangesToJourneyByUsers(moduleChangeRequest.moduleId, dbPointer, moduleChangeRequest.userIds, true, accessTokenString);
                if (notifyLearners)
                {
                    using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                    {
                        DBEntityHelper.sendModuleChangesNotification(clientDb, dbPointer, moduleChangeRequest, (int)NotificationEventTypes.MODULE_PROGRESS_RESET, (int)EmailTemplateTypes.MODULE_PROGRESS_RESET, accessTokenString);
                    }
                }
            });

            return true;
        }


        [HttpPost, Route("api/module/sendPublishEmail")]
        public bool sendPublishEmail(ModuleChangeRequest moduleChangeRequest)
        {
            var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.LEARNER_MODULE_PUBLISHED_INTIMATION, Db);
            if ((bool)emailTypePref.IsEnabled)
            {
                var moduleAudiencesDetail = (from moduleAudience in Db.Module_Audiences
                                             join user in Db.getActiveUsers() on moduleAudience.User_Id equals user.User_Id
                                             where moduleAudience.Module_ID == moduleChangeRequest.moduleId && moduleChangeRequest.userIds.Contains(moduleAudience.User_Id)
                                             select new
                                             {
                                                 userId = moduleAudience.User_Id,
                                                 name = moduleAudience.Modules.Module_Name,
                                                 publishDate = moduleAudience.Published_On,
                                                 moduleId = moduleAudience.Module_ID,
                                                 skillId = moduleAudience.Modules.Skill_ID,
                                                 moduleDueDate = moduleAudience.Completion_Due_Date,
                                                 description = moduleAudience.Modules.Module_Description,
                                                 moduleImageUrl = moduleAudience.Modules.Module_Image_URL,
                                                 skillName = moduleAudience.Modules.Skills.Skill_Name,
                                                 email = user.Email,
                                                 skillImageUrl = moduleAudience.Modules.Skills.Skill_Image_URL,
                                                 learnerName = user.Display_Name,
                                                 enrollmentType = moduleAudience.Enrollment_Type
                                             }).ToList();
                if (moduleAudiencesDetail.Count > 0)
                {
                    var ioHelper = AppHelpers.getIoHelper();
                    var moduleImageSEetting =
                        DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.DISPLAY_MODULE_IMAGES, Db);

                    bool toShowModuleImage = moduleImageSEetting != null && Convert.ToBoolean(moduleImageSEetting.Setting_Value);

                    var orgInfo = (from dbOrgInfo in Db.Organization_Information
                                   select new
                                   {
                                       dbOrgInfo.Email_Title,
                                       dbOrgInfo.Email_From_Address,
                                       dbOrgInfo.Client_Url,
                                       dbOrgInfo.Terminology_Information
                                   }).First();


                    TerminologyMaster terminologyMaster = new TerminologyMaster { terminologyJSON = orgInfo.Terminology_Information };
                    terminologyMaster.init();

                    string language = "en";

                    EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);
                    var learnerActivities = DBModuleEntityHelper.getActivitiesForLearnerModuleEmail(dbPointer, moduleChangeRequest.moduleId);
                    var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(moduleChangeRequest.moduleId, dbPointer);
                    var addedBy = DBModuleEntityHelper.GetModuleEnrollerName(userId, moduleAudiencesDetail[0].enrollmentType, Db);
                    TaskWithContext.Run(() =>
                    {
                        using (var awsEmailClient = new AmazonSimpleEmailServiceClient(RegionEndpoint.USWest2))
                        {
                            Parallel.ForEach(moduleAudiencesDetail, audience =>
                            {
                                var emailId = audience.email;
                                if (!string.IsNullOrEmpty(emailId))
                                {
                                    var skillImageUrl = ioHelper.getAbsoluteUrl(audience.skillImageUrl, false);
                                    var dueDateLocal = (DateTime)AppHelpers.getDateInUTCFormatForClient(audience.moduleDueDate);
                                    if (toShowModuleImage && !String.IsNullOrEmpty(audience.moduleImageUrl))
                                    {
                                        skillImageUrl = ioHelper.getAbsoluteUrl(audience.moduleImageUrl, false);
                                    }

                                    emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients()
                                {
                                    emailAddress = emailId,
                                    displayName = audience.learnerName
                                }}, new LearnerPublishedModuleData
                                {
                                    learnerName = audience.learnerName,
                                    selfpacedModuleName = audience.name,
                                    skillName = audience.skillName,
                                    moduleUrl = moduleUrl,
                                    moduleId = audience.moduleId,
                                    skillImageUrl = skillImageUrl,
                                    moduleDescription = audience.description,
                                    activities = learnerActivities,
                                    courseTypeName = terminologyMaster.curateText("term_skill_short_1", language),
                                    dueDate = dueDateLocal.ToString("MMMM dd, yyyy (dddd)"),
                                    addedBy = addedBy
                                }, dbPointer);
                                }
                            });
                        }
                    });
                }
                return true;
            }
            return false;
        }

        [HttpPost, Route("api/module/resetUsersModuleProgress")]
        public async Task<bool> resetUsersModuleProgress(ModuleChangeRequest moduleChangeRequest)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var moduleToReset = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleInfo), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<SkillModuleInfoDto>(queries, new { moduleChangeRequest.moduleId }, dbPointer);
            });
            if (moduleToReset?.moduleType != (int)ModuleTypes.SELFPACED)
            {
                throw AppHelpers.generateHttpException(HttpStatusCode.NotAcceptable, "Module Reset is not allowed for this module");
            }
            bool notifyLearners = bool.TryParse(Request.GetQueryString("notifyLearners"), out notifyLearners) ? notifyLearners : true;
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            DBModuleEntityHelper.resetLearnerModuleProgress(dbPointer, moduleChangeRequest.moduleId, moduleChangeRequest.userIds, accessTokenString, currUser);
            await DBEntityHelper.updateModuleChangesToJourneyByUsers(moduleChangeRequest.moduleId, dbPointer, moduleChangeRequest.userIds, true, accessTokenString);
            if (notifyLearners)
            {
                DBEntityHelper.sendModuleChangesNotification(Db, dbPointer, moduleChangeRequest, (int)NotificationEventTypes.MODULE_PROGRESS_RESET, (int)EmailTemplateTypes.MODULE_PROGRESS_RESET, accessTokenString);
            }
            return true;
        }

        [HttpPost, Route("api/module/changeModuleDueDate")]
        public bool changeModuleDueDate(ModuleChangeRequest moduleChangeRequest)
        {
            var moduleAudiences = (from moduleAudience in Db.Module_Audiences where moduleAudience.Module_ID == moduleChangeRequest.moduleId && moduleChangeRequest.userIds.Contains(moduleAudience.User_Id) select moduleAudience).ToList();
            if (moduleAudiences.Count > 0)
            {
                foreach (var audience in moduleAudiences)
                {
                    audience.Completion_Due_Date = moduleChangeRequest.modifiedDueDate;
                    audience.Updated_On = DateTime.UtcNow;
                }
                Db.SaveChanges();
            }
            DBEntityHelper.sendModuleChangesNotification(Db, dbPointer, moduleChangeRequest, (int)NotificationEventTypes.MODULE_DUEDATE_CHANGE, (int)EmailTemplateTypes.MODULE_DUEDATE_CHANGE, accessTokenString);
            return true;
        }





        [HttpPost, Route("api/module/sendReminderEmailToUnCompletedLearners")]
        public bool sendReminderEmailToUnCompletedLearners(ModuleChangeRequest moduleChangeRequest)
        {
            TaskWithContext.Run(() =>
            {
                Skilltron_ClientConnection taskDbContext = new Skilltron_ClientConnection(dbPointer);
                var emailTypePrefs = DBEntityHelper.getEmailTypePreferenceVariants((int)EmailTemplateTypes.SELFPACED_MODULE_COMPLETION_REMINDER, taskDbContext);
                if ((bool)emailTypePrefs.FirstOrDefault().IsEnabled)
                {
                    var unCompletedLearners = DBModuleEntityHelper.GetUnCompletedLearners(taskDbContext, moduleChangeRequest, (int)NotificationMediums.EMAIL);
                    var ioHelper = AppHelpers.getIoHelper();
                    if (unCompletedLearners.Count > 0)
                    {
                        unCompletedLearners.ForEach(learner =>
                        {
                            learner.skillImageUrl = !string.IsNullOrEmpty(learner.moduleImageUrl) ? ioHelper.getAbsoluteUrl(learner.moduleImageUrl, false) : ioHelper.getAbsoluteUrl(learner.skillImageUrl, false);
                        });
                        var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(taskDbContext);
                        var terminologyMaster = initTerminology(taskDbContext);
                        string defaultLanguage = "en";
                        var orgInfo = (from dbOrgInfo in taskDbContext.Organization_Information
                                       select new
                                       {
                                           dbOrgInfo.Email_Title,
                                           dbOrgInfo.Email_From_Address
                                       }).First();
                        var learnerActivities = DBModuleEntityHelper.getActivitiesForLearnerModuleEmail(dbPointer, moduleChangeRequest.moduleId);
                        var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(moduleChangeRequest.moduleId, dbPointer);

                        var groupedUserDetails = unCompletedLearners
                                                    .GroupBy(user => user.userPreferredLanguage ?? defaultLanguage)
                                                    .ToDictionary(group => group.Key, group => group.ToList());
                        var versionNumber = unCompletedLearners.First().versionNumber;
                        var moduleMetadata = unCompletedLearners.First().moduleMetadata;
                        var versionInfo = DBEntityHelper.getModuleVersionInfoForEmail(dbPointer, versionNumber, moduleMetadata);
                        foreach (var languageGroup in groupedUserDetails)
                        {
                            var userLanguage = languageGroup.Key;

                            var localizeTextMaster = LocalizeTextHelper.GetLocalizedJsonDataAsync(userLanguage, dbPointer).Result;

                            var learnerActivitiesLang = learnerActivities.Select(activity =>
                            {
                                activity.activityTypeName = localizeTextMaster.GetLocaleText(activity.activityTypeNameResKey);
                                return activity;
                            }).ToList();

                            var emailTypePref = JsonConvert.DeserializeObject<EmailTypePreference>(JsonConvert.SerializeObject(emailTypePrefs.FirstOrDefault()));
                            var userLangVariant = emailTypePrefs.Where(a => a.LanguageCode == userLanguage).FirstOrDefault();

                            if (userLangVariant != null)
                            {
                                emailTypePref.TemplateFilePath = userLangVariant.TemplateFilePath;
                                emailTypePref.EmailHeaderText = userLangVariant.EmailHeaderText;
                                emailTypePref.EmailSubject = userLangVariant.EmailSubject;
                                emailTypePref.EmailFooterText = userLangVariant.EmailFooterText;
                            }

                            Parallel.ForEach(languageGroup.Value, user =>
                            {
                                var dateForDisplay = DateFormatHelpers.FormatDateForEmailBodyBasedOnUserLanguage(user.completionDueDate, user.userPreferredLanguage, true, true, timeZoneKey);

                                var moduleChangeEmailNotificationData = new SelfPacedModuleChangesNotificationEmail
                                {
                                    userId = user.userId,
                                    emailId = user.email,
                                    learnerFirstName = user.firstName,
                                    learnerLastName = user.lastName,
                                    dueDate = dateForDisplay,
                                    moduleName = $"{user.moduleName}{versionInfo}",
                                    moduleImageUrl = user.skillImageUrl,
                                    skillImageUrl = user.skillImageUrl,
                                    moduleUrl = moduleUrl,
                                    activities = learnerActivities,
                                    moduleTypeName = terminologyMaster.curateText("{term_selfpaced_module_1}", user.userPreferredLanguage),
                                    skillName = user.skillName
                                };

                                EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);
                                emailHelper.sendEmail(
                                    new List<EmailRecipients>() {
                                    new EmailRecipients
                                    {
                                        displayName = $"{moduleChangeEmailNotificationData.learnerFirstName} {moduleChangeEmailNotificationData.learnerLastName}",
                                        emailAddress = moduleChangeEmailNotificationData.emailId
                                    }
                                    }, moduleChangeEmailNotificationData, dbPointer, null, null);

                            });
                        }

                    }
                }
            });

            return true;
        }

        //sends push and in-app notifications to uncompleted learners
        [HttpPost, Route("api/module/sendReminderNotificationToUnCompletedLearners")]
        public bool sendReminderNotificationToUnCompletedLearners(ModuleChangeRequest moduleChangeRequest)
        {
            TaskWithContext.Run(() =>
            {
                Skilltron_ClientConnection taskDbContext = new Skilltron_ClientConnection(dbPointer);
                var unCompletedLearners = DBModuleEntityHelper.GetUnCompletedLearners(taskDbContext, moduleChangeRequest, (int)NotificationMediums.MOBILE_PUSH);

                if (unCompletedLearners.Count > 0)
                {
                    string moduleImageUrl = string.Empty;
                    if (moduleChangeRequest.moduleType == (int)ModuleTypes.MOOC)
                    {
                        var hostedModulesHelper = new MOOCPartnerActionsManager(moduleChangeRequest.moduleId.ToString(), dbPointer, 0, accessTokenString);
                        var hostedModuleDetails = hostedModulesHelper.getHostedModuleDetails();

                        var moduleRecord = (from module in taskDbContext.Modules
                                            where module.Module_ID == moduleChangeRequest.moduleId
                                            select new
                                            {
                                                module = module,
                                                skill = module.Skills
                                            }).FirstOrDefault();
                        moduleImageUrl = (from module in taskDbContext.Modules
                                          join moocCourse in taskDbContext.MOOC_Course_Catalog
                                          on module.Module_LessonId equals moocCourse.MOOC_Course_ID
                                          where module.Module_ID == moduleChangeRequest.moduleId
                                          select moocCourse.Course_Poster_Image).FirstOrDefault();
                        // notification for MOOC module reminder.
                        var eventData = new MoocModuleReminderEventData
                        {
                            moduleName = unCompletedLearners[0].moduleName,
                            skillName = unCompletedLearners[0].skillName,
                            skillImageUrl = moduleImageUrl,
                            programId = unCompletedLearners[0].programId,
                            moocPartnerId = (int)moduleRecord.module.Module_LessonId,
                            isHostedModule = hostedModuleDetails != null && hostedModuleDetails.IsHostedModule
                        };
                        eventData.PrepareAndInsertNotifications<MoocModuleReminderEventData>(moduleChangeRequest.userIds, moduleRecord.module.Module_ID, dbPointer, accessTokenString);
                    }
                    if (moduleChangeRequest.moduleType == (int)ModuleTypes.SELFPACED)
                    {
                        var ioHelper = AppHelpers.getIoHelper();
                        moduleImageUrl = !string.IsNullOrEmpty(unCompletedLearners[0].moduleImageUrl) ? ioHelper.getAbsoluteUrl(unCompletedLearners[0].moduleImageUrl, false) : ioHelper.getAbsoluteUrl(unCompletedLearners[0].skillImageUrl, false);
                        var versionNumber = unCompletedLearners.First().versionNumber;
                        var moduleMetadata = unCompletedLearners.First().moduleMetadata;
                        var versionInfo = DBEntityHelper.getModuleVersionInfoForEmail(dbPointer, versionNumber, moduleMetadata);

                        foreach (UnCompletedLearner unCompletedLearner in unCompletedLearners)
                        {
                            // notification for selfpaced module reminder.
                            var eventData = new SelfpacedReminderEventData()
                            {
                                moduleName = $"{unCompletedLearner.moduleName}{versionInfo}",
                                skillName = unCompletedLearner.skillName,
                                skillImageUrl = moduleImageUrl,
                                programId = unCompletedLearner.programId,
                                dueDate = unCompletedLearner.completionDueDate
                            };
                            eventData.PrepareAndInsertNotifications<SelfpacedReminderEventData>(new List<int> { unCompletedLearner.userId }, unCompletedLearner.moduleId, dbPointer, accessTokenString);
                        }
                    }
                }
            });

            return true;
        }

        [HttpPost, Route("api/module/sendReminderSMSNotificationToUnCompletedLearners")]
        public bool sendReminderSMSNotificationToUnCompletedLearners(ModuleChangeRequest moduleChangeRequest)
        {
            processNotification(moduleChangeRequest, true);

            return true;
        }

        [HttpPost, Route("api/module/sendReminderWhatsAppNotificationToUnCompletedLearners")]
        public bool sendReminderWhatsAppNotificationToUnCompletedLearners(ModuleChangeRequest moduleChangeRequest)
        {
            processNotification(moduleChangeRequest, false);

            return true;
        }

        private void processNotification(ModuleChangeRequest moduleChangeRequest, bool isSms)
        {
            TaskWithContext.Run(async () =>
            {
                Skilltron_ClientConnection taskDbContext = new Skilltron_ClientConnection(dbPointer);
                var unCompletedLearners = DBModuleEntityHelper.GetUnCompletedLearners(taskDbContext, moduleChangeRequest, (int)NotificationMediums.SMS);

                if (unCompletedLearners.Count > 0)
                {
                    var userOrgInfo = (from orgInfo in taskDbContext.Organization_Information
                                       select orgInfo).First();
                    var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(taskDbContext);

                    var moduleName = ""; // Defined here for sake of
                    var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(moduleChangeRequest.moduleId, dbPointer);
                    List<UserModuleReminderSmsInfo> smsList = new List<UserModuleReminderSmsInfo>();
                    var mobileAppInfo = JsonConvert.DeserializeObject<NativeApps>(userOrgInfo.Native_Apps);

                    foreach (var user in unCompletedLearners)
                    {
                        var dueDateLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(user.completionDueDate, DateTimeKind.Utc), timeZoneKey);
                        var days = (user.completionDueDate - DateTime.UtcNow).Days;
                        moduleName = user.moduleName;
                        var smsInfo = new UserModuleReminderSmsInfo
                        {
                            userId = user.userId,
                            mobileNumber = user.mobileNumber,
                            firstName = user.firstName,
                            lastName = user.lastName,
                            dueDays = days,
                            dueDate = dueDateLocal.ToString("dd MMM, yyyy hh:mm tt"),
                            moduleName = moduleName,
                            moduleUrl = moduleUrl,
                            moduleId = moduleChangeRequest.moduleId,
                            appName = mobileAppInfo.AppName,
                            completionPercentage = user.completionPercentage
                        };
                        smsList.Add(smsInfo);
                    }
                    ;
                    LogHelper.logInfo($"Triggering {unCompletedLearners.Count} Module reminder SMS for {moduleName} app", new { userIds = unCompletedLearners.Select(a => a.userId).ToList() }, dbPointer);
                    if (isSms && AppHelpers.isSMSNotificationsEnabled(taskDbContext))
                    {
                        await SmsHelper.sendSmsAsync(dbPointer, smsList.Cast<dynamic>().ToList(), SMSType.MODULE_REMINDER);
                    }
                    else
                    {
                        await WhatsAppHelper.SendWhatsApp(smsList, WhatsAppType.WA_MODULE_REMINDER, dbPointer);
                    }
                }
            });
        }


        [HttpPost, Route("api/module/getActivityWiseCompletionAnalytics")]
        public List<OrganisationReportByActivitiesForModuleResponse> getActivityWiseCompletionAnalytics(ModuleChangeRequest request)
        {
            string sqlQuery = @"GetActivitityDetailsForModule @moduleId,@adminUserId";

            SqlParameter moduleIdParameter = new SqlParameter("@moduleId", request.moduleId);
            SqlParameter adminUserIdParameter = new SqlParameter("@adminUserId", userId);

            object[] parameters = new object[] { moduleIdParameter, adminUserIdParameter };
            var response = Db.Database.SqlQuery<OrganisationReportByActivitiesForModuleResponse>(sqlQuery, parameters).ToList();

            return response;
        }

        private TerminologyMaster initTerminology(Skilltron_ClientConnection Db)
        {
            var terminologyJson = (from organizationInformation in Db.Organization_Information select organizationInformation.Terminology_Information).FirstOrDefault();
            TerminologyMaster terminologyMaster = new TerminologyMaster { terminologyJSON = terminologyJson };
            terminologyMaster.init();
            return terminologyMaster;
        }

        [HttpGet, Route("api/module/getModulesForRemedial/{moduleId}")]
        public List<BasicModuleInfo> getModulesForRemedial(int moduleId)
        {
            return DBEntityHelper.getModulesForRemedial(moduleId, dbPointer);
        }


        #region Discoverability settings

        [HttpGet, Route("api/module/getUserDefinedFieldsAndCompetencyLevels/{skillId}")]
        public object getUserDefinedFieldsAndCompetencyLevels(int skillId)
        {
            var allCompetencyLevels = (from competency in Db.Competency_Levels
                                       where competency.Associated_Skill_Id == 0
                                       select new CompetencyLevel
                                       {
                                           level = competency.Competency_Level,
                                           associatedSkillId = competency.Associated_Skill_Id,
                                           levelName = competency.Competency_Level_Name
                                       }).ToList();

            var mouduleTags = (from moduleTag in Db.Module_Tags
                               orderby moduleTag.Tag_Name
                               select new ModuleTag
                               {
                                   tagId = moduleTag.Tag_Id,
                                   tagName = moduleTag.Tag_Name,
                                   isPrimary = moduleTag.Is_Primary
                               }).ToList();

            var moduleAttributes = (from moduleAttribute in Db.Module_Attribute_Definitions
                                    select new ModuleAttribute
                                    {
                                        attributeId = moduleAttribute.Attribute_Id,
                                        attributeName = moduleAttribute.Attribute_Name,
                                        attributeDefinition = moduleAttribute.Attribute_Description,
                                        attributeMeta = moduleAttribute.Attribute_MetaData,
                                        attributeType = moduleAttribute.Attribute_Type
                                    }).ToList();

            var skillCompetencies = allCompetencyLevels.Where(a => a.associatedSkillId == skillId).ToList();
            if (skillCompetencies.Count == 0)
            {
                skillCompetencies = allCompetencyLevels.Where(a => a.associatedSkillId == 0).ToList();
            }
            return new
            {
                competencyLevels = skillCompetencies,
                moduleTags = mouduleTags,
                moduleAttributes = moduleAttributes
            };
        }

        [HttpGet, Route("api/module/getOrganizationMetaFields")]
        public List<OrganizationMetaFieldWithValuesSummary> getOrganizationMetaFields()
        {
            // Getting only list-type UDF data
            return DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, true);
        }

        [HttpPost, Route("api/module/createNewModuleTag")]
        public ModuleTag createNewModuleTag(ModuleTag moduleTag)
        {
            var newModuleTag = Db.Module_Tags.Create();
            newModuleTag.Tag_Name = moduleTag.tagName;
            newModuleTag.Updated_On = DateTime.UtcNow;
            newModuleTag.Is_Primary = moduleTag.isPrimary;
            Db.Module_Tags.Add(newModuleTag);
            Db.SaveChanges();
            moduleTag.tagId = newModuleTag.Tag_Id;
            return moduleTag;
        }

        #endregion


        #region Search and Exploration

        [HttpPost, Route("api/module/aisearch")]
        public async Task<object> aisearch([FromBody] string value)
        {
            var moduleResults = new List<ModuleSearchingResult>();
            string key = "";

            // Commented the below changes as a part of this ticket https://disprz.atlassian.net/browse/DIS-18823
            // WebClient webClient = new WebClient();
            // var resultString = webClient.DownloadString("http://ai.disprz.com:5000/parse?q=" + value);
            // AiSearchResults result = JsonConvert.DeserializeObject<AiSearchResults>(resultString);
            // if (result != null && result.intent.name == "learn" && result.entities.Length > 0)
            // {
            //     var keys = result.entities.Select(s => s.value).ToList();
            //     moduleResults = await search(0, keys);
            //     key = string.Join(",", keys);
            // }

            return new
            {
                key,
                moduleResults
            };
        }

        [HttpPost, Route("api/module/getModulesDescription")]
        public List<dynamic> getModulesDescription(List<int> moduleIds)
        {
            var moduleDescriptions = (from module in Db.Modules
                                      where moduleIds.Contains(module.Module_ID)
                                      select new
                                      {
                                          moduleId = module.Module_ID,
                                          description = module.Module_Description
                                      }).ToList();
            var descriptionList = new List<dynamic>();
            moduleDescriptions.ForEach(module => { descriptionList.Add(module); });
            return descriptionList;
        }

        // Search method taking search parameter as GET request - TO BE PHASED OUT
        [HttpGet, Route("api/module/search/{skillId}/{searchString}")]
        public async Task<List<ModuleSearchingResult>> search(int skillId, string searchString)
        {
            return await search(skillId, new List<string>() { searchString });
        }

        // Search method taking search parameter as POST request
        [HttpPost, Route("api/module/safesearch")]
        public async Task<List<ModuleSearchingResult>> search(ModuleSearchRequest request)
        {
            var response = await search(request.skillId, new List<string>() { request.stringParameter }, true, false, request.toExcludeEnrolledModules);
            if (response.Count > 0)
            {
                var data = new SearchResultEventPayload()
                {
                    searchTerm = request.stringParameter,
                    learningItemType = nameof(LearningItemType.MODULE),
                    learningItemIds = response.Select(x => x.moduleId.ToString()).ToList()
                };

                await SearchHelper.PublishSearchResult(data, dbPointer, userId);
            }
            return response;
        }

        // Search method taking search parameter as POST request
        [HttpPost, Route("api/module/safesearchforskillMaster")]
        public async Task<List<ModuleSearchingResult>> safesearchforskillMaster(ModuleSearchRequest request)
        {
            return await search(request.skillId, new List<string>() { request.stringParameter }, false);
        }

        private IQueryable<Modules> getDiscoverableModules(int learnerUserId)
        {
            // If not self-enrollable, return all Modules
            // Else check UDF restrictions

            var moduleRestrictions = (from field in Db.Module_User_Defined_Field_Associations
                                      select new { field.Field_Id, field.List_Item_Id })
                .GroupBy(record => record.Field_Id)
                .Select(entry => new { fieldId = entry.Key, listItemIds = entry.Select(value => value.List_Item_Id) });

            var userOrgFieldValues = (from userMetaData in Db.User_Meta_Data
                                      where userMetaData.User_Id == learnerUserId &&
                                            userMetaData.Organisation_Meta_Data_Definitions.Field_Type.ToLower() == "list"
                                      select new { fieldId = userMetaData.Field_Id, userFieldValue = userMetaData.Field_Value });

            return (from module in Db.Modules
                    where module.Allow_Self_Enrollment
                    select module);
        }

        private async Task<List<ModuleSearchingResult>> search(int skillId, List<string> searchString, bool isTobeFiltered = true, bool excludeSelfAuthoredModules = true, bool toExcludeEnrolledModules = false)
        {
            var isEmptyStringSearch = searchString.Any(s => s.Trim().Count() == 0);

            var mySkillIds = (from skillUser in Db.Skill_Users_Mapping
                              where skillUser.User_Id == userId &&
                                    skillUser.User_Context_Id == (int)UserContexts.LEARNER
                              select skillUser.Skill_ID).ToList();

            var publishedModuleStates = new List<int>
            {
                (int) ModuleStates.PUBLISHED,
                (int) ModuleStates.REPUBLISHED,
            };

            // in order to check matches if search terms in Search_Keywords column, transforming them like "process change" => " process_change "
            var searchStringsForKeywordComparison = searchString.Select(s => $" {s.ToLower().Replace(' ', '_')} ").ToList();

            var moduleSearchRequest = new ModuleSafeSearchRequest
            {
                skillIds = mySkillIds,
                moduleStates = publishedModuleStates,
                searchString = searchString,
                searchStringsForKeyword = searchStringsForKeywordComparison,
                isTobeFiltered = isTobeFiltered,
                excludeSelfAuthoredModules = excludeSelfAuthoredModules,
                toExcludeEnrolledModules = toExcludeEnrolledModules,
                isEmptySearch = isEmptyStringSearch
            };

            List<ModuleSearchingResult> results = await DBModuleEntityHelper.getModuleSearchResults(dbPointer, userId, skillId, moduleSearchRequest);

            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            //Make sure Azure search function also changed when anything added to this select
            logModuleSearchOperation(searchString, results.Count, currUser.UserName);
            if (!isEmptyStringSearch)
            {
                results.ForEach(r =>
                {
                    var highlights = new Dictionary<string, string>();
                    var nameHighlight = addHighlightTags(r.name, searchString);
                    var descHighlight = addHighlightTags(r.description, searchString);
                    if (nameHighlight != null)
                    {
                        highlights.Add("module_name", nameHighlight);
                    }
                    if (descHighlight != null)
                    {
                        highlights.Add("module_description", descHighlight);
                    }
                    r.highlights = highlights;
                    if (r.activities.Count > 0) // Check and populate matchedActivityName property on module object
                    {
                        var activityNames = r.activities.Select(a => a.name).ToList();
                        searchString.ForEach(searchWord => activityNames.ForEach(activityName =>
                        {
                            if (activityName.ToLower().Contains(searchWord.ToLower()) && String.IsNullOrEmpty(r.matchedActivityName))
                            {
                                r.matchedActivityName = activityName;
                            }
                        }));
                    }
                });
            }
            results.ForEach(r => { r.description = null; r.moduleDueDate = AppHelpers.getDateInUTCFormatForClient(r.moduleDueDate); });
            return DBEntityHelper.curateSearchResults(Db, currUser, results, isTobeFiltered);
        }

        private string addHighlightTags(string source, List<string> substrings)
        {
            try
            {
                var matchWord = substrings.FirstOrDefault(s => source.IndexOf(s, StringComparison.OrdinalIgnoreCase) >= 0);
                if (String.IsNullOrWhiteSpace(matchWord) || String.IsNullOrWhiteSpace(source))
                {
                    return null;
                }
                var cleanedText = Regex.Replace(source, "<.*?>", String.Empty);
                var index = cleanedText.IndexOf(matchWord, StringComparison.OrdinalIgnoreCase);
                var startIndex = Math.Max(cleanedText.LastIndexOf(" ", Math.Max(0, index - 50), StringComparison.OrdinalIgnoreCase), 0);
                var endIndex = cleanedText.IndexOf(" ", Math.Min(index + matchWord.Length + 100, cleanedText.Length), StringComparison.OrdinalIgnoreCase);
                if (endIndex == -1) { endIndex = cleanedText.Length - 1; }
                return Regex.Replace(cleanedText.Substring(startIndex, endIndex - startIndex + 1), matchWord, $"<span class='search-highlight'>{matchWord}</span>", RegexOptions.IgnoreCase);
            }
            catch
            {
                return null;
            }
        }

        private void logModuleSearchOperation(List<string> searchString, int count, string userName)
        {
            dynamic searchLog = new ExpandoObject();
            searchLog.clientIdentifier = dbPointer.ToLower();
            searchLog.searchString = String.Join(",", searchString);
            searchLog.resultsCount = count;
            searchLog.userId = userId;
            searchLog.userName = userName;
            CosmosLogHelper.LogSearchData(searchLog);
        }

        [HttpGet, Route("api/module/getSharableLinkForModule/{moduleId}")]
        public string getSharableLinkForModule(int moduleId)
        {
            return DBModuleEntityHelper.getSharableLink(Db, moduleId, AppHelpers.GetDynamicLinkHelper());
        }

        [HttpGet, Route("api/module/getSharableLinkForModule")]
        public string getSharableLinkForModule()
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            if (moduleId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "moduleId is invalid");
            }
            return DBModuleEntityHelper.getSharableLink(Db, moduleId, AppHelpers.GetDynamicLinkHelper());
        }

        [HttpGet, Route("api/module/checkUserEnrollmentToModules")]
        public List<UserModuleEnrolment> checkUserEnrollmentToModules(string moduleIds)
        {
            var moduleIdsList = new List<int>();
            if (string.IsNullOrEmpty(moduleIds))
            {
                return new List<UserModuleEnrolment>();
            }
            moduleIdsList = JsonConvert.DeserializeObject<List<int>>(moduleIds);
            var modulesInfo = (from module in Db.Modules
                               where moduleIdsList.Contains(module.Module_ID)
                               select new UserModuleEnrolment
                               {
                                   moduleId = module.Module_ID,
                                   isEnrolled = module.Module_Audiences.Any(ma => ma.User_Id == userId),
                                   moduleType = module.Module_Type,
                                   lessonId = module.Module_LessonId,
                                   moduleImageUrl = module.Module_Image_URL
                               }).ToList();

            foreach (var module in modulesInfo)
            {
                module.moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(module.moduleImageUrl, false);
            }

            // Get Mooc module URLs only for enrolled modules alone.
            var enrolledMoocModules = modulesInfo.Where(m => m.moduleType == (int)ModuleTypes.MOOC && m.isEnrolled).ToList();
            if (enrolledMoocModules.Any())
            {
                var hostname = (from dbOrgInfo in Db.Organization_Information
                                select dbOrgInfo.Client_Url).First();
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                var moocUser = new MinimalisticUser
                {
                    dbPointer = dbPointer,
                    UserId = userId,
                    UserName = currUser.UserName,
                    Email = currUser.Email,
                    FirstName = currUser.FirstName,
                    LastName = currUser.LastName
                };

                var moocLessonIds = enrolledMoocModules.Select(m => m.lessonId).ToList();
                var moocCatalogList = (from moocCourse in Db.MOOC_Course_Catalog
                                       where moocLessonIds.Contains(moocCourse.MOOC_Course_ID)
                                       select new
                                       {
                                           moocCourse.MOOC_Course_ID,
                                           moocCourse.Course_Url,
                                           moocCourse.MOOC_Partners.Partner_Name,
                                           moocCourse.MOOC_Partners.Partner_Id,
                                           moocCourse.Course_Poster_Image,
                                           moocCourse.Course_Meta_Data,
                                           moocCourse.MOOC_Partners.Meta_Data,
                                           moocCourse.Partner_Course_ID
                                       }).ToList();

                enrolledMoocModules.ForEach(moocModule =>
                {
                    var catalogInfo = moocCatalogList.FirstOrDefault(mooc => mooc.MOOC_Course_ID == moocModule.lessonId);
                    if ((MoocPartners)catalogInfo.Partner_Id == MoocPartners.DISPRZMOOCORIGINALS)
                    {
                        moocModule.moduleUrl = $"{hostname}/#!/module/mooc/{moocModule.moduleId}";
                        moocModule.partnerRedirectUrl = $"{hostname}/#!/module/mooc/{moocModule.moduleId}";
                    }
                    else
                    {
                        var moocUrls = SkillModule.getMoocModuleUrlForUser(hostname, moocUser, catalogInfo.Course_Url,
                        (MoocPartners)catalogInfo.Partner_Id, catalogInfo.Course_Meta_Data, catalogInfo.Meta_Data, catalogInfo.Partner_Course_ID);
                        moocModule.moduleUrl = moocUrls.redirectUrl;
                        moocModule.partnerRedirectUrl = moocUrls.partnerRedirectUrl;
                    }
                });
            }

            return modulesInfo;
        }

        [HttpGet, Route("api/module/getSharedModuleForExploration/{moduleId}")]
        public object getSharedModuleForExploration(int moduleId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            bool toPreview = bool.TryParse(Request.GetQueryString("toPreview"), out toPreview) ? toPreview : false;
            if (!toPreview && !currUser.contexts.Contains(Convert.ToString((int)UserContexts.LEARNER)))
            {
                return new { errorCode = (int)ModuleAccessabilityErrors.NO_LEARNER_PERMISSION };
            }
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            bool isJourneyMode = DBEntityHelper.checkIfLearnerAndModuleMappedUnderJourney(userId, moduleId, dbPointer) || false;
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
                                    }).ToList();
            }
            var sharedModule = (from module in Db.Modules
                                join program in Db.Programs on module.Skills.Program_Id equals program.Program_Id
                                where module.Module_ID == moduleId
                                select new ModuleSearchingResult
                                {
                                    moduleId = module.Module_ID,
                                    name = module.Module_Name,
                                    description = module.Module_Description,
                                    isEnrolledAlready = module.Module_Audiences.Any(m => m.User_Id == userId),
                                    audienceMeta = module.Module_Audiences.Any(m => m.User_Id == userId) ? module.Module_Audiences.Where(audience => audience.User_Id == userId).FirstOrDefault().Audience_Metadata : null,
                                    participationLog = module.Module_Audiences.Any(m => m.User_Id == userId) ? module.Module_Audiences.Where(audience => audience.User_Id == userId).FirstOrDefault().Participation_Log : null,
                                    completedLearnersCount = module.Module_Audiences.Count(audience => audience.Is_Complete),
                                    allLearnersCount = module.Module_Audiences.Count(),
                                    authorUserId = module.Module_Author,
                                    isEnrolledInSkill = module.Skills.Skill_Users_Mapping.Any(m => m.User_Id == userId && m.User_Context_Id == (int)SkillEngagementTypes.LEARNER),
                                    targetCompetencyLevel = module.Skills.Skill_Users_Mapping.Any(m => m.User_Id == userId && m.User_Context_Id == (int)SkillEngagementTypes.LEARNER) ?
                                                     module.Skills.Skill_Users_Mapping.FirstOrDefault(m => m.User_Id == userId && m.User_Context_Id == (int)SkillEngagementTypes.LEARNER).Current_Competency_Level : 0,
                                    lessonId = module.Module_LessonId,
                                    rating = module.Average_Rating,
                                    metaInformation = module.Module_Metadata,
                                    moduleType = module.Module_Type,
                                    skillId = module.Skill_ID,
                                    allowSelfEnrollment = module.Allow_Self_Enrollment,
                                    skillName = module.Skills.Skill_Name,
                                    programName = program.Program_Name,
                                    programType = program.Program_Type,
                                    moduleDueDate = module.Module_Due_Date,
                                    moduleImageUrl = module.Module_Image_URL,
                                    publishDate = module.Module_Publish_Date,
                                    state = module.Module_State,
                                    moduleCost = module.Module_Cost,
                                    estimatedTime = module.Module_Type == (int)ModuleTypes.MOOC ? module.Module_Est_Time : 0,
                                    discoverabilityData = new DiscoverabilitySettings
                                    {
                                        isSelfEnrollmentAllowed = module.Allow_Self_Enrollment,
                                        competencyLevel = module.Target_Competency_Level,
                                        searchKeyWords = module.Search_Keywords,
                                        moduleTags = module.Module_Tag_Mapping.Select(tag => new ModuleTag
                                        {
                                            tagId = tag.Module_Tags.Tag_Id,
                                            tagName = tag.Module_Tags.Tag_Name,
                                            isPrimary = tag.Module_Tags.Is_Primary
                                        }).ToList(),
                                        moduleAttributeValues = module.Module_Attribute_Values.Select(moduleAttributeVal => new ModuleAttributeValue
                                        {
                                            moduleId = moduleAttributeVal.Module_Id,
                                            attributeValue = moduleAttributeVal.Attribute_Value,
                                            attributeId = moduleAttributeVal.Attribute_Id,
                                            attributeName = moduleAttributeVal.Module_Attribute_Definitions.Attribute_Name,
                                        }).ToList()
                                    }
                                }).FirstOrDefault();
            sharedModule.skillUserDetails = skillUserDetails;

            if (sharedModule == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No module exists with Module Id: {moduleId}");
            }
            if (!toPreview && sharedModule.moduleType == (int)ModuleTypes.SELFPACED && (sharedModule.state == (int)ModuleStates.DRAFT || sharedModule.state == (int)ModuleStates.REOPENED))
            {
                return new { errorCode = (int)ModuleAccessabilityErrors.NOT_ACCESSIBLE };
            }
            var ioHelper = AppHelpers.getIoHelper();
            sharedModule.moduleDueDate = AppHelpers.getDateInUTCFormatForClient(sharedModule.moduleDueDate);
            sharedModule.moduleImageUrl = ioHelper.getAbsoluteUrl(sharedModule.moduleImageUrl, false);
            sharedModule.publishDate = AppHelpers.getDateInUTCFormatForClient(sharedModule.publishDate);
            sharedModule.isMappedUnderJourney = DBEntityHelper.isLearnerAndModuleMappedToJourney(userId, moduleId, Db);
            var partnerId = 0;

            if (sharedModule.moduleType == (int)ModuleTypes.MOOC)
            {
                var moocCourse = (from moocCourseCatalog in Db.MOOC_Course_Catalog
                                  where sharedModule.lessonId == moocCourseCatalog.MOOC_Course_ID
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
                                  }).FirstOrDefault();
                if (moocCourse != null)
                {
                    var hostName = Db.Organization_Information.First().Client_Url;
                    sharedModule.moocPartnerId = moocCourse.Partner_ID;
                    sharedModule.moocCourseProviderName = moocCourse.Partner_Name;
                    MOOCPartnerActionsManager moocPartnerActionsManager = new MOOCPartnerActionsManager(sharedModule.moduleId.ToString(), dbPointer, userId, accessTokenString);
                    var hostedModuleDetails = moocPartnerActionsManager.getHostedModuleDetails();
                    var isHostedModule = hostedModuleDetails != null && hostedModuleDetails.IsHostedModule;
                    sharedModule.isHostedModule = isHostedModule;
                    var moocUrls = SkillModule.getMoocModuleUrlForUser(hostName, currUser, moocCourse.Course_Url, (MoocPartners)moocCourse.Partner_ID, moocCourse.Course_Meta_Data, moocCourse.Meta_Data, moocCourse.Partner_Course_ID);
                    sharedModule.partnerRedirectUrl = moocUrls.partnerRedirectUrl;
                    sharedModule.enrollmentUrl = moocUrls.redirectUrl;
                    partnerId = moocCourse.Partner_ID;
                    if (!string.IsNullOrEmpty(moocCourse.Meta_Data))
                    {
                        var courseTypeMeta = JsonConvert.DeserializeObject<ModuleCourseTypeMetaData>(moocCourse.Meta_Data);
                        sharedModule.moduleTypeImageUrl = courseTypeMeta.imageUrl;
                    }
                }
            }
            else
            {
                var metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(sharedModule.metaInformation);
                if (metaInfoObject != null)
                {
                    var moocPartner = (from moocPartners in Db.MOOC_Partners
                                       where moocPartners.Partner_Id == (int)metaInfoObject.moduleCourseType
                                       select new
                                       {
                                           moocPartners.Partner_Name,
                                           moocPartners.Meta_Data
                                       }).FirstOrDefault();
                    if (moocPartner != null && !string.IsNullOrEmpty(moocPartner.Meta_Data))
                    {
                        var moocPartnerMetaObj = JsonConvert.DeserializeObject<MoocPartnerMeta>(moocPartner.Meta_Data);
                        sharedModule.moduleTypeImageUrl = moocPartnerMetaObj.imageUrl;
                        sharedModule.moocCourseProviderName = moocPartner.Partner_Name;
                        sharedModule.moocPartnerId = (int)metaInfoObject.moduleCourseType;
                    }
                }
            }

            var invitedBatchDetail = new ModuleBatch();
            if (sharedModule.moduleType == (int)ModuleTypes.CLASSROOM)
            {
                if (batchId != 0)
                {
                    invitedBatchDetail = (from batch in Db.Module_Batches
                                          where batch.Batch_Id == batchId
                                          select new ModuleBatch
                                          {
                                              batchId = batch.Batch_Id,
                                              batchName = batch.Batch_Name,
                                              batchStartDate = batch.Batch_Start_Date,
                                              batchEndDate = batch.Batch_End_Date,
                                              batchStatus = batch.Batch_Status,
                                              batchMetaData = batch.Batch_MetaData,
                                              iltBatchSessions = batch.Batch_Sessions.Select(a => new ILTBatchSession
                                              {
                                                  sessionId = a.Module_SessionRecord_Id,
                                                  sessionName = a.Session_Name,
                                                  sessionStartDate = a.Session_Start_Date,
                                                  sessionEndDate = a.Session_End_Date
                                              }).ToList()
                                          }).FirstOrDefault();
                    if (invitedBatchDetail != null)
                    {
                        invitedBatchDetail.batchStartDate = AppHelpers.getDateInUTCFormatForClient(invitedBatchDetail.batchStartDate);
                        invitedBatchDetail.batchEndDate = AppHelpers.getDateInUTCFormatForClient(invitedBatchDetail.batchEndDate);

                        invitedBatchDetail.iltBatchSessions.ForEach(session =>
                        {
                            session.sessionStartDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionStartDate);
                            session.sessionEndDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionEndDate);
                        });
                    }
                }
                else if (!String.IsNullOrEmpty(sharedModule.audienceMeta))
                {
                    var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(sharedModule.audienceMeta);

                    sharedModule.batchInfo = (from batch in Db.Module_Batches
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
                    sharedModule.isInWaitlist = audienceMeta.participantMode == (int)AudienceEnrollmentMode.WAITING;
                }
            }

            var learnerWalletApplicationSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.LEARNING_WALLET_CONFIGURATION, Db);
            var learnerWalletSettingObject = JsonConvert.DeserializeObject<LearningWalletConfiguration>(learnerWalletApplicationSetting.Setting_Value);
            var moduleInfo = new BasicModuleInfo { moduleId = sharedModule.moduleId };
            if (learnerWalletSettingObject.enabled)
            {
                if (sharedModule.moduleType == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(sharedModule.metaInformation))
                {
                    var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(sharedModule.metaInformation);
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
                moduleInfo = DBModuleEntityHelper.populateModulePrice(new BasicModuleInfo { moduleId = sharedModule.moduleId, moduleType = sharedModule.moduleType, moocPartnerId = partnerId }, providerModulePricings);
                sharedModule.modulePrice = moduleInfo.modulePrice;
                sharedModule.rewardPoint = moduleInfo.rewardPoint;
            }


            if (!toPreview && !isJourneyMode && !AccessHelper.canUserAccessModule(moduleId))
            {
                if (sharedModule.allowSelfEnrollment) // Checking whether the module is enrollable by self enrollment setting
                {
                    var modulesAfterFilter = DBEntityHelper.filterOutPerDiscoverabilitySettings(Db, new List<ModuleSearchingResult> { sharedModule }, userId);
                    if (modulesAfterFilter.Count() > 0) // Checking whether the module is enrollable by Discoverability
                    {
                        return new { errorCode = (int)ModuleAccessabilityErrors.NOT_ENROLLED, moduleData = sharedModule, invitedBatch = invitedBatchDetail };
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
            else
            {
                return new { moduleData = sharedModule, invitedBatch = invitedBatchDetail };
            }
        }

        [HttpGet, Route("api/module/getModulesForExploration/{skillId}/{takeCount}")]
        public ExplorableModulesCollection getModulesForExploration(int skillId, int takeCount)
        {

            return DBEntityHelper.getModulesForExploration(Db, userId, skillId, takeCount, dbPointer);
            // TODO: commented since the team logic to be built
            //get all peers;
            /*var peers = (from dbModules in Db.Module_Audiences
                         where dbModules.User_Id != userId
                               && moduleIdsIamRegistered.Contains(dbModules.Module_ID)
                         select dbModules.User_Id).Distinct().ToList();

            //get all modules which i am not registered and my peers are registered
            var allPeerModules = (from moduleAudience in Db.Module_Audiences
                join program in Db.Programs on moduleAudience.Modules.Skills.Program_Id equals program.Program_Id
                where !moduleIdsIamRegistered.Contains(moduleAudience.Module_ID) &&
                      (skillId == 0 || (skillId == -1 && mySkillIds.Contains(moduleAudience.Modules.Skill_ID)) ||
                       moduleAudience.Modules.Skill_ID == skillId) &&
                      publishedModuleStates.Contains(moduleAudience.Modules.Module_State) &&
                      peers.Contains(moduleAudience.User_Id)
                select new ModuleSearchResult
                {
                    moduleId = moduleAudience.Modules.Module_ID,
                    name = moduleAudience.Modules.Module_Name,
                    description = moduleAudience.Modules.Module_Description,
                    enrolledAlready = false,
                    lessonId = moduleAudience.Modules.Module_LessonId,
                    metaInformation = moduleAudience.Modules.Module_Metadata,
                    moduleType = moduleAudience.Modules.Module_Type,
                    skillId = moduleAudience.Modules.Skill_ID,
                    skillName = moduleAudience.Modules.Skills.Skill_Name,
                    programName = program.Program_Name
                }).DistinctBy(s => s.moduleId).ToList();

            allPeerModules = allPeerModules.OrderByDescending(m => m.moduleId).ToList();

            //below logic is used to remove COMPLETED Classroom modules from peermodules.
            foreach (var peerModule in allPeerModules)
            {
                if (peerModule.moduleType == (int)ModuleTypes.CLASSROOM && !string.IsNullOrEmpty(peerModule.metaInformation))
                {
                    var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(peerModule.metaInformation);
                    if (!moduleMeta.allowSelfEnrollment)
                    {
                        continue;
                    }
                }
                result.peerModules.Add(peerModule);
            }*/
        }


        [HttpPost, Route("api/module/updateAttachmentsUnderModule")]
        public List<FileAttachment> updateAttachmentsUnderModule(ModuleAttachmentRequest request)
        {
            var tempAttachmentsCollection = new List<File_Attachments>();
            var attachments = new List<FileAttachment>();
            foreach (var file in request.fileDetails)
            {
                var fileAttachmentRecord = Db.File_Attachments.Create();
                fileAttachmentRecord.Attachment_Context_Id = request.moduleId;
                fileAttachmentRecord.Attachment_Context_Type = (int)ContextTypes.MODULE_ATTACHMENT;
                fileAttachmentRecord.Orginal_File_Url = file.url;
                fileAttachmentRecord.File_Extn = file.fileExtension;
                fileAttachmentRecord.Is_Downloadable = true;
                fileAttachmentRecord.Attachment_MetaData = "";
                fileAttachmentRecord.Updated_On = DateTime.UtcNow;
                fileAttachmentRecord.Uploaded_By = userId;
                Db.File_Attachments.Add(fileAttachmentRecord);
                tempAttachmentsCollection.Add(fileAttachmentRecord);
                attachments.Add(new FileAttachment
                {
                    fileUrl = file.url,
                    fileExtension = fileAttachmentRecord.File_Extn,
                    attachmentMetaData = fileAttachmentRecord.Attachment_MetaData,
                    isDownloadable = fileAttachmentRecord.Is_Downloadable,
                    fileSize = file.fileSize
                });
            }

            Db.SaveChanges();
            tempAttachmentsCollection.ForEach((attachment) =>
            {
                attachments.ElementAt(tempAttachmentsCollection.IndexOf(attachment)).attachmentId = attachment.Attachment_Id;
            });
            return attachments;
        }


        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/module/getSkillMasterModules")]
        public ExplorableModulesCollection getSkillMasterModules(ModuleSearchRequest request)
        {
            var trainerModuleSearchQuery = DBEntityHelper.getTrainerModulesSearchQuery(request, Db, userId);
            var trainerModules = trainerModuleSearchQuery.ToList();
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            trainerModules = DBEntityHelper.curateSearchResults(Db, currUser, trainerModules, false, request.isJourneyMode);

            // Below flow is for UDF filterling for trainer search
            var currentUserRestrictions = Db.Admin_User_Data_Access_Restrictions
                                                .Where(r => r.Admin_User_Id == userId)
                                                .GroupBy(r => r.Field_Id)
                                                .Select(entry => new AllowedFieldListItemIds
                                                {
                                                    fieldId = entry.Key,
                                                    listItemIds = entry.Select(value => value.List_Item_Id).ToList()
                                                }).ToList();

            if (currUser.doesUserhasAdminRights() && currentUserRestrictions.Any())
            {
                var modulesToBeCheckedForTargetAudienceMatch = trainerModules.Where(module =>
                {
                    return module.author != userId && module.discoverabilityData.udfValues.Any();
                }).ToList();

                List<int> moduleIdsToExclude = new List<int>();

                if (modulesToBeCheckedForTargetAudienceMatch.Any())
                {
                    modulesToBeCheckedForTargetAudienceMatch.ForEach(module =>
                    {
                        bool isAllowed = currentUserRestrictions.All(userRestriction =>
                        {
                            return module.discoverabilityData.udfValues.Any(a => { return a.fieldId == userRestriction.fieldId && userRestriction.listItemIds.Contains(a.listItemId); });
                        });

                        if (!isAllowed)
                        {
                            moduleIdsToExclude.Add(module.moduleId);
                        }
                    });
                }
                trainerModules = trainerModules.Where(a => !moduleIdsToExclude.Contains(a.moduleId)).ToList();
            }

            trainerModules = trainerModules.OrderByDescending(m => m.moduleId).ToList();

            var modulesToReturn = new List<ModuleSearchingResult>();
            trainerModules.ForEach(a =>
            {
                a.moduleDueDate = AppHelpers.getDateInUTCFormatForClient(a.moduleDueDate);
                if (request.isJourneyMode && a.moduleType == (int)ModuleTypes.LIVE && !string.IsNullOrEmpty(a.metaInformation))
                {
                    var moduleMeta = System.Web.Helpers.Json.Decode(a.metaInformation);
                    if (moduleMeta.scheduledDate != null)
                    {
                        modulesToReturn.Add(a);
                    }
                }
                else
                {
                    modulesToReturn.Add(a);
                }
                if (request.isActivitySearch)
                {
                    a.matchedActivityName = a.matchedActivities.FirstOrDefault().name;
                }
            });

            var result = new ExplorableModulesCollection
            {
                recommendedModules = modulesToReturn
            };

            return result;
        }


        [HttpGet, Route("api/module/getTrendingModules")]
        public List<ModuleSearchingResult> getTrendingModules()
        {
            return DBModuleEntityHelper.getTrendingModules(getDBConnectionToUseForHomePageData(), userId, false);
        }

        [HttpGet, Route("api/module/getModuleRecommendations/{moduleId}")]
        public ModuleRecommendations getModuleRecommendations(int moduleId)
        {
            double timespan = DateTime.UtcNow.Subtract(DateTime.MinValue).TotalMilliseconds;
            string token = JwtHelper.GenerateToken(timespan.ToString());
            const string AND = "AND";
            var searchData = new
            {
                data = new
                {
                    timestamp = timespan
                },
                parameters = new object[]
                {
                    new { name = "partitionKey", value = CosmosPartitionKey.SIMILAR_COURSES_DOCUMENTS, logicalCondition = AND },
                    new { name = "documentType", value = CosmosDocumentTypes.SIMILAR_COURSES, logicalCondition = AND },
                    new { name = "clientIdentifier", value = dbPointer.ToLower(), logicalCondition = AND },
                    new { name = "moduleId", value = moduleId}
                }
            };

            var webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["function-token"] = token
                },
                Encoding = Encoding.UTF8
            };

            string response = webClient.UploadString($"{CustomConfigurationProvider.AppSettings("CosmosGetUrl")}", "POST", JsonConvert.SerializeObject(searchData));
            dynamic responseObj = JsonConvert.DeserializeObject(response);
            var moduleScores = new Dictionary<int, float>();
            var similar = new List<int>();
            var rec1 = new List<int>();
            var rec2 = new List<int>();
            foreach (var doc in responseObj.Documents)
            {
                if (doc.similar != null)
                {
                    foreach (var similarModule in doc.similar)
                    {
                        similar.Add((int)similarModule.id);
                        moduleScores[(int)similarModule.id] = (float)similarModule.score;
                    }
                }
                if (doc.rec1 != null)
                {
                    foreach (var similarModule in doc.rec1)
                    {
                        rec1.Add((int)similarModule.id);
                        moduleScores[(int)similarModule.id] = (float)similarModule.score;
                    }
                }
                if (doc.rec2 != null)
                {
                    foreach (var similarModule in doc.rec2)
                    {
                        rec2.Add((int)similarModule.id);
                        moduleScores[(int)similarModule.id] = (float)similarModule.score;
                    }
                }
            }

            var publishedModuleStates = new List<int>
            {
                (int) ModuleStates.PUBLISHED,
                (int) ModuleStates.REPUBLISHED
            };

            // Get all modules which user is not enrolled
            var allModuleIds = moduleScores.Keys.ToList();
            var recommendedModules = (from module in Db.Modules
                                      join program in Db.Programs on module.Skills.Program_Id equals program.Program_Id
                                      where allModuleIds.Contains(module.Module_ID) && module.Module_Author != userId &&
                                      module.Allow_Self_Enrollment && !module.Module_Auto_Publish &&
                                      !module.Module_Audiences.Any(audience => audience.User_Id == userId) &&
                                      (module.Module_Type == (int)ModuleTypes.LIVE || publishedModuleStates.Contains(module.Module_State))
                                      select new ModuleSearchingResult
                                      {
                                          moduleId = module.Module_ID,
                                          name = module.Module_Name,
                                          description = module.Module_Description,
                                          rating = module.Average_Rating,
                                          preRequisiteCount = module.Module_Prerequisites.Count(),
                                          isEnrolledAlready = false,
                                          completedLearnersCount = module.Module_Audiences.Count(audience => audience.Is_Complete),
                                          allLearnersCount = module.Module_Audiences.Count(),
                                          isEnrolledInSkill = module.Skills.Skill_Users_Mapping.Any(m => m.User_Id == userId && m.User_Context_Id == (int)SkillEngagementTypes.LEARNER),
                                          targetCompetencyLevel = 0,
                                          lessonId = module.Module_LessonId,
                                          metaInformation = module.Module_Metadata,
                                          moduleType = module.Module_Type,
                                          skillId = module.Skill_ID,
                                          allowSelfEnrollment = module.Allow_Self_Enrollment,
                                          skillName = module.Skills.Skill_Name,
                                          programName = program.Program_Name,
                                          programType = program.Program_Type,
                                          publishDate = module.Module_Publish_Date,
                                          moduleDueDate = module.Module_Due_Date,
                                          moduleImageUrl = module.Module_Image_URL,
                                          discoverabilityData = new DiscoverabilitySettings
                                          {
                                              isSelfEnrollmentAllowed = module.Allow_Self_Enrollment,
                                              competencyLevel = module.Target_Competency_Level,
                                              searchKeyWords = module.Search_Keywords,
                                              moduleTags = module.Module_Tag_Mapping.Select(tag => new ModuleTag
                                              {
                                                  tagId = tag.Module_Tags.Tag_Id,
                                                  tagName = tag.Module_Tags.Tag_Name,
                                                  isPrimary = tag.Module_Tags.Is_Primary
                                              }).ToList()
                                          }
                                      }).ToList();
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            recommendedModules = DBEntityHelper.curateSearchResults(Db, currUser, recommendedModules, false);
            recommendedModules.ForEach(m =>
            {
                m.searchScore = moduleScores[m.moduleId];
                m.moduleDueDate = AppHelpers.getDateInUTCFormatForClient(m.moduleDueDate);
            });
            return new ModuleRecommendations
            {
                similar = recommendedModules.Where(m => similar.Contains(m.moduleId)).OrderByDescending(m => m.searchScore).ToList(),
                sameTrack = recommendedModules.Where(m => rec1.Contains(m.moduleId)).OrderByDescending(m => m.searchScore).ToList(),
                interesting = recommendedModules.Where(m => rec2.Contains(m.moduleId)).OrderByDescending(m => m.searchScore).ToList()
            };
        }

        // [IsUserSkillMasterforSkill] -- Commented temporarily, will be uncommented after implementing the filter with the querystring parameter
        [HttpGet, Route("api/module/getModulesDetailWithSkillAndProgram")]
        public ModulesDetailWithSkillAndProgram getModulesDetailWithSkillAndProgram()
        {
            int skillId = int.TryParse(Request.GetQueryString("skillId"), out skillId) ? skillId : 0;
            var skillInfo = (from skill in Db.Skills
                             join program in Db.Programs on skill.Program_Id equals program.Program_Id
                             where skill.Skill_ID == skillId
                             select new SkillInfo
                             {
                                 skillId = skill.Skill_ID,
                                 name = skill.Skill_Name,
                                 description = skill.Skill_Description,
                                 imageUrl = skill.Skill_Image_URL,
                                 programId = skill.Program_Id,
                                 programName = program.Program_Name
                             }).FirstOrDefault();
            var modulesDetail = getSkillDetailsSummaryForSkillMaster(skillId);
            return new ModulesDetailWithSkillAndProgram { modules = modulesDetail, skillDetail = skillInfo };
        }

        [HttpGet, Route("api/mooc/url/{moduleId}")]
        public MoocCourseUrls GetMoocModuleUrl(int moduleId)
        {
            var user = DBEntityHelper.getLoggedInUser(userId, Db);
            var moocCourse = (from dbModule in Db.Modules
                              join dbMooc in Db.MOOC_Course_Catalog on dbModule.Module_LessonId equals dbMooc.MOOC_Course_ID
                              where dbModule.Module_ID == moduleId
                              select new
                              {
                                  dbMooc.Course_Url,
                                  dbMooc.Course_Meta_Data,
                                  dbMooc.MOOC_Partners.Partner_Id,
                                  dbMooc.MOOC_Partners.Meta_Data,
                                  dbMooc.Partner_Course_ID
                              }).FirstOrDefault();

            if (moocCourse == null)
            {
                throw AppHelpers.generateHttpException(HttpStatusCode.NotFound, "Module not found.");
            }

            switch (moocCourse.Partner_Id)
            {
                case (int)MoocPartners.ANALYTICS_VIDHYA:
                    var message = "";
                    try
                    {
                        using (var webclient = new WebClient())
                        {
                            webclient.Headers.Add("Content-Type", "application/json");
                            webclient.Headers.Add("Authorization", "Token 01df2bce6e9df4745aedabf238c2467c3e8f4db1");
                            var response = webclient.UploadString("https://id.analyticsvidhya.com/client/disprz/get-unique-course-url",
                                JsonConvert.SerializeObject(new
                                {
                                    email = user.Email,
                                    client_id = "31ce5b04-9eb7-4869-90d6-3d859ffc4f9a",
                                    course_id = moocCourse.Partner_Course_ID
                                }));

                            var responseObj = JsonConvert.DeserializeObject<AnalyticsVidhyaResponse>(response);
                            message = responseObj?.message;
                            if (responseObj.success && responseObj.data != null)
                            {
                                return new MoocCourseUrls
                                {
                                    redirectUrl = responseObj.data.redirect_url,
                                    partnerRedirectUrl = responseObj.data.redirect_url
                                };
                            }

                            throw new Exception("Url generation failed");
                        }
                    }
                    catch (Exception ex)
                    {
                        LogHelper.logError($"Exception in ANALYTICS VIDHYA url generation", ex, new { moduleId, userId, message }, dbPointer);
                        return new MoocCourseUrls
                        {
                            redirectUrl = "",
                            partnerRedirectUrl = ""
                        };
                    }


                case (int)MoocPartners.HIVE:
                    // to avoid extra configuration, added iv and key inside mooc link
                    Uri uri = new Uri(moocCourse.Course_Url);
                    var querystring = HttpUtility.ParseQueryString(uri.Query);
                    string key = querystring.Get("key");
                    string iv = querystring.Get("iv");
                    querystring.Remove("key");
                    querystring.Remove("iv");

                    var token = AppHelpers.doHiveAESCBCEncryption(
                                                                  $"{user.UserName},{user.FirstName},{(string.IsNullOrEmpty(user.LastName) ? "-" : user.LastName)},{user.Email},{moocCourse.Partner_Course_ID},{DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()}",
                                                                  key,
                                                                  iv
                                                                  );
                    return new MoocCourseUrls
                    {
                        redirectUrl = $"{uri.GetLeftPart(UriPartial.Path)}?Secretkey={(querystring.Get("Secretkey"))}&Token={Uri.EscapeDataString(token)}",
                        partnerRedirectUrl = $"{uri.GetLeftPart(UriPartial.Path)}?Secretkey={(querystring.Get("Secretkey"))}&Token={Uri.EscapeDataString(token)}"
                    };
                case (int)MoocPartners.DISPRZLTI:

                    return new MoocCourseUrls
                    {
                        redirectUrl = $"{moocCourse.Course_Url}/disprzSync/handleLTI?token={HttpUtility.UrlEncode(accessTokenString)}&resourceLinkId={moocCourse.Partner_Course_ID}",
                        partnerRedirectUrl = $"{moocCourse.Course_Url}/disprzSync/handleLTI?token={HttpUtility.UrlEncode(accessTokenString)}&resourceLinkId={moocCourse.Partner_Course_ID}"
                    };
                default:
                    var partnerRedirectUrl = DBEntityHelper.GetPartnerRedirectUrlV2(moduleId);

                    var orgUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
                    if (!Enum.TryParse(moocCourse.Partner_Id.ToString(), out MoocPartners partner))
                    {
                        partner = MoocPartners.NONE;
                    }
                    var moocUrl = SkillModule.getMoocModuleUrlForUser(orgUrl,
                                                                      user,
                                                                      string.IsNullOrWhiteSpace(partnerRedirectUrl)
                                                                      ? moocCourse.Course_Url
                                                                      : partnerRedirectUrl,
                                                                      partner,
                                                                      moocCourse.Course_Meta_Data,
                                                                      moocCourse.Meta_Data,
                                                                      moocCourse.Partner_Course_ID);

                    return new MoocCourseUrls
                    {
                        partnerRedirectUrl = moocUrl.partnerRedirectUrl,
                        redirectUrl = moocUrl.redirectUrl
                    };
            }
        }

        #region versioning
        /// <summary>
        /// Get all version details of a module for an user.
        /// </summary>
        /// <param name="moduleId">The parent module ID of the module.</param>
        /// <returns>List of module versions if successful</returns>
        [HttpGet, Route("api/module/{moduleId}/versions")]
        public async Task<List<VersionDetail>> GetMaxAndEnrolledModuleVersionsForLearnerAsync(int moduleId)
        {
            var versionList = new List<VersionDetail>();
            bool isVersionEnabled = AppHelpers.IsVersionEnabled(dbPointer);
            if (isVersionEnabled)
            {
                bool isLearnerSearchView = false;
                string isLearnerSearchViewQueryString = Request.GetQueryString("isLearnerSearchView");

                if (!string.IsNullOrEmpty(isLearnerSearchViewQueryString))
                {
                    bool.TryParse(isLearnerSearchViewQueryString, out isLearnerSearchView);
                }

                var moduleDetails = (from module in Db.Modules
                                     where module.Module_ID == moduleId
                                     select new
                                     {
                                         moduleId = module.Module_ID,
                                         moduleType = module.Module_Type,
                                         parentModuleId = module.Parent_Module_Id,
                                         metaData = module.Module_Metadata
                                     }).FirstOrDefault();

                if (moduleDetails != null && moduleDetails.moduleType == (int)ModuleTypes.SELFPACED)
                {
                    var moduleMeta = (!string.IsNullOrEmpty(moduleDetails.metaData)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleDetails.metaData) : new ClassRoomMetaData();

                    if (moduleDetails.parentModuleId != null && moduleDetails.parentModuleId != 0 && moduleMeta.versionSetting.isVersionEnabled)
                    {
                        if (isLearnerSearchView)
                        {
                            versionList = DBModuleEntityHelper.GetMaxAndEnrolledModuleVersionsForLearner((int)moduleDetails.parentModuleId, userId, dbPointer);
                        }
                        else
                        {
                            versionList = DBModuleEntityHelper.GetVersionDetailForModule(new List<int>() { moduleId }, dbPointer, (int)moduleDetails.parentModuleId);
                        }
                    }
                }
            }
            return versionList;
        }
        #endregion

    }



    public class AiSearchResults
    {
        public IntentModel intent { get; set; }

        public SearchEntity[] entities { get; set; }

        public string text { get; set; }
    }

    public class SearchEntity
    {
        public string entity { get; set; }

        public string value { get; set; }

        public int start { get; set; }
        public int end { get; set; }

        public string extractor { get; set; }
    }

    public class IntentModel
    {
        public string name { get; set; }

        public double confidence { get; set; }
    }

    public class AudienceAnalyticsRequest
    {
        public int limit { get; set; }
        public int offset { get; set; }
        public string[] sortBy { get; set; }
        public string order { get; set; }
        public bool details { get; set; }
        public int moduleType { get; set; }
        public ModuleCompletionStates completionStatus { get; set; }
        public UserSearchRequest userSearchRequest { get; set; }
        public int moduleId { get; set; }
        public int userStatus { get; set; }
    }

    public class ExportAudienceAnalytics : FileDetail
    {
        public AudienceAnalyticsRequest analyticsRequest { get; set; }
        public UserSearchRequest userSearchRequest { get; set; }
        public string completionStatus { get; set; }
        public string moduleName { get; set; }
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }
        public List<ExcelField> excelColumns { get; set; }
        public bool displayTime { get; set; }
    }

    #endregion


}