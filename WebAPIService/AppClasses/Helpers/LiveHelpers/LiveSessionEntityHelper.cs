using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using WebApiService.AppClasses.Enums;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.LiveAPI;
using WebApiService.Models;
using WebApiService.Utils;
using FirebaseConfiguration = DisprzCommonLibrary.Models.FirebaseConfiguration;

namespace WebApiService.AppClasses.Helpers.LiveHelpers
{
    public static class LiveSessionEntityHelper
    {
        public static async Task AddParticipantsToClassRoomLiveModule(Skilltron_ClientConnection Db,
                                                                string dbPointer,
                                                                string accessTokenString,
                                                                List<int> userIds,
                                                                List<ILTBatchSession> batchSessions,
                                                                string clientUrl, string graphAccessToken,bool doInAsync,int currentUserId, IDynamicLinkHelper dynamicLinkHelper, bool isSelfEnroll = false)
        {
            if (userIds.Any() && AppHelpers.isHybridClassroomEnabled(Db))
            {
                var providerMeetingIds = new List<string>();
                var isRecurring = hasRecurringSession(batchSessions);
                bool hasSeveralParentSessions = hasMultipleParentSessions(batchSessions);
                var isInstantAppEnabled = AppHelpers.isInstantAppEnabled(Db);

                var liveSessionToEntityMappings
                            = GetLiveSessionEntityMappings(Db,
                                                           dbPointer,
                                                           accessTokenString,
                                                           batchSessions.Select(batchSession => batchSession.moduleSessionRecordId).ToList());

                var liveSessionAudiences = new List<LiveSessionToEntityModAudiResponse>();
                var sessionIds = batchSessions.Select(a => a.moduleSessionRecordId).ToList();
                if (sessionIds.Any())
                {
                    liveSessionAudiences = GetUserSessionModuleAudienceRecords(sessionIds, 0, dbPointer, accessTokenString);
                }

                if (liveSessionToEntityMappings != null)
                {
                    providerMeetingIds = liveSessionToEntityMappings.Select(batchSession => batchSession.liveSessionProviderId).ToList();
                    var users = Db.Users.Where(user => userIds.Contains(user.User_Id)).ToList();

                    var userIdsChunks =  AppHelpers.ListPartitionToChunks<int>(userIds, isInstantAppEnabled ? userIds.Count : 50) ;

                    for(int i=0;i<userIdsChunks.Count;i++)
                    {

                        var liveSessionToEntityModAudiReqs = new List<LiveSessionToEntityModAudiReq>();
                        var liveSessionParticipant = new List<LiveSessionParticipant>();
                        var usersCanSkipLiveSessionAddition = new List<LiveSessionToEntityModAudiReq>();
                        
                        userIdsChunks[i].ForEach(userId =>
                        {
                            var user = users.FirstOrDefault(item => item.User_Id == userId);

                            if (user != null)
                            {
                                batchSessions.ForEach(batchSession =>
                                {
                                    if (liveSessionToEntityMappings.Any())
                                    {
                                        var liveSessionToEntityMapping = liveSessionToEntityMappings
                                            .FirstOrDefault(item => item.entityId == batchSession.moduleSessionRecordId);

                                        if (liveSessionToEntityMapping != null)
                                        {
                                            var joinUrl = string.Empty;
                                            var batchMeta = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(batchSession.iltBatchSessionMeta);
                                            var audienceRecord = liveSessionAudiences.Where(audi => audi.userId == userId && audi.entityID == batchSession.moduleSessionRecordId).FirstOrDefault();
                                            var canAddPresentUrl = isSelfEnroll && (liveSessionToEntityMapping.liveSessionProviderType == (int)MoocPartners.MS_TEAMS_D || liveSessionToEntityMapping.liveSessionProviderType == (int)MoocPartners.GMEET);

                                            if (audienceRecord == null || liveSessionToEntityMapping.liveSessionProviderType == (int)MoocPartners.DISPRZ_LIVE_V2)
                                            {
                                                if (batchMeta.isRecurring && batchMeta.parentSessionId > 0)
                                                {
                                                    // This generic join link needs to be revisited for Zoom and Teams Application permission
                                                    audienceRecord = liveSessionAudiences.Where(audi => audi.entityID == batchMeta.parentSessionId).FirstOrDefault();
                                                }
                                                if (audienceRecord != null && !string.IsNullOrEmpty(audienceRecord.audienceMetadata))
                                                {
                                                    var sessionAudienceMeta = JsonConvert.DeserializeObject<LiveModuleAudienceMetaData>(audienceRecord.audienceMetadata);
                                                    joinUrl = sessionAudienceMeta.joinUrl;
                                                    var parentSessionRequest = liveSessionToEntityModAudiReqs.Where(a => a.entityID == batchMeta.parentSessionId && a.userId == userId).FirstOrDefault();
                                                    usersCanSkipLiveSessionAddition.Add(new LiveSessionToEntityModAudiReq()
                                                    {
                                                        entityID = batchSession.moduleSessionRecordId,
                                                        userId = userId
                                                    });
                                                    if (parentSessionRequest != null)
                                                    {
                                                        var metaData = JsonConvert.DeserializeObject<LiveModuleAudienceMetaData>(parentSessionRequest.audienceMetadata);
                                                        metaData.joinUrl = joinUrl;
                                                        parentSessionRequest.audienceMetadata = JsonConvert.SerializeObject(metaData);
                                                        usersCanSkipLiveSessionAddition.Add(parentSessionRequest);
                                                    }
                                                }

                                                if(liveSessionToEntityMapping.liveSessionProviderType == (int)MoocPartners.DISPRZ_LIVE_V2 && batchSession.liveProviderDetail?.presenterId > 0)
                                                {
                                                    usersCanSkipLiveSessionAddition.Add(new LiveSessionToEntityModAudiReq()
                                                    {
                                                        entityID = batchSession.moduleSessionRecordId,
                                                        userId = batchSession.liveProviderDetail.presenterId
                                                    });
                                                }

                                                if (string.IsNullOrEmpty(joinUrl) && liveSessionToEntityMapping.liveSessionProviderType == (int)MoocPartners.DISPRZ_LIVE_V2)
                                                {
                                                    joinUrl = GetClassRoomLiveModuleIntegrationJoinUrl(dbPointer, liveSessionToEntityMapping.entityId, liveSessionToEntityMapping.liveSessionProviderId, clientUrl, dynamicLinkHelper);
                                                }
                                                if (canAddPresentUrl && string.IsNullOrEmpty(joinUrl))
                                                {
                                                    var liveSessionResponse = GetLiveSessionEntityMapping(Db, dbPointer, accessTokenString, batchSession.moduleSessionRecordId, 1, liveSessionToEntityMapping.liveSessionProviderId);
                                                    var liveSessionMetaData = JsonConvert.DeserializeObject<ModuleMetaData>(liveSessionResponse.mappingMetaData);
                                                    joinUrl = liveSessionMetaData.presentUrl;
                                                    if (!isInstantAppEnabled)
                                                    {
                                                        joinUrl = dynamicLinkHelper.GetDeviceNeutralUrl(liveSessionMetaData.presentUrl, "", dbPointer);
                                                    }
                                                }
                                                var liveModuleAudienceMetaData = GetClassRoomLiveModuleAudienceModuleMetaData(batchSession.sessionStartDate, batchSession.sessionEndDate, joinUrl);
                                                var liveSessionToEntityModAudiReq = GetClassRoomLiveModuleModuleAudienceRequestData(batchSession.moduleSessionRecordId, userId, liveModuleAudienceMetaData);
                                                if (liveSessionToEntityModAudiReq != null
                                                    && (liveSessionToEntityMapping.liveSessionProviderType == (int)MoocPartners.DISPRZ_LIVE_V2
                                                        || (string.IsNullOrEmpty(joinUrl)
                                                        || (batchMeta.isRecurring && batchMeta.parentSessionId > 0)
                                                        || (canAddPresentUrl)
                                                    )))
                                                {
                                                    liveSessionToEntityModAudiReqs.Add(liveSessionToEntityModAudiReq);
                                                }
                                            }
                                        }
                                    }
                                });

                                liveSessionParticipant.Add(new LiveSessionParticipant
                                {
                                    userId = user.User_Id,
                                    participantUniqueName = user.User_Name,
                                    participantDisplayName = $"{user.First_Name} {user.Last_Name}",
                                    participantEmail = user.Email
                                });
                            }
                        });

                        //adding this condition to avoid physical session sending dummy events to live 
                        if (liveSessionToEntityModAudiReqs.Any())
                        {
                            if (isInstantAppEnabled)
                            {
                                AddorUpdateLiveSessionModuleAudiences(dbPointer, accessTokenString, liveSessionToEntityModAudiReqs);

                                if (isSelfEnroll)
                                {
                                    liveSessionToEntityMappings = liveSessionToEntityMappings.Where(session => session.liveSessionProviderType != (int)MoocPartners.MS_TEAMS_D && session.liveSessionProviderType != (int)MoocPartners.GMEET).ToList();
                                }

                                if (liveSessionParticipant.Any())
                                {
                                    if (doInAsync)
                                    {
                                        TaskWithContext.Run(() =>
                                        {
                                            AddUsersToLiveSession(liveSessionToEntityMappings, liveSessionAudiences, liveSessionParticipant, usersCanSkipLiveSessionAddition, dbPointer, accessTokenString, graphAccessToken);
                                        });
                                    }
                                    else
                                    {
                                        if (isRecurring)
                                        {
                                            UpdateUsersWithSessionJoinUrl(liveSessionToEntityMappings, batchSessions, dbPointer, accessTokenString, graphAccessToken);
                                        }
                                        else
                                        {
                                            AddUsersToLiveSession(liveSessionToEntityMappings, liveSessionAudiences, liveSessionParticipant, usersCanSkipLiveSessionAddition, dbPointer, accessTokenString, graphAccessToken);
                                        }
                                    }
                                }
                                Thread.Sleep(1000);
                            }
                            else
                            {
                                var addOrUpdateLiveModuleAudiences = new UserLiveSessionMapping
                                {
                                    LiveSessionToEntityModAudiReqs = liveSessionToEntityModAudiReqs,
                                    LiveSessionParticipant = liveSessionParticipant,
                                    sessionIds = sessionIds,
                                    DbPointer = dbPointer.ToLower(),
                                    IsSelfEnroll = isSelfEnroll,
                                    IsRecurring = isRecurring,
                                    hasSeveralParentSessions = hasSeveralParentSessions,
                                    GraphAccessToken = graphAccessToken,
                                    CurrentUserId = currentUserId,
                                    UsersCanSkipLiveSessionAddition = usersCanSkipLiveSessionAddition,
                                };

                                await AddOrUpdateLiveModuleAudiencesAsync(addOrUpdateLiveModuleAudiences);
                                if (isSelfEnroll)
                                {
                                    liveSessionToEntityMappings = liveSessionToEntityMappings.Where(session => session.liveSessionProviderType != (int)MoocPartners.MS_TEAMS_D && session.liveSessionProviderType != (int)MoocPartners.GMEET).ToList();
                                }
                                if (liveSessionParticipant.Any())
                                {
                                    AddUsersToLiveSession(liveSessionToEntityMappings, liveSessionAudiences, liveSessionParticipant, usersCanSkipLiveSessionAddition, dbPointer, accessTokenString, graphAccessToken);
                                }

                            }
                        }
                    }
                }
            }
        }

