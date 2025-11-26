using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Extensions;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Dynamic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Authorization.User;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs.Buzz;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.LiveAPI;
using WebApiService.DTOs.MyJourney;
using WebApiService.DTOs.Notification;
using WebApiService.Errors;
using WebApiService.Models;
using WebApiService.Models.UserSession;
using WebApiService.SQLFiles;
using WebApiService.Utils;

namespace WebApiService.Controllers
{
    public class MyJourneyController : AppApiController
    {
        readonly ISqlFileHelper _sqlFileHelper;
        readonly IDapperHelper _dapperHelper;
        public MyJourneyController(ISqlFileHelper sqlFileHelper, IDapperHelper dapperHelper)
        {
            _sqlFileHelper = sqlFileHelper;
            _dapperHelper = dapperHelper;
        }
        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/myJourney/getJourneyListing")]
        public List<JourneyEntity> getJourneyListing()
        {
            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);

            bool isSubAdmin = DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            bool forSuperAdmin = currentUser.doesUserhasAdminRights() && !isSubAdmin;
            var subAdminControlledUserIds = new List<int>();
            var journeyUsersCountForSubAdmin = new List<JourneyUsersCount>();

            List<JourneyEntity> toReturn = new List<JourneyEntity>();

            var journeyList = (from journeyItem in Db.Learner_Journeys
                               join author in Db.Users on journeyItem.Created_By equals author.User_Id
                               where (forSuperAdmin || journeyItem.Created_By == userId || (isSubAdmin && journeyItem.Journey_Users.Count > 0))
                               select new JourneyDetailObject()
                               {
                                   journeyName = journeyItem.Journey_Name,
                                   journeyId = journeyItem.Journey_Id,
                                   journeyDescription = journeyItem.Journey_Description,
                                   usersCount = journeyItem.Journey_Users.Count,
                                   journeyDays = journeyItem.Duration_Days,
                                   journeyMetaData = journeyItem.Journey_MetaData,
                                   journeyType = journeyItem.Journey_Type,
                                   status = journeyItem.Journey_Users.Count > 0 ? (int)MyJourneyStatus.APPROVED : 0,
                                   createdBy = journeyItem.Created_By,
                                   authorFullName = author.Display_Name,
                                   moduleCount = Db.Journey_Mandatory_Learning.Count(item => item.Journey_Id == journeyItem.Journey_Id),
                                   managerCommentsJson = ""
                               }).ToList();
            var journeyIdList = journeyList.Select(j => j.journeyId).ToList();

