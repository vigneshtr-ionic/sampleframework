using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Web.Http;
using Newtonsoft.Json;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.LiveAPI;
using WebApiService.DTOs.Notification;
using WebApiService.Models;
using System.Drawing;
using WebApiService.DTOs.Common;
using WebApiService.AppClasses.Observables;
using WebApiService.DbModels;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using System.Web;
using WebApiService.AppClasses.ApiAccess;
using System.Configuration;
using System.Net;
using System.Net.Http;
using System.Threading.Tasks;
using System.Text.RegularExpressions;
using DisprzCommonLibrary.Models.Enums;
using WebApiService.Utils;
using PlatformModuleConfiguration = DisprzCommonLibrary.Models.PlatformModuleConfiguration;
using DisprzCommonLibrary.Models.LearningActivity;
namespace WebApiService.Controllers.Corporate
{
    [SkilltronAuthFilter]
    public class LiveModuleController : AppApiController
    {
        [HttpPost, Route("api/livemodule/createLiveModule")]
        public SkillModuleRequest createLiveModule(SkillModuleRequest moduleEntity)
        {
            var module = Db.Modules.Find(moduleEntity.moduleId);
            if (string.IsNullOrEmpty(moduleEntity.description))
                moduleEntity.description = module.Module_Description;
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


            if (module != null)
            {
                var metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(moduleEntity.metaInformation);
                DateTime scheduledDate = metaInfoObject.scheduledDate.ToUniversalTime();
                var presenterUser = Db.Users.Find(presenterId);

                try
                {
                    var liveSession = LiveMicroServiceHelper.createLiveSession(new LiveClassCreationRequest
                    {
                        className = moduleEntity.name,
                        // ReSharper disable once PossibleNullReferenceException
                        userName = presenterUser.User_Name,
                        userEmail = presenterUser.Email,
                        userPreferredLanguage = presenterUser.User_Preferred_Language,
                        displayName = $"{presenterUser.First_Name} {presenterUser.Last_Name}",
                        dbPointer = dbPointer,
                        scheduledDate = scheduledDate,
                        userId = presenterUser.User_Id,
                        durationinMinutes = metaInfoObject.sessionDuration,
                        isAVRequired = metaInfoObject.avEnabled,
                        canExtend = metaInfoObject.terminateSessionAt == null,
                        canRecord = metaInfoObject.recordSession,
                        surveyTemplateId = this.getSurveyTemplateId(dbPointer),
                        logoIdentifier = moduleEntity.logoIdentifier,
                        liveModuleProvider = moduleEntity.moduleCourseType
                    }, accessTokenString);
                    moduleEntity.providerMeetingId = liveSession.providerMeetingId;
                    LiveMicroServiceHelper.onPostCreate(dbPointer, moduleEntity, accessTokenString);
                    var metaAfterPostCreate = JsonConvert.DeserializeObject<ModuleMetaData>(moduleEntity.metaInformation);
                    metaInfoObject.jobId = metaAfterPostCreate.jobId;
                    metaInfoObject.teamsGroupId = metaAfterPostCreate.teamsGroupId;
                    LiveMicroServiceHelper.updateLiveInfoToMetaData(dbPointer, moduleEntity, liveSession, metaInfoObject, accessTokenString);
                }
                catch (Exception ex)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.InternalServerError, ErrorCodes.EXCEPTION_WHILE_CREATING_LIVE_CLASS.ToString(), ex.Message);
                }

                //moduleEntity.lessonId = module.Module_LessonId;
                //moduleEntity.providerMeetingId = module.Provider_Meeting_Id;
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                if (presenterId != 0)
                {
                    if (userId != presenterId) // If this module is created by me and someone else is presenter
                    {
                        var isPresenterUnderSkillAsLearner = checkIfPresenterHasOnlyLearnerRole(skillInfo.skillUserRecordsOfPresenter, presenterId);
                        // If so, add his id to moduleEntity.learnerIds, if it does not already have it, so that he can get
                        // added as a Module_Audience, with below code flow
                        if (isPresenterUnderSkillAsLearner && !moduleEntity.learnerIds.Contains(presenterId))
                        {
                            moduleEntity.learnerIds.Add(presenterId);
                            DBEntityHelper.updateLearnerMappingUnderModule(Db, new LiveModuleLearners
                            {
                                skillId = moduleEntity.skillId,
                                moduleId = moduleEntity.moduleId,
                                learnerIds = moduleEntity.learnerIds,
                                moduleEnrollmentType = (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT,
                                dbPointer = dbPointer
                            }, DateTime.UtcNow, moduleEntity.fetchLiveModuleDate() ?? DateTime.UtcNow, true); // DateTime.UtcNow is just a fallback
                        }

                    }
                    DBEntityHelper.sendLiveModuleInvitesInThread(new List<int> { presenterId }.ToArray(), moduleEntity, (int)EmailTemplateTypes.PRESENTER_LIVE_SESSION_INVITE, dbPointer, currUser, accessTokenString);
                }

                var moderators = moduleEntity.fetchModeratorsIds();

                if (moderators.Count() > 0)
                {
                    var moderatorList = DBEntityHelper.GetUserDetailsWithEmail(dbPointer, moderators.ToList(), true);
                    var moderatorParticipantList = (from users in moderatorList
                                                    where moderators.Contains(users.UserId)
                                                    select new LiveSessionParticipant
                                                    {
                                                        participantDisplayName = users.DisplayName,
                                                        participantUniqueName = users.UserName,
                                                        userId = users.UserId,
                                                        participantEmail = users.Email
                                                    }).ToList();

                    LiveMicroServiceHelper.addModeratorstoSession(moderatorParticipantList, module.Module_ID, dbPointer, accessTokenString);

                    DBEntityHelper.sendLiveModuleInvitesInThread(moderators.ToArray(), moduleEntity, (int)EmailTemplateTypes.MODERATOR_LIVE_SESSION_INVITE, dbPointer, currUser, accessTokenString);
                }
                if (metaInfoObject.isSurveyEnabled)
                {
                   DBModuleEntityHelper.RunEvaluationForModule(Db, dbPointer, accessTokenString,module);
                }
            }

            IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, moduleEntity.moduleId));
            return moduleEntity;
        }

        [HttpGet, Route("api/livemodule/addGameinarSessionToModule")]
        public GameinarDetails addGameinarSessionToModule(int moduleId)
        {
            if (moduleId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid module id");
            }
            var moduleDetails = Db.Modules.Find(moduleId);
            if (moduleDetails != null && !String.IsNullOrEmpty(moduleDetails.Module_Metadata))
            {
                var moduleMetaData = JsonConvert.DeserializeObject<ModuleMetaData>(moduleDetails.Module_Metadata);
                var sessionCreationRequest = new LiveClassCreationRequest
                {
                    className = moduleDetails.Module_Name,
                    userName = moduleMetaData.sessionPresenterUserName,
                    scheduledDate = moduleMetaData.scheduledDate,
                    durationinMinutes = moduleMetaData.sessionDuration,
                    isAVRequired = false, //Gameinar widget session will not have audio/video functionality
                    canRecord = false, //Gameinar widget session will not have recording 
                };
                var gameinarSessionId = GameinarHelper.GenerateSession(sessionCreationRequest, Db);

                GuestSession guestSession = new GuestSession();
                guestSession.clientIdentifier = dbPointer;
                if (moduleMetaData.moduleCourseType == MoocPartners.MS_TEAMS)
                {
                    var msTeamPartnerData = (from moocPartner in Db.MOOC_Partners
                                             where moocPartner.Partner_Id == (int)MoocPartners.MS_TEAMS
                                             select new MoocPartner
                                             {
                                                 partnerId = moocPartner.Partner_Id,
                                                 partnerName = moocPartner.Partner_Name,
                                                 partnerMeta = moocPartner.Meta_Data
                                             }).FirstOrDefault();
                    if (!string.IsNullOrEmpty(msTeamPartnerData.partnerMeta))
                    {
                        var msTeamPartnerMetaData = JsonConvert.DeserializeObject<MoocPartnerMeta>(msTeamPartnerData.partnerMeta);
                        var context = "context={\"subEntityId\":\"" + gameinarSessionId + "\"}";
                        guestSession.externalAppUrl = HttpUtility.UrlEncode($"{msTeamPartnerMetaData.teamsEntityUrl}/{msTeamPartnerMetaData.teamsAppId}/{msTeamPartnerMetaData.teamsEntityId}?{context}");
                    }
                }
                guestSession.moduleId = moduleId;

                var orgInfo = (from dbOrgInfo in Db.Organization_Information
                               select new
                               {
                                   dbOrgInfo.Client_Url
                               }).First();

                var gameinarUrl = $@"/l/gameinar/register/{gameinarSessionId}/{AppHelpers.EncodeTo64(JsonConvert.SerializeObject(guestSession))}";
                moduleMetaData.gameinarDetails.joinUrl = AppHelpers.GetDynamicLinkHelper().GetDeviceNeutralUrl(gameinarUrl, orgInfo.Client_Url, dbPointer);
                moduleMetaData.gameinarDetails.gameinarSessionId = gameinarSessionId;

                var moduleEntity = new SkillModuleRequest
                {
                    moduleId = moduleId,
                    moduleCourseType = moduleMetaData.moduleCourseType
                };
                var liveSession = new LiveSession
                {
                    providerMeetingId = moduleDetails.Provider_Meeting_Id,
                };
                LiveMicroServiceHelper.updateLiveInfoToMetaData(dbPointer, moduleEntity, liveSession, moduleMetaData, accessTokenString);
                return moduleMetaData.gameinarDetails;
            }
            return null;
        }


        [HttpGet, Route("api/livemodule/addGameinarSessionToBatch")]
        public GameinarDetails addGameinarSessionToBatch(int moduleId, int batchId)
        {
            if (moduleId == 0 || batchId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid module/batch id");
            }
            var moduleDetails = (from modulebatches in Db.Module_Batches
                                 join moduleAuthor in Db.Users
                                 on modulebatches.Modules.Module_Author equals moduleAuthor.User_Id
                                 where modulebatches.Batch_Id == batchId && modulebatches.Module_Id == moduleId
                                 select new
                                 {
                                     moduleAuthorUserName = moduleAuthor.User_Name,
                                     moduleAuthorUserId = moduleAuthor.User_Id,
                                     modulebatches
                                 }).FirstOrDefault();
            var gameinarAVDisabled = true;
            var moduleConfigSettings = (from appSettings in Db.Application_Settings
                                        where appSettings.Setting_Id == (int)ApplicationSettingTypes.MODULES_CONFIGURATION
                                        select appSettings.Setting_Value).FirstOrDefault();
            if (!string.IsNullOrEmpty(moduleConfigSettings))
            {
                var moduleConfig = JsonConvert.DeserializeObject<PlatformModuleConfiguration>(moduleConfigSettings);
                gameinarAVDisabled = moduleConfig.LiveModuleConfig.DisableGameinarAV;
            }
            if (moduleDetails != null && !String.IsNullOrEmpty(moduleDetails.modulebatches.Batch_MetaData))
            {
                var batchMetaData = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleDetails.modulebatches.Batch_MetaData);

                LiveClassCreationRequest creationRequest = new LiveClassCreationRequest();
                creationRequest.className = moduleDetails.modulebatches.Batch_Name;
                creationRequest.userName = moduleDetails.moduleAuthorUserName;
                creationRequest.scheduledDate = (DateTime)moduleDetails.modulebatches.Batch_Start_Date;
                creationRequest.durationinMinutes = (int)(moduleDetails.modulebatches.Batch_End_Date.Value - moduleDetails.modulebatches.Batch_Start_Date.Value).TotalMinutes;
                creationRequest.isAVRequired = !gameinarAVDisabled; //Gameinar widget session will not have audio/video functionality
                creationRequest.canRecord = false;//Gameinar widget session will not have recording 

                var gameinarSessionId = GameinarHelper.GenerateSession(creationRequest, Db);

                GuestSession guestSession = new GuestSession();
                guestSession.clientIdentifier = dbPointer;
                guestSession.moduleId = moduleId;
                guestSession.batchId = batchId;

                var orgInfo = (from dbOrgInfo in Db.Organization_Information
                               select new
                               {
                                   dbOrgInfo.Client_Url
                               }).First();
                var gameinarUrl = $@"/l/gameinar/register/{gameinarSessionId}/{AppHelpers.EncodeTo64(JsonConvert.SerializeObject(guestSession))}";

                batchMetaData.gameinarDetails.joinUrl = AppHelpers.GetDynamicLinkHelper().GetDeviceNeutralUrl(gameinarUrl, orgInfo.Client_Url, dbPointer);
                batchMetaData.gameinarDetails.sessionPresenterUserId = moduleDetails.moduleAuthorUserId;
                batchMetaData.gameinarDetails.sessionPresenterUserName = moduleDetails.moduleAuthorUserName;
                batchMetaData.gameinarDetails.gameinarSessionId = gameinarSessionId;

                moduleDetails.modulebatches.Batch_MetaData = JsonConvert.SerializeObject(batchMetaData);
                Db.SaveChanges();
                return batchMetaData.gameinarDetails;
            }
            return null;
        }

        [HttpGet, Route("api/livemodule/removeGameinarSessionFromModule")]
        public IHttpActionResult removeGameinarSessionFromModule(int moduleId)
        {
            if (moduleId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid module id");
            }
            var moduleDetails = Db.Modules.Find(moduleId);
            if (moduleDetails != null && !String.IsNullOrEmpty(moduleDetails.Module_Metadata))
            {
                var moduleMetaData = JsonConvert.DeserializeObject<ModuleMetaData>(moduleDetails.Module_Metadata);
                moduleMetaData.gameinarDetails = new GameinarDetails();
                moduleDetails.Module_Metadata = JsonConvert.SerializeObject(moduleMetaData);
                Db.SaveChanges();
            }
            return Ok(new { status = true });
        }

        [HttpGet, Route("api/livemodule/removeGameinarSessionFromBatch")]
        public IHttpActionResult removeGameinarSessionFromBatch(int moduleId, int batchId)
        {
            if (moduleId == 0 || batchId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid module/batch id");
            }
            var moduleBatch = (from moduleBatches in Db.Module_Batches
                               where moduleBatches.Batch_Id == moduleId && moduleBatches.Batch_Id == batchId
                               select new ModuleBatch
                               {
                                   batchMetaData = moduleBatches.Batch_MetaData
                               }).FirstOrDefault();
            if (moduleBatch != null && !String.IsNullOrEmpty(moduleBatch.batchMetaData))
            {
                var batchMetaData = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatch.batchMetaData);
                batchMetaData.gameinarDetails = new GameinarDetails();
                moduleBatch.batchMetaData = JsonConvert.SerializeObject(batchMetaData);
                Db.SaveChanges();
            }
            return Ok(new { status = true });
        }

        [HttpGet, Route("api/livemodule/getModuleIdFromLessonId")]
        public int getModuleIdFromLessonId(int moduleLessonId)
        {
            var moduleId = (from module in Db.Modules
                            where module.Module_Type == (int)ModuleTypes.LIVE && module.Module_LessonId == moduleLessonId
                            select module.Module_ID).FirstOrDefault();
            return moduleId;
        }
        [HttpGet, Route("api/livemodule/getModuleIdFromProviderSessionId")]
        public int getModuleIdFromProviderSessionId(string sessionId)
        {
            var moduleId = (from module in Db.Modules
                            where module.Module_Type == (int)ModuleTypes.LIVE && module.Provider_Meeting_Id == sessionId
                            select module.Module_ID).FirstOrDefault();
            return moduleId;
        }
        private EntityMetaData validateAndGetSessionInfo(int moduleId, int batchId, int batchSessionId, int entityType, string providerMeetingId, bool isDeliveringSession)
        {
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
            var liveSessionEntity = LiveSessionEntityHelper.GetLiveSessionEntityMapping(Db, dbPointer, accessTokenString, batchSessionId, entityType, providerMeetingId);
            if (liveSessionEntity != null)
            {
                var sessionEntityMetaData = JsonConvert.DeserializeObject<EntityMetaData>(liveSessionEntity.mappingMetaData);

                var moduleBatchInstructors = (from batchInstructors in Db.Module_Batch_Instructors
                                              where batchInstructors.Module_Id == moduleId && batchInstructors.Batch_Id == batchId
                                              select batchInstructors).ToList();
                var isLoggedInUserPresentInILTModule = moduleBatchInstructors.Any(a => a.Instructor_User_Id == userId);
                if (isLoggedInUserPresentInILTModule || moduleInfo.modules.Module_Author == userId)
                {
                    var moduleBatchSessionName = (from batchSessions in Db.Batch_Sessions
                                                  where batchSessions.Batch_id == batchId &&
                                                  batchSessions.Module_SessionRecord_Id == batchSessionId &&
                                                  batchSessions.Module_Id == moduleId
                                                  select batchSessions.Session_Name).FirstOrDefault();
                    sessionEntityMetaData.entitySessionName = moduleBatchSessionName;
                    var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                    if (sessionEntityMetaData.sessionPresenterStartTime == null)
                    {
                        LiveMicroServiceHelper.updatePresenterandGetUrlsByProvider((int)MoocPartners.DISPRZ_LIVE_V2, providerMeetingId, currUser.UserId, $"{currUser.FirstName} {currUser.LastName}", dbPointer, accessTokenString);
                        sessionEntityMetaData.sessionPresenterId = userId;
                        if (isDeliveringSession)
                        {
                            sessionEntityMetaData.sessionPresenterStartTime = DateTime.UtcNow;
                        }
                        sessionEntityMetaData.sessionPresenterUserName = currUser.UserName;
                        sessionEntityMetaData.sessionPresenterName = $"{currUser.FirstName} {currUser.LastName}";
                        var entityUpdateRequest = new LiveSessionToEntityMappingsRequest()
                        {
                            entityId = batchSessionId,
                            entityType = (int)LiveModuleEntityType.BATCHSESSION,
                            liveSessionProviderId = providerMeetingId,
                            liveSessionProviderType = (int)MoocPartners.DISPRZ_LIVE_V2,
                            mappingMetaData = JsonConvert.SerializeObject(sessionEntityMetaData)
                        };
                        LiveSessionEntityHelper.AddorUpdateLiveSessionToEntityMappings(dbPointer, accessTokenString, new List<LiveSessionToEntityMappingsRequest> { entityUpdateRequest });
                    }
                    else if (sessionEntityMetaData.sessionPresenterUserName != currUser.UserName)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "You are not authorized to plan/deliver this session");
                    }
                    return sessionEntityMetaData;
                }
                else
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "You are not authorized to plan/deliver this session");
                }
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Session Entiity is not valid");
            }
        }
        [HttpGet, Route("api/liveModule/prepareGameinarSession")]
        public GameinarSessionInfo prepareGameinarSession(int moduleId, int batchId, int batchSessionId, int entityType, string gameinarSessionId)
        {
            var sessionInfo = validateAndGetSessionInfo(moduleId, batchId, batchSessionId, entityType, gameinarSessionId, false);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var url = LiveMicroServiceHelper.getJoinUrlByProvider((int)MoocPartners.DISPRZ_LIVE_V2, gameinarSessionId, currUser.UserId, "prepare", dbPointer, accessTokenString);
            LiveSession liveInfo = new LiveSession();
            liveInfo.presentUrl = url;
            liveInfo.prepareUrl = url;
            liveInfo.sessionName = sessionInfo.entitySessionName;
            liveInfo.guestUrl = sessionInfo.guestUrl;
            return new GameinarSessionInfo { urlInfo = liveInfo };
        }
        [HttpGet, Route("api/liveModule/join/meetingnumber")]
        public string joinGameinarSession(int sessionRecordId)
        {
            if (sessionRecordId > 0)
            {
                var gameinarSessionId = Db.Database.SqlQuery<string>($"select live_session_provider_id from Live_Session_To_Entity_Mappings where entity_id = {sessionRecordId}").FirstOrDefault();
                checkAndAddParticipantToClassroombatch(sessionRecordId);
                if (gameinarSessionId == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "1001", "");
                }
                return gameinarSessionId;
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "1001", "");
            }
        }

        private void checkAndAddParticipantToClassroombatch(int sessionRecordId)
        {
            DBModuleEntityHelper.checkAndAddUserToClassroomBatch(userId, sessionRecordId, dbPointer, accessTokenString, getGraphAccessToken());
        }
        [HttpGet, Route("api/liveModule/joinGameinarSession")]
        public GameinarSessionInfo joinGameinarSession(string gameinarSessionId)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var participant = new LiveSessionParticipant
            {
                participantDisplayName = currUser.FirstName + " " + currUser.LastName,
                participantEmail = currUser.Email,
                participantUniqueName = currUser.UserName,
                userId = currUser.UserId
            };
            var sessionRecordId = Db.Database.SqlQuery<int>($"select entity_id from Live_Session_To_Entity_Mappings where live_session_provider_id = '{gameinarSessionId}'").FirstOrDefault();
            if (sessionRecordId > 0)
            {
                if (DBModuleEntityHelper.checkForSkillMasterUser(sessionRecordId, currUser, Db))
                {
                    checkAndAddParticipantToClassroombatch(sessionRecordId);
                }
            }
            LiveMicroServiceHelper.addParticipantstoSessionByProvider(new List<LiveSessionParticipant> { participant }, (int)MoocPartners.DISPRZ_LIVE_V2, gameinarSessionId, sessionRecordId, dbPointer, accessTokenString);
            var url = LiveMicroServiceHelper.getJoinUrlByProvider((int)MoocPartners.DISPRZ_LIVE_V2, gameinarSessionId, currUser.UserId, "live", dbPointer, accessTokenString);
            LiveSession liveInfo = new LiveSession();
            liveInfo.presentUrl = url;
            liveInfo.prepareUrl = url;
            return new GameinarSessionInfo { urlInfo = liveInfo };
        }
        [HttpGet, Route("api/liveModule/startGameinarSession")]
        public GameinarSessionInfo startGameinarSession(int moduleId, int batchId, int batchSessionId, int entityType, string gameinarSessionId)
        {
            var sessionInfo = validateAndGetSessionInfo(moduleId, batchId, batchSessionId, entityType, gameinarSessionId, true);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var url = LiveMicroServiceHelper.getJoinUrlByProvider((int)MoocPartners.DISPRZ_LIVE_V2, gameinarSessionId, currUser.UserId, "live", dbPointer, accessTokenString);
            LiveSession liveInfo = new LiveSession();
            liveInfo.presentUrl = url;
            liveInfo.prepareUrl = url;
            liveInfo.sessionName = sessionInfo.entitySessionName;
            liveInfo.guestUrl = sessionInfo.guestUrl;
            return new GameinarSessionInfo { urlInfo = liveInfo };
        }
        [HttpGet, Route("api/livemodule/getLiveJoinUrlWithModuleActivityCount")]
        public LiveModuleJoiningResponse getLiveJoinUrlWithModuleActivityCount()
        {
            LiveModuleJoiningResponse response = new LiveModuleJoiningResponse();
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            if (moduleId > 0)
            {
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                response.liveClassUrl = LiveMicroServiceHelper.getJoinUrl(moduleId, currUser.UserName,
                    userId, dbPointer, accessTokenString);

                var moduleDetails = (from module in Db.Modules
                                     where module.Module_Type == (int)ModuleTypes.LIVE && module.Module_ID == moduleId
                                     select new
                                     {
                                         module.Module_ID,
                                         module.Module_Name,
                                         module.Module_Activity_Count
                                     }).FirstOrDefault();
                response.moduleId = moduleDetails.Module_ID;
                response.moduleName = moduleDetails.Module_Name;
                response.activitiesCount = moduleDetails.Module_Activity_Count;
            }
            return response;
        }
        private bool updateModule(SkillModuleUpdateRequest moduleRequest)
        {
            if (moduleRequest.moduleId == 0)
            {
                return false;
            }

            var module = Db.Modules.Find(moduleRequest.moduleId);
            if (string.IsNullOrEmpty(moduleRequest.description))
                moduleRequest.description = module.Module_Description;
            if (module == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"\"No module exists with Module Id: {moduleRequest.moduleId}");
            }
            moduleRequest.discoverabilityData.moduleId = moduleRequest.moduleId;
            DBModuleEntityHelper.saveDiscoverabilitySettings(Db, moduleRequest.discoverabilityData);
            var isCertificateStatusUpdated = DBEntityHelper.IsCertificateStatusUpdated(module.Module_Metadata, moduleRequest.metaInformation);

            if (module.Module_State != (int)ModuleStates.DRAFT) //presenter, moderators details should be udpate only for draft live modules.
            {
                if (!String.IsNullOrEmpty(module.Module_Metadata) && !String.IsNullOrEmpty(moduleRequest.metaInformation))
                {
                    var moduleMetaData = JsonConvert.DeserializeObject<LiveModuleMetaData>(module.Module_Metadata);
                    var moduleRequestMetaData = JsonConvert.DeserializeObject<LiveModuleMetaData>(moduleRequest.metaInformation);

                    moduleMetaData.isCertificateAvailable = moduleRequestMetaData.isCertificateAvailable;
                    moduleMetaData.targetAudienceFor = moduleRequestMetaData.targetAudienceFor;
                    moduleMetaData.selectedCertificateDesign = moduleRequestMetaData.selectedCertificateDesign;
                    module.Module_Metadata = JsonConvert.SerializeObject(moduleMetaData);
                    module.Module_Cost = moduleRequest.moduleCost;
                    Db.SaveChanges(); //updating only certificate option for published live modules.
                    
                    // Push certificate creation event if new isCertificateStatusUpdated is true
                    if (isCertificateStatusUpdated)
                    {
                        DBEntityHelper.pushCertificateCreationEventToQueue(dbPointer, module.Module_ID, (int)UserCertificateTypes.INTERNAL_MODULE);
                    }

                    return true;
                }
            }
            var existingData = new SkillModuleRequest
            {
                metaInformation = module.Module_Metadata
            };
            var previousPresenter = existingData.fetchPresenterId();
            var newPresenter = moduleRequest.fetchPresenterId();
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            if (newPresenter != 0 && previousPresenter != newPresenter)
            {
                var presenter = Db.Users.Find(newPresenter);

                LiveMicroServiceHelper.updatePresenterandGetUrls(moduleRequest.moduleId, presenter.User_Id, presenter.User_Name,
                    $"{presenter.First_Name} {presenter.Last_Name}", dbPointer, accessTokenString);

                DBEntityHelper.sendLiveModuleInvitesInThread(new List<int> { newPresenter }.ToArray(), moduleRequest, (int)EmailTemplateTypes.PRESENTER_LIVE_SESSION_INVITE, dbPointer, currUser, accessTokenString);

                DBEntityHelper.sendLiveModuleInvites(new List<int> { previousPresenter }.ToArray(), moduleRequest, (int)EmailTemplateTypes.USER_REMOVED_FROM_LIVE_NOTIFICATION, dbPointer, currUser, accessTokenString, (int)LiveSessionEngagementTypes.PRESENTER);
            }
            else if (newPresenter != 0 && newPresenter == previousPresenter && moduleRequest.canSendUpdateEmail)
            {
                DBEntityHelper.sendLiveModuleInvitesInThread(new List<int> { newPresenter }.ToArray(), moduleRequest, (int)EmailTemplateTypes.PRESENTER_LIVE_SESSION_UPDATE, dbPointer, currUser, accessTokenString);
            }

            var oldModeratorIds = existingData.fetchModeratorsIds();
            var newModeratorIds = moduleRequest.fetchModeratorsIds();
            var removedModeratorIds = oldModeratorIds.Except(newModeratorIds);
            var moderatorsToInform = newModeratorIds.Except(oldModeratorIds);
            var existingModerators = oldModeratorIds.Except(removedModeratorIds);
            if (moderatorsToInform.Count() > 0)
            {
                var moderatorList = (from users in Db.Users
                                     where moderatorsToInform.Contains(users.User_Id)
                                     select new LiveSessionParticipant
                                     {
                                         participantDisplayName = users.Display_Name,
                                         participantUniqueName = users.User_Name,
                                         userId = users.User_Id,
                                         participantEmail = !String.IsNullOrEmpty(users.Email) ? users.Email : ""
                                     }).ToList();
                LiveMicroServiceHelper.addModeratorstoSession(moderatorList, module.Module_ID, dbPointer, accessTokenString);

                DBEntityHelper.sendLiveModuleInvitesInThread(moderatorsToInform.ToArray(), moduleRequest, (int)EmailTemplateTypes.MODERATOR_LIVE_SESSION_INVITE, dbPointer, currUser, accessTokenString);
            }
            if (existingModerators.Count() > 0 && moduleRequest.canSendUpdateEmail)
            {
                DBEntityHelper.sendLiveModuleInvitesInThread(existingModerators.ToArray(), moduleRequest, (int)EmailTemplateTypes.MODERATOR_LIVE_SESSION_UPDATE, dbPointer, currUser, accessTokenString);
            }
            if (removedModeratorIds.Count() > 0)
            {
                var removedModerators = (from users in Db.Users
                                         where removedModeratorIds.Contains(users.User_Id)
                                         select new LiveSessionParticipant
                                         {
                                             participantUniqueName = users.User_Name,
                                             userId = users.User_Id,
                                             participantEmail = users.Email
                                         }).ToList();
                if (removedModerators.Count > 0)
                {
                    DBEntityHelper.removeParticipantsAndSendInvitesFromLiveSessionInThread(removedModerators, (int)moduleRequest.lessonId, (int)LiveSessionEngagementTypes.MODERERATOR,
                    dbPointer, removedModeratorIds.ToArray(), moduleRequest, (int)EmailTemplateTypes.USER_REMOVED_FROM_LIVE_NOTIFICATION, currUser, accessTokenString);
                }
            }
            module.Module_Name = moduleRequest.name;
            module.Module_Description = moduleRequest.description;
            module.Module_Est_Time = moduleRequest.fetchLiveModuleDuration();
            module.Module_Metadata = moduleRequest.metaInformation;
            module.Module_Auto_Publish = moduleRequest.autoPublish;
            module.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();

            // Push certificate creation event if new isCertificateStatusUpdated is true
            if (isCertificateStatusUpdated)
            {
                DBEntityHelper.pushCertificateCreationEventToQueue(dbPointer, module.Module_ID, (int)UserCertificateTypes.INTERNAL_MODULE);
            }

            return true;
        }

        private bool saveLiveModuleAccessConfiguration(LiveModuleAccessConfiguration request)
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

        [HttpPost, Route("api/livemodule/updateLiveModule")]
        public SkillModuleRequest updateLiveModule(SkillModuleUpdateRequest moduleEntity)
        {
            var result = updateModule(moduleEntity);
            if (result && moduleEntity.lessonId > 0 || !string.IsNullOrEmpty(moduleEntity.providerMeetingId))
            {
                var module = Db.Modules.Find(moduleEntity.moduleId);
                if (string.IsNullOrEmpty(moduleEntity.description))
                    moduleEntity.description = module.Module_Description;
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
                var metaInfoObject = JsonConvert.DeserializeObject<ModuleMetaData>(moduleEntity.metaInformation);
                var moduleMetaData = JsonConvert.DeserializeObject<LiveModuleMetaData>(module.Module_Metadata);
                var shoudPublishEvaluation = module.Module_State ==(int)ModuleStates.DRAFT && !moduleMetaData.isSurveyEnabled && moduleMetaData.isSurveyEnabled != metaInfoObject.isSurveyEnabled;
                if (shoudPublishEvaluation)
                {
                    DBModuleEntityHelper.RunEvaluationForModule(Db, dbPointer, accessTokenString, module);
                }
                var audienceHavingReplayAccessInitially = (from moduleAudience in Db.Module_Audiences
                                                           where moduleAudience.Module_ID.Equals(moduleEntity.moduleId)
                                                               && moduleAudience.Is_Replay_Accessible == true
                                                           select moduleAudience.User_Id).ToList();

                if (moduleEntity.learnerIds == null) // moduleEntity.learnerIds comes as null, when nothing is sent from client-side
                {
                    moduleEntity.learnerIds = new List<int>();
                }

                // Check for presenter and record a flag if needed
                var learnerPresenterEncountered = false;
                var presenterId = moduleEntity.fetchPresenterId();
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);


                if (presenterId != 0)
                {
                    var presenterUser = Db.Users.Find(presenterId);
                  
                    try
                    {
                        var liveSession = LiveMicroServiceHelper.updateLiveSession(new LiveClassCreationRequest
                        {
                            className = moduleEntity.name,
                            sessionId = (int)moduleEntity.lessonId,
                            // ReSharper disable once PossibleNullReferenceException
                            userName = presenterUser.User_Name,
                            userEmail = presenterUser.Email,
                            displayName = $"{presenterUser.First_Name} {presenterUser.Last_Name}",
                            userId = presenterUser.User_Id,
                            dbPointer = dbPointer,
                            scheduledDate = metaInfoObject.scheduledDate,
                            durationinMinutes = metaInfoObject.sessionDuration,
                            isAVRequired = metaInfoObject.avEnabled,
                            canExtend = metaInfoObject.terminateSessionAt == null,
                            canRecord = metaInfoObject.recordSession,
                            surveyTemplateId = this.getSurveyTemplateId(dbPointer),
                            logoIdentifier = moduleEntity.logoIdentifier,
                            liveModuleProvider = moduleEntity.moduleCourseType,
                            providerMeetingId = moduleEntity.providerMeetingId
                        }, accessTokenString);
                    }
                    catch (ArgumentException argumentEx)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, ErrorCodes.USER_CANNOT_CREATE_MEETING.ToString(), "Can't schedule meeting for selected user.");
                    }
                    catch (Exception ex)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.InternalServerError, ErrorCodes.EXCEPTION_WHILE_CREATING_LIVE_CLASS.ToString(), ex.Message);
                    }

                    var skillUsers = (from s in Db.Skill_Users_Mapping
                                      where s.Skill_ID == moduleEntity.skillId
                                      select s).ToList();

                    // check if presenter is a learner under this skill
                    var isPresenterUnderSkillAsLearner = checkIfPresenterHasOnlyLearnerRole(skillUsers, presenterId);

                    // If so, add his id to moduleEntity.learnerIds, if it does not already have it, so that he can get
                    // added as a Module_Audience, with below code flow
                    if (isPresenterUnderSkillAsLearner && !moduleEntity.learnerIds.Contains(presenterId))
                    {
                        moduleEntity.learnerIds.Add(presenterId);
                        learnerPresenterEncountered = true;
                    }
                }
                LiveModuleLearners learners = new LiveModuleLearners
                {
                    moduleId = moduleEntity.moduleId,
                    skillId = moduleEntity.skillId,
                    learnerIds = new List<int>(),
                    moduleEnrollmentType = (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT,
                    dbPointer = dbPointer
                };
                if (moduleEntity.toAllLearnersUnderSkill)
                {
                    var allSkillUserIds = new List<int>();

                    var moduleCourseType = default(MoocPartners);

                    moduleCourseType = moduleMetaData.moduleCourseType;


                    switch (moduleCourseType)
                    {
                        case MoocPartners.ZOOM:
                        case MoocPartners.MS_TEAMS:
                            allSkillUserIds = (from skillUser in Db.Skill_Users_Mapping
                                               join users in Db.Users on skillUser.User_Id equals users.User_Id
                                               where skillUser.Skill_ID == moduleEntity.skillId &&
                                                     skillUser.User_Context_Id == (int)UserContexts.LEARNER && !string.IsNullOrEmpty(users.Email)
                                               select skillUser.User_Id).ToList();
                            break;
                        default:
                            allSkillUserIds = (from skillUser in Db.Skill_Users_Mapping
                                               where skillUser.Skill_ID == moduleEntity.skillId &&
                                                     skillUser.User_Context_Id == (int)UserContexts.LEARNER
                                               select skillUser.User_Id).ToList();
                            break;
                    }

                    if (DBModuleEntityHelper.isRestrictedPushModule(module.Module_Metadata))
                    {

                        var moduleApplicabilityRestrictions = DBEntityHelper.getModulesRestrictions(Db, new List<ModuleSearchingResult> { new ModuleSearchingResult { moduleId = moduleEntity.moduleId } });
                        var usersUdfValues = new List<User_Meta_Data>();
                        if (moduleApplicabilityRestrictions.Any())
                        {
                            usersUdfValues = DBEntityHelper.getUsersUdfs(Db, allSkillUserIds);
                            var moduleDiscovarability = moduleApplicabilityRestrictions.Where(mar => mar.moduleId == moduleEntity.moduleId).FirstOrDefault();
                            foreach (var learnerId in allSkillUserIds)
                            {
                                var userUdf = usersUdfValues.Where(uu => uu.User_Id == learnerId).ToList();
                                if (DBEntityHelper.checkUserCanBeAssignedToThisModule(moduleDiscovarability, userUdf) && !learners.learnerIds.Contains(learnerId))
                                {
                                    learners.learnerIds.Add(learnerId);
                                }
                            }
                        }
                        else
                        {
                            learners.learnerIds.AddRange(allSkillUserIds);
                        }
                    }
                    else
                    {
                        learners.learnerIds.AddRange(allSkillUserIds);
                    }

                }
                else
                {
                    DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, moduleEntity.learnerIds, moduleEntity.skillId, accessTokenString);
                    learners.learnerIds.AddRange(moduleEntity.learnerIds);
                }

                if (learners.learnerIds.Count > 0)
                {
                    moduleMetaData.learnerCount = learners.learnerIds.Count;
                    module.Module_Metadata = JsonConvert.SerializeObject(moduleMetaData);
                    var learnersToInvite = DBEntityHelper.updateLearnerMappingUnderModule(Db, learners, DateTime.UtcNow, moduleEntity.fetchLiveModuleDate() ?? DateTime.UtcNow);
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
                    if (learnersToInvite.newUsers.Any())
                    {
                        var participants = (from dbParticipants in Db.Users
                                            where learnersToInvite.newUsers.Contains(dbParticipants.User_Id)
                                            select new LiveSessionParticipant
                                            {
                                                participantDisplayName = dbParticipants.Display_Name,
                                                participantEmail = dbParticipants.Email,
                                                participantUniqueName = dbParticipants.User_Name,
                                                userId = dbParticipants.User_Id
                                            }).ToList();
                        if (participants.Count > 0)
                        {
                            //if (moduleEntity.canSendInviteEmail)
                            //{
                                DBEntityHelper.addParticipantsAndSendInvitesToLiveSessionInThread(participants, (int)moduleEntity.lessonId,
                                        dbPointer, learnersToInvite.newUsers.ToArray(), moduleEntity, (int)EmailTemplateTypes.LEARNER_LIVE_SESSION_INVITE, currUser, accessTokenString);
                            //}
                            //else
                            //{
                            //    TaskWithContext.Run(() =>
                            //    {
                            //        CallContext.HostContext = context;
                            //        LiveMicroServiceHelper.addParticipantstoSession(participants, (int)moduleEntity.moduleId,
                            //            dbPointer, accessTokenString);
                            //    });
                            //}
                            //Audit log for live module enrollment
                            var auditlogEvent = AuditLogEvents.MODULEENROLLMENT;
                            var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
                            var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                            var uniqueIdentifier = Guid.NewGuid();
                            var auditRequest = new
                            {
                                auditEvent = auditlogEvent.ToString(),
                                auditLogInfo = new
                                {
                                    moduleId = module.Module_ID,
                                    actionDetail = $"{learnersToInvite.newUsers.Count} {(learnersToInvite.newUsers.Count > 1 ? "users" : "user")} enrolled to {terminology.module} - {module.Module_Name}",
                                    moduleName = Regex.Replace(module.Module_Name.ToLower(), @"\s", "")
                                },
                                performedBy = userId,
                                performedByName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : ""),
                                performedOn = DateTime.UtcNow,
                                dbPointer,
                                uniqueIdentifier
                            };
                            AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                            List<List<int>> learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(learnersToInvite.newUsers, 1000);
                            foreach (var learnerIdsToLog in learnerIdChunks)
                            {
                                var auditDetailedRequest = new
                                {
                                    auditEvent = auditlogEvent.ToString() + "_DETAILED",
                                    auditLogInfo = new { userId = learnerIdsToLog },
                                    dbPointer,
                                    uniqueIdentifier
                                };
                                AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);
                                DBModuleEntityHelper.addEvaluationAudiences(dbPointer, accessTokenString, module.Module_ID, learnerIdsToLog);
                            }
                        }
                        TaskWithContext.Run(() =>
                        {
                            var userSubscribers = IOCContainer
                            .getAll<IUserEvents>()
                            .ToList();
                            participants.ForEach(participant =>
                            {
                                userSubscribers.ForEach(async userSubcriber => await userSubcriber.onModuleEnroll(participant.userId, dbPointer, moduleEntity.moduleId, ModuleTypes.LIVE, null));
                            });
                        });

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
                                                              dbPointer, learnersToInvite.removedUsers.ToArray(), moduleEntity, (int)EmailTemplateTypes.USER_REMOVED_FROM_LIVE_NOTIFICATION, currUser, accessTokenString);
                            //Audit log for live module unenrollment
                            var auditlogEvent = AuditLogEvents.MODULEUNENROLLMENT;
                            var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
                            var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                            var uniqueIdentifier = Guid.NewGuid();
                            var auditRequest = new
                            {
                                auditEvent = auditlogEvent.ToString(),
                                auditLogInfo = new
                                {
                                    moduleId = module.Module_ID,
                                    actionDetail = $"{learnersToInvite.removedUsers.Count} {(learnersToInvite.removedUsers.Count > 1 ? "users" : "user")} unenrolled from {terminology.module} - {module.Module_Name}",
                                    moduleName = Regex.Replace(module.Module_Name.ToLower(), @"\s", "")
                                },
                                performedBy = userId,
                                performedByName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : ""),
                                performedOn = DateTime.UtcNow,
                                dbPointer,
                                uniqueIdentifier
                            };
                            AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                            List<List<int>> learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(learnersToInvite.removedUsers, 1000);
                            foreach (var learnerIdsToLog in learnerIdChunks)
                            {
                                var auditDetailedRequest = new
                                {
                                    auditEvent = auditlogEvent.ToString() + "_DETAILED",
                                    auditLogInfo = new
                                    {
                                        userId = learnerIdsToLog,
                                    },
                                    dbPointer,
                                    uniqueIdentifier
                                };
                                AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);
                                DBModuleEntityHelper.RemoveLearnerFromEvaulation(learnerIdsToLog, module.Module_ID,dbPointer, accessTokenString);
                            }
                        }
                    }
                    if (learnersToInvite.existingUsers.Any() && moduleEntity.canSendUpdateEmail)
                    {
                        var updatedUsers = learnersToInvite.existingUsers;
                        if (learnersToInvite.removedUsers.Any())
                        {
                            updatedUsers = learnersToInvite.existingUsers.Except(learnersToInvite.removedUsers).ToList();
                        }
                        DBEntityHelper.sendLiveModuleInvitesInThread(updatedUsers.ToArray(), moduleEntity, (int)EmailTemplateTypes.LEARNER_LIVE_SESSION_UPDATE, dbPointer, currUser, accessTokenString);
                    }
                    // In-App notification for live module scheduled.
                    var moduleEntityMetaInfoObject = System.Web.Helpers.Json.Decode(moduleEntity.metaInformation);
                    DateTime scheduledDate = DateTime.Parse(moduleEntityMetaInfoObject.scheduledDate, null, DateTimeStyles.RoundtripKind);
                    var skill = Db.Skills.FirstOrDefault(s => s.Skill_ID == moduleEntity.skillId);
                    Db.SaveChanges();
                    var ioHelper = AppHelpers.getIoHelper();
                    var imageUrl = (!string.IsNullOrEmpty(module.Module_Image_URL)) ? ioHelper.getAbsoluteUrl(module.Module_Image_URL, false) : ioHelper.getAbsoluteUrl(skill.Skill_Image_URL, false);
                    var eventData = new LiveModuleScheduledEventData()
                    {
                        moduleName = moduleEntity.name,
                        skillName = skill.Skill_Name,
                        skillImageUrl = imageUrl,
                        scheduledDate = scheduledDate,
                        programId = skill.Program_Id
                    };
                    eventData.PrepareAndInsertNotifications<LiveModuleScheduledEventData>(learnersToInvite.newUsers, moduleEntity.moduleId, dbPointer, accessTokenString);
                }
                LiveMicroServiceHelper.onPostUpdate(dbPointer, moduleEntity, accessTokenString);
            }

            IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, moduleEntity.moduleId));
            return moduleEntity;
        }

        [HttpGet, Route("api/livemodule/updateLiveModuleAnalytics/")]
        public bool updateLiveModuleAnalytics(string sessionId)
        {
            //This is dummy api call to maintain skilltron active when live session happening
            return true;
        }
        [HttpGet, Route("api/livemodule/canPresenterCreateMeeting/")]
        public bool canPresenterCreateMeeting(int moduleId, int userId, int providerType)
        {
            try
            {
                return LiveMicroServiceHelper.canPresenterCreateMeeting(moduleId, userId, dbPointer, providerType, accessTokenString, getGraphAccessToken());
            }
            catch (Exception ex)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.InternalServerError, "", ex.Message);
            }
        }
        private bool checkIfPresenterHasOnlyLearnerRole(List<Skill_Users_Mapping> skillUserMappings, int presenterId)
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
        private string getGraphAccessToken()
        {
            var graphAccessToken = string.Empty;
            if (HttpContext.Current.Request.Headers.AllKeys.Contains("Graph-Access-Token", StringComparer.InvariantCultureIgnoreCase))
            {
                graphAccessToken = HttpContext.Current.Request.Headers["Graph-Access-Token"];
            }
            return graphAccessToken;
        }
    }
}