        private static void UpdateUsersWithSessionJoinUrl(List<LiveSessionToEntityMappingsResponse> liveSessionToEntityMappings,List<ILTBatchSession>batchSessions, string dbPointer, string accessTokenString, string graphAccessToken)
        {
            if (liveSessionToEntityMappings.Any())
            {
                bool hasSeveralParentSessions = hasMultipleParentSessions(batchSessions);
                LiveMicroServiceHelper.updateUsersWithSessionJoinUrl(liveSessionToEntityMappings,hasSeveralParentSessions, dbPointer, accessTokenString, graphAccessToken);
            }
        }

        private static void AddUsersToLiveSession(List<LiveSessionToEntityMappingsResponse> liveSessionToEntityMappings, List<LiveSessionToEntityModAudiResponse> liveSessionAudiences, List<LiveSessionParticipant> liveSessionParticipant, List<LiveSessionToEntityModAudiReq> usersCanSkipLiveSessionAddition, string dbPointer, string accessTokenString, string graphAccessToken)
        {
            var entityMappingsToAddUsers = liveSessionToEntityMappings;
            if (liveSessionAudiences.Any())
            {
                entityMappingsToAddUsers = liveSessionToEntityMappings.Distinct().ToList();
            }
            Parallel.ForEach(entityMappingsToAddUsers, meeting =>
            {
                var needLiveSessionAddition = true;
                var currentMeeting = liveSessionToEntityMappings.Where(a => a.liveSessionProviderId == meeting.liveSessionProviderId && a.entityId == meeting.entityId).FirstOrDefault();
                var existingAudienceIds = liveSessionAudiences.Where(a => a.entityID == currentMeeting.entityId).Select(a => a.userId).ToList();
                var newParticipants = liveSessionParticipant.Where(a => !existingAudienceIds.Contains(a.userId)).ToList();
                var newParticipantUserIds = newParticipants.Select(a => a.userId).ToList();
                if (usersCanSkipLiveSessionAddition.Any())
                {
                    needLiveSessionAddition = !usersCanSkipLiveSessionAddition.Where(a => a.entityID == meeting.entityId && newParticipantUserIds.Contains(a.userId)).Any();
                }
                if (needLiveSessionAddition)
                {
                    if (currentMeeting != null)
                    {
                        var currentMeetingProviderType = liveSessionToEntityMappings.Where(a => a.liveSessionProviderId == meeting.liveSessionProviderId).FirstOrDefault().liveSessionProviderType;

                        LiveMicroServiceHelper.addParticipantstoSessionByProvider(newParticipants,
                                                                              currentMeetingProviderType,
                                                                              meeting.liveSessionProviderId,
                                                                              currentMeeting.entityId,
                                                                              dbPointer,
                                                                              accessTokenString, graphAccessToken);
                    }
                }
            });
        }