            if (isSubAdmin)
            {
                subAdminControlledUserIds = Db.getAdminRestrictedUsers(userId).Select(a => a.User_Id).ToList();


                journeyUsersCountForSubAdmin= _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetJourneyUserSubAdminCount), queries =>
                {
                    return _dapperHelper.QueryList<JourneyUsersCount>(queries, new { userIdsJson = JsonConvert.SerializeObject(subAdminControlledUserIds) }, Db.DbPointer);
                });
            }

            var journeyModuleImageListing = new List<JourneyModuleImageListing>();
            journeyModuleImageListing = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetMandatoryItemsForJourney), queries =>
            {
                return _dapperHelper.QueryList<JourneyModuleImageListing>(queries, new { journeyIdList= JsonConvert.SerializeObject(journeyIdList) }, Db.DbPointer);
            });
            var ioHelper = AppHelpers.getIoHelper();
            foreach (var journey in journeyList)
            {
                if (!string.IsNullOrEmpty(journey.journeyMetaData))
                {
                    var journeyMeta = JsonConvert.DeserializeObject<JourneyMetaData>(journey.journeyMetaData);
                    if (journeyMeta.isPushedJourney)
                    {
                        toReturn.Add(journey);
                    }
                }
                else //For old journeys
                {
                    toReturn.Add(journey);
                }
                bool author = journey.createdBy == userId;
                if (isSubAdmin)
                {
                    var currentJourneyDetail = journeyUsersCountForSubAdmin.Find(juc => juc.journeyId == journey.journeyId);

                    journey.usersCount = currentJourneyDetail == null ? 0 : currentJourneyDetail.journeyUsersCount;
                    if (journey.usersCount > 0)
                    {
                        journey.isReadOnly = !author;
                    }
                    else if (journey.usersCount == 0 && !author)
                    {
                        toReturn.Remove(journey);
                    }
                }

                var journeyModuleImages = journeyModuleImageListing.Find(jm => jm.journeyId == journey.journeyId).moduleDetails;

                if (!string.IsNullOrEmpty(journeyModuleImages))
                {
                    journey.journeyModuleImages = JsonConvert.DeserializeObject<List<ModuleTypeAndImage>>(journeyModuleImages);
                }

                journey.journeyModuleImages = journey.journeyModuleImages.Skip(0).Take(4).ToList(); // Getting upto 4 module images per Journey for API response

                var relevantMoocCourseIds = journey.journeyModuleImages
               .Where(record => record.moduleType == (int)ModuleTypes.MOOC)
               .Select(record => record.lessonId).ToList();

                var relevantMoocCourses = new List<ModuleTypeAndImage>();

                if (relevantMoocCourseIds.Any())
                {
                    relevantMoocCourses = (from moocCourse in Db.MOOC_Course_Catalog
                                           where relevantMoocCourseIds.Contains(moocCourse.MOOC_Course_ID)
                                           select new ModuleTypeAndImage { lessonId = moocCourse.MOOC_Course_ID, moduleImageUrl = moocCourse.Course_Poster_Image }).ToList();
                }

                journey.journeyModuleImages.ForEach(obj =>
                {
                    if (obj.moduleType == (int)ModuleTypes.MOOC)
                    {
                        var moocCourse = relevantMoocCourses.Where(a => a.lessonId == obj.lessonId).FirstOrDefault();
                        obj.moduleImageUrl = moocCourse != null ? moocCourse.moduleImageUrl : "";
                    }
                    obj.moduleImageUrl = ioHelper.getAbsoluteUrl(obj.moduleImageUrl, false);
                });
            }
            return toReturn;
        }


        [HttpGet, Route("api/myJourney/getJourneyListingForLearner")]
        public List<JourneyEntity> getJourneyListingForLearner()
        {
            List<JourneyEntity> toReturn = new List<JourneyEntity>();

            var journeyList = (from journeyItem in Db.Learner_Journeys
                               join journeyStatusItem in Db.Journey_Users
                               on journeyItem.Journey_Id equals journeyStatusItem.Journey_Id
                               into journeyCollection
                               from journeyData in journeyCollection.DefaultIfEmpty()
                               where (journeyItem.Created_By == userId || journeyData.User_Id == userId)
                               select new JourneyEntity()
                               {
                                   journeyName = journeyItem.Journey_Name,
                                   journeyId = journeyItem.Journey_Id,
                                   journeyDescription = journeyItem.Journey_Description,
                                   journeyDays = journeyItem.Duration_Days,
                                   status = journeyData != null ? journeyData.Status : 0,
                                   journeyMetaData = journeyItem.Journey_MetaData,
                                   moduleCount = journeyItem.Journey_Modules.Count(a => a.Order_No != 0 && a.Order_No != null),
                                   createdBy = journeyItem.Created_By,
                                   journeyType = journeyItem.Journey_Type,
                                   managerCommentsJson = ""
                               }).Distinct().ToList();

            foreach (var journey in journeyList)
            {
                if (journey.createdBy == userId && !string.IsNullOrEmpty(journey.journeyMetaData))
                {
                    var journeyMeta = JsonConvert.DeserializeObject<JourneyMetaData>(journey.journeyMetaData);
                    if (!journeyMeta.isPushedJourney)
                    {
                        toReturn.Add(journey);
                    }
                }
                else
                {
                    toReturn.Add(journey);
                }

            }

            return toReturn;
        }


        [HttpGet, Route("api/myJourney/getJourneysDetailForLearner")]
        public List<ManagerJourneyEntity> getJourneysDetailForLearner()
        {
            var dbToUse = getDBConnectionToUseForHomePageData();
            var currUser = DBEntityHelper.getLoggedInUser(userId, dbToUse);
            var liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(dbToUse, dbPointer);
            var toReturn = new List<ManagerJourneyEntity>();
            var learnerJourneyItems = (from journeyInfo in dbToUse.Learner_Journeys
                                       join journeyStatusItem in dbToUse.Journey_Users
                                           on new { journeyId = journeyInfo.Journey_Id } equals
                                           new { journeyId = journeyStatusItem.Journey_Id }
                                           into journeyCollection
                                       from journeyData in journeyCollection.DefaultIfEmpty()
                                       where journeyData.User_Id == userId
                                       && journeyInfo.Journey_Type == (int)JourneyTypes.NORMAL
                                       select new ManagerJourneyEntity
                                       {
                                           journeyId = journeyInfo.Journey_Id,
                                           journeyName = journeyInfo.Journey_Name,
                                           journeyDescription = journeyInfo.Journey_Description,
                                           journeyDays = journeyInfo.Duration_Days,
                                           journeyMetaData = journeyInfo.Journey_MetaData,
                                           createdBy = journeyInfo.Created_By,
                                           journeyType = journeyInfo.Journey_Type,
                                           journeyUserMetaData = journeyData.Journey_User_Meta,
                                           status = journeyData.Status
                                       }).ToList();

            if (learnerJourneyItems.Any())
            {
                var ioHelper = AppHelpers.getIoHelper();
                var queryableJourneyIds = learnerJourneyItems.Select(a => a.journeyId).AsQueryable();
                var journeyModules = (from moduleItem in dbToUse.Journey_Modules
                                      join journeyId in queryableJourneyIds on moduleItem.Journey_Id equals journeyId
                                      join module in dbToUse.Modules on moduleItem.Module_Id equals module.Module_ID
                                      join moduleAudience in dbToUse.Module_Audiences
                                          on new { moduleId = moduleItem.Module_Id, learnerUserId = userId }
                                          equals new { moduleId = moduleAudience.Module_ID, learnerUserId = moduleAudience.User_Id }
                                          into moduleAudienceRecords
                                      from moduleAudienceRecord in moduleAudienceRecords.DefaultIfEmpty()
                                      join skillUserMappings in dbToUse.Skill_Users_Mapping
                                          on new { skillId = module.Skill_ID, learnerUserId = userId, userContextId = (int)UserContexts.LEARNER }
                                          equals new { skillId = skillUserMappings.Skill_ID, learnerUserId = skillUserMappings.User_Id, userContextId = skillUserMappings.User_Context_Id }
                                          into skillUserMappings
                                      from skillMappings in skillUserMappings.DefaultIfEmpty()
                                      select new JourneyModule
                                      {
                                          moduleId = moduleItem.Module_Id,
                                          journeyId = journeyId,
                                          name = module.Module_Name,
                                          estimatedTime = module.Module_Est_Time,
                                          author = module.Module_Author,
                                          moduleImageUrl = module.Module_Image_URL,
                                          description = module.Module_Description,
                                          skillName = module.Skills.Skill_Name,
                                          publishDate = module.Module_Publish_Date ?? module.Updated_On,
                                          skillId = module.Skill_ID,
                                          moduleType = module.Module_Type,
                                          activityCount = module.Module_Activity_Count,
                                          journeyModuleKey = moduleItem.Journey_Module_Key,
                                          isSequenced = (moduleItem.Order_No != 0 || moduleItem.Order_No != null),
                                          state = module.Module_State,
                                          orderNo = moduleItem.Order_No,
                                          moduleDueDate = module.Module_Due_Date,
                                          lessonId = module.Module_LessonId,
                                          moduleMeta = module.Module_Metadata,
                                          metaInformation = module.Module_Metadata,
                                          isAccessible = true,
                                          moduleState = module.Module_State,
                                          isAssigned = (moduleAudienceRecord != null),
                                          currUserCompletion = (moduleAudienceRecord != null ? moduleAudienceRecord.Completion_Percentage : 0),
                                          learnerStatus = moduleAudienceRecord != null ?
                                              (moduleAudienceRecord.Is_Complete ? 3 :
                                                  (moduleAudienceRecord.Completion_Percentage > 0 ? 2 : 1)) : 1,
                                          moduleCompletionDate = moduleAudienceRecord != null ? moduleAudienceRecord.Completed_On : null,
                                          moduleCompletionDueDate = moduleAudienceRecord != null ? (Nullable<DateTime>)moduleAudienceRecord.Completion_Due_Date : null,
                                          participantModuleMeta = moduleAudienceRecord != null ? moduleAudienceRecord.Audience_Metadata : null,
                                          isEnrolledInSkill = skillMappings != null
                                      }).Distinct().ToList();

                // If client is rudolphfoods and user's curr language is not english
                if (dbPointer.ToLower() == "rudolphfoods" && currLanguage.ToLower() != "en")
                {
                    // Getting equivalent modules for user in that language
                    var journeyModuleIds = journeyModules.Select(m => m.moduleId).ToList();
                    using (var webClient = new WebClient { Headers = { ["Content-type"] = "application/json" } })
                    {
                        string response = "";
                        try
                        {
                            response = webClient.UploadString(
                                "https://slidegous.disprz.com/ModuleMapper/api/module/getModules",
                                JsonConvert.SerializeObject(new
                                {
                                    lang = "en",
                                    moduleIds = journeyModuleIds
                                }));
                        }
                        catch (Exception ex)
                        {
                            response = "";
                        }

                        if (!String.IsNullOrEmpty(response))
                        {
                            var localeModuleIds = JsonConvert.DeserializeObject<List<int>>(response);
                            var noTranslationNeeded = journeyModuleIds.All(localeModuleIds.Contains) && journeyModuleIds.Count() == localeModuleIds.Count;
                            if (!noTranslationNeeded)
                            {
                                var localeModulesInfo = (from module in dbToUse.Modules
                                                         join moduleAudience in dbToUse.Module_Audiences
                                                             on new { moduleId = module.Module_ID, learnerUserId = userId }
                                                             equals new { moduleId = moduleAudience.Module_ID, learnerUserId = moduleAudience.User_Id }
                                                             into moduleAudienceRecords
                                                         from moduleAudienceRecord in moduleAudienceRecords.DefaultIfEmpty()
                                                         where localeModuleIds.Contains(module.Module_ID)
                                                         select new JourneyModule()
                                                         {
                                                             moduleId = module.Module_ID,
                                                             name = module.Module_Name,
                                                             estimatedTime = module.Module_Est_Time,
                                                             author = module.Module_Author,
                                                             moduleImageUrl = module.Module_Image_URL,
                                                             description = module.Module_Description,
                                                             skillName = module.Skills.Skill_Name,
                                                             publishDate = module.Module_Publish_Date ?? module.Updated_On,
                                                             skillId = module.Skill_ID,
                                                             moduleType = module.Module_Type,
                                                             activityCount = module.Module_Activity_Count,
                                                             //journeyModuleKey = moduleItem.Journey_Module_Key,
                                                             //isSequenced = (moduleItem.Order_No != 0 || moduleItem.Order_No != null),
                                                             state = module.Module_State,
                                                             //orderNo = moduleItem.Order_No,
                                                             moduleDueDate = module.Module_Due_Date,
                                                             lessonId = module.Module_LessonId,
                                                             moduleMeta = module.Module_Metadata,
                                                             metaInformation = module.Module_Metadata,
                                                             isAccessible = true,
                                                             moduleState = module.Module_State,
                                                             isAssigned = (moduleAudienceRecord != null),
                                                             currUserCompletion = (moduleAudienceRecord != null ? moduleAudienceRecord.Completion_Percentage : 0),
                                                             learnerStatus = moduleAudienceRecord != null ?
                                                                 (moduleAudienceRecord.Is_Complete ? 3 :
                                                                     (moduleAudienceRecord.Completion_Percentage > 0 ? 2 : 1)) : 1,
                                                             moduleCompletionDate = moduleAudienceRecord != null ? moduleAudienceRecord.Completed_On : null,
                                                             moduleCompletionDueDate = moduleAudienceRecord != null ? (Nullable<DateTime>)moduleAudienceRecord.Completion_Due_Date : null,
                                                             participantModuleMeta = moduleAudienceRecord != null ? moduleAudienceRecord.Audience_Metadata : null
                                                         }).ToList();

                                // copy missing journey props into localeModulesInfo from journeyModules
                                var translatedJourneyModules = new List<JourneyModule>();
                                for (int i = 0; i < journeyModules.Count(); i++) // Iterating thru journeyModules to retain the ordering
                                {
                                    var journeyModule = journeyModules[i];
                                    var moduleIdToLookup = journeyModule.moduleId;
                                    var pos = journeyModuleIds.IndexOf(moduleIdToLookup);
                                    if (pos >= 0)
                                    {
                                        var equivalentLocaleModuleId = localeModuleIds[pos];
                                        var localeModule = AppHelpers.deepCloneObject(localeModulesInfo.FirstOrDefault(lm => lm.moduleId == equivalentLocaleModuleId));
                                        if (localeModule != null)
                                        {
                                            localeModule.journeyModuleKey = journeyModule.journeyModuleKey;
                                            localeModule.isSequenced = journeyModule.isSequenced;
                                            localeModule.journeyId = journeyModule.journeyId;
                                            localeModule.orderNo = journeyModule.orderNo;
                                            translatedJourneyModules.Add(localeModule);
                                        }
                                        else
                                        {
                                            translatedJourneyModules.Add(journeyModule);
                                        }
                                    }
                                    else
                                    {
                                        translatedJourneyModules.Add(journeyModule);
                                    }
                                }
                                journeyModules = translatedJourneyModules;
                            }
                        }
                    }
                }

                var classroomModuleIds = journeyModules.Where(a => a.moduleType == (int)ModuleTypes.CLASSROOM).Select(b => b.moduleId).ToList();
                List<JourneyMetaObject> classroomBatches = new List<JourneyMetaObject>();
                List<ModuleBatch> classroomBatchesForTrainer = new List<ModuleBatch>();
                int confirmedUsersCount = 0, waitlistedUsersCount = 0, nominatedUsersCount = 0;
                var moduleUsers = new List<Classroom_Module_Users>();

                if (classroomModuleIds.Count() > 0)
                {
                    classroomBatches = (from batch in dbToUse.Module_Batches
                                        join classroomModuleUsers in dbToUse.Classroom_Module_Users
                                        on new { batchId = batch.Batch_Id, userId = userId }
                                        equals new { batchId = (int)classroomModuleUsers.batch_id, userId = classroomModuleUsers.User_Id }
                                        into moduleUserCollection
                                        from moduleUser in moduleUserCollection.DefaultIfEmpty()
                                        where classroomModuleIds.Contains(batch.Module_Id)
                                        select new JourneyMetaObject
                                        {
                                            batchId = batch.Batch_Id,
                                            batchStartDate = batch.Batch_Start_Date,
                                            batchEndDate = batch.Batch_End_Date,
                                            batchStatus = batch.Batch_Status,
                                            batchMetaData = batch.Batch_MetaData,
                                            attendanceStatus = moduleUser.Attendance_status
                                        }).ToList();
                }

                var liveModuleLessonIds = journeyModules.Where(a => a.moduleType == (int)ModuleTypes.LIVE).Select(b => b.lessonId).ToList();
                SessionParticipationDetail attendanceResponseForLive = new SessionParticipationDetail();
                if (liveModuleLessonIds.Count() > 0)
                {
                    SessionParticipationDetail request = new SessionParticipationDetail
                    {
                        participantUniqueName = currUser.UserName,
                        sessionDetails = new List<SessionDetailData>()
                    };
                    foreach (var lessonId in liveModuleLessonIds)
                    {
                        request.sessionDetails.Add(new SessionDetailData
                        {
                            liveSessionId = (int)lessonId
                        });
                    }
                    attendanceResponseForLive = LiveMicroServiceHelper.getLearnerAttedanceStatus(request, dbPointer, accessTokenString);
                }

                // Look up  relevant MOOC course data
                var relevantMoocCourseIds = journeyModules
                    .Where(record => record.moduleType == (int)ModuleTypes.MOOC)
                    .Select(record => record.lessonId).ToList();
                var relevantMoocCourses = (from moocCourse in dbToUse.MOOC_Course_Catalog
                                           where relevantMoocCourseIds.Contains(moocCourse.MOOC_Course_ID)
                                           select new { moocCourse.MOOC_Course_ID, moocCourse.Course_Url, moocCourse.MOOC_Partners.Partner_Name, moocCourse.Partner_ID, moocCourse.Course_Meta_Data, moocCourse.Course_Poster_Image, moocCourse.MOOC_Partners.Meta_Data, moocCourse.Partner_Course_ID })
                    .ToList();
                var hostName = relevantMoocCourses.Any() ? dbToUse.Organization_Information.First().Client_Url : "";
                var currentUser = relevantMoocCourses.Any() ? currUser : null;

                foreach (var moduleItem in journeyModules)
                {
                    string moocCourseProviderName = "", moocCourseUrl = "", partnerRedirectUrl = "";
                    int moocPartnerId = 0;
                    moduleItem.moduleDueDate = AppHelpers.getDateInUTCFormatForClient(moduleItem.moduleDueDate);
                    moduleItem.moduleImageUrl = ioHelper.getAbsoluteUrl(moduleItem.moduleImageUrl, false);

                    if (moduleItem.moduleType == (int)ModuleTypes.CLASSROOM)
                    {
                        var moduleBatch = new JourneyMetaObject();

                        if (string.IsNullOrEmpty(moduleItem.participantModuleMeta))
                        {
                            moduleBatch = null;
                        }
                        else
                        {
                            var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(moduleItem.participantModuleMeta);
                            moduleBatch = classroomBatches.Where(a => a.batchId == audienceMeta.batchId).FirstOrDefault();
                        }


                        if (moduleBatch != null)
                        {
                            moduleItem.moduleStartDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.batchStartDate);
                            moduleItem.moduleEndDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.batchEndDate);
                            moduleItem.batchStatus = moduleBatch.batchStatus;
                            moduleItem.batchMeta = moduleBatch.batchMetaData;
                            moduleItem.participantBatchStatus = (moduleBatch.attendanceStatus == null || moduleBatch.attendanceStatus.Equals("absent")) ? (int)ParticipantAttendanceLog.ABSENT : (int)ParticipantAttendanceLog.PRESENT;
                        }
                    }
                    else if (moduleItem.moduleType == (int)ModuleTypes.LIVE)
                    {
                        var LiveSession = attendanceResponseForLive.sessionDetails.Where(a => a.liveSessionId == moduleItem.lessonId).FirstOrDefault();
                        if (LiveSession != null)
                        {
                            var moduleMeta = JsonConvert.DeserializeObject<ModuleMetaData>(moduleItem.moduleMeta);
                            moduleItem.moduleStartDate = AppHelpers.getDateInUTCFormatForClient(moduleMeta.scheduledDate);
                            moduleItem.moduleEndDate = AppHelpers.getDateInUTCFormatForClient(moduleMeta.scheduledDate.AddMinutes(LiveSession.duration));
                            moduleItem.isLiveAttended = LiveSession.isAttended;
                        }
                    }
                    else
                    {
                        if (moduleItem.moduleType == (int)ModuleTypes.MOOC && relevantMoocCourses.Any(c => c.MOOC_Course_ID == moduleItem.lessonId))
                        {
                            var moocCourse = relevantMoocCourses.First(c => c.MOOC_Course_ID == moduleItem.lessonId);
                            moocCourseProviderName = moocCourse.Partner_Name;
                            moocPartnerId = moocCourse.Partner_ID;
                            moduleItem.moduleImageUrl = moocCourse.Course_Poster_Image;
                            if (moduleItem.isAssigned)
                            {
                                var moocUrls = SkillModule.getMoocModuleUrlForUser(hostName, currentUser, moocCourse.Course_Url, (MoocPartners)moocCourse.Partner_ID, moocCourse.Course_Meta_Data, moocCourse.Meta_Data, moocCourse.Partner_Course_ID);
                                moocCourseUrl = moocUrls.redirectUrl;
                                partnerRedirectUrl = moocUrls.partnerRedirectUrl;
                            }

                            moduleItem.enrollmentUrl = moocCourseUrl;
                            moduleItem.partnerRedirectUrl = partnerRedirectUrl;
                        }
                        moduleItem.moduleStartDate = AppHelpers.getDateInUTCFormatForClient(moduleItem.moduleStartDate);
                        moduleItem.moduleEndDate = AppHelpers.getDateInUTCFormatForClient(moduleItem.moduleEndDate);
                    }
                }

                journeyModules = journeyModules.Where(s => s.batchStatus != -1).ToList();
                journeyModules = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules(journeyModules, Db, currUser);

                var totalUserCount = (from users in dbToUse.Journey_Users
                                      join journeyId in queryableJourneyIds on users.Journey_Id equals journeyId
                                      join user in dbToUse.Users on users.User_Id equals user.User_Id
                                      where user.User_Status != (int)UserStatus.INACTIVE
                                      select new { journeyId, users.User_Id });


                int moduleCount = journeyModules.Where(s => s.isSequenced).Count();

                var journeyAnalytics = DBEntityHelper.getjourneyCompletionAnalytics(Db, learnerJourneyItems.Select(a => a.journeyId).ToList(), currUser.UserId);

                learnerJourneyItems.ForEach(journeyItem =>
                {
                    var currentJourneyDetail = journeyAnalytics.Where(a => a.journeyId == journeyItem.journeyId).FirstOrDefault();

                    if (!string.IsNullOrEmpty(journeyItem.journeyMetaData))
                    {
                        var journeyMetaData = JsonConvert.DeserializeObject<JourneyMetaData>(journeyItem.journeyMetaData);
                        if (!string.IsNullOrEmpty(journeyMetaData.surveyId))
                        {
                            var webhookParams = new WebhookParams
                            {
                                dbPointer = dbPointer,
                                entityId = journeyItem.journeyId,
                                shareEntityId = journeyItem.journeyId,
                                contextType = (int)EvaluationContextTypes.JOURNEY,
                                userId = userId
                            };
                            string encryptedParams = CryptoHelper.Encrypt(webhookParams);
                            journeyItem.userSurveyUrl = string.Format("{0}{1}?token={2}", CustomConfigurationProvider.AppSettings("TypeFormWebUrl"), journeyMetaData.surveyId, encryptedParams);
                        }
                    }
                    if (currentJourneyDetail != null)
                    {
                        journeyItem.currentUserCompletion = currentJourneyDetail.currentUserCompletion;
                        journeyItem.averageJourneyCompletion = currentJourneyDetail.averageJouneyComletion;
                        journeyItem.completedUserCount = currentJourneyDetail.completedUserCount;
                    }
                    journeyItem.usersCount = totalUserCount.Where(a => a.journeyId == journeyItem.journeyId).Count();
                    journeyItem.moduleCollection = journeyModules.Where(a => a.journeyId == journeyItem.journeyId).ToList();
                    journeyItem.liveConfig = liveClassConfig;
                    toReturn.Add(journeyItem);
                });
            }
            return toReturn;
        }

        // Does user id required?
        [HttpGet, Route("api/myJourney/getJourneyModules/{journeyId}/{userId}")]
        public List<LearnerDetailedModuleInfo> getJourneyModules(int journeyId, int userId)
        {
            var allSkillModules = (from moduleSequence in Db.Journey_User_Module_Sequencing
                                   join module in Db.Journey_Modules
                                       on moduleSequence.Journey_Module_Key equals module.Journey_Module_Key
                                       into moduleCollection
                                   from moduleData in moduleCollection.DefaultIfEmpty()
                                   where moduleSequence.Journey_Id == journeyId
                                   select new
                                   {
                                       journeySequence = moduleSequence,
                                       moduleInfo = moduleData.Modules,
                                       skillInfo = moduleData.Modules.Skills,
                                       modulePrerequisites = moduleData.Modules.Module_Prerequisites,
                                       metaInformation = moduleData.Modules.Module_Metadata,
                                       activities = moduleData.Modules.Module_Activities_Mapping.Select(a => new ModuleActivity
                                       {
                                           activityId = a.Activities.Activity_ID,
                                           activityType = a.Activities.Activity_Type_ID,
                                           volume = a.Activities.Activity_Volume ?? 0
                                       }),
                                       completedLearnerCount = moduleData.Modules.Module_Audiences.Count(audience => audience.Is_Complete),
                                       liveModuleConfiguration = moduleData.Modules.Live_Module_Configuration
                                   }).ToList();

            var modulesList = new List<LearnerDetailedModuleInfo>();

            // Second query to get all moduleAudience records for this user, within the Skill's Modules
            var moduleIds = allSkillModules.Select(m => m.moduleInfo.Module_ID).ToList();
            var moduleAudList = (from moduleAudience in Db.Module_Audiences
                                 where moduleAudience.User_Id == userId
                                       && moduleIds.Contains(moduleAudience.Module_ID)
                                 select moduleAudience).ToList();
            var liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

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

                //Check whether the learner is mapped to the module under skill.
                var audienceRecord = moduleAudList.FirstOrDefault(m => m.Module_ID == module.moduleInfo.Module_ID && m.User_Id == userId);
                //if (audienceRecord == null)
                //{
                //    continue;
                //}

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

                if (isMoocModule && audienceRecord != null)
                {
                    module.moduleInfo.Module_Activity_Count = 1;
                    completedActivitiesCount = audienceRecord.Completion_Percentage / 100;
                }

                var preRequisiteModuleIds = module.modulePrerequisites.GetProperties(m => m.Prerequesite_Module_Id);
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

                DateTime? dueDateForLearner = (audienceRecord != null) ? audienceRecord.Completion_Due_Date : module.journeySequence.Module_End_Date;
                var isInWaitlist = false;
                var batchDetail = new ModuleBatch();
                if (isClassRoomModule)
                {
                    var batchId = 0;
                    if (audienceRecord != null)
                    {
                        var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(audienceRecord.Audience_Metadata);
                        if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.WAITING)
                        {
                            isInWaitlist = true;
                            if (moduleStatus == (int)ModuleStates.COMPLETED)
                            {
                                continue;
                            }
                        }
                        batchId = audienceMeta.batchId;
                    }
                    else
                    {
                        var journeyBatch = JsonConvert.DeserializeObject<JourneyModuleMeta>(module.journeySequence.MetaData);
                        if (journeyBatch != null)
                        {
                            batchId = journeyBatch.batchId;
                        }
                    }
                    batchDetail = (from batch in Db.Module_Batches
                                   where batch.Batch_Id == batchId
                                   select new ModuleBatch
                                   {
                                       batchId = batch.Batch_Id,
                                       batchName = batch.Batch_Name,
                                       batchStartDate = batch.Batch_Start_Date.HasValue ? batch.Batch_Start_Date : module.journeySequence.Module_Start_Date,
                                       batchEndDate = batch.Batch_End_Date.HasValue ? batch.Batch_End_Date : module.journeySequence.Module_End_Date,
                                       batchStatus = batch.Batch_Status,
                                       batchMetaData = batch.Batch_MetaData
                                   }).FirstOrDefault();
                    if (batchDetail != null)
                    {
                        batchDetail.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchStartDate);
                        batchDetail.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchEndDate);
                    }
                }
                var learnerSkillModule = new LearnerDetailedModuleInfo
                {
                    moduleId = module.moduleInfo.Module_ID,
                    programId = module.skillInfo.Program_Id,
                    skillId = module.moduleInfo.Skill_ID,
                    name = module.moduleInfo.Module_Name,
                    description = module.moduleInfo.Module_Description,
                    skillName = module.skillInfo.Skill_Name,
                    publishDate = (audienceRecord != null) ? audienceRecord.Published_On : module.moduleInfo.Module_Publish_Date,
                    moduleDueDate = AppHelpers.getDateInUTCFormatForClient(dueDateForLearner),
                    completedOn = (audienceRecord != null) ? AppHelpers.getDateInUTCFormatForClient(audienceRecord.Completed_On) : null,
                    completedActivitiesCount = completedActivitiesCount,
                    activityCount = module.moduleInfo.Module_Activity_Count,
                    moduleType = module.moduleInfo.Module_Type,
                    peersAheadCount = moduleSummary[1],
                    peersCount = moduleSummary[0],
                    isInWaitlist = isInWaitlist,
                    preRequisiteModules = preRequisiteModules,
                    metaInformation = module.metaInformation,
                    completedLearnersCount = module.completedLearnerCount,
                    lessonId = module.moduleInfo.Module_LessonId,
                    estimatedTime = module.moduleInfo.Module_Est_Time,
                    audienceMeta = (audienceRecord != null) ? audienceRecord.Audience_Metadata : "",
                    participationLog = (audienceRecord != null) ? audienceRecord.Participation_Log : "",
                    activities = activities,
                    moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(module.moduleInfo.Module_Image_URL, false),
                    batchInfo = batchDetail,
                    isComplete = (audienceRecord != null) ? audienceRecord.Is_Complete : false,
                    state = module.moduleInfo.Module_State
                };

                var isAccessible = true;
                if (learnerSkillModule.moduleType == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(learnerSkillModule.metaInformation))
                {
                    var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(learnerSkillModule.metaInformation);
                    isAccessible = (!moduleMeta.isDueLockNeeded || (moduleMeta.isDueLockNeeded && DateTime.UtcNow < learnerSkillModule.moduleDueDate) || learnerSkillModule.isComplete);
                }
                learnerSkillModule.isAccessible = isAccessible;

                if (module.moduleInfo.Module_Type == (int)ModuleTypes.LIVE)
                {
                    learnerSkillModule.liveClassConfig = liveClassConfig;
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


        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/myJourney/deleteJourney/{journeyId}")]
        public async Task<bool> deleteJourney(int journeyId)
        {
            var canAcessJourney = DBEntityHelper.canAccessJourney(userId, dbPointer, (int)ProductPermissionTypes.ABILITY_TO_DELETE_JOURNEY, journeyId);
            if (canAcessJourney)
            {
                var journeyRecord = (from journey in Db.Learner_Journeys
                                     where journey.Journey_Id == journeyId
                                     select new
                                     {
                                         learnerJourney = journey,
                                         journeyUsers = journey.Journey_Users,
                                         journeyModules = journey.Journey_Modules,
                                         journeyModuleSequencing = journey.Journey_User_Module_Sequencing
                                     }).FirstOrDefault();
                if (journeyRecord != null)
                {
                    if (journeyRecord.journeyModuleSequencing.Count() > 0)
                    {
                        Db.Journey_User_Module_Sequencing.RemoveRange(journeyRecord.journeyModuleSequencing);
                    }
                    if (journeyRecord.journeyModules.Count() > 0)
                    {
                        Db.Journey_Modules.RemoveRange(journeyRecord.journeyModules);
                    }
                    if (journeyRecord.journeyUsers.Count() > 0)
                    {
                        Db.Journey_Users.RemoveRange(journeyRecord.journeyUsers);
                    }
                    DBEntityHelper.DeleteJourneySummaryRecords(journeyId, Db);
                    await NotificationService.RemoveAllNotifications(dbPointer, journeyId, (int)NotificationEventTypes.JOURNEY_ASSIGNED, accessTokenString);
                    DBModuleEntityHelper.DeleteJourneyScorecard(journeyId, Db, dbPointer);
                    //string deleteQuery = $"Delete from Notifications where Event_Type = ({(int)NotificationEventTypes.JOURNEY_ASSIGNED}) AND Entity_Id = {journeyId}";

                    //Db.Database.ExecuteSqlCommand(deleteQuery);

                    Db.Learner_Journeys.Remove(journeyRecord.learnerJourney);
                    Db.SaveChanges();
                    //Auditlog for Journey Deletion 
                    var auditlogEvent = AuditLogEvents.JOURNEYDELETION;
                    var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
                    var userName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : "");
                    var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                    var auditRequest = new { auditEvent = auditlogEvent.ToString(),
                        auditLogInfo = new { journeyId = journeyId, 
                            actionDetail = $"{terminology.journey} - {journeyRecord.learnerJourney.Journey_Name} was deleted by {userName}",
                            journeyName = Regex.Replace(journeyRecord.learnerJourney.Journey_Name.ToLower(), @"\s", ""),
                        },
                        performedBy = userId,
                        performedByName = userName,
                        performedOn = DateTime.UtcNow,
                        dbPointer,
                        uniqueIdentifier = null as string
                    };
                    AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                    return true;
                }
                return false;
            }
            else
            {
                return false;
            }

        }

        [HttpPost, Route("api/myJourney/getJourneyUsers")]
        public dynamic getJourneyUsers(JourneyUserRequest request)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var canAccessJourney = DBEntityHelper.canAccessJourney(userId, dbPointer, (int)ProductPermissionTypes.MANAGE_LEARNERS, Convert.ToInt32(request.journeyId));
            if (canAccessJourney)
            {
                var isUserNameEncode = DBEntityHelper.isUserNameEncoded(Db);
                if (isUserNameEncode)
                {
                    request.userName = !string.IsNullOrEmpty(request.userName) ? request.userName.ToLower().Encode() : request.userName;
                    request.searchText = !string.IsNullOrEmpty(request.searchText) ? request.searchText.ToLower().Encode() : request.searchText;
                }
                return DBEntityHelper.getJourneyUsers(request, Db, userId);
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }
        }


        [HttpPost, Route("api/myJourney/assignJourneyToUsers")]
        public bool assignJourneyToUsers(JourneyAssignmentRequest journeyAssignmentRequest)
        {
            journeyAssignmentRequest.dbPointer = dbPointer;
            try
            {
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                return DBModuleEntityHelper.assignJourneyToUsers(journeyAssignmentRequest, currUser, accessTokenString);
            }
            catch (Exception)
            {
                return false;
            }
        }

        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/journeys/{journeyId}/assign-learner")]
        public async Task assignJourneyToUsers(int journeyId, JourneyRequestObject data)
        {
            try
            {
                var userToAssignJourney = new List<JourneyUserAssignmentRequest>
                {
                    new JourneyUserAssignmentRequest
                    {
                        UserId = data.selectedUsers.UserId,
                        UserName = data.selectedUsers.UserName,
                        Email = data.selectedUsers.Email
                    }
                };
                await DBEntityHelper.PublishAssignJourneyToUsersEventAsync(journeyId, userToAssignJourney, data.request.isUserTobeNotified, data.request.enrollmentType, data.request.logoIdentifier, data.processMeta.processToken, data.journeyAssignedBy);
            }
            catch (Exception e)
            {
                LogHelper.logError("Error while assigning journey to users", e, new { journeyId, data }, dbPointer);
            }

        }

        [HttpPost, Route("api/myJourney/unAssignJourneyToUser")]
        public bool unAssignJourneyToUser(JourneyUserDeletionRequest journeyUserDeletionRequest)
        {
            var canAccessJourney = DBEntityHelper.canAccessJourney(userId, dbPointer, (int)ProductPermissionTypes.MANAGE_LEARNERS, journeyUserDeletionRequest.journeyId);
            if (!canAccessJourney && journeyUserDeletionRequest.isTrainer)
            {
                return false;
            }
            var journeyDetails = (from journey in Db.Learner_Journeys
                                  where journey.Journey_Id == journeyUserDeletionRequest.journeyId
                                  select new
                                  {
                                      journeyName = journey.Journey_Name
                                  }).FirstOrDefault();

            var assignmentRecord = (from assignment in Db.Journey_Users where assignment.Journey_Id == journeyUserDeletionRequest.journeyId && journeyUserDeletionRequest.userIdsToRemove.Contains(assignment.User_Id) select assignment).ToList();
            if (assignmentRecord.Any())
            {
                Dictionary<int, bool> isSelfUnenrolled = new Dictionary<int, bool>();
                if (!journeyUserDeletionRequest.isTrainer)
                {
                    foreach (var assignment in assignmentRecord)
                    {
                        var result = (from journey in Db.Journey_Users where journey.User_Id == assignment.User_Id && journey.Enrollment_Type == (int)JourneyEnrollmentType.SELF select new { userId = journey.User_Id, isUnenroll = true }).FirstOrDefault();
                        if (result != null && result.userId > 0)
                            isSelfUnenrolled.Add(result.userId, result.isUnenroll);
                    }
                }
                Db.Journey_Users.RemoveRange(assignmentRecord);
                Db.SaveChanges();
                DBEntityHelper.RemoveUserFromJourneyUserSummary(journeyUserDeletionRequest.journeyId, journeyUserDeletionRequest.userIdsToRemove, Db, dbPointer);
                unenrollFromJourneyModules(journeyUserDeletionRequest.journeyId, journeyUserDeletionRequest.userIdsToRemove);
                DBModuleEntityHelper.RemoveUsersFromScorecard(journeyUserDeletionRequest.journeyId, journeyUserDeletionRequest.userIdsToRemove, Db);
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                var learnersToUnAssign = (from userRecord in Db.Users
                                          where journeyUserDeletionRequest.userIdsToRemove.Contains(userRecord.User_Id)
                                          select new MinimalisticUser
                                          {
                                              UserId = userRecord.User_Id,
                                              dbPointer = dbPointer,
                                              Email = userRecord.Email,
                                              FirstName = userRecord.First_Name,
                                              LastName = userRecord.Last_Name,
                                              UserName = userRecord.User_Name,
                                              userPreferredLanguage = userRecord.User_Preferred_Language
                                          }).ToList();
                TaskWithContext.Run(() =>
                {
                    foreach (var learner in learnersToUnAssign)
                    {
                        try
                        {

                            var notificationEventData = new JourneyUnassinedAssigned
                            {
                                journeyId = journeyUserDeletionRequest.journeyId,
                                journeyName = journeyDetails.journeyName,
                                managerId = currUser.UserId,
                                managerName = $"{currUser.FirstName} {currUser.LastName}"
                            };
                            notificationEventData.PrepareAndInsertNotifications<JourneyUnassinedAssigned>(new List<int> { learner.UserId },
                                notificationEventData.journeyId, dbPointer, accessTokenString);
                        }
                        catch (Exception e)
                        {
                            string logtext = $"Removal of learner (userId = {learner.UserId}) from Journey (Id = {journeyUserDeletionRequest.journeyId}) failed.";
                            LogHelper.logError(logtext, e, new { journeyUserDeletionRequest.journeyId, learner.UserId }, dbPointer);
                        }
                    }
                });

                var learnersToSendEmail = learnersToUnAssign.Where(a => !string.IsNullOrEmpty(a.Email)).ToList();
                if (learnersToSendEmail.Any())
                {
                    DBEntityHelper.sendJourneyUnAssignedEmail(dbPointer, currUser, journeyUserDeletionRequest.journeyId, learnersToSendEmail, isSelfUnenrolled);
                }
                Db.SaveChanges();

                //AuditLog for Journey unenrollment
                var auditlogEvent = AuditLogEvents.JOURNEYUNENROLLMENT;
                var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
                var uniqueIdentifier = Guid.NewGuid();
                var auditRequest = new
                {
                    auditEvent = auditlogEvent.ToString(),
                    auditLogInfo = new
                    {
                        journeyId = journeyUserDeletionRequest.journeyId,
                        actionDetail = $"{journeyUserDeletionRequest.userIdsToRemove.Count} {(journeyUserDeletionRequest.userIdsToRemove.Count > 1 ? "users" : "user")} unenrolled from {terminology.journey} - {journeyDetails.journeyName}",
                        journeyName = Regex.Replace(journeyDetails.journeyName.ToLower(), @"\s", "")
                    },
                    performedBy = userId,
                    performedByName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : ""),
                    performedOn = DateTime.UtcNow,
                    dbPointer,
                    uniqueIdentifier
                };
                AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                List<List<int>> learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(journeyUserDeletionRequest.userIdsToRemove, 1000);
                foreach(var learnerIdsToLog in learnerIdChunks) {
                    var auditDetailedRequest = new { auditEvent = auditlogEvent.ToString() + "_DETAILED",
                        auditLogInfo = new {
                            userId = learnerIdsToLog,
                        },
                        dbPointer,
                        uniqueIdentifier
                    };
                    AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);
                }
                return true;
            }
            return false;
        }

        private bool unenrollFromJourneyModules(int journeyId, List<int> userIds)
        {
            var notStartedRecords = (from moduleAudience in Db.Module_Audiences
                                     join userId in userIds on moduleAudience.User_Id equals userId
                                     join journeymodule in Db.Journey_Modules on moduleAudience.Module_ID equals journeymodule.Module_Id
                                     where journeymodule.Journey_Id == journeyId && moduleAudience.Completion_Percentage == 0
                                     select new
                                     {
                                         moduleAudience = moduleAudience,
                                         modules = journeymodule.Modules
                                     }).ToList();

            if (notStartedRecords.Count > 0)
            {
                foreach (var module in notStartedRecords)
                {
                    if (module.modules.Module_Type == (int)ModuleTypes.LIVE)
                    {
                        //Remove participants from session
                        var participants = DBEntityHelper.getLiveParticipantsByModule(Db, module.modules.Module_ID);
                        LiveMicroServiceHelper.removeParticipantsFromSession(participants, (int)LiveSessionEngagementTypes.ATTENDEE, module.modules.Module_ID, dbPointer, accessTokenString);
                    }
                }
                Db.Module_Audiences.RemoveRange(notStartedRecords.Select(a => a.moduleAudience).Where(a => a.Enrollment_Type != (int)ModuleEnrollmentTypes.SELF_ENROLLED));
                Db.SaveChanges();
            }
            return true;
        }

        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/myJourney/getJourneyAnalytics/{journeyId}")]
        public List<JourneyAnalytics> getJourneyAnalytics(int journeyId)
        {
            var journeyUserList = (from journeyUser in Db.Journey_Users
                                   where journeyUser.Journey_Id == journeyId
                                   && (journeyUser.Status == (int)MyJourneyStatus.APPROVED)
                                   select new
                                   {
                                       journeyUser = journeyUser,
                                       userDetail = journeyUser.Users,
                                       learnerJourney = journeyUser.Learner_Journeys,
                                       journeyModules = journeyUser.Learner_Journeys.Journey_Modules,
                                       journeyModuleAudiences = journeyUser.Learner_Journeys.Journey_Modules.Select(a => a.Modules.Module_Audiences).ToList(),
                                       skills = journeyUser.Learner_Journeys.Journey_Modules.Select(a => a.Modules.Skills)
                                   }).ToList();
            var journeyAnalytics = new List<JourneyAnalytics>();
            foreach (var user in journeyUserList)
            {
                int completedModuleCount = 0;
                foreach (var moduleAudience in user.journeyModuleAudiences)
                {
                    completedModuleCount += moduleAudience.Where(a => a.Is_Complete && a.User_Id == user.journeyUser.User_Id).ToList().Count;
                }
                journeyAnalytics.Add(new JourneyAnalytics
                {
                    userId = user.journeyUser.User_Id,
                    userName = user.userDetail.Display_Name,
                    moduleCount = user.journeyModules.Count,
                    skillCount = user.skills.Distinct().ToList().Count,
                    completionRatio = (completedModuleCount / user.journeyModules.Count) * 100
                });
            }
            return journeyAnalytics;
        }


        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/myJourney/getJourneyModuleAnalytics")]
        public JourneyUserModulesAnalytics getJourneyModuleAnalytics()
        {
            int journeyId = int.TryParse(Request.GetQueryString("journeyId"), out journeyId) ? journeyId : 0;
            int skipCount = int.TryParse(Request.GetQueryString("skipCount"), out skipCount) ? skipCount : 0;
            int takeCount = int.TryParse(Request.GetQueryString("takeCount"), out takeCount) ? takeCount : 0;

            string sqlQuery = @"GetJourneyUserModuleReport";

            DynamicParameters queryParameters = new DynamicParameters();
            queryParameters.Add("@journeyId", journeyId);
            queryParameters.Add("@rowCount", takeCount);
            queryParameters.Add("@offSet", skipCount);
            queryParameters.Add("@totalUserCount", value: 0, dbType: DbType.Int32, direction: ParameterDirection.Output);
            var userCompletionRatio = Db.Database.Connection.Query<JourneyModuleAnalytics>(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).ToList();
            var totalCount = queryParameters.Get<int?>("@totalUserCount");

            var basicModuleInfo = new List<BasicModuleInfo>();

            userCompletionRatio.ForEach(moduleInfo =>
            {
                basicModuleInfo.Add(new BasicModuleInfo
                {
                    moduleType = moduleInfo.moduleType,
                    state = moduleInfo.state,
                    moduleId = moduleInfo.moduleId,
                    metaInformation = moduleInfo.metaInformation,
                    lessonId = moduleInfo.lessonId
                });
            });
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            List<BasicModuleInfo> modulesWithMoocPartners = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules(basicModuleInfo, Db, currUser);
            userCompletionRatio.ForEach(completionRatio =>
            {
                completionRatio.enrolledOn = AppHelpers.getDateInUTCFormatForClient(completionRatio.enrolledOn);
                completionRatio.completedOn = AppHelpers.getDateInUTCFormatForClient(completionRatio.completedOn);
                var currentModule = modulesWithMoocPartners.FirstOrDefault(module => module.moduleId == completionRatio.moduleId);
                if (currentModule != null)
                {
                    completionRatio.moocCourseProviderName = currentModule.moocCourseProviderName;
                    completionRatio.moocProviderId = currentModule.moocPartnerId;
                }

            });
            return new JourneyUserModulesAnalytics { totalCount = (int)totalCount, journeyModuleAnalytics = userCompletionRatio };
        }

        [HttpGet, Route("api/myJourney/getJourneyAnalyticsByModules")]
        public List<JourneyAnalyticsByModule> getJourneyAnalyticsByModules()
        {
            int journeyId = int.TryParse(Request.GetQueryString("journeyId"), out journeyId) ? journeyId : 0;
            bool includeInActiveUsers = Request.GetQueryString("includeInActiveUsers") == "true" ? true : false;

            List<JourneyAnalyticsByModule> journeyAnalyticsByModules = new List<JourneyAnalyticsByModule>();
            var audienceRecordQuery = (from journeyModule in Db.Journey_Modules
                                       join journeyUser in Db.Journey_Users on journeyModule.Journey_Id equals journeyUser.Journey_Id
                                       join moduleAudiences in Db.getAdminRestrictedModuleAudiences(userId) on
                                       new { moduleId = journeyModule.Module_Id, userId = journeyUser.User_Id }
                                       equals
                                       new { moduleId = moduleAudiences.Module_ID, userId = moduleAudiences.User_Id }
                                       into moduleAudienceCollection
                                       from moduleaudienceRecord in moduleAudienceCollection.DefaultIfEmpty()
                                       where journeyModule.Journey_Id == journeyId && (journeyModule.Modules.Module_State == (int)ModuleStates.PUBLISHED || journeyModule.Modules.Module_State == (int)ModuleStates.REPUBLISHED
                                       || (journeyModule.Modules.Module_Type == (int)ModuleTypes.CLASSROOM && (journeyModule.Modules.Module_State == (int)ModuleStates.PUBLISHED || journeyModule.Modules.Module_State == (int)ModuleStates.COMPLETED)) || (journeyModule.Modules.Module_Type == (int)ModuleTypes.LIVE))
                                       && journeyModule.Order_No != 0 && journeyModule.Order_No != null
                                       select new JourneyModuleAnalytics
                                       {
                                           userId = journeyUser.User_Id,
                                           userName = journeyUser.Users.User_Name,
                                           userFullName = journeyUser.Users.Display_Name,
                                           moduleName = journeyModule.Modules.Module_Name,
                                           moduleId = journeyModule.Modules.Module_ID,
                                           enrolledOn = moduleaudienceRecord.Published_On,
                                           moduleAddedOn = journeyModule.Added_On,
                                           userStatus = journeyUser.Users.User_Status,
                                           completedOn = moduleaudienceRecord.Completed_On,
                                           completionLevel = moduleaudienceRecord != null ? moduleaudienceRecord.Completion_Percentage : 0,
                                           isComplete = moduleaudienceRecord != null ? moduleaudienceRecord.Is_Complete : false,
                                           skillName = journeyModule.Modules.Skills.Skill_Name,
                                           moduleType = journeyModule.Modules.Module_Type,
                                           isAssigned = moduleaudienceRecord != null
                                       });
            if (!includeInActiveUsers)
            {
                audienceRecordQuery = audienceRecordQuery.Where(a => a.userStatus != (int)UserStatus.INACTIVE);
            }
            var audienceRecords = audienceRecordQuery.GroupBy(b => b.moduleId).ToList();

            foreach (var audience in audienceRecords)
            {
                var completedCount = audience.Where(a => a.isComplete).Count();
                var assignedCount = audience.Where(a => a.isAssigned).Count();
                float completionPercent = (((float)completedCount / (float)audience.Count()) * 100);
                var module = audience.FirstOrDefault();
                journeyAnalyticsByModules.Add(new JourneyAnalyticsByModule
                {
                    moduleId = audience.Key,
                    moduleName = module.moduleName,
                    moduleType = module.moduleType,
                    assignedLearnersCount = assignedCount,
                    moduleAddedOn = AppHelpers.getDateInUTCFormatForClient(module.moduleAddedOn),
                    completedLearnersCount = completedCount,
                    completionPercentage = completionPercent
                });
            }
            return journeyAnalyticsByModules;
        }

        [HttpGet, Route("api/myJourney/getJourneysForManager")]
        public List<ManagerJourneyEntity> getJourneysForManager()
        {
            var myReporteeUserIds = (from user in Db.User_Managers where user.Manager_Id == userId select user.User_Id).ToList();
            var reporteeUsers = (from user in Db.Users where myReporteeUserIds.Contains(user.User_Id) select user).ToList();
            var reporteeJourneyCollection = (from journeyInfo in Db.Learner_Journeys
                                             join journeyStatusItem in Db.Journey_Users
                                                 on journeyInfo.Journey_Id equals journeyStatusItem.Journey_Id
                                                 into journeyCollection
                                             from journeyData in journeyCollection.DefaultIfEmpty()
                                             where myReporteeUserIds.Contains(journeyInfo.Created_By)
                                             select new
                                             {
                                                 journeyInfo,
                                                 status = journeyData != null ? journeyData.Status : 0,
                                                 comments = journeyData != null ? journeyData.Manager_Comments : "",
                                                 moduleCount = journeyInfo.Journey_Modules.Count
                                             }).ToList();

            var ioHelper = AppHelpers.getIoHelper();


            List<ManagerJourneyEntity> reporteeJourneyEntities = new List<ManagerJourneyEntity>();
            foreach (var reporteeUser in reporteeUsers)
            {
                List<ManagerJourneyEntity> toReturn = (from journeyItem in reporteeJourneyCollection
                                                       where journeyItem.journeyInfo.Created_By == reporteeUser.User_Id
                                                       select new ManagerJourneyEntity()
                                                       {
                                                           journeyId = journeyItem.journeyInfo.Journey_Id,
                                                           journeyName = journeyItem.journeyInfo.Journey_Name,
                                                           journeyDescription = journeyItem.journeyInfo.Journey_Description,
                                                           journeyDays = journeyItem.journeyInfo.Duration_Days,
                                                           journeyMetaData = journeyItem.journeyInfo.Journey_MetaData,
                                                           moduleCount = journeyItem.moduleCount,
                                                           learnerUserName = reporteeUser.User_Name,
                                                           status = journeyItem.status,
                                                           learnerId = reporteeUser.User_Id,
                                                           learnerName = reporteeUser.Display_Name,
                                                           learnerImageUrl = ioHelper.getAbsoluteUrl(reporteeUser.Profile_Pic, false),
                                                       }).ToList();

                foreach (var learnerJourney in toReturn)
                {
                    var completedModules = (from moduleItem in Db.Journey_Modules
                                            join moduleAudience in Db.Module_Audiences
                                                on new { moduleId = moduleItem.Module_Id, learnerUserId = reporteeUser.User_Id }
                                                equals new { moduleId = moduleAudience.Module_ID, learnerUserId = moduleAudience.User_Id }
                                                into moduleAudienceRecords
                                            from moduleAudienceRecord in moduleAudienceRecords.DefaultIfEmpty()
                                            where moduleItem.Journey_Id == learnerJourney.journeyId && moduleAudienceRecord != null && moduleAudienceRecord.Is_Complete
                                            select new JourneyModule()
                                            {
                                                moduleId = moduleItem.Module_Id,
                                            }).Distinct().ToList();
                    learnerJourney.completedModulesCount = completedModules.Count;
                }
                if (toReturn != null)
                {
                    reporteeJourneyEntities.AddRange(toReturn);
                }

            }
            return reporteeJourneyEntities;
        }

        private int getCountUnderEnrollment(List<Module_Audiences> moduleAudiences, int type, int batchId)
        {
            var moduleAudienceMeta = moduleAudiences.Select(a => new
            {
                userId = a.User_Id,
                meta = JsonConvert.DeserializeObject<AudienceMetaInfo>(a.Audience_Metadata)
            }).ToList();

            var participantCount = moduleAudienceMeta.Where(b => b.meta.participantMode == type && b.meta.batchId == batchId).Count();
            return participantCount;
        }

        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/myJourney/createJourney")]
        public int createJourney(JourneyEntity toSave)
        {
            bool canCreateJourney = toSave.journeyId == 0 ? DBEntityHelper.canAccessJourney(userId, dbPointer, (int)ProductPermissionTypes.ABILITY_TO_CREATE_JOURNEY, toSave.journeyId)
                                            : DBEntityHelper.canAccessJourney(userId, dbPointer, (int)ProductPermissionTypes.CONFIG_AND_SEQUENCE, toSave.journeyId);
            var isCertificateStatusUpdated = false;
            if (canCreateJourney || toSave.journeyType == (int)JourneyTypes.PERSONALISED) //Allowing to Create journey Only if user has create journey permissions
            {
                var now = DateTime.UtcNow;
                Learner_Journeys journeyObject;
                JourneyMetaData updatedJourneyMeta = null;
                JourneyMetaData currentJourneyMeta = null;

                if (toSave.journeyId == 0) // Create new object
                {
                    journeyObject = Db.Learner_Journeys.Create();
                    journeyObject.Created_On = now;
                    journeyObject.Created_By = userId;
                    journeyObject.Journey_Type = toSave.journeyType;
                    journeyObject.Journey_MetaData = toSave.journeyMetaData;
                    Db.Learner_Journeys.Add(journeyObject);
                }
                else
                {
                    journeyObject = Db.Learner_Journeys.Find(toSave.journeyId);

                     updatedJourneyMeta = JsonConvert.DeserializeObject<JourneyMetaData>(toSave.journeyMetaData);
                     currentJourneyMeta = JsonConvert.DeserializeObject<JourneyMetaData>(journeyObject.Journey_MetaData);
                    if ((currentJourneyMeta.assignmentFlow == (int)AssignmentFlows.DRIP || currentJourneyMeta.assignmentFlow == (int)AssignmentFlows.RIGID)
                        && (updatedJourneyMeta.assignmentFlow != (int)AssignmentFlows.DRIP && updatedJourneyMeta.assignmentFlow != (int)AssignmentFlows.RIGID))
                    {
                        var isJourneyHasFeedbackOrOJT = (from jml in Db.Journey_Mandatory_Learning
                                                         where jml.Journey_Id == toSave.journeyId
                                                         && (jml.Learning_Item_Type == (int)JourneyLearningItems.EVALUATIONS || jml.Learning_Item_Type == (int)JourneyLearningItems.OJT)
                                                         select jml).ToList();

                        if (isJourneyHasFeedbackOrOJT.Any())
                        {
                            throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "TYPE_CHANGE_NOT_ALLOWED", "The selected journey type does not support Evaluations and Surveys. Remove them from the Journey and try again.");
                        }
                    }

                    isCertificateStatusUpdated = DBEntityHelper.IsCertificateStatusUpdated(journeyObject.Journey_MetaData, toSave.journeyMetaData);

                }

                journeyObject.Journey_Name = toSave.journeyName;
                journeyObject.Journey_Description = toSave.journeyDescription;
                journeyObject.Duration_Days = (float)toSave.journeyDays;
                journeyObject.Journey_MetaData = toSave.journeyMetaData;
                journeyObject.Allow_Self_Enrollment = toSave.isSelfEnrollmentAllowed;
                journeyObject.Updated_On = now;
                Db.SaveChanges();
                //Update JourneyLeaderboard points in override.
                if (toSave.canUpdatePoints && toSave.points > 0)
                {
                    DBEntityHelper.updateJourneyPoints(journeyObject.Journey_Id, toSave.points, Db);
                }

                // Push certificate creation event if new isCertificateStatusUpdated is true
                if (isCertificateStatusUpdated)
                {
                    DBEntityHelper.pushCertificateCreationEventToQueue(dbPointer, toSave.journeyId, (int)UserCertificateTypes.JOURNEY);
                }

                if (currentJourneyMeta != null
                    && updatedJourneyMeta != null
                    && currentJourneyMeta.isPublished
                    && !updatedJourneyMeta.isSurveyDisabled
                    && currentJourneyMeta.isSurveyDisabled)
                {
                    DBModuleEntityHelper.CheckAndRunEvaluationForJourney(dbPointer, accessTokenString, journeyObject);
                }

                return journeyObject.Journey_Id;
            }
            else
            {
                return 0;
            }
        }

        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/journey/updateJourneyMeta")]
        public bool updateJourneyMeta(JourneyEntity journeyEntity)
        {
            var joureyToUpdate = (from journey in Db.Learner_Journeys where journey.Journey_Id == journeyEntity.journeyId select journey).FirstOrDefault();
            if (joureyToUpdate != null)
            {
                var isCertificateStatusUpdated = DBEntityHelper.IsCertificateStatusUpdated(joureyToUpdate.Journey_MetaData, journeyEntity.journeyMetaData);
                joureyToUpdate.Journey_MetaData = journeyEntity.journeyMetaData;
                joureyToUpdate.Updated_On = DateTime.UtcNow;
                Db.SaveChanges();

                // Push certificate creation event if new isCertificateStatusUpdated is true
                if (isCertificateStatusUpdated)
                {
                    DBEntityHelper.pushCertificateCreationEventToQueue(dbPointer, journeyEntity.journeyId, (int)UserCertificateTypes.JOURNEY);
                }

                return true;
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No Journey exists with Journey Id: {journeyEntity.journeyId}");
            }
        }

        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/myJourney/saveModules")]
        public List<JourneyModule> saveModules(JourneyEntityRequest toSave)
        {
            var existingJourney = Db.Learner_Journeys.Find(toSave.journeyId);

            if (existingJourney != null)
            {
                var existingModulesInJourney = (from moduleItem in Db.Journey_Modules
                                                where moduleItem.Journey_Id == toSave.journeyId
                                                select moduleItem).ToList();
                // Journey is considered published if it has user assigned to it
                var isJourneyPublished = existingJourney.Journey_Users.Any();

                var existingModuleIds = existingModulesInJourney.Select(s => s.Module_Id).ToList();
                var now = DateTime.UtcNow;
                List<Journey_Modules> moduleCollection = new List<Journey_Modules>();

                var isJourneyUpdated = false;
                foreach (var moduleItem in toSave.moduleCollection)
                {
                    if (!existingModuleIds.Contains(moduleItem.moduleId))
                    {
                        var journeyItem = Db.Journey_Modules.Create();
                        journeyItem.Journey_Id = toSave.journeyId;
                        journeyItem.Module_Id = moduleItem.moduleId;
                        journeyItem.Added_On = isJourneyPublished ? AppHelpers.getDateInUTCFormatForClient(now) : (DateTime?)null;
                        journeyItem.Updated_On = now;
                        journeyItem.Order_No = moduleItem.orderNo;
                        moduleCollection.Add(journeyItem);
                    }
                    else
                    {
                        var journeyItem = existingModulesInJourney.Where(s => s.Module_Id == moduleItem.moduleId).FirstOrDefault();

                        if (!isJourneyUpdated && journeyItem.Order_No != moduleItem.orderNo)
                        {
                            isJourneyUpdated = true;
                        }

                        journeyItem.Order_No = moduleItem.orderNo;
                        journeyItem.Updated_On = now;
                    }
                }

                var toRemoveModulesIds = existingModuleIds.Except(toSave.moduleCollection.Select(s => s.moduleId));
                var toRemoveModules = (from moduleItem in existingModulesInJourney
                                       where toRemoveModulesIds.Contains(moduleItem.Module_Id)
                                       select moduleItem).ToList();
                if (toRemoveModules.Any())
                {
                    Db.Journey_Modules.RemoveRange(toRemoveModules);
                }
                if (moduleCollection.Any())
                {
                    Db.Journey_Modules.AddRange(moduleCollection);
                }
                Db.SaveChanges();

                updateJourneySummary(toSave.journeyId);

                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                if (toSave.sendNotificationToLearner && isJourneyUpdated)
                {

                    DBEntityHelper.sendJourneyUpdatedNotifications(existingJourney, dbPointer, accessTokenString, currUser);
                }
            }

            var moduleUsers = new List<Classroom_Module_Users>();

            var journeyElements = (from journeyModule in Db.Journey_Modules
                                   join module in Db.Modules on journeyModule.Module_Id equals module.Module_ID
                                   where journeyModule.Journey_Id == toSave.journeyId
                                   select new JourneyModule()
                                   {
                                       journeyModuleKey = journeyModule.Journey_Module_Key,
                                       moduleType = module.Module_Type,
                                       moduleId = journeyModule.Module_Id
                                   }).ToList();
            var classroomModuleIds = journeyElements.Where(a => a.moduleType == (int)ModuleTypes.CLASSROOM).Select(b => b.moduleId).ToList();
            var classroomBatches = new List<JourneyUserBatchObject>();
            if (classroomModuleIds.Count() > 0)
            {
                classroomBatches = (from batch in Db.Module_Batches
                                    join classroomModuleUsers in Db.Classroom_Module_Users
                                    on new { moduleId = batch.Module_Id, batchId = batch.Batch_Id }
                                    equals new { moduleId = classroomModuleUsers.Module_Id, batchId = (int)classroomModuleUsers.batch_id }
                                    into moduleUserCollection
                                    from moduleUser in moduleUserCollection.DefaultIfEmpty()
                                    where classroomModuleIds.Contains(batch.Module_Id)
                                    select new JourneyUserBatchObject
                                    {
                                        batchId = batch.Batch_Id,
                                        batchName = batch.Batch_Name,
                                        batchStartDate = batch.Batch_Start_Date,
                                        batchEndDate = batch.Batch_End_Date,
                                        batchStatus = batch.Batch_Status,
                                        batchMetaData = batch.Batch_MetaData,
                                        moduleId = batch.Module_Id,
                                        userId = moduleUser.User_Id,
                                        userStatus = moduleUser.Batch_user_status
                                    }).ToList();
            }

            foreach (var moduleItem in journeyElements)
            {
                if (moduleItem.moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    moduleItem.moduleBatches = classroomBatches.Where(batch => batch.moduleId == moduleItem.moduleId).Select(a => new ModuleBatch
                    {
                        batchId = a.batchId,
                        batchName = a.batchName,
                        batchStartDate = AppHelpers.getDateInUTCFormatForClient(a.batchStartDate),
                        batchEndDate = AppHelpers.getDateInUTCFormatForClient(a.batchEndDate),
                        batchStatus = a.batchStatus,
                        batchMetaData = a.batchMetaData,
                        moduleId = a.moduleId,
                    }).DistinctBy(a => a.batchId).ToList();

                    int nominatedUsersCount = 0;
                    moduleItem.moduleBatches.ForEach(batch =>
                    {
                        if (!string.IsNullOrEmpty(batch.batchMetaData))
                        {
                            var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batch.batchMetaData);
                            if (batchMeta.isNominationBatch)
                            {
                                nominatedUsersCount = classroomBatches.Where(a => a.batchId == batch.batchId && a.userStatus == (int)ClassroomModuleEnrolmentStatus.WAITLISTED).DistinctBy(a => a.userId).Count();
                            }
                        }
                    });

                    moduleItem.confirmedUsersCount = classroomBatches.Count(m => m.moduleId == moduleItem.moduleId && m.userStatus == (int)ClassroomModuleEnrolmentStatus.CONFIRMED);
                    moduleItem.waitlistedUsersCount = classroomBatches.Count(m => m.moduleId == moduleItem.moduleId && m.userStatus == (int)ClassroomModuleEnrolmentStatus.WAITLISTED) - nominatedUsersCount;
                    moduleItem.nominatedUsersCount = nominatedUsersCount;
                }
            }

            return journeyElements;
        }

        [HttpGet, Route("api/myJourney/startJourneyForLearner")]
        public bool startJourneyForLearner(int journeyId)
        {
            List<int> toEnrollModuleIds = (from journeyItem in Db.Journey_Modules
                                           where journeyItem.Journey_Id == journeyId
                                           select journeyItem.Module_Id).ToList();
            return true;
        }

        [HttpGet, Route("api/myJourney/updateCompletionProgress")]
        public async Task<bool> updateCompletionProgress(int moduleId)
        {
            if (AccessHelper.canUserAccessModule(moduleId))
            {
                var moduleAudienceRecord = (from audience in Db.Module_Audiences where audience.User_Id == userId && audience.Module_ID == moduleId select audience).FirstOrDefault();
                if (moduleAudienceRecord.Completion_Percentage == 0)
                {
                    moduleAudienceRecord.Completion_Percentage = 1;
                    moduleAudienceRecord.Started_On = DateTime.UtcNow;
                    moduleAudienceRecord.Updated_On = DateTime.UtcNow;
                    Db.SaveChanges();
                    await DBEntityHelper.updateModuleChangesToJourneyByUsers(moduleId, dbPointer, new List<int> { userId });
                }
            }
            else
            {
                return false;
            }
            return true;
        }

        [DoesUserHasTrainerContext]
        [HttpPost, Route("api/myJourney/parseUsersExcelForImportIntoJourney")] //Request body contains binary data and URL params are used for business logic.
        public async Task<HttpResponseMessage> parseUsersExcelForImportIntoJourney(int journeyId)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            List<User> response = new List<User>();
            var uploadedUserDetails = new List<UserBaseClass>();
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
            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            try
            {
                var userNames = new List<string>();
                var userEmailIds = new List<string>();

                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string userID = dr["User ID"].ToString().TrimStart().TrimEnd().ToLower();
                    userNames.Add(userID);
                    string emailId = dr["User Email"].ToString().TrimStart().TrimEnd().ToLower();
                    if (string.IsNullOrEmpty(userID) && !string.IsNullOrEmpty(emailId))
                    {
                        userEmailIds.Add(emailId);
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
                List<UserInformation> userdetails = DBEntityHelper.getUserInfoFromDetails(dbPointer, uploadedUserDetails.Select(u => u.UserName).ToList(), uploadedUserDetails.Select(u => u.Email).ToList());
                var userIds = Db.getAdminRestrictedUserIds(userId);
                if (userIds != null && userdetails != null)
                {
                    var isAllUsersAreInvalidForSubAdmin = userdetails.All(details => !userIds.Contains(details.userId) );
                    if (isAllUsersAreInvalidForSubAdmin)
                    {
                        return Request.CreateErrorResponse(HttpStatusCode.Forbidden, APIResponseErrors.DIS_Common_007.ToJson());
                    }
                }
                var users = new List<Users>();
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
                if (isUserNameEncoded && users != null && users.Any())
                {
                    users.Decode(obj => obj.User_Name);
                }
                var existingUserIds = users.Select(a => a.User_Id).ToList();
                foreach (var userId in existingUserIds)
                {
                    var isDuplicateRecord = response.Any(a => a.UserId == userId);

                    if (isDuplicateRecord)
                    {
                        continue;
                    }
                    var userRecord = users.Find(x => (x.User_Id) == userId);

                    var userInfo = new User
                    {
                        UserName = userRecord.User_Name,
                        UserId = userRecord.User_Id,
                        FirstName = userRecord.First_Name,
                        LastName = userRecord.Last_Name,
                        Email = userRecord.Email,
                        userFullName = userRecord.Display_Name,
                        ProfilePic = userRecord.Profile_Pic,
                        userProfileLinks = userRecord.User_Profile_Links
                    };
                    response.Add(userInfo);
                }
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }
            var ioHelper = AppHelpers.getIoHelper();
            response.ForEach(u => u.ProfilePic = ioHelper.getAbsoluteUrl(u.ProfilePic, false));
            var TotalUserRecord = new
            {
                totalUserRecord = uploadedUserDetails,
                frontendResponse = response
            };
            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(TotalUserRecord, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }
        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/myJourney/getJourneyUserIds")]
        public List<int> getJourneyUserIds(int journeyId)
        {
            var journeyUserIds = (from journeyUser in Db.Journey_Users
                                  join user in Db.Users on journeyUser.User_Id equals user.User_Id
                                  where journeyUser.Journey_Id == journeyId
                                  select journeyUser.Users.User_Id).ToList();
            return journeyUserIds;
        }

        [HttpPost, Route("api/journey/getJourneysForAnalytics")]
        public dynamic getJourneysForAdmin(ModuleAnalyticsSearchRequest searchRequest)
        {
            var journeyList = (from journeys in Db.Learner_Journeys
                           where 
                           // Handle enrollment type filter
                           (searchRequest.enrollmentType == null ||
                           searchRequest.enrollmentType == PeriodicReminderEnrollmentType.BOTH ||
                           (searchRequest.enrollmentType == PeriodicReminderEnrollmentType.MANDATORY_JOURNEY && journeys.Allow_Self_Enrollment == false) ||
                           (searchRequest.enrollmentType == PeriodicReminderEnrollmentType.SELF_ENROLLED_JOURNEY && journeys.Allow_Self_Enrollment == true))
                           &&
                           // Handle search text filter
                           ((string.IsNullOrEmpty(searchRequest.searchText) || journeys.Journey_Name.ToLower().Contains(searchRequest.searchText.Trim().ToLower())) && journeys.Journey_Users.Count() > 0 && journeys.Journey_Type != 2 && journeys.Journey_Type != 3)
                           orderby journeys.Journey_Name
                           select new
                           {
                               journeyId = journeys.Journey_Id,
                               journeyName = journeys.Journey_Name,
                               enrollmentType = journeys.Allow_Self_Enrollment ? (int)PeriodicReminderEnrollmentType.SELF_ENROLLED_JOURNEY : (int)PeriodicReminderEnrollmentType.MANDATORY_JOURNEY
                           });

            if (!searchRequest.fetchAll)
            {
                journeyList = journeyList.Skip(searchRequest.skipCount).Take(searchRequest.takeCount);
            }
            return journeyList.ToList();
        }

        [HttpPost, Route("api/myJourney/getMandatoryItemDetails")]
        public dynamic getMandatoryItemDetails(JourneyMandatoryItemsRequest request)
        {
            var artifactCfg = AppHelpers.getPlatformModuleConfiguration(Db);
            var additionalFilters = ArtifactEntityHelper.getAdditionalFilters(Db, userId, out bool returnEmptyResults, artifactCfg,null, true);
            var artifacts = new List<Artifact>();
            if (!returnEmptyResults)
                artifacts = ArtifactEntityHelper.getRestrictedArtifactsByIds(Db, request.artifactIds, additionalFilters);


            var modules = DBModuleEntityHelper.getModuleDetails(request.moduleIds, dbPointer, userId, false, false);
            return new
            {
                modules = modules,
                artifacts = artifacts
            };
        }

        [HttpGet, Route("api/myJourney/getSharableLinkForJourney/{journeyId}")]
        public string getSharableLinkForJourney(int journeyId)
        {
            return DBModuleEntityHelper.getSharableLinkForJourney(Db, journeyId);
        }

        public void updateJourneySummary(int journeyId)
        {
            _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateJourneySummaryForUser), queries =>
            {
                return _dapperHelper.Execute(queries, new { journeyId = journeyId  }, Db.DbPointer);
            });
        }

        #region idap
        [HttpPost, Route("api/myJourney/getIdapData")]
        public string getIdapData(dynamic idapRequest)
        {
            double timespan = DateTime.UtcNow.Subtract(DateTime.MinValue).TotalMilliseconds;
            idapRequest.data.timestamp = timespan;
            string token = JwtHelper.GenerateToken(timespan.ToString());
            dynamic searchData = new ExpandoObject();
            searchData = idapRequest;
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
            return response;
        }

        [HttpPost, Route("api/myJourney/saveIdapData")]
        public int saveIdapData(dynamic idapRequest)
        {
            double timespan = DateTime.UtcNow.Subtract(DateTime.MinValue).TotalMilliseconds;
            //idapRequest.data.timestamp = timespan;
            string token = JwtHelper.GenerateToken(timespan.ToString());
            dynamic searchData = new ExpandoObject();
            searchData = idapRequest;
            searchData.data.timestamp = timespan;
            var idapMeta = new JourneyMetaData { isIdap = true };
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            searchData.data.journeyId = createJourney(new JourneyEntity
            {
                journeyName = $"IDAP Journey for {currUser.FirstName} {currUser.LastName}",
                journeyDescription = $"IDAP Journey for {currUser.FirstName} {currUser.LastName}",
                journeyMetaData = JsonConvert.SerializeObject(idapMeta),
                journeyDays = 1
            });
            var webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["function-token"] = token
                },
                Encoding = Encoding.UTF8
            };

            string response = webClient.UploadString($"{CustomConfigurationProvider.AppSettings("CosmosLogUrl")}", "POST", JsonConvert.SerializeObject(searchData));
            // Creating dummy journey for the user

            return searchData.data.journeyId;
        }

        [HttpPost, Route("api/myJourney/updateIdapData/{shouldNotify}")]
        public async Task<string> updateIdapData(bool shouldNotify, dynamic idapRequest)
        {
            double timespan = DateTime.UtcNow.Subtract(DateTime.MinValue).TotalMilliseconds;
            string token = JwtHelper.GenerateToken(timespan.ToString());
            dynamic searchData = new ExpandoObject();
            idapRequest.data.timestamp = timespan;
            searchData = idapRequest;

            var webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["function-token"] = token
                },
                Encoding = Encoding.UTF8
            };
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            int journeyId = idapRequest.data.journeyId;
            int idapUserId = idapRequest.data.userId;
            var journeyRecord = (from journeyUser in Db.Journey_Users where journeyUser.Journey_Id == journeyId && journeyUser.User_Id == idapUserId select journeyUser).FirstOrDefault();
            if (idapRequest.data.idapData.idapStatus == (int)MyJourneyStatus.SUBMITTED && shouldNotify)
            {
                var status = (int)MyJourneyStatus.SUBMITTED;
                if (journeyRecord == null)
                {
                    var approvalRequest = Db.Journey_Users.Create();
                    approvalRequest.User_Id = idapUserId;
                    approvalRequest.Journey_Id = journeyId;
                    approvalRequest.Status = (int)MyJourneyStatus.SUBMITTED;
                    approvalRequest.Updated_On = DateTime.UtcNow;
                    approvalRequest.Manager_Comments = "";
                    Db.Journey_Users.Add(approvalRequest);
                }
                else if (shouldNotify)
                {
                    status = (int)MyJourneyStatus.RESUBMITTED;
                    journeyRecord.Status = (int)MyJourneyStatus.RESUBMITTED;
                }
                if (shouldNotify)
                {
                    NotifyIDAPSubmissionToManager(status, idapRequest, currUser);
                }
            }
            if (idapRequest.data.idapData.idapStatus == (int)MyJourneyStatus.APPROVED && shouldNotify)
            {

                if (journeyRecord != null)
                {
                    journeyRecord.Manager_Comments = idapRequest.data.managerComments;
                    journeyRecord.Status = (int)MyJourneyStatus.APPROVED;
                    Db.SaveChanges();
                }
                await DBModuleEntityHelper.assignUserToModules(Db, journeyId, idapUserId, dbPointer, currUser, accessTokenString);
                NotifyIDAPApprovalToUser(idapRequest, currUser);
            }
            else if (idapRequest.data.idapData.idapStatus == (int)MyJourneyStatus.REJECTED && shouldNotify)
            {
                if (journeyRecord != null)
                {
                    journeyRecord.Manager_Comments = idapRequest.data.managerComments;
                    if (idapRequest.data.idapData.idapStatus == (int)MyJourneyStatus.REJECTED)
                    {
                        journeyRecord.Status = (int)MyJourneyStatus.REJECTED;
                    }
                    NotifyIDAPApprovalToUser(idapRequest, currUser);
                }
            }

            Db.SaveChanges();
            string response = webClient.UploadString($"{CustomConfigurationProvider.AppSettings("CosmosUpsertUrl")}", "POST", JsonConvert.SerializeObject(searchData));
            return response;
        }

        private bool NotifyIDAPApprovalToUser(dynamic idapRequest, MinimalisticUser currUser)
        {

            var eventData = new IDAPApproved
            {
                userId = userId,
                idapStatus = idapRequest.data.idapData.idapStatus,
                journeyId = idapRequest.data.journeyId,
                userFullName = $"{currUser.FirstName} {currUser.LastName}",
                userName = currUser.UserName
            };
            int journeyId = idapRequest.data.journeyId;
            int submitteduserId = idapRequest.data.userId;
            eventData.PrepareAndInsertNotifications<IDAPApproved>(new List<int> { submitteduserId }, journeyId, dbPointer, accessTokenString);
            return true;
        }

        private bool NotifyIDAPSubmissionToManager(int idapStatus, dynamic idapRequest, MinimalisticUser currUser)
        {
            var reportingManagers = (from userManager in Db.User_Managers where userManager.User_Id == userId && userManager.Manager_Type_Id == 1 select userManager.Manager_Id).ToList();
            if (reportingManagers.Count > 0)
            {
                var eventData = new IDAPSubmitted
                {
                    userId = userId,
                    journeyId = idapRequest.data.journeyId,
                    userFullName = $"{currUser.FirstName} {currUser.LastName}",
                    userName = currUser.UserName,
                    status = idapStatus
                };
                int journeyId = idapRequest.data.journeyId;
                eventData.PrepareAndInsertNotifications<IDAPSubmitted>(reportingManagers, journeyId, dbPointer, accessTokenString);
            }
            return false;
        }


        [HttpPost, Route("api/myJourney/deleteJoureyModule")]
        public bool deleteJourneyModule(dynamic deleteRequest)
        {
            List<int> moduleIds = new List<int>();
            foreach (int moduleId in deleteRequest.moduleIds)
            {
                moduleIds.Add(moduleId);
            }
            int journeyId = deleteRequest.journeyId;
            var journeyModuleRecords = (from journeyModule in Db.Journey_Modules
                                        join journeySequence in Db.Journey_User_Module_Sequencing on new { moduleKey = journeyModule.Journey_Module_Key, journeyId = journeyModule.Journey_Id } equals new { moduleKey = journeySequence.Journey_Module_Key, journeyId = journeySequence.Journey_Id }
                                        where journeyModule.Journey_Id == journeyId && moduleIds.Contains(journeyModule.Module_Id)
                                        select new
                                        {
                                            journeyModule = journeyModule,
                                            journeySequence = journeySequence
                                        }).ToList();
            if (journeyModuleRecords.Count > 0)
            {
                foreach (var journeyRecord in journeyModuleRecords)
                {
                    Db.Journey_Modules.Remove(journeyRecord.journeyModule);
                    Db.Journey_User_Module_Sequencing.Remove(journeyRecord.journeySequence);
                }
                Db.SaveChanges();
                return true;
            }
            return false;
        }

        [HttpPost, Route("api/myJourney/notifyIdapStatusUpdate")]
        public bool notifyIdapStatusUpdate(IDAPStatusUpdate statusObject)
        {
            statusObject.PrepareAndInsertNotifications<IDAPStatusUpdate>(new List<int> { statusObject.receivingUserId }, statusObject.idapJourneyId, dbPointer, accessTokenString);
            return true;
        }


        [HttpGet, Route("api/myJourney/getMyManagerInfo/{userId}")]
        public UserInfo getMyManagerInfo(int userId)
        {
            var managerRecord = (from userManager in Db.User_Managers where userManager.User_Id == userId && userManager.Manager_Type_Id == 1 select userManager).FirstOrDefault();
            if (managerRecord != null)
            {
                return DBEntityHelper.getUserInfo(managerRecord.Manager_Id, Db, dbPointer);
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No manager for : {userId}");
            }
        }

        [HttpGet, Route("api/myJourney/getMyReporteeInfo/{userId}")]
        public UserInfo getMyReporteeInfo(int userId)
        {
            return DBEntityHelper.getUserInfo(userId, Db, dbPointer);
        }

        [HttpPost, Route("api/module/generateSurveyAndInvitePeople")]
        public async Task<dynamic> generateSurveyAndInvitePeople(IDAPSurveyRequest moduleSurveyRequest)
        {
            var webClient = AppHelpers.getWebClientForTypeForm();
            var request = new
            {
                fields = moduleSurveyRequest.fields,
                hidden = moduleSurveyRequest.hidden,
                settings = moduleSurveyRequest.settings,
                title = moduleSurveyRequest.title,
                thankyou_screens = new List<dynamic> {
                    new
                        {
                            @ref ="idap-thankyou-screen",
                            title = "Your feedback was submitted successfully...!",
                                properties = new
                                {
                                    show_button = false,
                                    share_icons = false
                                }
                            }
                }
            };


            foreach (var field in request.fields)
            {
                if (field.type == "group")
                {
                    var fields = new List<dynamic>();
                    foreach (var question in field.properties.fields)
                    {
                        question.properties = (question.properties == null) ? new { description = "" } : question.properties;
                        question.validations = (question.validations == null) ? new { required = true } : question.validations;

                        fields.Add(new ProviderSurveyQuestionRequest
                        {
                            properties = question.properties,
                            title = question.title,
                            type = question.type,
                            validations = question.validations
                        });
                    }
                    if (field.validations == null)
                    {
                        field.validations = new { };
                    }
                    field.properties = new
                    {
                        show_button = false,
                        button_text = "",
                        fields = fields
                    };
                }
            }

            string payload = JsonConvert.SerializeObject(request);
            string response = webClient.UploadString(
                CustomConfigurationProvider.AppSettings("TypeFormUrl"), "POST", payload);
            ProviderSurvey moduleSurvey = JsonConvert.DeserializeObject<ProviderSurvey>(response);
            moduleSurvey.previewUrl = string.Format("{0}{1}", CustomConfigurationProvider.AppSettings("TypeFormWebUrl"), moduleSurvey.id);
            updateWebhook(moduleSurvey);
            moduleSurveyRequest.idapDocument.data.idapData.developmentAreasFeedback.surveyId = moduleSurvey.id;
            moduleSurveyRequest.idapDocument.data.idapData.isNew = false;
            var journeyId = (moduleSurveyRequest.journeyId != 0) ? moduleSurveyRequest.journeyId : saveIdapData(moduleSurveyRequest.idapDocument);
            if (moduleSurveyRequest.journeyId != 0)
            {
                await updateIdapData(false, moduleSurveyRequest.idapDocument);
            }
            moduleSurveyRequest.idapDocument.data.journeyId = journeyId;
            inviteUsersToSurvey(new { userIdsToInvite = moduleSurveyRequest.userIdsToInvite, surveyId = moduleSurvey.id, journeyId = journeyId });
            return moduleSurveyRequest.idapDocument.data;
        }

        private bool updateWebhook(ProviderSurvey survey)
        {
            var webClient = AppHelpers.getWebClientForTypeForm();
            var hostUrl = HttpContext.Current.Request.Url.AbsoluteUri.Split(new string[] { "/api/" }, StringSplitOptions.None)[0];
            WebhookPayload webhookPayload = new WebhookPayload
            {
                url = string.Format("{0}/api/journey/deleteIDAPSurveyBuzz", hostUrl),
                enabled = true
            };
            string webhookTag = AppHelpers.EncodeTo64(survey.title.Replace(" ", "_"));
            string webhookUpdateURL = string.Format("{0}/{1}/webhooks/{2}", CustomConfigurationProvider.AppSettings("TypeFormUrl"), survey.id, webhookTag);
            string response = webClient.UploadString(webhookUpdateURL, "PUT", JsonConvert.SerializeObject(webhookPayload));
            return true;
        }

        [HttpPost, Route("api/module/inviteUsersToSurvey")]
        public bool inviteUsersToSurvey(dynamic inviteObject)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var surveyUrl = string.Format("{0}{1}", CustomConfigurationProvider.AppSettings("TypeFormWebUrl"), inviteObject.surveyId);
            TaskWithContext.Run(async () =>
            {
                using (var Db1 = new Skilltron_ClientConnection(dbPointer))
                {
                    foreach (int userId in inviteObject.userIdsToInvite)
                    {
                        var webhookParams = new WebhookParams { userId = userId, dbPointer = dbPointer, entityId = inviteObject.journeyId };
                        var surveyLink = $"{surveyUrl}/fallback?token={CryptoHelper.Encrypt(webhookParams)}";
                        int journeyId = inviteObject.journeyId;
                        var metadata = new IDAPMeta { journeyId = journeyId };
                        var buzzPost = new BuzzPost
                        {
                            buzzPostContent = $"Please rate the given competencies on a scale of 1 to 5, where 5 - Outstanding; 4 - Exceeds Expectations; 3 - Competent; 2 - Needs Improvement; 1 - Not observed \n. {surveyLink}",
                            audiences = new List<int> { userId },
                            buzzPostShareType = 6, //Specific User accross system
                            status = 2, // published
                            buzzPostType = 1, // Normal buzz
                            buzzPostMetaData = JsonConvert.SerializeObject(metadata),
                        };
                        await DBEntityHelper.creteBuzzPost(Db1, dbPointer, buzzPost, currUser, accessTokenString);
                    }
                }
            });
            return true;
        }

        [HttpGet, Route("api/journey/getFeedbackResponses/{surveyId}")]
        public SurveyResponses getFeedbackResponses(string surveyId)
        {
            string url = string.Format("{0}/{1}/responses?page_size=1000", CustomConfigurationProvider.AppSettings("TypeFormUrl"), surveyId);
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Authorization"] = string.Format("bearer {0}",  CustomConfigurationProvider.AppSettings("TypeFormToken"))
                },
                Encoding = Encoding.UTF8
            };

            string response = webClient.DownloadString(url);
            var feedbackResponses = new SurveyResponses();
            if (!string.IsNullOrEmpty(response))
            {
                var surveyResponses = JsonConvert.DeserializeObject<SurveyResponses>(response);
                var moduleId = 0;
                var userIds = new List<int>();
                foreach (var surveyResponse in surveyResponses.items)
                {
                    if (surveyResponse.hidden != null)
                    {
                        string token = surveyResponse.hidden.token;
                        if (!string.IsNullOrEmpty(token))
                        {
                            var decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
                            var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
                            surveyResponse.webhookParams = webhookparams;
                            userIds.Add(webhookparams.userId);
                            moduleId = webhookparams.entityId;
                            feedbackResponses.items.Add(surveyResponse);
                        }
                    }
                }
            }
            return feedbackResponses;
        }

        [HttpGet, Route("api/journey/isSelfEnrollableJourneyAvailabe")]
        public bool isSelfEnrollableJourneyAvailabe()
        {
            var isSelfEnrollJourneyAvailabe = Db.Learner_Journeys.Any(journey => journey.Allow_Self_Enrollment);
            return isSelfEnrollJourneyAvailabe;
        }

        #endregion

    }
}