        public static bool DeleteLiveSessionModuleAudiences(Skilltron_ClientConnection Db,
                                                            string dbPointer,
                                                            string accessTokenString,
                                                            List<MinimalisticUser> users,
                                                            List<int> batchSessionIds,
                                                            string graphAccessToken)
        {
            bool bStatus = false;
            if (AppHelpers.isHybridClassroomEnabled(Db))
            {
                var liveSessionToEntityModAudiReqs = new List<LiveSessionToEntityModAudiReq>();
                users.ForEach(user =>
                {
                    batchSessionIds.ForEach(batchSessionId =>
                    {
                        liveSessionToEntityModAudiReqs.Add(new LiveSessionToEntityModAudiReq
                        {
                            entityID = batchSessionId,
                            userId = user.UserId
                        });
                    });
                });
                // Below thing will be handled in the Live session entity deletion 
                //DeleteLiveSessionModuleAudiences(dbPointer,
                //                                 accessTokenString,
                //                                 liveSessionToEntityModAudiReqs);

                var liveSessionToEntityMappings
                            = GetLiveSessionEntityMappings(Db,
                                                           dbPointer,
                                                           accessTokenString,
                                                           batchSessionIds);

                batchSessionIds.Distinct().ToList().ForEach(sessionId =>
                {
                    var sessionLiveProvider = liveSessionToEntityMappings.Where(a => a.entityId == sessionId).FirstOrDefault();
                    if (sessionLiveProvider != null && sessionLiveProvider.liveSessionProviderType == (int)MoocPartners.GMEET)
                    {
                        LiveMicroServiceHelper.removeParticipantsFromSessionByProvider(users.Where(a => !string.IsNullOrEmpty(a.Email)).Select(a => new LiveSessionParticipant { participantEmail = a.Email }).ToList(), sessionLiveProvider.liveSessionProviderType, sessionLiveProvider.liveSessionProviderId,sessionId,
                            dbPointer, accessTokenString, graphAccessToken);
                    }
                });
                bStatus = true;
            }
            return bStatus;
        }

        public static List<LiveProviderDetail> AddLiveRecurringSessionsToEntities(Skilltron_ClientConnection Db,
                                                     string dbPointer,
                                                     string accessTokenString,
                                                     List<ILTBatchSession> sessions,
                                                     List<MinimalisticUser>presenterUsers,
                                                     int userId,
                                                     bool avEnabled,
                                                     string clientUrl,
                                                     string graphAccessToken,
                                                     IDynamicLinkHelper dynamicLinkHelper)
        {
            List<LiveProviderDetail> liveProviderDetails = new List<LiveProviderDetail>();
            if (AppHelpers.isHybridClassroomEnabled(Db))
            {
                var liveClassCreationRequests = new List<LiveClassCreationRequest>();
                sessions.ForEach(session =>
                {
                    var sessionMetaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(session.iltBatchSessionMeta);
                    var canRecord = session.liveProviderDetail.providerType == (int)MoocPartners.MS_TEAMS_D && sessionMetaObject.autoRecord;
                    var user = presenterUsers.Where(a => a.UserId == session.liveProviderDetail.presenterId).FirstOrDefault();
                    var entityMapping = GetLiveSessionEntityMappings(Db, dbPointer, accessTokenString, new List<int> { session.moduleSessionRecordId });
                    ModuleMetaData liveModuleMetaData = GetClassRoomLiveModuleMappingToEntitiesModuleMetaData(session, entityMapping.FirstOrDefault(), session.liveProviderDetail.guestUrl, session.liveProviderDetail);
                    
                    if (user is null)
                    {
                        user = DBEntityHelper.getLoggedInUser(userId, Db);
                    }
                    var liveSession = new LiveClassCreationRequest
                    {
                        className = session.sessionName,
                        userName = user.UserName,
                        userEmail = user.Email,
                        displayName = $"{user.FirstName} {user.LastName}",
                        dbPointer = dbPointer,
                        entityType = (int)LiveModuleEntityType.BATCHSESSION,
                        scheduledDate = session.sessionStartDate,
                        userId = user.UserId,
                        durationinMinutes = (int)(session.sessionEndDate - session.sessionStartDate).TotalMinutes,
                        isAVRequired = avEnabled,
                        canExtend = false,
                        canRecord = canRecord,
                        providerMeetingId = session.liveProviderDetail.providerMeetingId,
                        liveModuleProvider = (MoocPartners)session.liveProviderDetail.providerType,
                        isRecurring = true
                    };
                    session.liveProviderDetail.presenterId = user.UserId;
                    session.liveProviderDetail.presenterName = user.UserName;
                    session.liveProviderDetail.presenterFullName = user.FirstName + " " + user.LastName;
                    session.liveProviderDetail.mappingMetaData = JsonConvert.SerializeObject(liveModuleMetaData);
                    session.joinUrl = dynamicLinkHelper.GetDeviceNeutralUrl(session.liveProviderDetail.presentUrl, "", Db.DbPointer, useDeeplinkOption: false, encodeUrl: false);
                    session.liveProviderDetail.liveSessionToEntityMappingsRequest = GetClassRoomLiveModuleMappingToEntitiesRequestData(session.moduleSessionRecordId, session.liveProviderDetail, liveModuleMetaData);
                    liveClassCreationRequests.Add(liveSession);
                    liveProviderDetails.Add(session.liveProviderDetail);
                });
                var liveSessions = LiveMicroServiceHelper.updateLiveSessions(liveClassCreationRequests, accessTokenString, graphAccessToken);
            }
            return liveProviderDetails;
        }
        public static LiveProviderDetail AddLiveSessionsToEntities(Skilltron_ClientConnection Db,
                                                     string dbPointer,
                                                     string accessTokenString,
                                                     ILTBatchSession session,
                                                     bool isRecurring,
                                                     LiveProviderDetail liveProviderDetail,
                                                     MinimalisticUser user,
                                                     bool avEnabled,
                                                     string clientUrl,
                                                     string graphAccessToken,
                                                     IDynamicLinkHelper dynamicLinkHelper,
                                                     int userId)       
        {
            if (liveProviderDetail != null && AppHelpers.isHybridClassroomEnabled(Db))
            {
                var sessionMetaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(session.iltBatchSessionMeta);
                var canRecord = liveProviderDetail.providerType == (int)MoocPartners.MS_TEAMS_D && sessionMetaObject.autoRecord;
                if (liveProviderDetail.toAddGameinarLinkToSession)
                {
                    user = liveProviderDetail.providerType == (int)MoocPartners.MS_TEAMS_D ? DBEntityHelper.getLoggedInUser(userId, Db) : user;
                    var liveSession = LiveMicroServiceHelper.createLiveSession(new LiveClassCreationRequest
                    {
                        className = session.sessionName,
                        userName = user.UserName,
                        userEmail = user.Email,
                        userPreferredLanguage = user.userPreferredLanguage,
                        sessionId = session.moduleSessionRecordId,
                        displayName = $"{user.FirstName} {user.LastName}",
                        dbPointer = dbPointer,
                        entityType = (int)LiveModuleEntityType.BATCHSESSION,
                        scheduledDate = session.sessionStartDate,
                        userId = user.UserId,
                        durationinMinutes = (int)(session.sessionEndDate - session.sessionStartDate).TotalMinutes,
                        isAVRequired = avEnabled,
                        canExtend = false,
                        canRecord = canRecord,
                        liveModuleProvider = (MoocPartners)liveProviderDetail.providerType
                    }, accessTokenString, graphAccessToken);
                    liveProviderDetail.presentUrl = liveSession.presentUrl;
                    if(liveProviderDetail.providerType == (int)MoocPartners.MS_TEAMS_D)
                    {
                        liveProviderDetail.guestUrl = dynamicLinkHelper.GetDeviceNeutralUrl(liveSession.presentUrl, "", Db.DbPointer, useDeeplinkOption: false, encodeUrl: false);
                    }
                    if(liveProviderDetail.providerType == (int)MoocPartners.ZOOM)
                    {
                        liveProviderDetail.registrationUrl = dynamicLinkHelper.GetDeviceNeutralUrl(liveSession.registrationUrl, "", Db.DbPointer, useDeeplinkOption: false, encodeUrl: false);
                    }
                    liveProviderDetail.providerMeetingId = liveSession.providerMeetingId;
                    liveProviderDetail.presenterId = user.UserId;
                    liveProviderDetail.presenterName = user.UserName;
                    liveProviderDetail.presenterFullName = user.FirstName + " " + user.LastName;
                    LiveMicroServiceHelper.onPostCreateSession(dbPointer, session, accessTokenString, graphAccessToken);
                }
                if (liveProviderDetail.providerMeetingId != null)
                {
                    string guestUrl = String.Empty;
                    if (liveProviderDetail.providerType == (int)MoocPartners.MS_TEAMS_D)
                    {
                        guestUrl = liveProviderDetail.guestUrl;
                    }
                    else
                    {
                        guestUrl = GetClassRoomLiveModuleIntegrationGuestUrl(dbPointer, session.moduleId, session.batchId, session.moduleSessionRecordId, liveProviderDetail.providerMeetingId, clientUrl, dynamicLinkHelper);
                        liveProviderDetail.guestUrl = guestUrl;
                    }
                    var entityMapping = GetLiveSessionEntityMappings(Db, dbPointer, accessTokenString, new List<int> { session.moduleSessionRecordId });
                    ModuleMetaData liveModuleMetaData = GetClassRoomLiveModuleMappingToEntitiesModuleMetaData(session, entityMapping.FirstOrDefault(), guestUrl, liveProviderDetail);
                    liveProviderDetail.mappingMetaData = JsonConvert.SerializeObject(liveModuleMetaData);
                    if (!liveProviderDetail.toAddGameinarLinkToSession && liveModuleMetaData.sessionPresenterStartTime == null && liveModuleMetaData.meetingEndTime == null)//&& liveModuleMetaData.sessionPresenterEndTime == null )
                    {
                        var liveSession = LiveMicroServiceHelper.updateLiveSession(new LiveClassCreationRequest
                        {
                            className = session.sessionName,
                            userName = user.UserName,
                            userEmail = user.Email,
                            displayName = $"{user.FirstName} {user.LastName}",
                            dbPointer = dbPointer,
                            entityType = (int)LiveModuleEntityType.BATCHSESSION,
                            scheduledDate = session.sessionStartDate,
                            userId = user.UserId,
                            durationinMinutes = (int)(session.sessionEndDate - session.sessionStartDate).TotalMinutes,
                            isAVRequired = avEnabled,
                            canExtend = false,
                            canRecord = canRecord,
                            providerMeetingId = liveProviderDetail.providerMeetingId,
                            liveModuleProvider = (MoocPartners)liveProviderDetail.providerType,
                            isRecurring = isRecurring
                        }, accessTokenString, graphAccessToken);
                        liveProviderDetail.presenterId = user.UserId;
                        liveProviderDetail.presenterName = user.UserName;
                        liveProviderDetail.presenterFullName = user.FirstName + " " + user.LastName;
                        LiveMicroServiceHelper.onPostUpdateSession(dbPointer, session, accessTokenString, graphAccessToken);
                    }
                    liveProviderDetail.liveSessionToEntityMappingsRequest = GetClassRoomLiveModuleMappingToEntitiesRequestData(session.moduleSessionRecordId, liveProviderDetail, liveModuleMetaData);
                }
            }
            return liveProviderDetail;
        }
        public static string GetClassRoomLiveModuleIntegrationGuestUrl(string dbPointer,
                                                                       int moduleId,
                                                                       int batchId,
                                                                       int entityId,
                                                                       string providerSessionId,
                                                                       string clientUrl,
                                                                       IDynamicLinkHelper dynamicLinkHelper)
        {
            GuestSession guestSession = new GuestSession()
            {
                entityId = entityId,
                entityType = (int)LiveModuleEntityType.BATCHSESSION,
                clientIdentifier = dbPointer
            };

            if (providerSessionId == null)
            {
                providerSessionId = string.Empty;
            }

            var joinUrl = $"/l/classroom/gameinar/join/{providerSessionId}";
            joinUrl = dynamicLinkHelper.GetDeviceNeutralUrl(joinUrl, clientUrl, dbPointer);
            return joinUrl;
        }
        private static string GetClassRoomLiveModuleIntegrationJoinUrl(string dbPointer,
                                                                       int entityId,
                                                                       string providerSessionId,
                                                                       string clientUrl,
                                                                       IDynamicLinkHelper dynamicLinkHelper)
        {
            GuestSession guestSession = new GuestSession()
            {
                entityId = entityId,
                entityType = (int)LiveModuleEntityType.BATCHSESSION,
                clientIdentifier = dbPointer
            };

            if (providerSessionId == null)
            {
                providerSessionId = string.Empty;
            }

            var joinUrl = $"/l/classroom/gameinar/join/{providerSessionId}";
            joinUrl = dynamicLinkHelper.GetDeviceNeutralUrl(joinUrl, clientUrl, dbPointer);
            return joinUrl;
        }
        private static ModuleMetaData GetClassRoomLiveModuleMappingToEntitiesModuleMetaData(ILTBatchSession session, LiveSessionToEntityMappingsResponse entityMapping, string joinUrl, LiveProviderDetail liveProviderDetail)
        {
            if (entityMapping != null)
            {
                var moduleMetaString = entityMapping.mappingMetaData;
                if (!string.IsNullOrEmpty(moduleMetaString))
                {
                    var moduleMeta = JsonConvert.DeserializeObject<ModuleMetaData>(moduleMetaString);
                    moduleMeta.scheduledDate = session.sessionStartDate.Date;
                    moduleMeta.sessionDuration = session.sessionEndDate.Subtract(session.sessionStartDate).Minutes;
                    moduleMeta.guestUrl = joinUrl;
                    moduleMeta.presentUrl = liveProviderDetail.presentUrl;
                    moduleMeta.registrationUrl = liveProviderDetail.registrationUrl;
                    moduleMeta.sessionPresenterId = liveProviderDetail.presenterId;
                    moduleMeta.sessionPresenterUserName = liveProviderDetail.presenterName;
                    moduleMeta.sessionPresenterName = liveProviderDetail.presenterFullName;
                    return moduleMeta;
                }
            }

            return new ModuleMetaData()
            {
                scheduledDate = session.sessionStartDate.Date,
                sessionDuration = session.sessionEndDate.Subtract(session.sessionStartDate).Minutes,
                guestUrl = joinUrl,
                sessionPresenterId = liveProviderDetail.presenterId,
                sessionPresenterUserName = liveProviderDetail.presenterName,
                sessionPresenterName = liveProviderDetail.presenterFullName,
                presentUrl = liveProviderDetail.presentUrl,
                registrationUrl = liveProviderDetail.registrationUrl
            };
        }
        private static LiveModuleAudienceMetaData GetClassRoomLiveModuleAudienceModuleMetaData(DateTime sessionStartDate, DateTime sessionEndDate, string joinUrl)
        {
            return new LiveModuleAudienceMetaData()
            {
                sessionDuration = sessionEndDate.Subtract(sessionStartDate).Minutes,
                joinUrl = joinUrl
            };
        }
        private static LiveSessionToEntityMappingsRequest GetClassRoomLiveModuleMappingToEntitiesRequestData(int entityId, LiveProviderDetail liveProviderDetail, ModuleMetaData liveModuleMetaData)
        {
            return new LiveSessionToEntityMappingsRequest()
            {
                entityId = entityId,
                entityType = (int)LiveModuleEntityType.BATCHSESSION,
                liveSessionProviderId = liveProviderDetail.providerMeetingId,
                liveSessionProviderType = liveProviderDetail.providerType,
                mappingMetaData = JsonConvert.SerializeObject(liveModuleMetaData)
            };
        }
        private static LiveSessionToEntityModAudiReq GetClassRoomLiveModuleModuleAudienceRequestData(int entityId, int userId, LiveModuleAudienceMetaData liveModuleAudienceMetaData)
        {
            return new LiveSessionToEntityModAudiReq()
            {
                entityID = entityId,
                userId = userId,
                audienceMetadata = JsonConvert.SerializeObject(liveModuleAudienceMetaData)
            };
        }

        #region LiveSessionToEntityMapping API Call
        public static LiveSessionToEntityMappingsResponse GetLiveSessionEntityMapping(Skilltron_ClientConnection Db,
                                                                                      string dbPointer,
                                                                                      string accessTokenString,
                                                                                      int entityId,
                                                                                      int entityType,
                                                                                      string providerMeetingId)
        {
            if (!AppHelpers.isHybridClassroomEnabled(Db))
            {
                return null;
            }

            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.LIVESESSIONENTITYMANAGEMENTSERVICEURL, dbPointer)}/v1/live-sessions-to-entities?entityType={entityType}&entityId={entityId}&liveSessionProviderId={providerMeetingId}";
            Dictionary<string, string> headers = new Dictionary<string, string>
            {
                { "Access-Token", accessTokenString }
            };
            var responseData = ApiHelper.makeAPIGetCall<List<LiveSessionToEntityMappingsResponse>>(apiUrl, headers);
            if (responseData != null)
            {
                return responseData.FirstOrDefault();
            }
            return null;
        }

        public static List<LiveSessionToEntityMappingsResponse> GetLiveSessionEntityMappings(Skilltron_ClientConnection Db,
                                                                                             string dbPointer,
                                                                                             string accessTokenString,
                                                                                             List<int> entityIds)
        {
            if (!AppHelpers.isHybridClassroomEnabled(Db))
            {
                return new List<LiveSessionToEntityMappingsResponse>();
            }

            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.LIVESESSIONENTITYMANAGEMENTSERVICEURL, dbPointer)}/v1/live-sessions-to-entities/entityIds";
            Dictionary<string, string> headers = new Dictionary<string, string>
            {
                { "Access-Token", accessTokenString }
            };

            return ApiHelper.makeAPIPostCall<List<LiveSessionToEntityMappingsResponse>,List<int>>(apiUrl, headers,entityIds);
        }

        public async static Task<bool> DeleteLiveSessionToEntityMappings(string dbPointer, int userId, List<int> entityIds)
        { 
            var eventConfig = AppHelpers.getEventConfig();
            var data = new { entityIds };
            var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.livesession.entity.delete", null, data, new MessageContext(
                        dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI
                    )
                );
            await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            return true;
        }
        public async static Task<bool> DeleteLiveSessionToEntityModuleAudience(string dbPointer, int userId,List<int> entityIds, List<int> userIds)
        {
            var eventConfig = AppHelpers.getEventConfig();
            var data = new { entityIds, userIds };
            var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.livesession.audience.delete", null, data, new MessageContext(
                        dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI
                    )
                );
            await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            return true;
        }

        public async static Task<bool> AddOrUpdateLiveModuleAudiencesAsync(UserLiveSessionMapping addOrUpdateLiveModuleAudiences)
        {
            var eventConfig = AppHelpers.getEventConfig();

            // event handler for adding users in live module audiences
            var eventGridPayload = new
            {
                liveSessionToEntityModAudiReqs = addOrUpdateLiveModuleAudiences.LiveSessionToEntityModAudiReqs,
                liveSessionParticipant = addOrUpdateLiveModuleAudiences.LiveSessionParticipant,
                dbPointer = addOrUpdateLiveModuleAudiences.DbPointer.ToLower(),
                isSelfEnroll = addOrUpdateLiveModuleAudiences.IsSelfEnroll,
                isRecurring = addOrUpdateLiveModuleAudiences.IsRecurring,
                hasSeveralParentSessions = addOrUpdateLiveModuleAudiences.hasSeveralParentSessions,
                sessionIds = addOrUpdateLiveModuleAudiences.sessionIds,
                graphAccessToken = addOrUpdateLiveModuleAudiences.GraphAccessToken,
                currentUserId = addOrUpdateLiveModuleAudiences.CurrentUserId,
                usersCanSkipLiveSessionAddition = addOrUpdateLiveModuleAudiences.UsersCanSkipLiveSessionAddition,
                task = "livesession-audiences-addition"
            };

            var disprzMessageBase = new DisprzMessage(
                    null,
                    CustomConfigurationProvider.AppSettings("ApiUrl"),
                    "EVENT",
                    "com.skilltronapi.livesession.audiences.addition",
                    null,
                    eventGridPayload,
                    new MessageContext(eventGridPayload.dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], eventGridPayload.currentUserId, AgentType.WEB_UI)
            );
            await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                
            return true;
        }

        public static bool AddorUpdateLiveSessionToEntityMappings(string dbPointer, string accessTokenString, List<LiveSessionToEntityMappingsRequest> liveSessionToEntityMappingsRequests)
        {
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.LIVESESSIONENTITYMANAGEMENTSERVICEURL, dbPointer)}/v1/live-sessions-to-entities";
            Dictionary<string, string> headers = new Dictionary<string, string>
            {

                { "Access-Token", accessTokenString }
            };
            ApiHelper.makeAPIPostCall<bool, List<LiveSessionToEntityMappingsRequest>>(apiUrl,
                                                                                      headers,
                                                                                      liveSessionToEntityMappingsRequests);
            return true;
        }

        public static bool hasRecurringSession(List<ILTBatchSession> batchSessions)
        {
            var isRecurring = false;
            batchSessions.ForEach((session) =>
            {
                var sessionRecordMeta = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(session?.iltBatchSessionMeta);
                if (sessionRecordMeta != null && !isRecurring)
                {
                    isRecurring = session.moduleSessionRecordId == sessionRecordMeta.parentSessionId || sessionRecordMeta.isRecurring;
                }
            });
            return isRecurring;
        }

        public static bool hasMultipleParentSessions(List<ILTBatchSession> batchSessions)
        {
            int parentSessionsCount = 0;
            if(batchSessions.Any())
            {
                batchSessions.ForEach(session =>
                {
                    var sessionRecordMeta = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(session?.iltBatchSessionMeta);
                    if(sessionRecordMeta != null)
                    {
                        if(sessionRecordMeta.parentSessionId == 0)
                        {
                            parentSessionsCount++;
                        }
                    }
                });
            }
            return parentSessionsCount > 1;
        }

        #endregion LiveSessionToEntityMapping

        #region LiveSessionModuleAudiences API Call
        public static LiveSessionToEntityModAudiResponse GetLiveSessionModuleAudiences(int entityId, int userId, string dbPointer, string accessTokenString)
        {
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.LIVESESSIONENTITYMANAGEMENTSERVICEURL, dbPointer)}/v1/live-sessions-to-entities-module-audiences?entityId={entityId}&userId={userId}";
            Dictionary<string, string> headers = new Dictionary<string, string>
            {
                { "Access-Token", accessTokenString }
            };
            var responseData = ApiHelper.makeAPIGetCall<List<LiveSessionToEntityModAudiResponse>>(apiUrl, headers);
            if (responseData != null)
            {
                return responseData.FirstOrDefault();
            }
            return null;
        }
        public static List<LiveSessionToEntityModAudiResponse> GetUserSessionModuleAudienceRecords(List<int> entityIds, int userId, string dbPointer, string accessTokenString)
        {
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.LIVESESSIONENTITYMANAGEMENTSERVICEURL, dbPointer)}/v1/live-sessions-to-module-audiences-entities";

            if (entityIds.Any())
            {
                apiUrl += "?";
                entityIds.ForEach(entityId =>
                {
                    apiUrl += $"entityIds={entityId}&";
                });
                apiUrl = apiUrl.Trim('&');
            }
            apiUrl += $"&userId={userId}";
            Dictionary<string, string> headers = new Dictionary<string, string>
            {
                { "Access-Token", accessTokenString }
            };
            return ApiHelper.makeAPIGetCall<List<LiveSessionToEntityModAudiResponse>>(apiUrl, headers);
        }
        public static bool AddorUpdateLiveSessionModuleAudiences(string dbPointer, string accessTokenString, List<LiveSessionToEntityModAudiReq> liveSessionToEntityModAudiReqs)
        {
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.LIVESESSIONENTITYMANAGEMENTSERVICEURL, dbPointer)}/v1/live-sessions-to-entities-module-audiences";
            Dictionary<string, string> headers = new Dictionary<string, string>
            {
                { "Access-Token", accessTokenString }
            };
            ApiHelper.makeAPIPostCall<bool, List<LiveSessionToEntityModAudiReq>>(apiUrl,
            headers,
            liveSessionToEntityModAudiReqs);
            return true;
        }
        public static bool DeleteLiveSessionModuleAudiences(string dbPointer, string accessTokenString, List<LiveSessionToEntityModAudiReq> liveSessionToEntityModAudiReqs)
        {
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.LIVESESSIONENTITYMANAGEMENTSERVICEURL, dbPointer)}/v1/live-sessions-to-entities-module-audiences";
            Dictionary<string, string> headers = new Dictionary<string, string>
            {
                { "Access-Token", accessTokenString }
            };
            ApiHelper.makeAPIDeleteCall<bool, List<LiveSessionToEntityModAudiReq>>(apiUrl,
                                                                                  headers,
                                                                                  liveSessionToEntityModAudiReqs);
            return true;
        }

        public static LiveProviderDetail GetLiveProviderDetailForModuleAudience(int entityId, int userId, string dbPointer, string accessTokenString)
        {
            LiveProviderDetail liveProviderDetail = null;
            string joinUrl = null;
            var liveSessionModuleAudience = GetLiveSessionModuleAudiences(entityId, userId, dbPointer, accessTokenString);
            if (liveSessionModuleAudience != null)
            {
                if (!string.IsNullOrEmpty(liveSessionModuleAudience.audienceMetadata))
                {
                    var liveModuleAudienceMetaData = JsonConvert.DeserializeObject<LiveModuleAudienceMetaData>(liveSessionModuleAudience.audienceMetadata);
                    joinUrl = liveModuleAudienceMetaData.joinUrl;
                }
                liveProviderDetail = new LiveProviderDetail
                {
                    mappingMetaData = liveSessionModuleAudience.audienceMetadata,
                    guestUrl = joinUrl
                };
            }
            return liveProviderDetail;
        }
        #endregion LiveSessionModuleAudiences
    }
}