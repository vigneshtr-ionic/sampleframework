using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Dapper.TypeHandlers;
using DisprzCommonLibrary.Extensions;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;
using OfficeOpenXml;
using OfficeOpenXml.Style;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.Entity;
using System.Data.SqlClient;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Runtime.Remoting.Messaging;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using System.Web.Http.Description;
using System.Web.Routing;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Helpers.DateHelpers;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using WebApiService.AppClasses.Helpers.mooc;
using WebApiService.AppClasses.Helpers.TypeHandler;
using WebApiService.AppClasses.Notification;
using WebApiService.AppClasses.Observables;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.FileAttachment;
using WebApiService.DTOs.LearnerWallet;
using WebApiService.DTOs.LiveAPI;
using WebApiService.DTOs.Notification;
using WebApiService.Errors;
using WebApiService.Models;
using WebApiService.Models.UserSession;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using PlatformModuleConfiguration = DisprzCommonLibrary.Models.PlatformModuleConfiguration;

namespace WebApiService.Controllers.Corporate
{
    [ApiExplorerSettings(IgnoreApi = true)]
    [SkilltronAuthFilter]
    public class ClassroomModuleController : AppApiController
    {
        readonly IDapperHelper _dapperHelper;
        readonly ISqlFileHelper _sqlFileHelper;
        public ClassroomModuleController(IDapperHelper dapperHelper, ISqlFileHelper sqlFileHelper)
        {
            _dapperHelper = dapperHelper;
            _sqlFileHelper = sqlFileHelper;
        }
        #region Classroom Module Methods

        [HttpPost, Route("api/module/createClassRoomModule")]
        public List<int> createClassRoomModule(SkillModuleUpdateRequest classRoomModule)
        {
            var moduleId = 0;
            var savedClassrooms = new List<int>();
            if (classRoomModule.moduleId == 0)
            {
                moduleId = DBEntityHelper.createModule(classRoomModule, Db, userId);
                classRoomModule.moduleId = moduleId;
            }
            else
            {
                moduleId = classRoomModule.moduleId;
                var module = Db.Modules.Find(classRoomModule.moduleId);
                if (module == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No module exists with Module Id: {classRoomModule.moduleId}");
                }

                var isCertificateStatusUpdated = DBEntityHelper.IsCertificateStatusUpdated(module.Module_Metadata, classRoomModule.metaInformation);

                module.Module_Name = classRoomModule.name;
                module.Module_Description = classRoomModule.description;
                module.Module_Metadata = classRoomModule.metaInformation;
                module.Updated_On = DateTime.UtcNow;
                module.Module_Cost = classRoomModule.moduleCost;
                Db.SaveChanges();
                // Updating Custom price to this module
                if (classRoomModule.modulePrice != null || classRoomModule.rewardPoint != null)
                {
                    var modulePriceDetail = DBModuleEntityHelper.getModulePriceAndRewardPoint(Db, moduleId);
                    if (modulePriceDetail.modulePrice != classRoomModule.modulePrice || modulePriceDetail.rewardPoint != classRoomModule.rewardPoint)
                    {
                        var authRepo = new AuthRepository();
                        var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
                        DBModuleEntityHelper.updateModulePrice(Db, currentSessionIdentifier, new ProviderModulePricing
                        {
                            moduleId = classRoomModule.moduleId,
                            costPerModule = classRoomModule.modulePrice,
                            completionReward = classRoomModule.rewardPoint
                        });
                    }
                }
                if (classRoomModule.moduleLeaderboardPoints != null && classRoomModule.moduleLeaderboardPoints.points >= 0)
                {
                    DBModuleEntityHelper.updateModuleCompletionPoint(Db, classRoomModule.moduleLeaderboardPoints);
                }

                // Push certificate creation event if new isCertificateStatusUpdated is true
                if (isCertificateStatusUpdated)
                {
                    DBEntityHelper.pushCertificateCreationEventToQueue(dbPointer, module.Module_ID, (int)UserCertificateTypes.INTERNAL_MODULE);
                }
            }
            classRoomModule.discoverabilityData.moduleId = moduleId;
            DBModuleEntityHelper.saveDiscoverabilitySettings(Db, classRoomModule.discoverabilityData);
            savedClassrooms.Insert(0, moduleId);
            IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleCreate(dbPointer, moduleId));
            return savedClassrooms;
        }

        [HttpPost, Route("api/module/updateModuleMetaInformation")]
        public bool updateModuleMetaInformation(SkillModuleRequest skillModuleRequest)
        {
            var moduleRecord = Db.Modules.Find(skillModuleRequest.moduleId);
            if (moduleRecord != null)
            {
                moduleRecord.Module_Metadata = skillModuleRequest.metaInformation;
                moduleRecord.Updated_On = DateTime.UtcNow;
                Db.SaveChanges();
            }
            return true;
        }

        [HttpGet, Route("api/module/getUsersToNotify/{skillId}/{moduleId}")]
        public ClassroomNotificationDTO getUsersToNotify(int skillId, int moduleId)
        {
            var notificationDetail = new ClassroomNotificationDTO();
            var usersToNotify = new List<int>();
            var moduleDetail = (from module in Db.Modules
                                where module.Module_ID == moduleId
                                select new
                                {
                                    module = module,
                                    moduleAudiences = module.Module_Audiences.ToList(),
                                    discoverabilitySettings = new DiscoverabilitySettings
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
                                }).FirstOrDefault();

            var moduleAudienceIds = moduleDetail.moduleAudiences.Select(a => a.User_Id).ToList();

            var skillLearners = (from skillUser in Db.Skill_Users_Mapping
                                 where skillUser.Skill_ID == skillId && skillUser.User_Context_Id == (int)UserContexts.LEARNER
                                 select new
                                 {
                                     skillDetail = skillUser.Skills,
                                     skillUserMap = skillUser,
                                     userMeta = skillUser.Users.User_Meta_Data.ToList()
                                 }).ToList();

            var nonEnrolledSkillUsers = skillLearners.Where(a => !moduleAudienceIds.Contains(a.skillUserMap.User_Id)).ToList();
            if (nonEnrolledSkillUsers.Count > 0)
            {
                var ioHelper = AppHelpers.getIoHelper();
                var notifyEventData = new ClassroomPublishedInSkill
                {
                    moduleId = moduleId,
                    moduleName = moduleDetail.module.Module_Name,
                    skillId = skillId,
                    skillImageUrl = ioHelper.getAbsoluteUrl(nonEnrolledSkillUsers[0].skillDetail.Skill_Image_URL, false),
                    skillName = nonEnrolledSkillUsers[0].skillDetail.Skill_Name
                };
                notificationDetail.publishNotificationData = notifyEventData;

                foreach (var skillUser in nonEnrolledSkillUsers)
                {
                    var notificationRecord = NotificationService.GetNotification(dbPointer, accessTokenString, skillUser.skillUserMap.User_Id, moduleId, (int)NotificationEventTypes.CLASSROOM_PUBLISHED_IN_SKILL);
                    if (notificationRecord == null)
                    {
                        if (DBEntityHelper.checkUserCanBeAssignedToThisModule(moduleDetail.discoverabilitySettings, skillUser.userMeta))
                        {
                            usersToNotify.Add(skillUser.skillUserMap.User_Id);
                        }
                    }
                }
                notificationDetail.usersToNotify = usersToNotify;
                notificationDetail.totalLearnerCount = skillLearners.Count;
            }
            return notificationDetail;
        }

        /// <summary>
        /// Endpoint to get Batch Proof
        /// </summary>
        /// <param name="batchId"></param>
        /// <param name="sessionId"></param>
        /// <returns></returns>
        [HttpGet, Route("api/module/{moduleId}/module-batch/{batchId}/{sessionId}/completion-proof-attachments")]
        public List<FileAttachment> GetBatchProofAttachments(int batchId, int sessionId)
        {
            return DBEntityHelper.GetILTBatchProofAttachments(batchId, sessionId, dbPointer);
        }

        [HttpPost, Route("api/module/notifyClassroomToLearners")]
        public bool notifyClassroomToLearners(ModuleNotifyRequest moduleNotificationRequest)
        {
            TaskWithContext.Run(() =>
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    var usersToNotify = new List<int>();
                    var moduleDetail = (from module in Db.Modules
                                        where module.Module_ID == moduleNotificationRequest.moduleId
                                        select new
                                        {
                                            module,
                                            skill = module.Skills,
                                            batchToInvite = module.Module_Batches.Where(a => a.Batch_Status == (int)ModuleStates.PUBLISHED && a.Batch_Id == moduleNotificationRequest.batchId).FirstOrDefault(),
                                            instructors = module.Module_Batch_Instructors.Where(a => a.Module_Batches.Batch_Status == (int)ModuleStates.PUBLISHED).Select(a => a.Instructor_User_Id).ToList(),
                                            instructorNames = module.Module_Batch_Instructors.Where(a => a.Module_Batches.Batch_Status == (int)ModuleStates.PUBLISHED && a.Batch_Id == moduleNotificationRequest.batchId).Select(a => a.Users.Display_Name).ToList(),
                                            discoverabilitySettings = new DiscoverabilitySettings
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
                                        }).FirstOrDefault();
                    var moduleBatch = new ModuleBatchRequest
                    {
                        batchStartDate = moduleDetail.batchToInvite.Batch_Start_Date,
                        batchEndDate = moduleDetail.batchToInvite.Batch_End_Date,
                        batchMetaData = moduleDetail.batchToInvite.Batch_MetaData
                    };

                    var metaData = (!string.IsNullOrEmpty(moduleDetail.batchToInvite.Batch_MetaData)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleDetail.batchToInvite.Batch_MetaData) : new ClassRoomMetaData();

                    if (!moduleBatch.isBackDatedBatch(metaData))
                    {
                        var moduleAttachments = DBEntityHelper.getILTModuleAndBatchAttachments(moduleNotificationRequest.moduleId, new List<int>(), dbPointer);

                        var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                        var ioHelper = AppHelpers.getIoHelper();
                        var notificationDetail = new ClassroomNotificationDTO
                        {
                            moduleId = moduleNotificationRequest.moduleId,
                            moduleName = moduleDetail.module.Module_Name,
                            attachments = moduleAttachments.Any() ? moduleAttachments.Select(a => a.Orginal_File_Url).ToList() : new List<string>(),
                            skillName = moduleDetail.skill.Skill_Name
                        };
                        string registrationClosingDate = "", batchName = "", venue = "";
                        DateTime? registrationClosingDateTime = null;
                        DateTime? startTime = null, endTime = null;
                        if (moduleDetail.batchToInvite != null)
                        {
                            batchName = moduleDetail.batchToInvite.Batch_Name;

                            startTime = moduleDetail.batchToInvite.Batch_Start_Date.HasValue ? DateTime.SpecifyKind((DateTime)moduleDetail.batchToInvite.Batch_Start_Date, DateTimeKind.Utc) : DateTime.UtcNow;
                            endTime = moduleDetail.batchToInvite.Batch_End_Date.HasValue ? DateTime.SpecifyKind((DateTime)moduleDetail.batchToInvite.Batch_End_Date, DateTimeKind.Utc) : DateTime.UtcNow;

                            var batchMetaData = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleDetail.batchToInvite.Batch_MetaData);
                            venue = !string.IsNullOrEmpty(batchMetaData.venue) ? batchMetaData.venue : "-";
                            //if (moduleDetail.instructors.Any())
                            //{
                            //    instructorNames = string.Join(",", moduleDetail.instructors);
                            //}

                            if (batchMetaData.registrationClosingDate.HasValue)
                            {
                                DateTime closingDate = (DateTime)batchMetaData.registrationClosingDate;
                                closingDate = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(closingDate, timeZoneKey);
                                registrationClosingDateTime = closingDate;
                                registrationClosingDate = $"Last date of registration: {closingDate.ToString("dd MMM,yyyy hh:mm tt")}";
                            }
                        }
                        if (moduleNotificationRequest.isNominationBatch)
                        {
                            notificationDetail.classroomNominationBatchNotification = new ClassroomNominationBatchNotification
                            {
                                moduleId = moduleNotificationRequest.moduleId,
                                batchId = moduleDetail.batchToInvite.Batch_Id,
                                batchName = batchName,
                                //instructors = instructorNames,
                                venue = venue,
                                moduleName = moduleDetail.module.Module_Name,
                                registrationClosingDateTime = registrationClosingDateTime,
                                moduleImageUrl = ioHelper.getAbsoluteUrl(moduleDetail.module.Module_Image_URL, false),
                                skillId = moduleDetail.module.Skill_ID,
                                skillImageUrl = ioHelper.getAbsoluteUrl(moduleDetail.skill.Skill_Image_URL, false),
                                skillName = moduleDetail.skill.Skill_Name,
                                registrationClosingDate = registrationClosingDate
                            };
                        }
                        else
                        {
                            notificationDetail.publishNotificationData = new ClassroomPublishedInSkill
                            {
                                moduleId = moduleNotificationRequest.moduleId,
                                moduleName = moduleDetail.module.Module_Name,
                                batchId = moduleDetail.batchToInvite.Batch_Id,
                                batchName = batchName,
                                venue = venue,
                                batchEndDate = (DateTime)endTime,
                                batchStartDate = (DateTime)startTime,
                                moduleDescription = moduleDetail.module.Module_Description,
                                moduleImageUrl = ioHelper.getAbsoluteUrl(moduleDetail.module.Module_Image_URL, false),
                                skillId = moduleDetail.module.Skill_ID,
                                skillImageUrl = ioHelper.getAbsoluteUrl(moduleDetail.skill.Skill_Image_URL, false),
                                skillName = moduleDetail.skill.Skill_Name
                            };
                            if (moduleNotificationRequest.isReInvite)
                            {
                                var instructorNames = "";

                                if (moduleDetail.instructorNames.Any())
                                    instructorNames = string.Join(",", moduleDetail.instructorNames);

                                notificationDetail.publishNotificationData.instructors = instructorNames;
                            }
                        }

                        var existingNotifications = new List<NotificationServiceModel>();
                        if(moduleNotificationRequest.notifyType == (int)LearnerNotifyTypes.ALL_LEARNERS_IN_THE_SKILL || moduleNotificationRequest.notifyType == (int)LearnerNotifyTypes.ALL_LEARNERS_IN_THE_SYSTEM)
                        {
                            existingNotifications = NotificationService.GetNotifications(dbPointer, accessTokenString, moduleNotificationRequest.moduleId, (int)NotificationEventTypes.CLASSROOM_PUBLISHED_IN_SKILL);
                            existingNotifications.AddRange(NotificationService.GetNotifications(dbPointer, accessTokenString, moduleNotificationRequest.moduleId, (int)NotificationEventTypes.CLASSROOM_NOMINATION_PUBLISHED));
                        }

                        var notifiedUserIds = existingNotifications.Select(a => a.userId).ToList();

                        var udfFeieldIds = moduleDetail.discoverabilitySettings.udfValues.Select(a => a.fieldId).ToList();
                        var userMetaData = new List<User_Meta_Data>();
                        // NotifyTypes = 1 - All learners in the skill, 2 - All learners in the system, 3 - Selected Users, 4 - Imported users
                        if (moduleNotificationRequest.notifyType == (int)LearnerNotifyTypes.ALL_LEARNERS_IN_THE_SKILL)
                        {
                            var skillLearners = (from skillUser in Db.getAdminRestrictedSkillUsersMapping(userId)
                                                 join user in Db.getActiveUsers() on skillUser.User_Id equals user.User_Id
                                                 where !notifiedUserIds.Contains(skillUser.User_Id) && skillUser.Skill_ID == moduleDetail.module.Skill_ID &&
                                                 !Db.Module_Audiences.Any(m => m.Module_ID == moduleNotificationRequest.moduleId && m.User_Id == skillUser.User_Id) &&
                                                 skillUser.User_Context_Id == (int)UserContexts.LEARNER
                                                 select new
                                                 {
                                                     skillUserMap = skillUser
                                                 }).ToList();

                            var skillLearnerIds = skillLearners.Select(a => a.skillUserMap.User_Id).ToList();

                            if (skillLearnerIds.Count > 0 && udfFeieldIds.Count > 0)
                            {
                                userMetaData = (from userMetaRecord in Db.User_Meta_Data where skillLearnerIds.Contains(userMetaRecord.User_Id) && udfFeieldIds.Contains(userMetaRecord.Field_Id) select userMetaRecord).ToList();
                            }

                            foreach (var skillUser in skillLearners)
                            {
                                var notificationRecord = existingNotifications.Where(a => a.userId == skillUser.skillUserMap.User_Id).FirstOrDefault();
                                if (notificationRecord == null)
                                {
                                    var userMeta = userMetaData.Where(a => a.User_Id == skillUser.skillUserMap.User_Id).ToList();
                                    if (DBEntityHelper.checkUserCanBeAssignedToThisModule(moduleDetail.discoverabilitySettings, userMeta))
                                    {
                                        usersToNotify.Add(skillUser.skillUserMap.User_Id);
                                    }
                                }
                            }
                            notificationDetail.usersToNotify = usersToNotify;
                        }
                        else if (moduleNotificationRequest.notifyType == (int)LearnerNotifyTypes.ALL_LEARNERS_IN_THE_SYSTEM)
                        {
                            var learnerContext = Convert.ToString((int)UserContexts.LEARNER);
                            var learners = (from user in Db.getAdminRestrictedUsers(userId)
                                            where !notifiedUserIds.Contains(user.User_Id) && user.User_Contexts.Contains(learnerContext) && user.User_Status != (int)UserStatus.INACTIVE && !Db.Module_Audiences.Any(m => m.Module_ID == moduleNotificationRequest.moduleId && m.User_Id == user.User_Id)
                                            select new
                                            {
                                                user = user
                                            }).ToList();

                            var learnerIds = learners.Select(a => a.user.User_Id).ToList();
                            if (learnerIds.Count > 0 && udfFeieldIds.Count > 0)
                            {
                                userMetaData = (from userMetaRecord in Db.User_Meta_Data where learnerIds.Contains(userMetaRecord.User_Id) && udfFeieldIds.Contains(userMetaRecord.Field_Id) select userMetaRecord).ToList();
                            }

                            foreach (var learner in learners)
                            {
                                var notificationRecord = existingNotifications.Where(a => a.userId == learner.user.User_Id).FirstOrDefault();
                                if (notificationRecord == null)
                                {
                                    var userMeta = userMetaData.Where(a => a.User_Id == learner.user.User_Id).ToList();
                                    if (DBEntityHelper.checkUserCanBeAssignedToThisModule(moduleDetail.discoverabilitySettings, userMeta))
                                    {
                                        usersToNotify.Add(learner.user.User_Id);
                                    }
                                }
                            }
                            notificationDetail.usersToNotify = usersToNotify;
                        }
                        else
                        {
                            notificationDetail.usersToNotify = moduleNotificationRequest.usersToNotify;
                        }
                        if (moduleDetail.instructors.Any() && notificationDetail.usersToNotify.Any())
                        {
                            var instructorIds = new HashSet<int>(moduleDetail.instructors);
                            notificationDetail.usersToNotify.RemoveAll(id => instructorIds.Contains(id));
                        }
                        if (notificationDetail.usersToNotify.Count > 0)
                        {
                            notifyClassroomToSkillUsers(notificationDetail, moduleNotificationRequest.isNominationBatch, moduleNotificationRequest.batchId, timeZoneKey);
                        }
                    }
                }
            });
            return true;
        }
        /// <summary>
        /// Method to update module settings
        /// </summary>
        /// <param name="moduleRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/module/updateClassroomSetting")]
        public bool UpdateClassroomSetting(SkillModuleUpdateRequest moduleRequest)
        {
            var module = Db.Modules.Find(moduleRequest.moduleId);
            if (module == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No module exists with Module Id: {moduleRequest.moduleId}");
            }
            List<int> existingPreRequisiteModuleIds = module.Module_Prerequisites.Select(a => a.Prerequesite_Module_Id).ToList();
            // Delete the existing prerequisites
            Db.Module_Prerequisites.RemoveRange(module.Module_Prerequisites);

            // Update Prerequisite module details
            foreach (int moduleId in moduleRequest.prerequisiteModuleIds)
            {
                var prerequisiteModule = Db.Module_Prerequisites.Create();
                prerequisiteModule.Module_Id = moduleRequest.moduleId;
                prerequisiteModule.Prerequesite_Module_Id = moduleId;
                prerequisiteModule.Updated_On = DateTime.UtcNow;
                Db.Module_Prerequisites.Add(prerequisiteModule);
            }
            module.Module_Metadata = moduleRequest.metaInformation;
            Db.SaveChanges();

            var newPreRequisites = moduleRequest.prerequisiteModuleIds.Except(existingPreRequisiteModuleIds).ToList();

            if (newPreRequisites.Any())
            {
                TaskWithContext.Run(() =>
                {
                    using (var Db = new Skilltron_ClientConnection(dbPointer))
                    {
                        var confirmedParticipantsInModule = (
                            from classroomUser in Db.Classroom_Module_Users
                            where classroomUser.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED
                                && classroomUser.Module_Id == moduleRequest.moduleId
                            select classroomUser.User_Id).ToList();
                        DBModuleEntityHelper.checkAndAddLearnersToPreReadModules(dbPointer, accessTokenString, moduleRequest.moduleId, confirmedParticipantsInModule, newPreRequisites);
                    }
                });
            }
            return true;
        }

        [HttpPost, Route("api/module/notifyClassroomToSkillUsers")]
        public async Task<bool> notifyClassroomToSkillUsers(ClassroomNotificationDTO classroomNotificationDTO, bool hasAnyNominationBatch, int batchId, string timeZoneKey)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var inviteeAddedCount = 0;
                var existingNominationRecords = (from invite in Db.Module_Nomination_Invitees where classroomNotificationDTO.usersToNotify.Contains(invite.User_Id) && invite.Module_Id == classroomNotificationDTO.moduleId select invite).ToList();
                foreach (var userToNotify in classroomNotificationDTO.usersToNotify)
                {
                    var existingRecord = existingNominationRecords.Where(a => a.User_Id == userToNotify && a.Batch_Id == batchId).FirstOrDefault();
                    if (existingRecord == null)
                    {
                        inviteeAddedCount += 1;
                        var nominationNotification = Db.Module_Nomination_Invitees.Create();
                        nominationNotification.User_Id = userToNotify;
                        nominationNotification.Module_Id = classroomNotificationDTO.moduleId;
                        nominationNotification.User_Status = (int)NominationInviteStatus.NO_ACTION;
                        nominationNotification.User_Status_Date = DateTime.UtcNow;
                        nominationNotification.Batch_Id = batchId;
                        Db.Module_Nomination_Invitees.Add(nominationNotification);
                    }
                    else
                    {
                        existingRecord.User_Status_Date = DateTime.UtcNow;
                    }
                }
                Db.SaveChanges();

                LogHelper.logInfo($"Added Nomination Invitee Record for {inviteeAddedCount} users on notifyClassroomUsers", new
                {
                    currentUser = userId,
                    newInviteeCount = inviteeAddedCount,
                    existingInviteCount = existingNominationRecords.Count,
                    classroomNotificationDTO.moduleId,
                    batchId
                },
                dbPointer);
                if (hasAnyNominationBatch)
                {
                    classroomNotificationDTO.classroomNominationBatchNotification.PrepareAndInsertNotifications<ClassroomNominationBatchNotification>(classroomNotificationDTO.usersToNotify, classroomNotificationDTO.classroomNominationBatchNotification.moduleId, dbPointer, accessTokenString);
                }
                else
                {
                    classroomNotificationDTO.publishNotificationData.PrepareAndInsertNotifications<ClassroomPublishedInSkill>(classroomNotificationDTO.usersToNotify, classroomNotificationDTO.publishNotificationData.moduleId, dbPointer, accessTokenString);
                }
                string emptyString = string.Empty;
                var usersDetail = (from user in Db.Users where classroomNotificationDTO.usersToNotify.Contains(user.User_Id) && user.Email != emptyString select user).ToList();
                var terminologyMaster = initTerminology();
                string language = "en";
                var emailNotifictions = new List<ClassroomEmailNotifications>();
                var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
                var dynamicLinkHelper = AppHelpers.GetDynamicLinkHelper();
                var moduleUrl = dynamicLinkHelper.GetShareableLinkForModule(classroomNotificationDTO.moduleId, dbPointer, forLandingPage: true);
                var moduleUrlWithBatch = dynamicLinkHelper.GetDeviceNeutralUrl($"/landingPage/{classroomNotificationDTO.moduleId}/{batchId}", clientUrl, dbPointer);
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                foreach (var userRecord in usersDetail)
                {
                    var classRoomEmailNotification = new ClassroomEmailNotifications
                    {
                        userId = userRecord.User_Id,
                        emailId = userRecord.Email,
                        classroomModuleName = classroomNotificationDTO.moduleName,
                        skillName = classroomNotificationDTO.skillName,
                        attachments = classroomNotificationDTO.attachments,
                        moduleTypeName = terminologyMaster.curateText("{term_classroom_module_1}", userRecord.User_Preferred_Language),
                        classroomModuleUrl = moduleUrl,
                        skillTerminology = terminologyMaster.curateText("{term_skill_short_1}", userRecord.User_Preferred_Language),
                        learnerFirstName = userRecord.First_Name,
                        moduleUrl = moduleUrlWithBatch,
                        clientTimeZone = timeZoneKey,
                        learnerLastName = userRecord.Last_Name
                    };
                    if (hasAnyNominationBatch)
                    {
                        classRoomEmailNotification.registrationClosingDate = $"Last date of registration: {DateFormatHelpers.FormatDateForEmailBodyBasedOnUserLanguage((DateTime)classroomNotificationDTO.classroomNominationBatchNotification.registrationClosingDateTime,userRecord.User_Preferred_Language,true,true,timeZoneKey)}";
                        classRoomEmailNotification.skillImageUrl = classroomNotificationDTO.classroomNominationBatchNotification.moduleImageUrl;
                    }
                    else
                    {
                        classRoomEmailNotification.moduleUrl = moduleUrlWithBatch;
                        classRoomEmailNotification.moduleDescription = classroomNotificationDTO.publishNotificationData.moduleDescription;
                        classRoomEmailNotification.startDateAndTime = classroomNotificationDTO.publishNotificationData.batchStartDate.ToString("dd MMM,yyyy hh:mm tt");
                        classRoomEmailNotification.endDateAndTime = classroomNotificationDTO.publishNotificationData.batchEndDate.ToString("dd MMM,yyyy hh:mm tt");
                        classRoomEmailNotification.batchStartDate = classroomNotificationDTO.publishNotificationData.batchStartDate;
                        classRoomEmailNotification.batchEndDate = classroomNotificationDTO.publishNotificationData.batchEndDate;
                        classRoomEmailNotification.batchName = classroomNotificationDTO.publishNotificationData.batchName;
                        classRoomEmailNotification.venue = classroomNotificationDTO.publishNotificationData.venue;
                        classRoomEmailNotification.instructors = classroomNotificationDTO.publishNotificationData.instructors;
                        classRoomEmailNotification.skillImageUrl = classroomNotificationDTO.publishNotificationData.moduleImageUrl;
                        classRoomEmailNotification.addedBy = currUser.DisplayName;
                    }
                    emailNotifictions.Add(classRoomEmailNotification);
                }

                if (emailNotifictions.Count > 0)
                {
                    if (hasAnyNominationBatch)
                    {
                        var emailTypePrefs = DBEntityHelper.getEmailTypePreferenceVariants((int)EmailTemplateTypes.CLASSROOM_MODULE_NOMINATION_NOTIFICATION, Db);
                        var emailTypePrefForStatus = emailTypePrefs.FirstOrDefault();
                        if ((bool)emailTypePrefForStatus.IsEnabled)
                        {
                            await DBModuleEntityHelper.sendClassroomNotifications(emailNotifictions, (int)EmailTemplateTypes.CLASSROOM_MODULE_NOMINATION_NOTIFICATION, dbPointer);
                        }
                    }
                    else
                    {
                        await DBModuleEntityHelper.sendClassroomNotifications(emailNotifictions, (int)EmailTemplateTypes.CLASSROOM_BATCH_INVITE, dbPointer);
                    }
                }
                return true;
            }
        }

        [HttpGet, Route("api/module/updateInviteeStatus/{moduleId}")]
        public bool updateInviteeStatus(int moduleId)
        {
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            return DBEntityHelper.updateInviteeStatus(Db, moduleId, (int)NominationInviteStatus.DECLINED, userId, batchId);
        }

        [HttpGet, Route("api/module/getInviteesCountByStatus/{moduleId}")]
        public dynamic getInviteesCountByStatus(int moduleId)
        {
            var inviteesRecords = (from invite in Db.Module_Nomination_Invitees where invite.Module_Id == moduleId select invite).ToList();

            return new
            {
                noresponse = inviteesRecords.Count(a => a.User_Status == (int)NominationInviteStatus.NO_ACTION),
                nominated = inviteesRecords.Count(a => a.User_Status == (int)NominationInviteStatus.NOMINATED),
                declined = inviteesRecords.Count(a => a.User_Status == (int)NominationInviteStatus.DECLINED)
            };
        }

        [HttpGet, Route("api/module/notifyNominations")]
        public bool notifyNominations()
        {
            var isNominationNotificationsEnabled = DBModuleEntityHelper.CheckNominationNotificationsEnabled(dbPointer);
            if (!isNominationNotificationsEnabled)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "NOTIFICATIONS_DISABLED", "");
            }

            int moduleId = Int32.Parse(Request.GetQueryString("moduleId"));
            int nominationStatus = Int32.Parse(Request.GetQueryString("nominationStatus"));
            int batchId = Int32.Parse(Request.GetQueryString("batchId"));
            var batchRecord = (from batch in Db.Module_Batches
                               where batch.Batch_Id == batchId
                               select new
                               {
                                   batch,
                                   moduleDescription = batch.Modules.Module_Description,
                                   skillId = batch.Modules.Skill_ID,
                                   skillImage = batch.Modules.Skills.Skill_Image_URL,
                                   skillName = batch.Modules.Skills.Skill_Name,
                                   moduleImage = batch.Modules.Module_Image_URL,
                                   instructorNames = batch.Module_Batch_Instructors.Select(a => a.Users.Display_Name)
                               }).FirstOrDefault();
            if (batchRecord != null && !string.IsNullOrEmpty(batchRecord.batch.Batch_MetaData))
            {
                var isBackdatedBatch = false;
                var batchMetaData = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchRecord.batch.Batch_MetaData);

                if (batchMetaData.isNominationBatch)
                {
                    isBackdatedBatch = batchMetaData.registrationClosingDate.HasValue && (DateTime)batchMetaData.registrationClosingDate < DateTime.UtcNow;
                } else
                {
                    isBackdatedBatch = batchRecord.batch.Batch_Start_Date.HasValue && (DateTime)batchRecord.batch.Batch_Start_Date < DateTime.UtcNow;
                }

                if (!isBackdatedBatch)
                {
                    var inviteesRecords = (from invite in Db.Module_Nomination_Invitees
                                           where invite.Module_Id == moduleId
                                           && invite.Batch_Id == batchId
                                           && invite.User_Status == nominationStatus
                                           select new
                                           {
                                               invite.User_Id,
                                               invite.Modules.Module_ID,
                                               invite.Modules.Module_Name,
                                               invite.Modules.Skills.Skill_Name,
                                               invite.Modules.Skill_ID,
                                               invite.Modules.Module_Image_URL,
                                               invite.Modules.Skills.Skill_Image_URL
                                           }).ToList();

                    var usersToNotify = new List<int>();
                    var inviteFirstRecord = inviteesRecords[0];
                    var moduleName = inviteFirstRecord.Module_Name;
                    var notificationDetail = new ClassroomNotificationDTO
                    {
                        moduleId = batchRecord.batch.Module_Id,
                        moduleName = moduleName,
                        skillName = inviteFirstRecord.Skill_Name
                    };
                    var imageUrl = string.IsNullOrEmpty(inviteFirstRecord.Module_Image_URL) ? inviteFirstRecord.Skill_Image_URL : inviteFirstRecord.Skill_Image_URL;
                    var skillName = inviteFirstRecord.Skill_Name;
                    var skillId = inviteFirstRecord.Skill_ID;
                    var ioHelper = AppHelpers.getIoHelper();
                    string registrationClosingDate = "";
                    DateTime? registrationClosingDateTime = null;

                    var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                    if (batchMetaData.registrationClosingDate.HasValue)
                    {
                        DateTime closingDate = (DateTime)batchMetaData.registrationClosingDate;
                        closingDate = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(closingDate, timeZoneKey);
                        registrationClosingDateTime = closingDate;
                        registrationClosingDate = $"Last date of registration: {closingDate.ToString("dd MMM,yyyy hh:mm tt")}";
                    }

                    if (batchMetaData.isNominationBatch)
                    {
                        notificationDetail.classroomNominationBatchNotification = new ClassroomNominationBatchNotification
                        {
                            moduleId = batchRecord.batch.Module_Id,
                            moduleName = moduleName,
                            batchId = batchRecord.batch.Batch_Id,
                            batchName = batchRecord.batch.Batch_Name,
                            skillId = skillId,
                            skillImageUrl = ioHelper.getAbsoluteUrl(imageUrl, false),
                            skillName = skillName,
                            registrationClosingDate = registrationClosingDate,
                            registrationClosingDateTime = registrationClosingDateTime,
                            moduleImageUrl = ioHelper.getAbsoluteUrl(batchRecord.moduleImage, false),
                        };
                    }
                    else
                    {
                        DateTime startTimeLocal =
              TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchRecord.batch.Batch_Start_Date.HasValue ? DateTime.SpecifyKind((DateTime)batchRecord.batch.Batch_Start_Date, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                        DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchRecord.batch.Batch_End_Date.HasValue ? DateTime.SpecifyKind((DateTime)batchRecord.batch.Batch_End_Date, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                        var instructorNames = "";
                        if (batchRecord.instructorNames.Any())
                        {
                            instructorNames = string.Join(",", batchRecord.instructorNames);
                        }
                        notificationDetail.publishNotificationData = new ClassroomPublishedInSkill
                        {
                            moduleId = batchRecord.batch.Module_Id,
                            moduleName = moduleName,
                            batchId = batchRecord.batch.Batch_Id,
                            batchName = batchRecord.batch.Batch_Name,
                            instructors = instructorNames,
                            venue = batchMetaData.venue,
                            batchEndDate = (DateTime)endTimeLocal,
                            batchStartDate = (DateTime)startTimeLocal,
                            moduleDescription = batchRecord.moduleDescription,
                            moduleImageUrl = ioHelper.getAbsoluteUrl(batchRecord.moduleImage, false),
                            skillId = batchRecord.skillId,
                            skillImageUrl = ioHelper.getAbsoluteUrl(batchRecord.skillImage, false),
                            skillName = batchRecord.skillName
                        };
                    }
                    var existingNotifications = NotificationService.GetNotifications(dbPointer, accessTokenString, moduleId, (int)NotificationEventTypes.CLASSROOM_PUBLISHED_IN_SKILL);
                    existingNotifications.AddRange(NotificationService.GetNotifications(dbPointer, accessTokenString, moduleId, (int)NotificationEventTypes.CLASSROOM_NOMINATION_PUBLISHED));

                    usersToNotify = inviteesRecords.Select(a => a.User_Id).ToList();
                    if (usersToNotify.Any())
                    {
                        notificationDetail.usersToNotify = usersToNotify;
                        notifyClassroomToSkillUsers(notificationDetail, batchMetaData.isNominationBatch, batchId, timeZoneKey);
                    }
                }
            }
            return true;

        }

        [HttpGet, Route("api/module/exportInvitees")]
        public HttpResponseMessage exportInvitees()
        {
            string ipAddress = AppHelpers.GetClientIp(HttpContext.Current.Request);
            if (!AppHelpers.canDownloaadFromIPAddress(Db, ipAddress))
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Download is not allowed from IP {ipAddress}", prohibitedIpAccess = true }), Encoding.UTF8, "application/json")
                });
            }

            int moduleId = Int32.Parse(Request.GetQueryString("moduleId"));
            int batchId = Int32.Parse(Request.GetQueryString("batchId"));
            int nominationStatus = Int32.Parse(Request.GetQueryString("nominationStatus"));
            int timeZoneOffset = Int32.Parse(Request.GetQueryString("timeZoneOffset"));

            var inviteesRecords = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetInviteesRecord), queries =>
            {
                return _dapperHelper.QueryList<int>(queries, new
                {
                    batchId = batchId,
                    moduleId = moduleId,
                    nominationStatus = nominationStatus,
                    nominationInviteStatus = (int)NominationInviteStatus.NOMINATED
                }, dbPointer);
            });
            string userStatus = (nominationStatus == (int)NominationInviteStatus.DECLINED) ? "Declined" : (nominationStatus == (int)NominationInviteStatus.NOMINATED) ? "Nominated" : "No Response";
            return exportUsers(inviteesRecords, userStatus, timeZoneOffset);
        }

        [HttpGet, Route("api/module/exportParticipants")]
        public HttpResponseMessage exportParticipants()
        {
            string ipAddress = AppHelpers.GetClientIp(HttpContext.Current.Request);
            if (!AppHelpers.canDownloaadFromIPAddress(Db, ipAddress))
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Download is not allowed from IP {ipAddress}", prohibitedIpAccess = true }), Encoding.UTF8, "application/json")
                });
            }
            int batchId = Int32.Parse(Request.GetQueryString("batchId"));
            int moduleId = Int32.Parse(Request.GetQueryString("moduleId"));
            int participantMode = Int32.Parse(Request.GetQueryString("mode"));
            int timeZoneOffset = Int32.Parse(Request.GetQueryString("timeZoneOffset"));

            var inviteesRecords = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetInviteesRecordForExportParticipants), queries =>
            {
                return _dapperHelper.QueryList<int>(queries, new
                {
                    batchId = batchId,
                    moduleId = moduleId,
                    participantMode = participantMode,
                }, dbPointer);
            });
            var statusTxt = participantMode == (int)AudienceEnrollmentMode.CONFIRMED ? "Confirmed" : "Waitlisted";
            return exportUsers(inviteesRecords, statusTxt, timeZoneOffset);
        }

        private HttpResponseMessage exportUsers(List<int> userIds, string userStatusTxt, int timeZoneOffset)
        {
            var userIdsString = string.Join(",", userIds);
            string sqlQuery = @"GetUserDetails";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@userIds", userIdsString);
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@includeManagerDetail", false);
                queryParameters.Add("@includeDates", false);
                queryParameters.Add("@includePreferredLanguage", false);
                var userDetails = sqlConnection.Query(sqlQuery, queryParameters, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, string>)ToDictionaryObject(x)).ToList();
                var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport((int)timeZoneOffset, AppHelpers.getILTExportDateFormat());
                var dataRowsToExport = userDetails;

                if (dataRowsToExport != null && dataRowsToExport.Count > 0)
                {
                    if (DBEntityHelper.isUserNameEncoded(dbPointer))
                    {
                        AppHelpers.DecodeEncryptedColumns<string>(dataRowsToExport, new List<string> { "User Id" });
                    }
                    foreach (var dataRow in dataRowsToExport)
                    {
                        dataRow["Participant Status"] = userStatusTxt;
                    }

                    DataTable table = AppHelpers.ToDataTable(dataRowsToExport);
                    int startRow = 1;
                    using (ExcelPackage pck = new ExcelPackage())
                    {
                        ExcelWorksheet ws = pck.Workbook.Worksheets.Add("User Details");

                        ws.Cells[$"A{startRow}"].LoadFromDataTable(table, true);
                        for (int col = 1; col <= dataRowsToExport[0].Count; col++)
                        {
                            ws.Cells[startRow, col].Style.Fill.PatternType = ExcelFillStyle.Solid;
                            ws.Cells[startRow, col].Style.Fill.BackgroundColor.SetColor(ColorTranslator.FromHtml("#5aa0d0"));
                            ws.Cells[startRow, col].Style.Font.Color.SetColor(ColorTranslator.FromHtml("#FFF"));
                            ws.Cells[startRow, col].Style.Numberformat.Format = "@";

                        }

                        var start = ws.Dimension.Start;
                        var end = ws.Dimension.End;

                        byte[] fileBytes = pck.GetAsByteArray();
                        HttpResponseMessage response =
                            new HttpResponseMessage(HttpStatusCode.OK) { Content = new ByteArrayContent(fileBytes) };
                        string fileName = "ExportData.xlsx";
                        response.Content.Headers.ContentType =
                            new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
                        response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
                        {
                            FileName = fileName
                        };

                        return response;
                    }
                }
                else
                {
                    HttpResponseMessage response =
                            new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent("No Records Found") };

                    return response;
                }
            }
        }

        private static Dictionary<string, string> ToDictionaryObject(object value)
        {
            IDictionary<string, object> dapperRowProperties = value as IDictionary<string, object>;

            Dictionary<string, string> obj = new Dictionary<string, string>();

            foreach (KeyValuePair<string, object> property in dapperRowProperties)
                obj.Add(property.Key, Convert.ToString(property.Value));

            return obj;
        }

        private TerminologyMaster initTerminology()
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var terminologyJson = (from organizationInformation in Db.Organization_Information select organizationInformation.Terminology_Information).FirstOrDefault();
                TerminologyMaster terminologyMaster = new TerminologyMaster { terminologyJSON = terminologyJson };
                terminologyMaster.init();
                return terminologyMaster;
            }
        }

        [HttpPost, Route("api/module/createSurvey/{moduleId}")]
        public ProviderSurvey createSurvey(int moduleId, ProviderSurveyRequest moduleSurveyRequest)
        {
            bool isModule = bool.Parse(Request.GetQueryString("isModule"));
            return DBEntityHelper.createSurvey(Db, moduleId, moduleSurveyRequest, isModule);
        }

        [HttpPost, Route("api/module/updateSurvey/{surveyId}")]
        public ProviderSurvey updateSurvey(string surveyId, ProviderSurveyRequest moduleSurveyRequest)
        {
            string url = string.Format("{0}/{1}", CustomConfigurationProvider.AppSettings("TypeFormUrl"), surveyId);
            var webClient = AppHelpers.getWebClientForTypeForm();
            //foreach (var field in moduleSurveyRequest.fields)
            //{
            //    if (field.type == "group")
            //    {
            //        var fields = new List<dynamic>();
            //        if (field.properties.fields != null)
            //        {
            //            foreach (var question in field.properties.fields)
            //            {
            //                fields.Add(new
            //                {
            //                    properties = (question.properties == null) ? new { description = "" } : question.properties,
            //                    title = question.title,
            //                    type = question.type,
            //                    validations = (question.validations == null) ? new { required = true } : question.validations
            //                });
            //            }
            //            if (field.validations == null)
            //            {
            //                field.validations = new { };
            //            }
            //            field.properties = new
            //            {
            //                show_button = false,
            //                button_text = "",
            //                fields = fields
            //            };
            //        }
            //    }
            //}
            string payload = JsonConvert.SerializeObject(moduleSurveyRequest);
            if (moduleSurveyRequest.logic == null || !moduleSurveyRequest.logic.Any())
            {
                var surveyRequestString = JsonConvert.SerializeObject(moduleSurveyRequest);
                var surveyRequestObject = (Newtonsoft.Json.Linq.JObject)JsonConvert.DeserializeObject(surveyRequestString);
                surveyRequestObject.Property("logic").Remove();
                payload = JsonConvert.SerializeObject(surveyRequestObject);
            }
            string response = webClient.UploadString(
                url, "PUT", payload);
            ProviderSurvey moduleSurvey = JsonConvert.DeserializeObject<ProviderSurvey>(response);
            moduleSurvey.previewUrl = string.Format("{0}{1}?__dangerous-disable-submissions", CustomConfigurationProvider.AppSettings("TypeFormWebUrl"), surveyId);
            return moduleSurvey;
        }

        [HttpGet, Route("api/module/getSurveyResponses/{surveyId}/{moduleId}/{batchId}")]
        public SurveyResponses getSurveyResponses(string surveyId, int moduleId, int batchId)
        {
            bool isModule = bool.Parse(Request.GetQueryString("isModule"));
            if (!isModule)
            {
                var canAcessJourneySurvey = DBEntityHelper.canAccessJourney(userId, dbPointer, (int)ProductPermissionTypes.VIEW_OR_DOWNLOAD_ANALYTICS, moduleId);
                if (!canAcessJourneySurvey)
                {
                    return new SurveyResponses();
                }
            }
            return DBModuleEntityHelper.getSurveyResponse(surveyId, moduleId, batchId, Db, userId, dbPointer, isModule);
        }

        [HttpPost, Route("api/module/getBatchParticipants")]
        public dynamic getBatchParticipants(GetClassRoomParticipantRequest getClassRoomParticipanRequest)
        {
            int moduleId = getClassRoomParticipanRequest.moduleId;
            int batchId = getClassRoomParticipanRequest.batchId;
            var isNominationBatch = false;
            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            var batchMetaString = (from batch in Db.Module_Batches where batch.Batch_Id == batchId select batch.Batch_MetaData).FirstOrDefault();
            if (!string.IsNullOrEmpty(batchMetaString))
            {
                var batchMetaObject = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchMetaString);
                isNominationBatch = batchMetaObject.isNominationBatch;
            }
            if (isUserNameEncoded)
            {
                getClassRoomParticipanRequest.searchString = EncodingHelper.Encode(getClassRoomParticipanRequest.searchString);
                if (getClassRoomParticipanRequest.userId != null)
                {
                    getClassRoomParticipanRequest.userId = EncodingHelper.Encode(getClassRoomParticipanRequest.userId);
                }
            }
            var ioHelper = AppHelpers.getIoHelper();
            var participantsList = new List<Dictionary<string, object>>();
            int totalUserCount = 0;
            var udfFilterPayload = getClassRoomParticipanRequest.userFieldFilters.Select(a => new
            {
                fieldId = a.fieldId,
                fieldValue = a.fieldType.ToLower() == "list" ? string.Join(", ", a.listItemIds) : a.fieldValueSearchString.Replace("'","''")
            }).ToList();
            var inviteStatus = new List<int> { (int)NominationInviteStatus.NO_ACTION, (int)NominationInviteStatus.DECLINED };
            var isInviteList = (isNominationBatch || (getClassRoomParticipanRequest.isInviteSection && inviteStatus.Contains(getClassRoomParticipanRequest.participantMode)));
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                var batchUsersQuery = @"GetClassroomParticipants";
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("moduleId", getClassRoomParticipanRequest.moduleId);
                queryParameters.Add("batchId", getClassRoomParticipanRequest.batchId);
                queryParameters.Add("participantMode", getClassRoomParticipanRequest.participantMode);
                queryParameters.Add("searchString", getClassRoomParticipanRequest.searchString);
                queryParameters.Add("searchStringEncrypted", string.IsNullOrEmpty(getClassRoomParticipanRequest.searchString) ? null : getClassRoomParticipanRequest.searchString, size: 150);
                queryParameters.Add("firstName", getClassRoomParticipanRequest.firstName);
                queryParameters.Add("lastName", getClassRoomParticipanRequest.lastName);
                queryParameters.Add("email", getClassRoomParticipanRequest.email);
                queryParameters.Add("userName", getClassRoomParticipanRequest.userId);
                queryParameters.Add("userNameForEncryption", string.IsNullOrEmpty(getClassRoomParticipanRequest.userId) ? null : getClassRoomParticipanRequest.userId, size: 150);
                queryParameters.Add("emailForEncryption", string.IsNullOrEmpty(getClassRoomParticipanRequest.email) ? null : getClassRoomParticipanRequest.email, size: 150);
                queryParameters.Add("udfFilterJson", udfFilterPayload.Count > 0 ? JsonConvert.SerializeObject(udfFilterPayload) : null);
                queryParameters.Add("sortByField", getClassRoomParticipanRequest.sortByField);
                queryParameters.Add("sortOrder", getClassRoomParticipanRequest.sortOrder);
                queryParameters.Add("fetchAllUsers", getClassRoomParticipanRequest.fetchAllUsers);
                queryParameters.Add("offSet", (getClassRoomParticipanRequest.pagingInfo.pageNumber - 1) * getClassRoomParticipanRequest.pagingInfo.pageSize);
                queryParameters.Add("fetchCount", getClassRoomParticipanRequest.pagingInfo.pageSize);
                queryParameters.Add("adminUserId", userId);
                queryParameters.Add("isReport", false);
                queryParameters.Add("inviteList", isInviteList);
                queryParameters.Add("isInstructorList", getClassRoomParticipanRequest.isInstructorList);
                queryParameters.Add("@timezoneOffsetInMins", getClassRoomParticipanRequest.timezoneOffsetInMins);
                queryParameters.Add("@totalUserCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                queryParameters.Add("@teamFilterIds", getClassRoomParticipanRequest.teamFilters != null ? JsonConvert.SerializeObject(getClassRoomParticipanRequest.teamFilters) : null);
                queryParameters.Add("@userStatus", getClassRoomParticipanRequest.userStatus);
                participantsList = sqlConnection.Query(batchUsersQuery, queryParameters, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();

                if (isUserNameEncoded)
                {
                    AppHelpers.DecodeEncryptedColumns<object>(participantsList, new List<string> { "UserName" });
                }
                if (!getClassRoomParticipanRequest.fetchAllUsers)
                {
                    Parallel.ForEach(participantsList, participant =>
                    {
                        participant["ProfilePic"] = ioHelper.getAbsoluteUrl((string)participant["ProfilePic"], false);
                    });
                }

                totalUserCount = queryParameters.Get<int>("@totalUserCount");
            }

            return new { userDetails = participantsList, totalUserCount = totalUserCount };
        }

        [HttpGet, Route("api/module/getFileAttachments")]
        public List<FileAttachment> getFileAttachments()
        {
            int contextId = int.TryParse(Request.GetQueryString("contextId"), out contextId) ? contextId : 0;
            int contextType = int.TryParse(Request.GetQueryString("contextType"), out contextType) ? contextType : 0;
            int learnerModuleId = int.TryParse(Request.GetQueryString("learnerModuleId"), out learnerModuleId) ? learnerModuleId : 0;

            var ioHelper = AppHelpers.getIoHelper();

            var forLearner = learnerModuleId != 0;

            var attachmentContextTypes = new List<int> { (int)ContextTypes.BATCH_ATTACHMENT, (int)ContextTypes.MODULE_ATTACHMENT };
            var attachments = (from fileAttachment in Db.File_Attachments
                               where (forLearner
                               && (
                               (fileAttachment.Attachment_Context_Id == learnerModuleId && fileAttachment.Attachment_Context_Type == (int)ContextTypes.MODULE_ATTACHMENT)
                               || (fileAttachment.Attachment_Context_Id == contextId && fileAttachment.Attachment_Context_Type == (int)ContextTypes.BATCH_ATTACHMENT)
                               ))
                               || (fileAttachment.Attachment_Context_Id == contextId
                               && fileAttachment.Attachment_Context_Type == contextType)
                               select new FileAttachment
                               {
                                   attachmentId = fileAttachment.Attachment_Id,
                                   fileUrl = fileAttachment.Orginal_File_Url,
                                   fileExtension = fileAttachment.File_Extn,
                                   attachmentContextId = fileAttachment.Attachment_Context_Id,
                                   attachmentContextType = fileAttachment.Attachment_Context_Type
                               }).ToList();
            attachments.ForEach(attachment =>
            {
                attachment.fileSize = ioHelper.getBlobSize(attachment.fileUrl);
                attachment.fileUrl = ioHelper.getAbsoluteUrl(attachment.fileUrl, false);
            });
            return attachments;
        }

        [HttpGet, Route("api/module/getClassRoomParticipantsList/{moduleId}")]
        public object getClassRoomParticipantsList(int moduleId)
        {
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            bool includeParticipants = bool.TryParse(Request.GetQueryString("includeParticipants"), out includeParticipants) ? includeParticipants : true;
            var batchIds = new List<int>();
            var ioHelper = AppHelpers.getIoHelper();
            var participantsList = new List<UserWithMetaData>();
            var usersList = new List<Dictionary<string, string>>();
            if (includeParticipants)
            {
                var users = (from mapping in Db.Classroom_Module_Users
                             join module in Db.Modules on mapping.Module_Id equals module.Module_ID
                             join user in Db.Users on mapping.User_Id equals user.User_Id
                             join skillMap in Db.Skill_Users_Mapping
                                     on new { userId = mapping.User_Id, skillId = module.Skill_ID }
                                     equals new { userId = skillMap.User_Id, skillId = skillMap.Skill_ID }
                             where mapping.Module_Id == moduleId &&
                             (batchId == 0 || mapping.batch_id == batchId) &&
                             mapping.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED
                             select new ClassRoomAudienceDetail
                             {
                                 moduleId = mapping.Module_Id,
                                 participantId = user.User_Id,
                                 batchId = (int)mapping.batch_id,
                                 emailId = user.Email,
                                 userProfileImage = user.Profile_Pic,
                                 participantName = user.Display_Name,
                                 userName = user.User_Name,
                                 enrolledDate = mapping.enrolledOn,
                                 FirstName = user.First_Name,
                                 LastName = user.Last_Name,
                                 ProfilePic = user.Profile_Pic,
                                 Email = user.Email,
                                 RoleName = skillMap.Skill_User_Role_Name,
                                 UserId = user.User_Id,
                                 UserName = user.User_Name,
                                 userProfileLinks = user.User_Profile_Links
                             }).ToList();
                if (batchId == 0)
                {
                    batchIds = users.Where(a => a.participantId == userId).Select(b => b.batchId).ToList();
                }

                users = users.DistinctBy(a => a.participantId).ToList();

                foreach (var user in users)
                {
                    user.ProfilePic = ioHelper.getAbsoluteUrl(user.ProfilePic, false);
                    var profileDocumentLink = "";
                    if (!string.IsNullOrEmpty(user.userProfileLinks))
                    {
                        var userProfileLink = new UserProfileUrlInfo(user.userProfileLinks);
                        profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
                    }
                    if ((batchId != 0 && user.batchId == batchId) || batchIds.Contains(user.batchId))
                    {
                        participantsList.Add(new UserWithMetaData
                        {
                            FirstName = user.FirstName,
                            LastName = user.LastName,
                            ProfilePic = user.ProfilePic,
                            Email = user.emailId,
                            RoleName = user.RoleName,
                            UserId = user.UserId,
                            UserName = user.userName,
                            consumableProfileLink = profileDocumentLink
                        });
                    }
                }
                usersList = DBEntityHelper.packageAsUserList(dbPointer, participantsList, Db);
            }

            var instructors = (from instructor in Db.Module_Batch_Instructors
                               where instructor.Module_Id.Equals(moduleId)
                               && (batchId == 0 || instructor.Batch_Id.Equals(batchId))
                               select new UserWithMetaData
                               {
                                   FirstName = instructor.Users.First_Name,
                                   LastName = instructor.Users.Last_Name,
                                   ProfilePic = instructor.Users.Profile_Pic,
                                   Email = instructor.Users.Email,
                                   UserId = instructor.Users.User_Id,
                                   UserName = instructor.Users.User_Name,
                                   userProfileLinks = instructor.Users.User_Profile_Links
                               }).ToList();
            foreach (var instructor in instructors)
            {
                var profileDocumentLink = "";
                if (!string.IsNullOrEmpty(instructor.userProfileLinks))
                {
                    var userProfileLink = new UserProfileUrlInfo(instructor.userProfileLinks);
                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
                }
                instructor.ProfilePic = ioHelper.getAbsoluteUrl(instructor.ProfilePic, false);
                instructor.consumableProfileLink = profileDocumentLink;
            }
            var moduleMeta = (from moduleData in Db.Modules
                              where moduleData.Module_ID == moduleId
                              select moduleData.Module_Metadata).FirstOrDefault();
            var instructorsList = DBEntityHelper.packageAsUserList(dbPointer, instructors, Db);
            var surveyUrl = "";
            if (!string.IsNullOrEmpty(moduleMeta) && batchId != 0)
            {
                var metaObject = JsonConvert.DeserializeObject<ModuleMetaData>(moduleMeta);
                if (!string.IsNullOrEmpty(metaObject.surveyId))
                {
                    var webhookParams = new WebhookParams
                    {
                        dbPointer = dbPointer,
                        entityId = moduleId,
                        shareEntityId = batchId,
                        contextType = (int)EvaluationContextTypes.MODULE,
                        userId = userId
                    };
                    string encryptedParams = CryptoHelper.Encrypt(webhookParams);
                    surveyUrl = string.Format("{0}{1}?token={2}", CustomConfigurationProvider.AppSettings("TypeFormWebUrl"), metaObject.surveyId, encryptedParams);
                }

            }

            return new
            {
                participants = usersList,
                instructors = instructorsList,
                surveyUrl
            };
        }

        public static string getMetaFieldName(List<OrganizationMetaFieldWithValuesSummary> metaDetails, int fieldId)
        {
            var meta = metaDetails.FirstOrDefault(m => m.fieldId == fieldId);
            return meta != null ? meta.fieldName.Replace(" ", "_") : "";
        }

        [HttpGet, Route("api/module/getModuleUserUdfs")]
        public async Task<List<ModuleActivityCompletion>> getModuleUserUdfs()
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            var moduleUsers = (from classroomUsers in Db.Classroom_Module_Users
                               where classroomUsers.Module_Id == moduleId
                               && (batchId == 0 || classroomUsers.batch_id == batchId)
                               select new ModuleActivityCompletion
                               {
                                   UserId = classroomUsers.User_Id
                               }).ToList();

            var userMetaData = await DBEntityHelper.getUDFOfUsers(moduleUsers.Select(a => a.UserId).ToList(), dbPointer, Db);
            var orgMetaData = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, false);
            moduleUsers.ForEach(moduleUser =>
            {
                moduleUser.userFields = orgMetaData.Select(field =>
                {
                    var currentUdfFields = userMetaData.Where(udfUser => udfUser.userId == moduleUser.UserId).FirstOrDefault();
                    var userField = currentUdfFields.userDefinedFields.Where(udf => udf.fieldId == field.fieldId).FirstOrDefault();
                    return new OrganizationMetaFieldBase
                    {
                        fieldId = field.fieldId,
                        fieldType = field.fieldType,
                        fieldName = field.fieldName,
                        fieldValue = userField == null ? null : userField.fieldValue
                    };
                }).ToList();
            });
            return moduleUsers;
        }

        [HttpGet, Route("api/module/getLearnerModuleCompletionReport")]
        public List<ModuleActivityCompletion> getLearnerModuleCompletionReport()
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            var audienceIds = new List<int>();

            string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
            var moduleEvaluationDetail = DBModuleEntityHelper.getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { moduleId }, batchId);
            var evaluationUserRunStatus = new List<EvaluationUserRunStatus>();
            if (moduleEvaluationDetail.Any())
            {
                evaluationUserRunStatus = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetEvaluationUserRunStatus), queries =>
                {
                    return _dapperHelper.QueryList<EvaluationUserRunStatus>(queries, new { evaluationId = moduleEvaluationDetail[0].evaluationId, evaluationRunIds = JsonConvert.SerializeObject(moduleEvaluationDetail.Select(a => a.evaluationRunId).ToList()) }, dbPointer);
                });
            }

            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var isRestrictedAdmin = currentUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var users = isRestrictedAdmin ? Db.getAdminRestrictedUsers(userId) : Db.Users.AsQueryable();

            if (batchId != 0)
            {
                audienceIds = (from moduleAudience in Db.Classroom_Module_Users
                               join user in users on moduleAudience.User_Id equals user.User_Id
                               where moduleAudience.Module_Id == moduleId &&
                               moduleAudience.batch_id == batchId
                               select moduleAudience.User_Id).ToList();
            }
            else
            {
                var moduleBatches = DBModuleEntityHelper.getModuleBatchesForUserByPermission(Db, new List<int> { moduleId }, userId);
                var batchIds = moduleBatches.Select(a => a.batchId).ToList();
                audienceIds = (from moduleAudience in Db.Classroom_Module_Users
                               join user in users on moduleAudience.User_Id equals user.User_Id
                               where moduleAudience.Module_Id == moduleId &&
                               batchIds.Contains((int)moduleAudience.batch_id)
                               select moduleAudience.User_Id).ToList();
            }

            var completionReports = (from moduleAudience in Db.Module_Audiences
                                     join moduleActivityMapping in Db.Module_Activities_Mapping
                                     on moduleAudience.Module_ID equals moduleActivityMapping.Module_ID
                                     into moduleMappingCollection
                                     from moduleMapping in moduleMappingCollection.DefaultIfEmpty()
                                     join learnercompletion in Db.Learner_Activity_Completion on
                                      moduleMapping.Activity_ID
                                     equals learnercompletion.Activity_Id into learnerCompletionCollection
                                     from learnerCompletionReport in learnerCompletionCollection.Where(a => a.User_Id == moduleAudience.User_Id).DefaultIfEmpty()
                                     where moduleAudience.Module_ID == moduleId && audienceIds.Contains(moduleAudience.User_Id)
                                     select new ModuleActivityCompletion
                                     {
                                         moduleId = moduleId,
                                         mappingType = moduleMapping != null ? moduleMapping.Mapping_Type : 0,
                                         isCompleted = (learnerCompletionReport != null) ? learnerCompletionReport.Is_Complete : false,
                                         totalCount = moduleAudience.Modules.Module_Activities_Mapping.Count(),
                                         participantId = moduleAudience.Users.User_Id,
                                         emailId = moduleAudience.Users.Email,
                                         participantName = moduleAudience.Users.Display_Name,
                                         metaInfo = moduleAudience.Audience_Metadata,
                                         participationLog = moduleAudience.Participation_Log,
                                         userName = moduleAudience.Users.User_Name,
                                         userStatus = moduleAudience.Users.User_Status
                                     }).ToList();

            if (completionReports != null && completionReports.Count > 0 && DBEntityHelper.isUserNameEncoded(dbPointer))
            {
                completionReports.Decode(obj => obj.userName);
            }

            var batchLevelCompletionRecords = new List<ModuleActivityCompletion>();
            foreach (var completionRecord in completionReports)
            {
                var audienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(completionRecord.metaInfo);
                var particpationLogs = JsonConvert.DeserializeObject<ClassRoomParticipationLog>(completionRecord.participationLog);
                var secondaryBatchIds = audienceMeta.additionalBatches.Select(a => a.batchId).ToList();
                if (batchId == 0)
                {
                    var currentBatchEvaluation = moduleEvaluationDetail.Where(a => a.evaluationRunEntityId == audienceMeta.batchId).FirstOrDefault();
                    ModuleActivityCompletion batchCompletion = new ModuleActivityCompletion();
                    batchCompletion = JsonConvert.DeserializeObject<ModuleActivityCompletion>(JsonConvert.SerializeObject(completionRecord));
                    batchCompletion.batchId = audienceMeta.batchId;
                    batchCompletion.metaInfo = JsonConvert.SerializeObject(JsonConvert.DeserializeObject<AudienceMetaInfo>(completionRecord.metaInfo));
                    batchCompletion.participationLog = JsonConvert.SerializeObject(JsonConvert.DeserializeObject<ParticipantLogRequest>(completionRecord.participationLog));
                    batchCompletion.isSurveyTaken = currentBatchEvaluation != null && evaluationUserRunStatus.Where(a => a.runId == currentBatchEvaluation.evaluationRunId && a.userId == completionRecord.UserId).Select(a => a.isCompleted).FirstOrDefault();
                    batchLevelCompletionRecords.Add(batchCompletion);

                    foreach (AudienceMetaInfo batch in audienceMeta.additionalBatches)
                    {
                        currentBatchEvaluation = moduleEvaluationDetail.Where(a => a.evaluationRunEntityId == batch.batchId).FirstOrDefault();
                        ModuleActivityCompletion secondaryBatchCompletion = new ModuleActivityCompletion();
                        secondaryBatchCompletion = JsonConvert.DeserializeObject<ModuleActivityCompletion>(JsonConvert.SerializeObject(completionRecord));
                        secondaryBatchCompletion.batchId = batch.batchId;
                        secondaryBatchCompletion.metaInfo = JsonConvert.SerializeObject(batch);
                        secondaryBatchCompletion.participationLog = JsonConvert.SerializeObject(particpationLogs.additionalParticipationLogs.Where(a => a.batchId == batch.batchId).Select(b => b).FirstOrDefault());
                        secondaryBatchCompletion.isSurveyTaken = currentBatchEvaluation != null && evaluationUserRunStatus.Where(a => a.runId == currentBatchEvaluation.evaluationRunId && a.userId == completionRecord.participantId).Select(a => a.isCompleted).FirstOrDefault();
                        batchLevelCompletionRecords.Add(secondaryBatchCompletion);
                    }

                }
                else if (audienceMeta.batchId == batchId)
                {
                    var currentBatchEvaluation = moduleEvaluationDetail.Where(a => a.evaluationRunEntityId == batchId).FirstOrDefault();
                    completionRecord.batchId = audienceMeta.batchId;
                    completionRecord.metaInfo = JsonConvert.SerializeObject(JsonConvert.DeserializeObject<AudienceMetaInfo>(completionRecord.metaInfo));
                    completionRecord.participationLog = JsonConvert.SerializeObject(JsonConvert.DeserializeObject<ParticipantLogRequest>(completionRecord.participationLog));
                    completionRecord.isSurveyTaken = currentBatchEvaluation != null &&
                        evaluationUserRunStatus.Where(a => a.runId == currentBatchEvaluation.evaluationRunId && a.userId == completionRecord.participantId).Select(a => a.isCompleted).FirstOrDefault();
                    batchLevelCompletionRecords.Add(completionRecord);
                }
                else if (secondaryBatchIds.Contains(batchId))
                {
                    var currentBatchEvaluation = moduleEvaluationDetail.Where(a => a.evaluationRunEntityId == batchId).FirstOrDefault();
                    completionRecord.batchId = batchId;
                    completionRecord.metaInfo = JsonConvert.SerializeObject(audienceMeta.additionalBatches.Where(a => a.batchId == batchId).Select(b => b).FirstOrDefault());
                    completionRecord.participationLog = JsonConvert.SerializeObject(particpationLogs.additionalParticipationLogs.Where(a => a.batchId == batchId).Select(b => b).FirstOrDefault());
                    completionRecord.isSurveyTaken = currentBatchEvaluation != null &&
                        evaluationUserRunStatus.Where(a => a.runId == currentBatchEvaluation.evaluationRunId && a.userId == completionRecord.participantId).Select(a => a.isCompleted).FirstOrDefault();
                    batchLevelCompletionRecords.Add(completionRecord);
                }
            }

            List<int> participantIds = batchLevelCompletionRecords.Select(a => a.participantId).Distinct().ToList();

            List<ModuleActivityCompletion> completionReport = new List<ModuleActivityCompletion>();
            foreach (int participantId in participantIds)
            {
                var preModuleCount = (from report in batchLevelCompletionRecords where report.participantId == participantId && report.mappingType == (int)ActivityMappingTypes.PRE_MODULE select report).ToList();
                var postModuleCount = (from report in batchLevelCompletionRecords where report.participantId == participantId && report.mappingType == (int)ActivityMappingTypes.POST_MODULE select report).ToList();
                var materialModuleCount = (from report in batchLevelCompletionRecords where report.participantId == participantId && report.mappingType == (int)ActivityMappingTypes.TRAINING_MATERIAL select report).ToList();
                var preModuleCompletionCount = preModuleCount.Where(a => a.isCompleted).Count();
                var postModuleCompletionCount = postModuleCount.Where(a => a.isCompleted).Count();
                var materialModuleCompletionCount = materialModuleCount.Where(a => a.isCompleted).Count();

                var participant = (from report in batchLevelCompletionRecords
                                   where report.participantId == participantId
                                   select new ModuleActivityCompletion
                                   {
                                       moduleId = moduleId,
                                       mappingType = report.mappingType,
                                       isCompleted = report.isCompleted,
                                       totalCount = report.totalCount,
                                       participantId = report.participantId,
                                       emailId = report.emailId,
                                       participantName = report.participantName,
                                       metaInfo = report.metaInfo,
                                       isSurveyTaken = report.isSurveyTaken,
                                       participationLog = report.participationLog,
                                       userName = report.userName,
                                       preModuleCompletionCount = preModuleCompletionCount,
                                       postModuleCompletionCount = postModuleCompletionCount,
                                       materialCompletionCount = materialModuleCompletionCount,
                                       batchId = report.batchId,
                                       userStatus = report.userStatus
                                   }).ToList();
                completionReport.AddRange(participant);
            }
            List<BatchCompletionWithBuzzPost> buzzPosts = new List<BatchCompletionWithBuzzPost>();

            List<ModuleActivityCompletion> uniqCompletionReport = completionReport.DistinctBy(a => new { a.participantId, a.batchId }).OrderBy(a => a.batchId).ToList();
            List<int> batchIdsParam = uniqCompletionReport.Select(r => r.batchId).ToList();
            List<int> participantsIdsParam = uniqCompletionReport.Select(r => r.participantId).ToList();

            buzzPosts = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetBuzzPostsForBatchParticipants), queries =>
            {
                return _dapperHelper.QueryList<BatchCompletionWithBuzzPost>(queries, new { participantIds = JsonConvert.SerializeObject(participantsIdsParam), batchIds = JsonConvert.SerializeObject(batchIdsParam) }, dbPointer);
            });
            foreach (ModuleActivityCompletion completionRecord in uniqCompletionReport)
            {
                var curBuzzPost = buzzPosts.Find(p => p.batchId == completionRecord.batchId && p.participantId == completionRecord.participantId);
                if (curBuzzPost != null)
                {
                    completionRecord.buzzPostId = curBuzzPost.buzzPostId;
                }
            }

            return uniqCompletionReport;
        }

        [HttpPost, Route("api/module/addUsersToBatch")]
        public async Task<dynamic> addUsersToBatch(ModuleBatchRequest moduleBatchRequest)
        {
            if (!AccessHelper.canSkillmasterAccessModule(moduleBatchRequest.moduleId))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "User is not allowed to add users to the batch");
            }
            var loggedInUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var isSuperAdmin = loggedInUser.doesUserhasAdminRights() && !DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var customValidationErrorObject = DBEntityHelper.checkCustomValidations(Db, dbPointer, isSuperAdmin, moduleBatchRequest);
            if (customValidationErrorObject != null && customValidationErrorObject.bannedUserIds.Any())
            {
                return new { isCustomValidationFailed = true, customValidationErrorObject };
            }
            bool checkOverlaps = false;
            bool.TryParse(Request.GetQueryString("checkOverlaps"), out checkOverlaps);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
            if (checkOverlaps && (moduleBatchRequest.batchStartDate.HasValue && moduleBatchRequest.batchEndDate.HasValue))
            {
                var overlappingBatches = await DBEntityHelper.getBatchOverlaps(dbPointer, moduleBatchRequest);
                if (overlappingBatches.Any())
                {
                    return overlappingBatches;
                }
            }
            var dbBatchDetail = (from batch in Db.Module_Batches
                                 where batch.Batch_Id == moduleBatchRequest.batchId
                                 select new
                                 {
                                     batch,
                                     batch.Modules.Skill_ID
                                 }).FirstOrDefault();
            return await DBModuleEntityHelper.addParticipantsToClassroomModule(moduleBatchRequest, dbBatchDetail.batch, dbBatchDetail.Skill_ID, currUser, timeZoneKey, Db, dbPointer, accessTokenString, getGraphAccessToken());
        }

        [HttpGet, Route("api/module/getTypeForm/{surveyId}")]
        public string getTypeForm(string surveyId)
        {
            return DBEntityHelper.getTypeForm(surveyId);
        }

        [HttpPost, Route("api/module/removeClassroomModuleAudiences")]
        public async Task<dynamic> removeClassroomModuleAudiences(ClassRoomModuleAudience classRoomModuleAudience)
        {
            var confirmedAudiences = new List<Module_Audiences>();
            var presentAudienceIds = new List<int>();
            var audienceIds = classRoomModuleAudience.classRoomAudiences.Select(a => a.UserId).ToList();
            bool canUpdatePoint = true;

            presentAudienceIds = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUsersPresentInBatch), queries =>
            {
                return _dapperHelper.QueryList<int>(queries, new
                {
                    batchId = classRoomModuleAudience.batchId,
                    moduleId = classRoomModuleAudience.moduleId,
                    userIds = JsonConvert.SerializeObject(audienceIds)
                }, dbPointer);
            });

            audienceIds = audienceIds.Except(presentAudienceIds).ToList();

            var queryInput = new
            {
                batchId = classRoomModuleAudience.batchId,
                moduleId = classRoomModuleAudience.moduleId,
                userIds = JsonConvert.SerializeObject(audienceIds)
            };

            var audiences = (from moduleAudience in Db.Module_Audiences
                             where moduleAudience.Module_ID == classRoomModuleAudience.moduleId
                             && audienceIds.Contains(moduleAudience.User_Id)
                             select new
                             {
                                 audience = moduleAudience,
                                 moduleDescription = moduleAudience.Modules.Module_Description,
                                 moduleImageUrl = moduleAudience.Modules.Module_Image_URL,
                                 skillImageUrl = moduleAudience.Modules.Skills.Skill_Image_URL,
                                 moduleMetaData = moduleAudience.Modules.Module_Metadata,
                                 moduleName = moduleAudience.Modules.Module_Name,
                                 skillName = moduleAudience.Modules.Skills.Skill_Name,
                                 user = moduleAudience.Users
                             }).ToList();

            _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.RemoveUsersFromModuleNominationInvitees), queries =>
            {
                return _dapperHelper.Execute(queries, queryInput, dbPointer);
            });

            var audienceRecord = audiences.FirstOrDefault();
            var surveyDetails = DBEntityHelper.getSurveyDetailsOfModule(dbPointer, classRoomModuleAudience.moduleId, audienceIds, accessTokenString, classRoomModuleAudience.batchId);
            List<int> usersToUpdateTimeSpent = new List<int>();
            List<int> usersToRemoveFromModule = new List<int>();
            if (audiences.Any())
            {
                var isSurveySubmissionImportant = DBEntityHelper.isCompletionOnlyOnSurveySubmission(Db);

                var allBatchesList = (from batchRow in Db.Module_Batches
                                      where batchRow.Module_Id == classRoomModuleAudience.moduleId
                                      select new
                                      {
                                          batch = batchRow,
                                          sessions = batchRow.Batch_Sessions.ToList()
                                      }).ToList();

                var batchRecord = allBatchesList.FirstOrDefault(batches => batches.batch.Batch_Id == classRoomModuleAudience.batchId);
                var moduleName = DBEntityHelper.getModuleName(classRoomModuleAudience.moduleId, dbPointer);
                if (batchRecord != null)
                {
                    var needToSave = false;
                    bool isAttendanceImportant = DBEntityHelper.isSessionAttendancesAreImportant(Db);
                    foreach (var audience in audiences)
                    {
                        var currAudience = audience.audience;
                        var currentAudienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(currAudience.Audience_Metadata);
                        var currentParticipantionLog = JsonConvert.DeserializeObject<ClassRoomParticipationLog>(currAudience.Participation_Log);
                        if (currentAudienceMeta.additionalBatches.Count() > 0)
                        {
                            needToSave = true;
                            if (currentAudienceMeta.batchId == classRoomModuleAudience.batchId)
                            {
                                currentAudienceMeta.removeUserFromBatch();
                                currAudience.Audience_Metadata = JsonConvert.SerializeObject(currentAudienceMeta);

                                currentParticipantionLog.removeUserBatchParticipationLog();
                                currAudience.Participation_Log = JsonConvert.SerializeObject(currentParticipantionLog);

                                bool isPresentAndSurveySubmitted = DBEntityHelper.checkAttendencStatus(Db, currentParticipantionLog, isAttendanceImportant);
                                var currentBatchDetails = allBatchesList.Find(batches => batches.batch.Batch_Id == currentAudienceMeta.batchId)?.batch;
                                if (isSurveySubmissionImportant && surveyDetails.isSurveyAvailable && isPresentAndSurveySubmitted)
                                {
                                    isPresentAndSurveySubmitted = surveyDetails.userSubmissionStatus.Where(a => a.userId == currAudience.User_Id && a.runEntityId == currentAudienceMeta.batchId).Any();
                                }
                                if (isPresentAndSurveySubmitted)
                                {
                                    currAudience.Is_Complete = true;
                                    currAudience.Completion_Percentage = 100;
                                    currAudience.Started_On = currentBatchDetails?.Batch_Start_Date;
                                    currAudience.Completed_On = currentBatchDetails?.Batch_End_Date;
                                    usersToUpdateTimeSpent.Add(currAudience.User_Id);

                                }
                                else
                                {
                                    currAudience.Is_Complete = false;
                                    currAudience.Completed_On = null;
                                    currAudience.Completion_Percentage = 0;
                                    currAudience.Cumulative_Time_Spent = 0;
                                    currAudience.Started_On = null;
                                }
                            }
                            else
                            {
                                currentAudienceMeta.additionalBatches = currentAudienceMeta.additionalBatches.Where(a => a.batchId != classRoomModuleAudience.batchId).ToList();
                                currAudience.Audience_Metadata = JsonConvert.SerializeObject(currentAudienceMeta);

                                currentParticipantionLog.additionalParticipationLogs = currentParticipantionLog.additionalParticipationLogs.Where(b => b.batchId != classRoomModuleAudience.batchId).ToList();
                                currAudience.Participation_Log = JsonConvert.SerializeObject(currentParticipantionLog);
                            }
                        }
                        else
                        {
                            using (var dbCon = new Skilltron_ClientConnection(dbPointer))
                            {
                                var moduleAudience = await DBModuleEntityHelper.removeModuleUsageForUser(dbCon, currAudience.Module_ID, currAudience.User_Id, dbPointer, accessTokenString);
                                dbCon.SaveChanges();
                            }
                            usersToRemoveFromModule.Add(currAudience.User_Id);
                        }
                    }
                    if (needToSave)
                    {
                        Db.SaveChanges();
                    }
                    DBEntityHelper.LogBatchUnenrollmentAudit(Db, dbPointer, classRoomModuleAudience.batchId, batchRecord.batch.Batch_Name, moduleName, audienceIds, userId);
                }

                if (usersToRemoveFromModule.Any())
                {
                    _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.RemoveUsersFromModuleAudience), queries =>
                    {
                        return _dapperHelper.Execute(queries, queryInput, dbPointer);
                    });
                    //Add audit log for module unenrollment
                    var auditlogEvent = AuditLogEvents.MODULEUNENROLLMENT;
                    var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
                    var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                    var uniqueIdentifier = Guid.NewGuid();
                    var auditRequest = new
                    {
                        auditEvent = auditlogEvent.ToString(),
                        auditLogInfo = new
                        {
                            moduleId = classRoomModuleAudience.moduleId,
                            actionDetail = $"{audienceIds.Count} {(audienceIds.Count > 1 ? "users" : "user")} unenrolled from {terminology.module} - {moduleName}",
                            moduleName = Regex.Replace(moduleName.ToLower(), @"\s", "")
                        },
                        performedBy = userId,
                        performedByName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : ""),
                        performedOn = DateTime.UtcNow,
                        dbPointer,
                        uniqueIdentifier
                    };
                    AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                    List<List<int>> learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(audienceIds, 1000);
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
                    }
                    DBEntityHelper.AddModuleUnEnrollmentLogAsync(Db, dbPointer, queryInput.moduleId, audienceIds, userId, (int)UnEnrollmentContexts.TRAINER_UNENROLL);
                }

                var ioHelper = AppHelpers.getIoHelper();

                var imageUrl = !string.IsNullOrEmpty(audienceRecord.moduleImageUrl) ? ioHelper.getAbsoluteUrl(audienceRecord.moduleImageUrl, false) :
                    ioHelper.getAbsoluteUrl(audienceRecord.skillImageUrl, false);
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                var context = HttpContext.Current;
                TaskWithContext.Run(async () =>
                {
                    try
                    {
                        CallContext.HostContext = context;
                        var preReads = DBModuleEntityHelper.getIltActivitiesUnderSection(dbPointer, classRoomModuleAudience.moduleId, (int)ActivityMappingTypes.PRE_MODULE);
                        if (batchRecord != null && (batchRecord.batch.Batch_Status == (int)ModuleStates.PUBLISHED || batchRecord.batch.Batch_Status == (int)ModuleStates.COMPLETED))
                        {
                            var batchSessions = new List<ILTBatchSessionRecord>();
                            var sessionJoinDetails = new List<ILTLiveSessionUserDetail>();
                            if (batchRecord.sessions.Any())
                            {
                                sessionJoinDetails = DBModuleEntityHelper.getIltUserJoinDetails(dbPointer, batchRecord.batch.Module_Id, batchRecord.batch.Batch_Id);

                                batchRecord.sessions.ForEach(a =>
                                {
                                    var additionalNote = "";
                                    if (!string.IsNullOrEmpty(a.Session_metadata))
                                    {
                                        var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.Session_metadata);
                                        additionalNote = metaObject.additionalNote;
                                    }
                                    DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_Start_Date, DateTimeKind.Utc), timeZoneKey);
                                    DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_End_Date, DateTimeKind.Utc), timeZoneKey);

                                    batchSessions.Add(new ILTBatchSessionRecord
                                    {
                                        sessionName = a.Session_Name,
                                        sessionId = a.Module_SessionRecord_Id,
                                        sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                                        sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                                        additionalNote = additionalNote
                                    });
                                });
                            }

                            var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(audienceRecord.moduleMetaData);
                            var authorEmail = DBModuleEntityHelper.getBatchAuthorEmails(dbPointer, new List<int> { classRoomModuleAudience.batchId });
                            var organizerEmail = DBEntityHelper.getOrganizationFromEmail(dbPointer);
                            if (authorEmail.Any())
                            {
                                organizerEmail = authorEmail.FirstOrDefault().emailId;
                            }
                            var deletionNofications = new List<ClassroomEmailNotifications>();
                            var optimizeEmailsForOutlook = DBEntityHelper.isEmailOptimizationForOutLookRequired(dbPointer);
                            var isSessionLevelInvite = batchRecord.sessions.Any() && optimizeEmailsForOutlook;

                            var moduleBatchRequest = new ModuleBatchRequest
                            {
                                batchId = classRoomModuleAudience.batchId,
                                moduleId = classRoomModuleAudience.moduleId,
                                batchStartDate = batchRecord.batch.Batch_Start_Date,
                                batchEndDate = batchRecord.batch.Batch_End_Date,
                                batchMetaData = batchRecord.batch.Batch_MetaData,
                                batchName = batchRecord.batch.Batch_Name,
                                iltBatchSessions = batchRecord.sessions.Select(a =>
                                new ILTBatchSession
                                {
                                    moduleSessionRecordId = a.Module_SessionRecord_Id,
                                    sessionName = a.Session_Name,
                                    sessionStartDate = a.Session_Start_Date,
                                    sessionEndDate = a.Session_End_Date
                                }).ToList()
                            };

                            foreach (var audience in audiences)
                            {
                                var existingMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(audience.audience.Audience_Metadata);
                                var isConfirmed = existingMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED;
                                var userDetail = new User
                                {
                                    UserId = audience.audience.User_Id,
                                    Email = audience.user.Email,
                                    LastName = audience.user.Last_Name,
                                    FirstName = audience.user.First_Name
                                };
                                if (isSessionLevelInvite)
                                {
                                    batchSessions.ForEach(batchSession =>
                                    {
                                        var batchRequestCopy = JsonConvert.DeserializeObject<ModuleBatchRequest>(JsonConvert.SerializeObject(moduleBatchRequest));
                                        var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                                        var batchRequestSession = new ModuleBatchRequest
                                        {
                                            batchMetaData = batchRequestCopy.batchMetaData,
                                            batchId = batchRequestCopy.batchId,
                                            moduleId = batchRequestCopy.moduleId,
                                            batchStartDate = currentSession?.sessionStartDate,
                                            batchEndDate = currentSession?.sessionEndDate,
                                            batchName = batchRequestCopy?.batchName,
                                            iltBatchSessions = new List<ILTBatchSession> { currentSession }
                                        };
                                        var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                                        var emailNotification = DBModuleEntityHelper.getEmailNotificationsForLearner(
                                            userDetail,
                                            isConfirmed,
                                            batchSession.sessionName,
                                            audience.moduleDescription,
                                            imageUrl,
                                            String.Empty,
                                            audience.skillName,
                                            batchRequestSession,
                                            new List<ILTBatchSessionRecord> { batchSession },
                                            sessionJoinDetails,
                                            sessionJoinDetail?.joinUrl,
                                            null,
                                            timeZoneKey,
                                            organizerEmail,
                                            dbPointer,
                                            false,
                                            null,
                                            preReads,
                                            "CANCEL"
                                        );
                                        deletionNofications.AddRange(emailNotification);
                                    });
                                }
                                else
                                {
                                    deletionNofications.AddRange(DBModuleEntityHelper.getEmailNotificationsForLearner(
                                        userDetail,
                                        isConfirmed,
                                        audience.moduleName,
                                        audience.moduleDescription,
                                        imageUrl,
                                        String.Empty,
                                        audience.skillName,
                                        moduleBatchRequest,
                                        batchSessions,
                                        sessionJoinDetails,
                                        string.Empty,
                                        null,
                                        timeZoneKey,
                                        organizerEmail,
                                        dbPointer,
                                        false,
                                        null,
                                        preReads,
                                        "CANCEL"
                                    ));
                                }

                                var meta = JsonConvert.DeserializeObject<AudienceMetaInfo>(audience.audience.Audience_Metadata);
                                if (batchRecord.batch.Batch_Status == (int)ModuleStates.PUBLISHED && meta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED)
                                {
                                    confirmedAudiences.Add(audience.audience);
                                }
                            }
                            if (deletionNofications.Any())
                            {
                                await DBModuleEntityHelper.sendClassroomNotifications(deletionNofications, (int)EmailTemplateTypes.CLASSROOM_LEARNER_REMOVED_NOTIFICATION, dbPointer);
                            }

                        }

                        using (var DbSkilltronClientConnection = new Skilltron_ClientConnection(dbPointer))
                        {
                            var batchSessionIds = (from batchSession in DbSkilltronClientConnection.Batch_Sessions
                                                   where batchSession.Batch_id == classRoomModuleAudience.batchId
                                                   select batchSession.Module_SessionRecord_Id).ToList();

                            if (batchSessionIds.Any())
                            {
                                LiveSessionEntityHelper.DeleteLiveSessionModuleAudiences(DbSkilltronClientConnection,
                                                                                     dbPointer,
                                                                                     accessTokenString,
                                                                                     audiences.Select(a => new MinimalisticUser { Email = a.user.Email, UserId = a.user.User_Id }).ToList(),
                                                                                     batchSessionIds,
                                                                                     getGraphAccessToken());

                                if (AppHelpers.isHybridClassroomEnabled(DbSkilltronClientConnection))
                                    await LiveSessionEntityHelper.DeleteLiveSessionToEntityModuleAudience(dbPointer, userId, batchSessionIds, audiences.Select(x => x.user.User_Id).ToList());
                            }
                        }

                        TaskWithContext.Run(async () =>
                        {
                            IOCContainer
                            .getAll<IModuleEvents>()
                            .ToList()
                            .ForEach(s => s.onModuleUpdate(dbPointer, classRoomModuleAudience.moduleId));
                            var subscribers = IOCContainer.getAll<IApplicationEvents>();
                            foreach (var s in subscribers)
                            {
                                foreach (var audience in audiences)
                                {
                                    if (audience.audience.Is_Complete)
                                    {
                                        try
                                        {
                                            await s.onClassroomModuleCompleted(new MinimalisticUser
                                            {
                                                UserId = audience.audience.User_Id,
                                                dbPointer = dbPointer
                                            }, classRoomModuleAudience.moduleId);
                                        }
                                        catch (Exception ex)
                                        {
                                            LogHelper.logError("removeClassroomModuleAudiences: Certificate Event Calling failed", ex, new
                                            {
                                                userId = audience.audience.User_Id,
                                                moduleId = classRoomModuleAudience.moduleId
                                            }, dbPointer);
                                        }
                                    }
                                }
                            }

                            DBModuleEntityHelper.checkAudienceBatchAndSetTimeSpent(classRoomModuleAudience.moduleId, usersToUpdateTimeSpent, dbPointer);

                            List<int> moduleNotificationTypes = new List<int> {
                    (int)NotificationEventTypes.CLASSROOM_INVITED,
                    (int)NotificationEventTypes.CLASSROOM_BATCH_COMPLETED,
                    (int)NotificationEventTypes.CLASSROOM_LEARNER_BATCH_DETAIL_CHANGED,
                    (int)NotificationEventTypes.CLASSROOM_ENROLLMENT_CHANGED,
                    (int)NotificationEventTypes.CLASSROOM_LEARNER_BATCH_DELETED,
                    (int)NotificationEventTypes.CLASSROOM_BATCH_SPACE_AVAILABLE,
                    (int)NotificationEventTypes.CLASSROOM_PUBLISHED_IN_SKILL,
                    (int)NotificationEventTypes.CLASSROOM_NOMINATION_PUBLISHED
                            };

                            foreach (var userId in audienceIds)
                            {
                                foreach (var eventType in moduleNotificationTypes)
                                {
                                    await NotificationService.RemoveNotification(dbPointer, userId, classRoomModuleAudience.moduleId, eventType, accessTokenString);
                                }
                            }
                        });
                        LogHelper.logInfo($"Moving waiting list users to confirm list", new
                        {
                            confirmedAudiences = JsonConvert.SerializeObject(confirmedAudiences)
                        }, dbPointer);
                        try
                        {
                            if (confirmedAudiences.Count() > 0)
                            {
                                var batchMetaData = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchRecord.batch.Batch_MetaData);
                                if (batchRecord != null && batchRecord.batch.Batch_Start_Date > DateTime.UtcNow)  // restricting for batch start date has passed
                                {
                                    if (batchMetaData.autoConfirmWaitlist)
                                    {
                                        await DBEntityHelper.moveWaitListedUsersToConfirmed(dbPointer, userId, classRoomModuleAudience.moduleId, confirmedAudiences.Count, classRoomModuleAudience.batchId, accessTokenString);
                                    }
                                    else
                                    {
                                        await DBModuleEntityHelper.notifySpaceToAllWaitingParticipants(dbPointer, classRoomModuleAudience.moduleId, new List<int> { classRoomModuleAudience.batchId }, accessTokenString);
                                    }
                                }
                            }
                        }
                        catch (Exception ex)
                        {
                            LogHelper.logError($"Error on moving waiting list user to confirm.", ex,
                           new { data = batchRecord.batch.Batch_MetaData ?? "", confirmedAudiences = JsonConvert.SerializeObject(confirmedAudiences) }, dbPointer);
                           throw;
                        }
                    }catch(Exception ex)
                    {
                        LogHelper.logError($"Error on moving waiting list user to confirm.", ex,
                                                   new { classRoomModuleAudience = JsonConvert.SerializeObject(classRoomModuleAudience) }, dbPointer);
                        throw;
                    }
                });

            }
            await DBEntityHelper.updateModuleChangeInJourneyInSeparateThread(classRoomModuleAudience.moduleId, canUpdatePoint, dbPointer);
            if (presentAudienceIds.Any())
            {
                var presentUserDetails = (from user in Db.Users
                                          where presentAudienceIds.Contains(user.User_Id)
                                          select new
                                          {
                                              UserId = user.User_Id,
                                              userFullName = user.Display_Name,
                                              UserName = user.User_Name
                                          }).ToList();
                return presentUserDetails;
            }
            return true;
        }

        [HttpPost, Route("api/module/updateClassroomAudienceMode")]
        public bool updateClassroomAudienceMode(ClassRoomModuleAudience moduleAudience)
        {
            var audiences = (from audience in Db.Module_Audiences.Where(a => a.Module_ID == moduleAudience.moduleId) select audience).ToList();

            foreach (var classRoomAudience in moduleAudience.classRoomAudiences)
            {
                var audienceToUpdate = audiences.Where(a => a.User_Id == classRoomAudience.participantId).FirstOrDefault();
                audienceToUpdate.Audience_Metadata = classRoomAudience.metaInfo;
            }
            Db.SaveChanges();
            return true;
        }

        /// <summary>
        /// Endpoint to update Classroom Attendance
        /// </summary>
        /// <param name="moduleAudience"></param>
        /// <returns></returns>
        [HttpPost, Route("api/module/updateAudienceAttendance")]
        public async Task<bool> UpdateAudienceAttendance(ClassRoomModuleAudience moduleAudience)
        {
            await DBModuleEntityHelper.UpdateClassroomAttendance(moduleAudience, userId, dbPointer, accessTokenString);
          
            if (moduleAudience.isUnmarkedUserCountCheck)
            {
                var isUnmarkedUserPresent = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.isUnmarkedUsersAvailable), queries =>
                {
                    return _dapperHelper.Query<bool>(queries, new
                    {
                        sessionId = moduleAudience.sessionId,
                        batchId = moduleAudience.batchId,
                        moduleId = moduleAudience.moduleId
                    }, dbPointer);
                });
                return isUnmarkedUserPresent;
            }
            return true;
        }

        /// <summary>
        /// Endpoint to update Classroom Attendance by QR scan
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="batchId"></param>
        /// <param name="scanDetails"></param>
        /// <param name="checkLocation"></param>
        /// <returns></returns>
        [HttpPost, Route("api/classrooms/{moduleId:int}/batches/{batchId:int}/attendance")]
        public dynamic UpdateAudienceAttendanceByQr(int moduleId, int batchId, QrScanDetails scanDetails, bool checkLocation = false)
        {
            return DBModuleEntityHelper.UpdateClassroomAttendanceByQrScan(moduleId, batchId, scanDetails, checkLocation, userId, dbPointer, accessTokenString);
        }

        [HttpPost, Route("api/module/selfChangeBatch")]
        public async Task<dynamic> selfChangeBatch(SelfChangeBatchRequest selfChangeBatch)
        {
            bool checkOverlaps = false;
            bool.TryParse(Request.GetQueryString("checkOverlaps"), out checkOverlaps);
            if (checkOverlaps)
            {
                var batchRecord = (from batch in Db.Module_Batches
                                   where batch.Batch_Id == selfChangeBatch.batchId
                                   select new
                                   {
                                       batch.Batch_Start_Date,
                                       batch.Batch_MetaData,
                                       batch.Batch_End_Date
                                   }).FirstOrDefault();
                var overlappingRecords = await DBEntityHelper.getBatchOverlaps(dbPointer, new ModuleBatchRequest
                {
                    batchId = selfChangeBatch.batchId,
                    moduleId = selfChangeBatch.moduleId,
                    batchStartDate = batchRecord.Batch_Start_Date,
                    batchEndDate = batchRecord.Batch_End_Date,
                    batchMetaData = batchRecord.Batch_MetaData,
                    batchParticipants = new List<ClassRoomAudienceDetail> {
                        new ClassRoomAudienceDetail {
                            UserId = userId
                        }
                    }
                }, true);
                if (overlappingRecords.Any())
                {
                    return overlappingRecords.FirstOrDefault(); // We going to display only one batch name in the alert
                }
            }
            var audienceRecord = (from audience in Db.Module_Audiences
                                  where audience.Module_ID == selfChangeBatch.moduleId
                                  && audience.User_Id == userId
                                  select new
                                  {
                                      audience,
                                      user = audience.Users,
                                      module = audience.Modules,
                                      skillImage = audience.Modules.Skills.Skill_Image_URL,
                                      skillName = audience.Modules.Skills.Skill_Name
                                  }).FirstOrDefault();
            var result = false;
            var messageCode = 0;
            if (audienceRecord != null && !string.IsNullOrEmpty(audienceRecord.audience.Audience_Metadata))
            {
                var audienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(audienceRecord.audience.Audience_Metadata);
                var tempMeta = new ClassroomAudienceMeta();
                var existingBatchMeta = (from batch in Db.Module_Batches
                                         where batch.Batch_Id == audienceMeta.batchId
                                         select batch.Batch_MetaData).FirstOrDefault();
                var batchToEnroll = (from batch in Db.Module_Batches
                                     where batch.Batch_Id == selfChangeBatch.batchId
                                     select new { batch, sessions = batch.Batch_Sessions }).FirstOrDefault();
                var batchParticipantsOfNewBatch = (from moduleAudience in Db.Classroom_Module_Users
                                                   where moduleAudience.Module_Id == selfChangeBatch.moduleId
                                                   && moduleAudience.batch_id == selfChangeBatch.batchId
                                                   select moduleAudience).ToList();
                var batchMeta = (!string.IsNullOrEmpty(batchToEnroll.batch.Batch_MetaData)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(batchToEnroll.batch.Batch_MetaData) : new ClassRoomMetaData();
                tempMeta.batchId = selfChangeBatch.batchId;
                var statusObject = batchMeta.setParticipantMode(batchParticipantsOfNewBatch, tempMeta);
                if (statusObject != null)
                {
                    return statusObject;
                }
                if (audienceMeta.batchId == selfChangeBatch.currentBatchId)
                {
                    var existingBatchMetaObject = JsonConvert.DeserializeObject<ClassRoomMetaData>(existingBatchMeta);
                    if (existingBatchMetaObject.autoConfirmWaitlist && audienceMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED)
                    {
                        await DBEntityHelper.moveWaitListedUsersToConfirmed(dbPointer, userId, selfChangeBatch.moduleId, 1, audienceMeta.batchId, accessTokenString);
                    }
                    audienceMeta.batchId = tempMeta.batchId;
                    audienceMeta.participantMode = tempMeta.participantMode;
                }
                else if (audienceMeta.additionalBatches.Any())
                {
                    var batchToChange = audienceMeta.additionalBatches.Where(a => a.batchId == selfChangeBatch.currentBatchId).FirstOrDefault();
                    if (batchToChange != null)
                    {
                        batchToChange.batchId = tempMeta.batchId;
                        batchToChange.participantMode = tempMeta.participantMode;
                    }
                }
                audienceRecord.audience.Audience_Metadata = JsonConvert.SerializeObject(audienceMeta);
                var participationLog = !string.IsNullOrEmpty(audienceRecord.audience.Participation_Log) ? JsonConvert.DeserializeObject<ClassRoomParticipationLog>(audienceRecord.audience.Participation_Log) : new ClassRoomParticipationLog { batchId = tempMeta.batchId };
                if (participationLog.batchId != selfChangeBatch.currentBatchId)
                {
                    var logToChange = participationLog.additionalParticipationLogs.Where(a => a.batchId == selfChangeBatch.currentBatchId).FirstOrDefault();
                    if (logToChange != null)
                    {
                        logToChange.batchId = tempMeta.batchId;
                        logToChange.attendance = (int)Attendance.UNMARKED;
                        logToChange.sessionParticipationLog = new List<ParticipantSessionLog>();
                        logToChange.isByQrCode = false;
                        logToChange.scannedOn = null;
                        logToChange.comments = null;
                    }
                }
                else
                {
                    participationLog.batchId = tempMeta.batchId;
                    participationLog.attendance = (int)Attendance.UNMARKED;
                    participationLog.sessionParticipationLog = new List<ParticipantSessionLog>();
                    participationLog.scannedOn = null;
                    participationLog.isByQrCode = false;
                    participationLog.comments = null;
                }
                audienceRecord.audience.Participation_Log = JsonConvert.SerializeObject(participationLog);
                audienceRecord.audience.Updated_On = DateTime.UtcNow;
                Db.SaveChanges();

                TaskWithContext.Run(async () =>
                {
                    using (var Db = new Skilltron_ClientConnection(dbPointer))
                    {
                        var sessionJoinDetails = new List<ILTLiveSessionUserDetail>();
                        if (batchToEnroll.sessions.Any())
                        {
                            sessionJoinDetails = DBModuleEntityHelper.getIltUserJoinDetails(dbPointer, selfChangeBatch.moduleId, tempMeta.batchId);
                        }
                        var optimizeEmailsForOutlook = DBEntityHelper.isEmailOptimizationForOutLookRequired(dbPointer);
                        var batchesAttachments = DBEntityHelper.getILTModuleAndBatchAttachments(selfChangeBatch.moduleId, new List<int> { tempMeta.batchId }, dbPointer).Select(a => a.Orginal_File_Url).ToList();
                        var authorEmail = DBModuleEntityHelper.getBatchAuthorEmails(dbPointer, new List<int> { tempMeta.batchId });
                        var organizerEmail = "";
                        if (authorEmail.Any())
                        {
                            organizerEmail = authorEmail.FirstOrDefault().emailId;
                        }
                        else
                        {
                            organizerEmail = DBEntityHelper.getOrganizationFromEmail(dbPointer);
                        }
                        var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                        var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                        var ioHelper = AppHelpers.getIoHelper();
                        var imageUrl = (!string.IsNullOrEmpty(audienceRecord.module.Module_Image_URL)) ? ioHelper.getAbsoluteUrl(audienceRecord.module.Module_Image_URL, false) :
                            ioHelper.getAbsoluteUrl(audienceRecord.skillImage, false);
                        var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
                        var preReads = DBModuleEntityHelper.getIltActivitiesUnderSection(dbPointer, selfChangeBatch.moduleId, (int)ActivityMappingTypes.PRE_MODULE);
                        var userDetail = new User
                        {
                            UserId = userId,
                            Email = audienceRecord.user.Email,
                            LastName = audienceRecord.user.Last_Name,
                            FirstName = audienceRecord.user.First_Name
                        };

                        var batchSessions = new List<ILTBatchSessionRecord>();
                        batchToEnroll.sessions.ToList().ForEach(a =>
                        {
                            var additionalNote = "";
                            if (!string.IsNullOrEmpty(a.Session_metadata))
                            {
                                var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.Session_metadata);
                                additionalNote = metaObject.additionalNote;
                            }
                            DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_Start_Date, DateTimeKind.Utc), timeZoneKey);
                            DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_End_Date, DateTimeKind.Utc), timeZoneKey);

                            batchSessions.ToList().Add(new ILTBatchSessionRecord
                            {
                                sessionName = a.Session_Name,
                                sessionId = a.Module_SessionRecord_Id,
                                sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                                sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                                additionalNote = additionalNote
                            });
                        });
                        var isSessionLevelInvite = batchSessions.Any() && optimizeEmailsForOutlook;
                        var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(selfChangeBatch.moduleId, dbPointer);
                        var batchRequestCopy = new ModuleBatchRequest
                        {
                            iltBatchSessions = batchToEnroll.sessions.Select(a =>
                            new ILTBatchSession
                            {
                                moduleSessionRecordId = a.Module_SessionRecord_Id,
                                sessionName = a.Session_Name,
                                sessionStartDate = a.Session_Start_Date,
                                sessionEndDate = a.Session_End_Date
                            }).ToList(),
                            batchId = batchToEnroll.batch.Batch_Id,
                            moduleId = batchToEnroll.batch.Module_Id,
                            batchStartDate = batchToEnroll.batch.Batch_Start_Date,
                            batchEndDate = batchToEnroll.batch.Batch_End_Date,
                            batchMetaData = batchToEnroll.batch.Batch_MetaData,
                            batchName = batchToEnroll.batch.Batch_Name
                        };
                        var notifications = new List<ClassroomEmailNotifications>();
                        var isConfirmed = audienceMeta.participantMode == (int)AudienceEnrollmentMode.CONFIRMED;

                        if (isSessionLevelInvite)
                        {
                            batchSessions.ForEach(batchSession =>
                            {
                                var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                                var batchRequestSession = new ModuleBatchRequest
                                {
                                    batchMetaData = batchRequestCopy.batchMetaData,
                                    batchId = batchRequestCopy.batchId,
                                    moduleId = batchRequestCopy.moduleId,
                                    batchStartDate = currentSession?.sessionStartDate,
                                    batchEndDate = currentSession?.sessionEndDate,
                                    batchName = batchRequestCopy?.batchName,
                                    iltBatchSessions = new List<ILTBatchSession> { currentSession }
                                };
                                var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                                var emailNotification = DBModuleEntityHelper.getEmailNotificationsForLearner(
                                    userDetail,
                                    isConfirmed,
                                    batchSession.sessionName,
                                    audienceRecord.module.Module_Description,
                                    imageUrl,
                                    moduleUrl,
                                    audienceRecord.skillName,
                                    batchRequestSession,
                                    new List<ILTBatchSessionRecord> { batchSession },
                                    sessionJoinDetails,
                                    sessionJoinDetail?.joinUrl,
                                    batchesAttachments,
                                    timeZoneKey,
                                    organizerEmail,
                                    dbPointer,
                                    optimizeEmailsForOutlook,
                                    null,
                                    preReads
                                );
                                notifications.AddRange(emailNotification);
                            });
                        }
                        else
                        {
                            notifications.AddRange(DBModuleEntityHelper.getEmailNotificationsForLearner(
                                userDetail,
                                isConfirmed,
                                audienceRecord.module.Module_Name,
                                audienceRecord.module.Module_Description,
                                imageUrl,
                                moduleUrl,
                                audienceRecord.skillName,
                                batchRequestCopy,
                                batchSessions,
                                sessionJoinDetails,
                                string.Empty,
                                batchesAttachments,
                                timeZoneKey,
                                organizerEmail,
                                dbPointer,
                                optimizeEmailsForOutlook,
                                null,
                                preReads
                            ));
                        }
                        DBEntityHelper.prepareInviteNotifications(dbPointer, accessTokenString, selfChangeBatch.moduleId, audienceRecord.module.Skill_ID, notifications);
                        await DBModuleEntityHelper.sendClassroomNotifications(notifications, ((audienceMeta.participantMode == (int)AudienceEnrollmentMode.WAITING) ? (int)EmailTemplateTypes.CLASSROOM_MODULE_SELF_ENROLL_WAITLIST_NOTIFICATION :
                            isSessionLevelInvite ? (int)EmailTemplateTypes.ILT_SESSION_INVITE: (int)EmailTemplateTypes.CLASSROOM_MODULE_SELF_ENROLL_NOTIFICATION), dbPointer);
                    }
                });
                result = true;
                messageCode = 7;
            }
            return new { status = result, messageCode };
        }

        [HttpPost, Route("api/module/changeAudienceBatch")]
        public async Task<dynamic> changeAudienceBatch(List<ClassRoomAudienceDetail> moduleAudiences)
        {
            bool checkOverlaps = false;
            bool.TryParse(Request.GetQueryString("checkOverlaps"), out checkOverlaps);

            return await DBEntityHelper.changeAudienceBatch(userId, dbPointer, moduleAudiences, accessTokenString, checkOverlaps, true);
        }

        [HttpPost, Route("api/module/unEnrollLearner")]
        public async Task<bool> unEnrollLearner(ClassRoomAudienceDetail classRoomAudienceDetail)
        {
            var userSkillMaster = AccessHelper.canSkillmasterAccessModule(classRoomAudienceDetail.moduleId);
            if (classRoomAudienceDetail.participantId != userId && !userSkillMaster)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User is a not Skillmaster for this module");
            }

            bool isHostedModule = Convert.ToBoolean(Request.GetQueryString("isHostedModule", "false"));
            // Checking for hosted module and deligating the functionality to handle by hosted instance.
            if (isHostedModule && classRoomAudienceDetail.moduleId > 0)
            {
                try
                {
                    //copying object due to below we are updating hosted module related parameters
                    var requestParams = JsonConvert.DeserializeObject<ClassRoomAudienceDetail>(JsonConvert.SerializeObject(classRoomAudienceDetail));

                    var hostedModulesHelper = new MOOCPartnerActionsManager(classRoomAudienceDetail.moduleId.ToString(), dbPointer, userId, accessTokenString);
                    var hostedModuleResponse = hostedModulesHelper.unenrollUserFromPartnerCourse(HttpContext.Current.Request.Path, requestParams, (hostedModuleDetails) =>
                    {
                        requestParams.participantId = hostedModuleDetails.HostingUserId;
                        requestParams.moduleId = Convert.ToInt32(hostedModuleDetails.HostingModuleId);
                    });
                }
                catch (Exception e)
                {
                    LogHelper.logError($"Un Enrollment of user to the partner course failed on Partner API.", e,
                        new { classRoomAudienceDetail.moduleId, userId }, dbPointer);
                    throw AppHelpers.getHttpException(HttpStatusCode.ServiceUnavailable, "PARTNER_COURSE_UNENROLLMENT", "Un Enrollment of user to the partner course failed on Partner API.");
                }

            }

            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var userBatch = (from classroomUser in Db.Classroom_Module_Users
                             join moduleBatch in Db.Module_Batches on
                             new { moduleId = classroomUser.Module_Id, batchId = (int)classroomUser.batch_id }
                             equals
                             new { moduleId = moduleBatch.Module_Id, batchId = moduleBatch.Batch_Id }
                             where classroomUser.Module_Id == classRoomAudienceDetail.moduleId
                             && classroomUser.User_Id == classRoomAudienceDetail.participantId
                             select new { moduleBatch.Batch_Id, moduleBatch.Batch_MetaData }).FirstOrDefault();

            await DBEntityHelper.unmapUserFromModule(classRoomAudienceDetail.moduleId, classRoomAudienceDetail.participantId, Db, dbPointer, currUser, accessTokenString, (int)UnEnrollmentContexts.LEARNER_UNENROLL);
            //Update to journey if user self unenroll the module
            // await DBEntityHelper.updateModuleChangesToJourneyByUsers(classRoomAudienceDetail.moduleId, dbPointer, new List<int> { classRoomAudienceDetail.participantId });
            TaskWithContext.Run(() =>
            {
                IOCContainer
             .getAll<IModuleEvents>()
             .ToList()
             .ForEach(s => s.onModuleUpdate(dbPointer, classRoomAudienceDetail.moduleId));

            });

            return true;
        }

        /// <summary>
        /// Mark Session As Completed
        /// </summary>
        /// <param name="batchId"></param>
        /// <param name="sessionId"></param>
        /// <param name="instructorAttendances"></param>
        /// <returns></returns>
        [HttpPost, Route("api/module/markSessionAsCompleted/{batchId}/{sessionId}")]
        public bool MarkSessionAsCompleted(int batchId, int sessionId, [FromBody] List<SessionInstructorAttendance> instructorAttendances)
        {
            if(instructorAttendances != null && instructorAttendances.Any())
            {
                float total = instructorAttendances.Select(p => p.Attendance_Percentage).Aggregate((acc, cur) => acc + cur);
                if(total != 100)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, string.Empty, "Sum of Session instructor attendance should be equal to 100.");
                }
            }

            var session = (from record in Db.Batch_Sessions
                           where record.Module_SessionRecord_Id == sessionId && record.Batch_id == batchId
                           select record).FirstOrDefault();

            var isAnyUnmarkedUserPresent = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.isUnmarkedUsersAvailable), queries =>
            {
                return _dapperHelper.Query<bool>(queries, new
                {
                    sessionId = sessionId,
                    batchId = batchId,
                    moduleId = session.Module_Id
                }, dbPointer);
            });

            if (isAnyUnmarkedUserPresent)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "UNMARKED_USERS_PRESENT", "");
            }

            var metaData = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(session.Session_metadata) ?? new ILTBatchSessionMeta();
            if (session == null || (metaData != null && metaData.status == (int)SessionStatus.COMPLETED))
            {
                return false;
            }
            if (instructorAttendances != null && instructorAttendances.Any())
            {
                UpdateSessionInstructorsAttendance(sessionId, instructorAttendances);
            }

            metaData.status = (int)SessionStatus.COMPLETED;
            session.Session_metadata = JsonConvert.SerializeObject(metaData);
            session.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();
            return true;
        }

        /// <summary>
        /// Mark Batch As Completed
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="batchId"></param>
        /// <returns></returns>
        [HttpGet, Route("api/module/markBatchAsCompleted/{moduleId}/{batchId}")]
        public async Task<bool> MarkBatchAsCompleted(int moduleId, int batchId)
        {
            var eventConfig = AppHelpers.getEventConfig();
            var batchRecord = (from batch in Db.Module_Batches
                               where batch.Module_Id == moduleId
                               && batch.Batch_Id == batchId
                               select batch).FirstOrDefault();

            if (batchRecord != null)
            {
                batchRecord.Batch_Status = (int)ModuleStates.COMPLETED;
                batchRecord.Updated_On = DateTime.UtcNow;
                batchRecord.Batch_Completed_On = DateTime.UtcNow;
                if (!string.IsNullOrEmpty(batchRecord.Batch_MetaData))
                {
                    var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchRecord.Batch_MetaData);
                    if (batchMeta.isStrictAdherence)
                    {
                        // Updating un-marked learners as absent, since the attendance marking is not enabled in the web Trainer view
                        _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.MarkAbsentForAttendanceUnmarkedUsers), queries =>
                        {
                            return _dapperHelper.Execute(queries, new { moduleId }, dbPointer);
                        });
                    }
                }
            }
            Db.SaveChanges();

            // event handler for batch completion

            var dataToClassroomBatchCompletion = new
            {
                moduleId,
                batchId,
                dbPointer = dbPointer.ToLower(),
                task = "mark-classroom-batch-complete",
            };

            try
            {
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.mark.classroom.batch-complete", null, dataToClassroomBatchCompletion, new MessageContext(
                        dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI
                    )
                );
                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming mark classroom batch as complete", e);
            }

            return true;
        }

        [HttpPost, Route("api/module/updateClassRoomState")]
        public async Task<bool> publishClassRoom(SkillModule skillModuleRequest)
        {
            var moduleDetails = (from moduleRecord in Db.Modules.Include(a => a.Module_Audiences)
                                 join program in Db.Programs on moduleRecord.Skills.Program_Id equals
                                 program.Program_Id
                                 where moduleRecord.Module_ID == skillModuleRequest.moduleId
                                 select new
                                 {
                                     moduleRecord,
                                     skillName = moduleRecord.Skills.Skill_Name,
                                     programId = program.Program_Id,
                                     programName = program.Program_Name
                                 }).FirstOrDefault();
            if (moduleDetails != null)
            {
                var organizerEmail = DBEntityHelper.getOrganizationFromEmail(dbPointer);
                var module = moduleDetails.moduleRecord;
                module.Module_State = skillModuleRequest.state;
                module.Updated_On = DateTime.UtcNow;
                var ioHelper = AppHelpers.getIoHelper();
                var preReads = DBModuleEntityHelper.getIltActivitiesUnderSection(dbPointer, module.Module_ID, (int)ActivityMappingTypes.PRE_MODULE);
                var trainingMaterials = DBModuleEntityHelper.getIltActivitiesUnderSection(dbPointer, module.Module_ID, (int)ActivityMappingTypes.TRAINING_MATERIAL);

                var moduleAudiences = (from audience in Db.Classroom_Module_Users
                                       join user in Db.Users on audience.User_Id equals user.User_Id
                                       where audience.Module_Id == skillModuleRequest.moduleId
                                       select new
                                       {
                                           audience,
                                           user
                                       }).ToList();

                var moduleBatches = (from moduleBatch in Db.Module_Batches
                                     where moduleBatch.Module_Id == skillModuleRequest.moduleId
                                     select new { moduleBatch, moduleBatch.Batch_Sessions }).ToList();

                var batchIds = moduleBatches.Select(a => a.moduleBatch.Batch_Id).ToList();
                // Batch and Module level attachments
                var batchesAttachments = DBEntityHelper.getILTModuleAndBatchAttachments(skillModuleRequest.moduleId, batchIds, dbPointer);

                var sessionBatchIds = moduleBatches.Where(a => a.Batch_Sessions.Any()).Select(a => a.moduleBatch.Batch_Id).Distinct().ToList();
                var sessionJoinDetails = new List<ILTLiveSessionUserDetail>();
                if (sessionBatchIds.Any())
                {
                    sessionBatchIds.ForEach(batchId =>
                    {
                        sessionJoinDetails.AddRange(DBModuleEntityHelper.getIltUserJoinDetails(dbPointer, skillModuleRequest.moduleId, batchId));
                    });
                }
                var optimizeEmailsForOutlook = DBEntityHelper.isEmailOptimizationForOutLookRequired(dbPointer);
                var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);

                var participantNotifications = new List<ClassroomEmailNotifications>();
                var instructorNotifications = new List<ClassroomEmailNotifications>();
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                var confirmedUserIds = new List<int>();

                var imageUrl = ioHelper.getAbsoluteUrl(module.Module_Image_URL, false);
                var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
                var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(skillModuleRequest.moduleId, dbPointer);

                foreach (var audienceRecord in moduleAudiences)
                {
                    var userDetail = new User
                    {
                        UserId = audienceRecord.audience.User_Id,
                        Email = audienceRecord.user.Email,
                        LastName = audienceRecord.user.Last_Name,
                        FirstName = audienceRecord.user.First_Name
                    };
                    var batchRecord = moduleBatches.Where(batch => batch.moduleBatch.Batch_Id == audienceRecord.audience.batch_id).FirstOrDefault();
                    var audienceBatch = batchRecord.moduleBatch;
                    var batchRequestCopy = new ModuleBatchRequest
                    {
                        iltBatchSessions = batchRecord.Batch_Sessions.Select(a =>
                        new ILTBatchSession
                        {
                            moduleSessionRecordId = a.Module_SessionRecord_Id,
                            sessionName = a.Session_Name,
                            sessionStartDate = a.Session_Start_Date,
                            sessionEndDate = a.Session_End_Date
                        }).ToList(),
                        batchId = batchRecord.moduleBatch.Batch_Id,
                        moduleId = batchRecord.moduleBatch.Module_Id,
                        batchStartDate = batchRecord.moduleBatch.Batch_Start_Date,
                        batchEndDate = batchRecord.moduleBatch.Batch_End_Date,
                        batchMetaData = batchRecord.moduleBatch.Batch_MetaData,
                        batchName = batchRecord.moduleBatch.Batch_Name
                    };

                    DateTime startTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(audienceBatch.Batch_Start_Date.HasValue ? DateTime.SpecifyKind((DateTime)audienceBatch.Batch_Start_Date, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                    DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(audienceBatch.Batch_End_Date.HasValue ? DateTime.SpecifyKind((DateTime)audienceBatch.Batch_End_Date, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                    var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(audienceBatch.Batch_MetaData);

                    var batchAttachments = batchesAttachments.Where(a =>
                    (a.Attachment_Context_Id == audienceBatch.Batch_Id
                    && a.Attachment_Context_Type == (int)ContextTypes.BATCH_ATTACHMENT)
                    || (a.Attachment_Context_Id == audienceBatch.Module_Id
                    && a.Attachment_Context_Type == (int)ContextTypes.MODULE_ATTACHMENT)).ToList();

                    var batchAttachmentFiles = batchAttachments.Select(a => a.Orginal_File_Url).ToList();

                    var batchSessions = new List<ILTBatchSessionRecord>();
                    batchRecord.Batch_Sessions.ToList().ForEach(a =>
                    {
                        var additionalNote = "";
                        if (!string.IsNullOrEmpty(a.Session_metadata))
                        {
                            var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.Session_metadata);
                            additionalNote = metaObject.additionalNote;
                        }
                        DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_Start_Date, DateTimeKind.Utc), timeZoneKey);
                        DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_End_Date, DateTimeKind.Utc), timeZoneKey);

                        batchSessions.Add(new ILTBatchSessionRecord
                        {
                            sessionName = a.Session_Name,
                            sessionId = a.Module_SessionRecord_Id,
                            sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                            sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                            additionalNote = additionalNote
                        });
                    });

                    var isConfirmed = audienceRecord.audience.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED;
                    var isSessionLevelInvite = batchSessions.Any() && optimizeEmailsForOutlook;

                    if (isSessionLevelInvite)
                    {
                        batchSessions.ForEach(batchSession =>
                        {
                            var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                            var batchRequestSession = new ModuleBatchRequest
                            {
                                batchMetaData = batchRequestCopy.batchMetaData,
                                batchId = batchRequestCopy.batchId,
                                moduleId = batchRequestCopy.moduleId,
                                batchStartDate = currentSession?.sessionStartDate,
                                batchEndDate = currentSession?.sessionEndDate,
                                batchName = batchRequestCopy?.batchName,
                                iltBatchSessions = new List<ILTBatchSession> { currentSession }
                            };
                            var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                            var emailNotification = DBModuleEntityHelper.getEmailNotificationsForLearner(
                                userDetail,
                                isConfirmed,
                                batchSession.sessionName,
                                module.Module_Description,
                                imageUrl,
                                moduleUrl,
                                moduleDetails.skillName,
                                batchRequestSession,
                                new List<ILTBatchSessionRecord> { batchSession },
                                sessionJoinDetails,
                                sessionJoinDetail?.joinUrl,
                                batchAttachmentFiles,
                                timeZoneKey,
                                organizerEmail,
                                dbPointer,
                                optimizeEmailsForOutlook,
                                null,
                                preReads,
                                "REQUEST",
                                currUser.DisplayName
                            );
                            participantNotifications.AddRange(emailNotification);
                        });
                    }
                    else
                    {
                        participantNotifications.AddRange(DBModuleEntityHelper.getEmailNotificationsForLearner(
                            userDetail,
                            isConfirmed,
                            module.Module_Name,
                            module.Module_Description,
                            imageUrl,
                            moduleUrl,
                            moduleDetails.skillName,
                            batchRequestCopy,
                            batchSessions,
                            sessionJoinDetails,
                            string.Empty,
                            batchAttachmentFiles,
                            timeZoneKey,
                            organizerEmail,
                            dbPointer,
                            optimizeEmailsForOutlook,
                            null,
                            preReads,
                            "REQUEST",
                            currUser.DisplayName
                        ));
                    }

                    if (audienceRecord.audience.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED)
                    {
                        confirmedUserIds.Add(audienceRecord.audience.User_Id);
                    }
                }

                var batchInstructors = (from instructor in Db.Module_Batch_Instructors.Include("Users")
                                        where instructor.Modules.Module_ID == skillModuleRequest.moduleId
                                        select instructor).ToList();

                foreach (var instructor in batchInstructors)
                {
                    var batchRecord = moduleBatches.Where(batch => batch.moduleBatch.Batch_Id == instructor.Batch_Id).FirstOrDefault();
                    var instructorBatch = batchRecord.moduleBatch;
                    var batchAttachments = batchesAttachments.Where(a => a.Attachment_Context_Id == instructor.Batch_Id).ToList();
                    var batchAttachmentFiles = batchAttachments.Select(a => a.Orginal_File_Url).ToList();

                    var batchSessions = new List<ILTBatchSessionRecord>();

                    var userDetail = new User
                    {
                        UserId = instructor.Instructor_User_Id,
                        Email = instructor.Users.Email,
                        LastName = instructor.Users.Last_Name,
                        FirstName = instructor.Users.First_Name
                    };

                    var batchRequestCopy = new ModuleBatchRequest
                    {
                        iltBatchSessions = batchRecord.Batch_Sessions.Select(a =>
                        new ILTBatchSession
                        {
                            moduleSessionRecordId = a.Module_SessionRecord_Id,
                            sessionName = a.Session_Name,
                            sessionStartDate = a.Session_Start_Date,
                            sessionEndDate = a.Session_End_Date
                        }).ToList(),
                        batchId = batchRecord.moduleBatch.Batch_Id,
                        moduleId = batchRecord.moduleBatch.Module_Id,
                        batchStartDate = batchRecord.moduleBatch.Batch_Start_Date,
                        batchEndDate = batchRecord.moduleBatch.Batch_End_Date,
                        batchMetaData = batchRecord.moduleBatch.Batch_MetaData,
                        batchName = batchRecord.moduleBatch.Batch_Name
                    };

                    batchRecord.Batch_Sessions.ToList().ForEach(a =>
                    {
                        var additionalNote = "";
                        if (!string.IsNullOrEmpty(a.Session_metadata))
                        {
                            var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.Session_metadata);
                            additionalNote = metaObject.additionalNote;
                        }
                        DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_Start_Date, DateTimeKind.Utc), timeZoneKey);
                        DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_End_Date, DateTimeKind.Utc), timeZoneKey);

                        batchSessions.Add(new ILTBatchSessionRecord
                        {
                            sessionName = a.Session_Name,
                            sessionId = a.Module_SessionRecord_Id,
                            sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                            sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                            additionalNote = additionalNote
                        });
                    });

                    var isSessionLevelInvite = batchSessions.Any() && optimizeEmailsForOutlook;

                    if (isSessionLevelInvite)
                    {
                        batchSessions.ForEach(batchSession =>
                        {
                            var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                            var batchRequestSession = new ModuleBatchRequest
                            {
                                batchMetaData = batchRequestCopy.batchMetaData,
                                batchId = batchRequestCopy.batchId,
                                moduleId = batchRequestCopy.moduleId,
                                batchStartDate = currentSession?.sessionStartDate,
                                batchEndDate = currentSession?.sessionEndDate,
                                batchName = batchRequestCopy?.batchName,
                                iltBatchSessions = new List<ILTBatchSession> { currentSession }
                            };
                            var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                            var emailNotification = DBModuleEntityHelper.getEmailNotificationsForLearner(
                                userDetail,
                                false,
                                batchSession.sessionName,
                                module.Module_Description,
                                imageUrl,
                                moduleUrl,
                                moduleDetails.skillName,
                                batchRequestSession,
                                new List<ILTBatchSessionRecord> { batchSession },
                                sessionJoinDetails,
                                sessionJoinDetail?.joinUrl,
                                null,
                                timeZoneKey,
                                organizerEmail,
                                dbPointer,
                                optimizeEmailsForOutlook,
                                null,
                                trainingMaterials
                            );
                            instructorNotifications.AddRange(emailNotification);
                        });
                    }
                    else
                    {
                        instructorNotifications.AddRange(DBModuleEntityHelper.getEmailNotificationsForLearner(
                            userDetail,
                            false,
                            module.Module_Name,
                            module.Module_Description,
                            imageUrl,
                            moduleUrl,
                            moduleDetails.skillName,
                            batchRequestCopy,
                            batchSessions,
                            sessionJoinDetails,
                            string.Empty,
                            batchAttachmentFiles,
                            timeZoneKey,
                            organizerEmail,
                            dbPointer,
                            optimizeEmailsForOutlook,
                            null,
                            trainingMaterials
                        ));
                    }
                }

                if (participantNotifications.Count > 0)
                {
                    DBEntityHelper.prepareInviteNotifications(dbPointer, accessTokenString, module.Module_ID, module.Skill_ID, participantNotifications);
                    await DBModuleEntityHelper.sendClassroomNotifications(participantNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_PARTICIPANT_ADDED_NOTIFICATION, dbPointer);
                }

                if (instructorNotifications.Count > 0)
                {
                    var batchrecord = moduleBatches.Where(batch => batch.moduleBatch.Batch_Id == batchInstructors[0].Batch_Id).FirstOrDefault();
                    var startTimeLocal =
            TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind((DateTime)batchrecord.moduleBatch.Batch_Start_Date, DateTimeKind.Utc), timeZoneKey);
                    var instructorInviteNotificationData = new ClassroomInstructorInvite
                    {
                        moduleId = module.Module_ID,
                        moduleName = module.Module_Name,
                        skillId = module.Skill_ID,
                        skillName = moduleDetails.skillName,
                        programId = moduleDetails.programId,
                        programName = moduleDetails.programName,
                        moduleType = module.Module_Type,
                        batchDate = startTimeLocal.ToString("MMMM dd, yyyy (dddd)")
                    };
                    var userIds = instructorNotifications.Select(a => a.userId).ToList();
                    instructorInviteNotificationData.PrepareAndInsertNotifications<ClassroomInstructorInvite>(userIds, module.Module_ID, dbPointer, accessTokenString);
                    await DBModuleEntityHelper.sendClassroomNotifications(instructorNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_ADDED, dbPointer);
                }

                if (confirmedUserIds.Any())
                {
                    var deductedUserIds = (from transaction in Db.Wallet_Transactions
                                           where transaction.Module_Id == module.Module_ID
                                           && confirmedUserIds.Contains(transaction.User_Id)
                                           select transaction.User_Id).ToList();
                    var nonDeductedUserIds = confirmedUserIds.Except(deductedUserIds).ToList();

                    DBEntityHelper.updateUserWalletBalanceInThread(dbPointer, nonDeductedUserIds, module.Module_ID);
                }

                Db.SaveChanges();
                TaskWithContext.Run(() =>
                {
                    IOCContainer
                   .getAll<IModuleEvents>()
                   .ToList()
                   .ForEach(s => s.onModuleUpdate(dbPointer, module.Module_ID));
                });

            }
            return true;
        }

        [HttpGet, Route("api/module/getBatchesDetailsToExport")]
        public HttpResponseMessage getBatchesDetailsToExport()
        {
            string ipAddress = AppHelpers.GetClientIp(HttpContext.Current.Request);
            if (!AppHelpers.canDownloaadFromIPAddress(Db, ipAddress))
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Download is not allowed from IP {ipAddress}", prohibitedIpAccess = true }), Encoding.UTF8, "application/json")
                });
            }

            int moduleId = Int32.Parse(Request.GetQueryString("moduleId"));
            var timeZoneOffsetInMins = Int32.Parse(Request.GetQueryString("timeZoneOffsetInMins"));
            var moduleAudiences = (from moduleAudience in Db.Module_Audiences
                                   where moduleAudience.Module_ID.Equals(moduleId)
                                   select new { moduleAudience, user = moduleAudience.Users, metaInfo = moduleAudience.Audience_Metadata }).ToList();
            var batchParticipants = new List<BatchParticipant>() { };

            foreach (dynamic module_Audience in moduleAudiences) //Setting batch id on the audience, since its a json
            {
                var metaInfo = JsonConvert.DeserializeObject<AudienceMetaInfo>(module_Audience.metaInfo);
                if (metaInfo.batchId != null)
                {
                    batchParticipants.Add(new BatchParticipant
                    {
                        userId = module_Audience.moduleAudience.User_Id,
                        emailId = module_Audience.user.Email,
                        batchId = metaInfo.batchId
                    });
                }
            }
            var batches = (from batch in Db.Module_Batches
                           where batch.Module_Id == moduleId
                           && !batch.Batch_Name.Contains("Nominations")
                           select new ModuleBatchRequest
                           {
                               batchId = batch.Batch_Id,
                               batchName = batch.Batch_Name,
                               batchStartDate = batch.Batch_Start_Date,
                               batchEndDate = batch.Batch_End_Date,
                               batchInstructors = batch.Module_Batch_Instructors.Select(instructor =>
                                 new ModuleBatchInstructor()
                                 {
                                     instructorId = instructor.Instructor_User_Id,
                                     Email = instructor.Users.Email
                                 }).ToList(),
                               batchMetaData = batch.Batch_MetaData
                           }).ToList();
            List<ModuleBatchWithUser> excelRows = new List<ModuleBatchWithUser>() { };
            var formatTimeToLocalTimeZone = AppHelpers.formatDateTimeForExport(timeZoneOffsetInMins);
            foreach (ModuleBatchRequest batch in batches)
            {
                Regex regex = new Regex("[0-9]+");
                batch.batchParticipants = (from participant in batchParticipants
                                           where participant.batchId == batch.batchId
                                           select new ClassRoomAudienceDetail()
                                           {
                                               participantId = participant.userId,
                                               emailId = participant.emailId
                                           }).ToList();
                var matches = regex.Matches(batch.batchName).Cast<System.Text.RegularExpressions.Match>().Select(m => m.Value).ToArray();
                string batchNumber = matches[0];
                var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batch.batchMetaData);
                string startDate = "", startTime = "", endDate = "", endTime = "";
                ClassRoomAudienceDetail participantOne = null;
                ModuleBatchInstructor instructorOne = null;
                if (batch.batchParticipants.Count > 0)
                {
                    participantOne = batch.batchParticipants[0];
                }
                if (batch.batchInstructors.Count > 0)
                {
                    instructorOne = batch.batchInstructors[0];
                }
                if (batch.batchStartDate.HasValue && batch.batchEndDate.HasValue)
                {
                    DateTime startDt = DateTime.ParseExact(formatTimeToLocalTimeZone(batch.batchStartDate), "MM/dd/yyyy HH:mm:ss", null);
                    DateTime endDt = DateTime.ParseExact(formatTimeToLocalTimeZone(batch.batchEndDate), "MM/dd/yyyy HH:mm:ss", null);
                    startDate = startDt.ToString("MM-dd-yyyy");
                    startTime = startDt.ToString("HH:mm");
                    endDate = endDt.ToString("MM-dd-yyyy");
                    endTime = endDt.ToString("HH:mm");
                }
                BatchExportRow row = new BatchExportRow()
                {
                    batchNumber = batchNumber,
                    startDate = startDate,
                    startTime = startTime,
                    endDate = endDate,
                    endTime = endTime,
                    learnerEmail = participantOne != null ? participantOne.emailId : "",
                    trainerEmail = instructorOne != null ? instructorOne.Email : "",
                };
                if (batchMeta != null)
                {
                    row.capacity = batchMeta.capacity != null ? Int32.Parse(batchMeta.capacity) : 0;
                    row.costPerLearner = batchMeta.costPerLearner;
                }
                excelRows.Add(row);
                if (batch.batchParticipants.Count > 1 || batch.batchInstructors.Count > 1)
                {
                    int i = 1;
                    int j = 1;

                    while (i < batch.batchParticipants.Count || j < batch.batchInstructors.Count)
                    {
                        if (batch.batchParticipants[i] != null || batch.batchInstructors[j] != null)
                        {
                            BatchExportRow newRow = (BatchExportRow)row.ShallowCopy();

                            if (i < batch.batchParticipants.Count)
                            {
                                newRow.learnerEmail = batch.batchParticipants[i] != null ? batch.batchParticipants[i].emailId : "";
                                i++;
                            }
                            else
                            {
                                newRow.learnerEmail = "";
                            }
                            if (j < batch.batchInstructors.Count)
                            {
                                newRow.trainerEmail = batch.batchInstructors[j] != null ? batch.batchInstructors[j].Email : "";
                                j++;
                            }
                            else
                            {
                                newRow.trainerEmail = "";
                            }
                            excelRows.Add(newRow);
                        }

                    }
                }

            }
            //BatchExportRow emptyRow = new BatchExportRow()
            //{
            //	batchNumber="",
            //	startDate = "",
            //	startTime = "",
            //	endDate = "",
            //	endTime = "",
            //	learnerEmail = "",
            //	trainerEmail = "",
            //};
            //excelRows.Add(emptyRow);
            var fieldValues = new List<Dictionary<string, string>>();
            foreach (var usage in excelRows)
            {
                var dict = new RouteValueDictionary(usage);
                fieldValues.Add(dict.ToDictionary(d => d.Key, d =>
                {
                    if (d.Value == null)
                    {
                        return "";
                    }
                    return d.Value.ToString();
                }));
            }

            ExportToExcelRequest excelRequest = new ExportToExcelRequest()
            {
                data = fieldValues,
                excelFields = getExcelFieldsForMultiBatchImport(),
                workSheetName = "Batches And Users"
            };
            return AppHelpers.generateExcelWithCustomFields(excelRequest);
        }

        private List<ExcelField> getExcelFieldsForMultiBatchImport()
        {
            List<ExcelField> excelFields = new List<ExcelField>()
            {
                new ExcelField()
                {
                    fieldName="batchNumber",
                    fieldDisplayName="Batch Number"
                },
                new ExcelField()
                {
                    fieldName="startDate",
                    fieldDisplayName="Start Date(MM-dd-yyyy)"
                },
                new ExcelField()
                {
                    fieldName="startTime",
                    fieldDisplayName="Start Time(HH:mm)"
                },
                new ExcelField()
                {
                    fieldName="endDate",
                    fieldDisplayName="End Date(MM-dd-yyyy)"
                },
                new ExcelField()
                {
                    fieldName="endTime",
                    fieldDisplayName="End Time(HH:mm)"
                },
                new ExcelField()
                {
                    fieldName="venue",
                    fieldDisplayName="Venue"
                },
                new ExcelField()
                {
                    fieldName="capacity",
                    fieldDisplayName="Capacity (0 for no limit)"
                },
                new ExcelField()
                {
                    fieldName="costPerLearner",
                    fieldDisplayName="Cost Per Learner"
                },
                new ExcelField()
                {
                    fieldName="learnerEmail",
                    fieldDisplayName="Learner Email"
                },
                new ExcelField()
                {
                    fieldName="trainerEmail",
                    fieldDisplayName="Instructor Email"
                }
            };
            return excelFields;
        }

        /// <summary>
        /// Method to create or update batch
        /// </summary>
        /// <param name="moduleBatchRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/module/createOrUpdateModuleBatch")]
        public async Task<ModuleBatch> CreateOrUpdateModuleBatchAsync(ModuleBatchRequest moduleBatchRequest)
        {
            bool triggerBatchUpdate = Convert.ToBoolean(Request.GetQueryString("triggerBatchUpdate", "false"));
            int timezoneOffsetInMins = Convert.ToInt32(Request.GetQueryString("timezoneOffsetInMins", "0"));

            AppHelpers.ValidateRequestforFormulaInjection(moduleBatchRequest);
            if (!DBEntityHelper.IsAutoBatchNameRuleEnabled(Db))
            {
                validateBatchName(moduleBatchRequest.moduleId, moduleBatchRequest.batchId, moduleBatchRequest.batchName);
            }
            var batchIds = await createModuleBatchesAsync(new List<ModuleBatchRequest> { moduleBatchRequest }, triggerBatchUpdate: triggerBatchUpdate, timezoneOffsetInMins: timezoneOffsetInMins);

            int batchId = batchIds.OrderByDescending(a => a).FirstOrDefault();
            var result = (from batch in Db.Module_Batches
                          where batch.Batch_Id == batchId
                          select new ModuleBatch
                          {
                              batchId = batch.Batch_Id,
                              batchName = batch.Batch_Name
                          }).FirstOrDefault();
            return result;
        }

        [HttpGet, Route("api/classrooms/{moduleId}/batches/names")]
        public List<ModuleBatch> getPublishedBatchNames(int moduleId)
        {
            if (moduleId > 0)
            {
                return (from batch in Db.Module_Batches
                        where batch.Module_Id == moduleId
                        && batch.Batch_Status != (int)ModuleStates.DRAFT
                        select new ModuleBatch
                        {
                            batchId = batch.Batch_Id,
                            batchName = batch.Batch_Name
                        }).ToList();
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Module not found");
            }
        }

        [HttpPost, Route("api/module/createModuleBatches")]
        public async Task<List<int>> createModuleBatchesAsync([FromBody] List<ModuleBatchRequest> moduleBatches, [FromUri] string checkBy = "", bool triggerBatchUpdate = false, bool isBulkUpload = false, int timezoneOffsetInMins = 0)
        {
            if (string.IsNullOrEmpty(checkBy))
            {
                checkBy = "";
            }
            var openBatches = new List<ModuleBatchRequest>();
            int moduleId = moduleBatches[0].moduleId;
            var batchIds = moduleBatches.Select(a => a.batchId).ToList();
            var existingModuleBatches = (from module in Db.Modules
                                         where module.Module_ID == moduleId
                                         select new
                                         {
                                             module,
                                             skillName = module.Skills.Skill_Name,
                                             moduleBatches = module.Module_Batches.ToList(),
                                             moduleBatchSessions = module.Module_Batches.Select(a => a.Batch_Sessions)
                                         }).FirstOrDefault();

            if (existingModuleBatches == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Classroom Module with Id {moduleId} does not exist.");
            }
            AppHelpers.ValidateRequestforFormulaInjection(moduleBatches);
            // Batch attachments and Module Level attachments
            var batchAttachments = DBEntityHelper.getILTModuleAndBatchAttachments(moduleId, batchIds, dbPointer);

            var moduleRecord = existingModuleBatches.module;
            var moduleBatchRecords = existingModuleBatches.moduleBatches;
            var batchSessions = existingModuleBatches.moduleBatchSessions;
            var existingBatchIds = moduleBatchRecords.Select(a => a.Batch_Id).ToList();
            var existingBatchNames = moduleBatchRecords.Select(a => a.Batch_Name.Trim().ToLower()).ToList();

            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
            List<int> bulkInsertedBatchIds = new List<int>();

            if (isBulkUpload)
            {
                var insertBatches = moduleBatches.Where(moduleBatch => !(checkBy.Trim().ToLower() == "name" ? existingBatchNames.Contains(moduleBatch.batchName.Trim().ToLower())
                    : existingBatchIds.Contains(moduleBatch.batchId))).ToList();
                if (insertBatches.Any())
                {

                    var rawJsonObject = insertBatches.Select(s => new { Module_Id = s.moduleId, Created_By = userId, Batch_Start_Date = s.batchStartDate, Batch_End_Date = s.batchEndDate, Batch_Name = s.batchName, Batch_Status = s.batchStatus, Batch_MetaData = s.batchMetaData, Session_Details = JsonConvert.SerializeObject(s.iltBatchSessions) }).ToList();
                    var json = JsonConvert.SerializeObject(rawJsonObject);

                    string insertBatchesQuerySP = @"BulkBatchImport";
                    DynamicParameters queryParameters = new DynamicParameters();
                    queryParameters.Add("@batchDetails", json);
                    queryParameters.Add("@userId", userId);

                    using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                    {
                        bulkInsertedBatchIds = sqlConnection.Query<int>(insertBatchesQuerySP, queryParameters, commandType: CommandType.StoredProcedure, commandTimeout: 180).ToList();
                    }

                }

                return bulkInsertedBatchIds;
            }
            else
            {
                foreach (var moduleBatch in moduleBatches)
                {
                    if (moduleBatch.batchStartDate.HasValue && moduleBatch.batchEndDate.HasValue)
                    {
                        moduleBatch.batchStartDate = Convert.ToDateTime(moduleBatch.batchStartDate).ToUniversalTime();
                        moduleBatch.batchEndDate = Convert.ToDateTime(moduleBatch.batchEndDate).ToUniversalTime();
                    }
                    Boolean isBatchAlreadyPresent = checkBy.Trim().ToLower() == "name"
                        ? existingBatchNames.Contains(moduleBatch.batchName.Trim().ToLower())
                        : existingBatchIds.Contains(moduleBatch.batchId);
                    if (isBatchAlreadyPresent)
                    {
                        if (checkBy.Trim().ToLower() == "name")
                        {
                            int batchIdOfExistingBatch = moduleBatchRecords.Where(b => b.Batch_Name == moduleBatch.batchName).Select(b => b.Batch_Id).FirstOrDefault();
                            moduleBatch.batchId = batchIdOfExistingBatch;
                        }

                        var currentBatchSessions = batchSessions.SelectMany(a => a).Where(b => b.Batch_id == moduleBatch.batchId).ToList();

                        var currentBatchAttachments = batchAttachments.Where(a =>
                                                    ((a.Attachment_Context_Id == moduleBatch.batchId
                                                    && a.Attachment_Context_Type == (int)ContextTypes.BATCH_ATTACHMENT)
                                                    || (a.Attachment_Context_Id == moduleId
                                                    && a.Attachment_Context_Type == (int)ContextTypes.MODULE_ATTACHMENT))).Select(a => new FileAttachment
                                                    {
                                                        fileUrl = a.Orginal_File_Url
                                                    }).ToList();

                        Module_Batches moduleBatchRecord;

                        if (checkBy.Trim().ToLower() == "name")
                        {
                            moduleBatchRecord = moduleBatchRecords.Where(a => a.Batch_Name.Trim().ToLower() == moduleBatch.batchName.Trim().ToLower()).FirstOrDefault();
                        }
                        else
                        {
                            moduleBatchRecord = moduleBatchRecords.Where(a => a.Batch_Id == moduleBatch.batchId).FirstOrDefault();
                        }
                        var oldBatchDetail = new Module_Batches { Batch_Start_Date = moduleBatchRecord.Batch_Start_Date, Batch_End_Date = moduleBatchRecord.Batch_End_Date, Batch_MetaData = moduleBatchRecord.Batch_MetaData };
                        moduleBatchRecord.Updated_On = DateTime.UtcNow;
                        moduleBatchRecord.Batch_Start_Date = moduleBatch.batchStartDate;
                        moduleBatchRecord.Batch_End_Date = moduleBatch.batchEndDate;
                        moduleBatchRecord.Batch_Name = string.IsNullOrEmpty(moduleBatch.batchName) ? moduleBatchRecord.Batch_Name : moduleBatch.batchName;
                        moduleBatchRecord.Batch_Status = moduleBatch.batchStatus;
                        moduleBatchRecord.Batch_MetaData = moduleBatch.batchMetaData;
                        foreach (var instructor in moduleBatch.batchInstructors)
                        {
                            instructor.batchId = moduleBatchRecord.Batch_Id;
                        }
                        moduleBatch.iltBatchSessions = currentBatchSessions.Select(a => new ILTBatchSession
                        {
                            batchId = a.Batch_id,
                            moduleId = a.Module_Id,
                            moduleSessionRecordId = a.Module_SessionRecord_Id,
                            sessionStartDate = a.Session_Start_Date,
                            sessionEndDate = a.Session_End_Date,
                            iltBatchSessionMeta = a.Session_metadata,
                            sessionName = a.Session_Name
                        }).ToList();
                        moduleBatch.attachments = currentBatchAttachments;

                        var data = new
                        {
                            existingModuleBatches.skillName,
                            moduleBatch,
                            oldBatchDetail,
                            skillId = moduleRecord.Skill_ID,
                            timeZoneKey,
                            triggerBatchUpdate,
                            accessTokenString
                        };

                        await DBEntityHelper.PublishEventMessagesAsync(CloudEventTypes.CLASSROOM_BATCH_UPDATE_NOTIFICATION, dbPointer, new List<dynamic> { data }, userId, errorString: $"Error while publishing batch update notification event for batchId : {moduleBatch.batchId}");
                        // await sendBatchUpdateEmailsInThread(dbPointer, moduleRecord, existingModuleBatches.skillName, moduleBatch, oldBatchDetail, moduleRecord.Skill_ID, timeZoneKey, triggerBatchUpdate);
                        //addBatchInstructors(moduleBatch, oldBatchDetail, currUser, timeZoneKey, triggerBatchUpdate);

                        if (moduleBatch.isNewBatch)
                        {
                            ClassRoomMetaData batchMeta = new ClassRoomMetaData();
                            if (!String.IsNullOrEmpty(moduleBatch.batchMetaData))
                            {
                                batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatch.batchMetaData);
                                if (batchMeta.capacity != null && Int32.Parse(batchMeta.capacity) > 0)
                                {
                                    if (Int32.Parse(batchMeta.capacity) >= moduleBatch.batchParticipants.Count())
                                    {
                                        openBatches.Add(moduleBatch);
                                    }
                                }
                                else
                                {
                                    openBatches.Add(moduleBatch);
                                }
                            }
                        }
                    }
                    else
                    {
                        int batchId = createModuleBatch(moduleBatch, timezoneOffsetInMins);
                        var newModuleBatchRecord = (from batch in Db.Module_Batches
                                                    where batch.Batch_Id == batchId
                                                    select batch).FirstOrDefault();

                        if (moduleBatch.iltBatchSessions.Any())
                        {
                            moduleBatch.iltBatchSessions.ForEach(session =>
                            {
                                session.batchId = newModuleBatchRecord.Batch_Id;
                            });
                            bool IsTrainerConflictDetectionEnabled = DBEntityHelper.IsSessionTrainerConflictDetectionEnabled(Db);
                            List<SessionInstructor> presenters = null;
                            if (!IsTrainerConflictDetectionEnabled)
                            {
                                presenters = new List<SessionInstructor>()
                                {
                                    new SessionInstructor()
                                    {
                                        UserId = userId,
                                        Type = SessionInstructorType.Primary.ToString(),
                                        UserName = currUser.UserName,
                                        FirstName = currUser.FirstName,
                                        LastName = currUser.LastName,
                                        Email = currUser.LastName,
                                        Status = currUser.Status,
                                        DisplayName = currUser.DisplayName,
                                        userPreferredLanguage = currUser.userPreferredLanguage,
                                        ProfilePic = currUser.UserImage
                                    }
                                };
                            }
                            await CreateBatchSessions(new ModuleBatch
                            {
                                batchId = newModuleBatchRecord.Batch_Id,
                                batchName = newModuleBatchRecord.Batch_Name,
                                batchEndDate = newModuleBatchRecord.Batch_End_Date,
                                batchStartDate = newModuleBatchRecord.Batch_Start_Date,
                                batchMetaData = newModuleBatchRecord.Batch_MetaData,
                                moduleId = moduleBatch.moduleId,
                                iltBatchSessions = moduleBatch.iltBatchSessions
                            });
                        }
                        moduleBatch.batchId = newModuleBatchRecord.Batch_Id;
                        foreach (var instructor in moduleBatch.batchInstructors)
                        {
                            instructor.batchId = newModuleBatchRecord.Batch_Id;
                        }
                        foreach (var participant in moduleBatch.batchParticipants)
                        {
                            ClassroomAudienceMeta metaInfo = new ClassroomAudienceMeta();
                            if (!String.IsNullOrEmpty(participant.metaInfo))
                            {
                                metaInfo = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(participant.metaInfo);
                            }
                            metaInfo.batchId = newModuleBatchRecord.Batch_Id;
                            participant.metaInfo = JsonConvert.SerializeObject(metaInfo);
                        }
                        ClassRoomMetaData batchMeta = new ClassRoomMetaData();
                        if (!string.IsNullOrEmpty(moduleBatch.batchMetaData))
                        {
                            batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatch.batchMetaData);
                        }

                        if (!batchMeta.isNominationBatch && !moduleBatch.batchInstructors.Any())
                        {
                            moduleBatch.batchInstructors.Add(new ModuleBatchInstructor
                            {
                                batchId = newModuleBatchRecord.Batch_Id,
                                moduleId = moduleBatch.moduleId,
                                instructorId = userId,
                                UserId = userId
                            });
                        }

                        if (moduleBatch.batchStatus == (int)ModuleStates.PUBLISHED && !string.IsNullOrEmpty(moduleBatch.batchMetaData))
                        {
                            if (batchMeta.capacity != null && Int32.Parse(batchMeta.capacity) > 0)
                            {
                                if (Int32.Parse(batchMeta.capacity) >= moduleBatch.batchParticipants.Count())
                                {
                                    openBatches.Add(moduleBatch);
                                }
                            }
                            else
                            {
                                openBatches.Add(moduleBatch);
                            }
                        }
                        if (moduleBatch.batchParticipants.Any())
                        {
                            await DBModuleEntityHelper.addParticipantsToClassroomModule(moduleBatch, newModuleBatchRecord, moduleRecord.Skill_ID, currUser, timeZoneKey, Db, dbPointer, accessTokenString, getGraphAccessToken());
                        }
                    }
                }
                if ((moduleRecord.Module_State == (int)ModuleStates.PUBLISHED || moduleRecord.Module_State == (int)ModuleStates.COMPLETED) && openBatches.Count() > 0)
                {
                    var newaBatchIds = openBatches.Select(a => a.batchId).ToList();
                    await DBModuleEntityHelper.notifySpaceToAllWaitingParticipants(dbPointer, moduleId, newaBatchIds, accessTokenString);
                }
                Db.SaveChanges();

                var moduleBatchIds = (from batchRecord in Db.Module_Batches where batchRecord.Module_Id == moduleId select batchRecord.Batch_Id).ToList();
                TaskWithContext.Run(() =>
                {
                    IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, moduleId));
                });

                return moduleBatchIds;
            }
        }

        /// <summary>
        /// Method to Add instructors in the batch
        /// </summary>
        /// <param name="moduleBatchRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/module/addInstructorsToBatch")]
        public bool AddInstructorsToBatch(ModuleBatchRequest moduleBatchRequest)
        {
            var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
            var dbBatchDetail = (from batch in Db.Module_Batches where batch.Batch_Id == moduleBatchRequest.batchId select batch).FirstOrDefault();
            AddBatchInstructors(moduleBatchRequest, dbBatchDetail, timeZoneKey);
            Db.SaveChanges();
            return true;
        }

        /// <summary>
        /// Method to add instructors in the batch
        /// </summary>
        /// <param name="moduleBatchRequest"></param>
        /// <param name="oldBatch"></param>
        /// <param name="timeZoneKey"></param>
        /// <param name="triggerBatchUpdate"></param>
        /// <returns></returns>
        private async Task<bool> AddBatchInstructors(ModuleBatchRequest moduleBatchRequest, Module_Batches oldBatch, string timeZoneKey, bool triggerBatchUpdate = false)
        {
            if (moduleBatchRequest.batchInstructors.Count() == 0)
            {
                return true;
            }
            var moduleBatchInstructors = moduleBatchRequest.batchInstructors;
            var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatchRequest.batchMetaData);
            var oldbatchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(oldBatch.Batch_MetaData);
            var batchId = moduleBatchInstructors.Select(a => a.batchId).First();
            var authorEmails = DBModuleEntityHelper.getBatchAuthorEmails(dbPointer, new List<int> { batchId });
            var authorEmailId = authorEmails.FirstOrDefault()?.emailId;
            var defaultOrganizerEmail = DBEntityHelper.getOrganizationFromEmail(dbPointer);
            var organizerEmail = defaultOrganizerEmail;
            var instructorIds = moduleBatchInstructors.Select(a => a.UserId).ToList();

            DBEntityHelper.removeUserFromModuleNominationInvitee(dbPointer, moduleBatchRequest.moduleId, batchId, instructorIds); // Removes userId from invitee table if user is invited as learner before choosing as instructor

            var moduleAndBatchInstrcutors = (from module in Db.Modules
                                                join program in Db.Programs
                                                on module.Skills.Program_Id equals program.Program_Id
                                                where module.Module_ID == moduleBatchRequest.moduleId
                                                select new
                                                {
                                                    module,
                                                    skillId = module.Skill_ID,
                                                    programId = program.Program_Id,
                                                    programName = program.Program_Name,
                                                    skillImage = module.Skills.Skill_Image_URL,
                                                    skillName = module.Skills.Skill_Name,
                                                    batchInstructors = module.Module_Batch_Instructors.Where(i => i.Batch_Id == batchId).ToList()
                                                }).FirstOrDefault();

            var moduleRecord = moduleAndBatchInstrcutors.module;
            var batchInstructors = moduleAndBatchInstrcutors.batchInstructors;
            var batchSessions = new List<ILTBatchSessionRecord>();

            moduleBatchRequest.iltBatchSessions.ForEach(a =>
            {
                var additionalNote = "";
                if (!string.IsNullOrEmpty(a.iltBatchSessionMeta))
                {
                    var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.iltBatchSessionMeta);
                    additionalNote = metaObject.additionalNote;
                }
                DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.sessionStartDate, DateTimeKind.Utc), timeZoneKey);
                DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.sessionEndDate, DateTimeKind.Utc), timeZoneKey);

                batchSessions.Add(new ILTBatchSessionRecord
                {
                    sessionName = a.sessionName,
                    sessionId = a.moduleSessionRecordId,
                    sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                    sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                    additionalNote = additionalNote
                });
            });

            var sessionJoinDetails = new List<ILTLiveSessionUserDetail>();
            if (moduleBatchRequest.iltBatchSessions.Any())
            {
                sessionJoinDetails = DBModuleEntityHelper.getIltUserJoinDetails(dbPointer, moduleBatchRequest.moduleId, moduleBatchRequest.batchId);
            }
            var optimizeEmailsForOutlook = DBEntityHelper.isEmailOptimizationForOutLookRequired(dbPointer);
            var instructorEmailNotifications = new List<ClassroomEmailNotifications>();
            var reScheduleEmailNotifications = new List<ClassroomEmailNotifications>();
            var ioHelper = AppHelpers.getIoHelper();
            var imageUrl = (!string.IsNullOrEmpty(moduleAndBatchInstrcutors.module.Module_Image_URL) ? ioHelper.getAbsoluteUrl(moduleAndBatchInstrcutors.module.Module_Image_URL, false) : ioHelper.getAbsoluteUrl(moduleAndBatchInstrcutors.skillImage, false));
            DateTime startTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(moduleBatchRequest.batchStartDate.HasValue ? DateTime.SpecifyKind((DateTime)moduleBatchRequest.batchStartDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
            DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(moduleBatchRequest.batchEndDate.HasValue ? DateTime.SpecifyKind((DateTime)moduleBatchRequest.batchEndDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);

            var instructorPermissions = DBModuleEntityHelper.getInstructorPermissions(moduleBatchInstructors.Select(a => a.instructorId).ToList(), moduleAndBatchInstrcutors.skillId, dbPointer, Db);
            var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
            foreach (var instructor in moduleBatchInstructors)
            {
                if (authorEmailId != null && authorEmailId != instructor.Email)
                {
                    organizerEmail = authorEmailId;
                }
                else
                {
                    organizerEmail = defaultOrganizerEmail;
                }
                var instructorPermission = instructorPermissions.Where(a => a.instructorId == instructor.instructorId).FirstOrDefault();
                var permissionIds = new List<int>();

                if (instructorPermission != null)
                {
                    permissionIds = instructorPermission.permissions.Select(a => a.permissionId).ToList();
                }
                var metaObject = new
                {
                    moduleAndBatchInstrcutors.skillId,
                    moduleAndBatchInstrcutors.skillName,
                    moduleAndBatchInstrcutors.programId,
                    moduleAndBatchInstrcutors.programName,
                    skillPermissions = permissionIds
                };
                var encodedMetaString = DBModuleEntityHelper.getEncodedMetaForModuleUrl(metaObject);
                var existingInstructor = batchInstructors.Where(a => a.Batch_Id == batchId && a.Instructor_User_Id == instructor.UserId).FirstOrDefault();
                var moduleUrl = $"{clientUrl}#!/classroom/create/{moduleAndBatchInstrcutors.skillId}/{moduleAndBatchInstrcutors.module.Module_ID}/4/{encodedMetaString}";
                if (existingInstructor == null)
                {
                    var newInstructor = Db.Module_Batch_Instructors.Create();
                    newInstructor.Batch_Id = batchId;
                    newInstructor.Module_Id = instructor.moduleId;
                    newInstructor.Instructor_User_Id = instructor.UserId;
                    newInstructor.Updated_On = DateTime.UtcNow;
                    newInstructor.Instructor_Rating = 0; // Setting 0 as default
                    Db.Module_Batch_Instructors.Add(newInstructor);

                    var isSessionLevelInvite = batchSessions.Any() && optimizeEmailsForOutlook;

                    var newInstructorDetail = new User
                    {
                        UserId = newInstructor.Instructor_User_Id,
                        Email = newInstructor.Users.Email,
                        LastName = newInstructor.Users.Last_Name,
                        FirstName = newInstructor.Users.First_Name
                    };

                    if (isSessionLevelInvite)
                    {
                        batchSessions.ForEach(batchSession =>
                        {
                            var batchRequestCopy = JsonConvert.DeserializeObject<ModuleBatchRequest>(JsonConvert.SerializeObject(moduleBatchRequest));
                            var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                            var batchRequestSession = new ModuleBatchRequest
                            {
                                batchMetaData = batchRequestCopy.batchMetaData,
                                batchId = batchRequestCopy.batchId,
                                moduleId = batchRequestCopy.moduleId,
                                batchStartDate = currentSession?.sessionStartDate,
                                batchEndDate = currentSession?.sessionEndDate,
                                batchName = batchRequestCopy?.batchName,
                                iltBatchSessions = new List<ILTBatchSession> { currentSession }
                            };
                            var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                            var emailNotification = DBModuleEntityHelper.getEmailNotificationsForLearner(
                                newInstructorDetail,
                                true,
                                batchSession.sessionName,
                                moduleRecord.Module_Description,
                                imageUrl,
                                moduleUrl,
                                moduleAndBatchInstrcutors.skillName,
                                batchRequestSession,
                                new List<ILTBatchSessionRecord> { batchSession },
                                sessionJoinDetails,
                                sessionJoinDetail?.joinUrl,
                                null,
                                timeZoneKey,
                                organizerEmail,
                                dbPointer,
                                optimizeEmailsForOutlook
                            );
                            instructorEmailNotifications.AddRange(emailNotification);
                        });
                    }
                    else
                    {
                        instructorEmailNotifications.AddRange(DBModuleEntityHelper.getEmailNotificationsForLearner(
                            newInstructorDetail,
                            true,
                            moduleRecord.Module_Name,
                            moduleRecord.Module_Description,
                            imageUrl,
                            moduleUrl,
                            moduleAndBatchInstrcutors.skillName,
                            moduleBatchRequest,
                            batchSessions,
                            sessionJoinDetails,
                            string.Empty,
                            null,
                            timeZoneKey,
                            organizerEmail,
                            dbPointer,
                            optimizeEmailsForOutlook,
                            null
                        ));
                    }
                }
                else
                {
                    var existingInstructorDetail = new User
                    {
                        UserId = existingInstructor.Instructor_User_Id,
                        Email = existingInstructor.Users.Email,
                        LastName = existingInstructor.Users.Last_Name,
                        FirstName = existingInstructor.Users.First_Name
                    };
                    if (triggerBatchUpdate || (moduleBatchRequest.batchStartDate != oldBatch.Batch_Start_Date || moduleBatchRequest.batchEndDate != oldBatch.Batch_End_Date || batchMeta.venue != oldbatchMeta.venue))
                    {
                        var isSessionLevelInvite = batchSessions.Any() && optimizeEmailsForOutlook;

                        if (isSessionLevelInvite)
                        {
                            batchSessions.ForEach(batchSession =>
                            {
                                var batchRequestCopy = JsonConvert.DeserializeObject<ModuleBatchRequest>(JsonConvert.SerializeObject(moduleBatchRequest));
                                var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                                var batchRequestSession = new ModuleBatchRequest
                                {
                                    batchMetaData = batchRequestCopy.batchMetaData,
                                    batchId = batchRequestCopy.batchId,
                                    moduleId = batchRequestCopy.moduleId,
                                    batchStartDate = currentSession?.sessionStartDate,
                                    batchEndDate = currentSession?.sessionEndDate,
                                    batchName = batchRequestCopy?.batchName,
                                    iltBatchSessions = new List<ILTBatchSession> { currentSession }
                                };
                                var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                                var emailNotification = DBModuleEntityHelper.getEmailNotificationsForLearner(
                                    existingInstructorDetail,
                                    true,
                                    batchSession.sessionName,
                                    moduleRecord.Module_Description,
                                    imageUrl,
                                    moduleUrl,
                                    moduleAndBatchInstrcutors.skillName,
                                    batchRequestSession,
                                    new List<ILTBatchSessionRecord> { batchSession },
                                    sessionJoinDetails,
                                    sessionJoinDetail?.joinUrl,
                                    null,
                                    timeZoneKey,
                                    organizerEmail,
                                    dbPointer,
                                    optimizeEmailsForOutlook
                                );
                                reScheduleEmailNotifications.AddRange(emailNotification);
                            });
                        }
                        else
                        {
                            reScheduleEmailNotifications.AddRange(DBModuleEntityHelper.getEmailNotificationsForLearner(
                                existingInstructorDetail,
                                true,
                                moduleRecord.Module_Name,
                                moduleRecord.Module_Description,
                                imageUrl,
                                moduleUrl,
                                moduleAndBatchInstrcutors.skillName,
                                moduleBatchRequest,
                                batchSessions,
                                sessionJoinDetails,
                                string.Empty,
                                null,
                                timeZoneKey,
                                organizerEmail,
                                dbPointer,
                                optimizeEmailsForOutlook,
                                null
                            ));
                        }
                    }
                }
            }

            if (moduleBatchRequest.batchStatus == (int)ModuleStates.PUBLISHED || moduleBatchRequest.batchStatus == (int)ModuleStates.COMPLETED)
            {
                var trainingMaterials = new List<ActivityEntityDTO>();
                if (reScheduleEmailNotifications.Count > 0 || instructorEmailNotifications.Count > 0)
                {
                    trainingMaterials = DBModuleEntityHelper.getIltActivitiesUnderSection(dbPointer, moduleRecord.Module_ID, (int)ActivityMappingTypes.TRAINING_MATERIAL);
                }
                if (instructorEmailNotifications.Count > 0)
                {
                    var instructorInviteNotificationData = new ClassroomInstructorInvite
                    {
                        moduleId = moduleRecord.Module_ID,
                        moduleName = moduleRecord.Module_Name,
                        skillId = moduleRecord.Skill_ID,
                        programId = moduleAndBatchInstrcutors.programId,
                        moduleType = moduleRecord.Module_Type,
                        programName = moduleAndBatchInstrcutors.programName,
                        skillName = moduleAndBatchInstrcutors.skillName,
                        batchDate = (!moduleBatchRequest.batchStartDate.HasValue) ? LocaleConstants.TO_BE_ANNOUNCED : startTimeLocal.ToString("dd MMM,yyyy hh:mm tt")
                    };
                    var userIds = instructorEmailNotifications.Select(a => a.userId).ToList();
                    instructorInviteNotificationData.PrepareAndInsertNotifications<ClassroomInstructorInvite>(userIds, moduleRecord.Module_ID, dbPointer, accessTokenString);
                    instructorEmailNotifications.ForEach(notification =>
                    {
                        notification.activities = trainingMaterials;
                    });
                    await DBModuleEntityHelper.sendClassroomNotifications(instructorEmailNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_ADDED, dbPointer);
                }
                if (reScheduleEmailNotifications.Count > 0)
                {
                    var instructorBatchDetailChangedData = new ClassroomInstructorBatchDetailChanged
                    {
                        moduleId = moduleRecord.Module_ID,
                        moduleName = moduleRecord.Module_Name,
                        skillId = moduleRecord.Skill_ID,
                        programId = moduleAndBatchInstrcutors.programId,
                        programName = moduleAndBatchInstrcutors.programName,
                        skillName = moduleAndBatchInstrcutors.skillName
                    };
                    var userIds = reScheduleEmailNotifications.Select(a => a.userId).ToList();
                    instructorBatchDetailChangedData.PrepareAndInsertNotifications<ClassroomInstructorBatchDetailChanged>(userIds, moduleRecord.Module_ID, dbPointer, accessTokenString);
                    reScheduleEmailNotifications.ForEach(notification =>
                    {
                        notification.activities = trainingMaterials;
                    });
                    await DBModuleEntityHelper.sendClassroomNotifications(reScheduleEmailNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_BATCH_UPDATE, dbPointer);
                }
            }
            return true;
        }

        [HttpPost, Route("api/module/deleteModuleBatches")]
        public async Task<bool> deleteModuleBatches(BatchStatusUpdateRequest batchStatusUpdateRequest)
        {
            var allBatches = (from batchRow in Db.Module_Batches
                              where batchRow.Module_Id == batchStatusUpdateRequest.moduleId
                              select batchRow);

            var updateReqBatches = allBatches.Where(batch => batchStatusUpdateRequest.batchIds.Contains(batch.Batch_Id));
            // Added this to log batch names in Auditlog
            var batchNameDictionary = updateReqBatches.ToDictionary(batch => batch.Batch_Id, batch => batch.Batch_Name);
            if (updateReqBatches.Any())
            {

                var nominationInvitees = (from invitee in Db.Module_Nomination_Invitees
                                          join batchId in batchStatusUpdateRequest.batchIds
                                          on invitee.Batch_Id equals batchId
                                          where
                                          invitee.Module_Id == batchStatusUpdateRequest.moduleId
                                          select invitee);
                Db.Module_Nomination_Invitees.RemoveRange(nominationInvitees);

                var batchModuleSkillDetail = updateReqBatches.Select(a => new
                {
                    module = a.Modules,
                    skill = a.Modules.Skills
                }).FirstOrDefault();
                var allBatchesList = allBatches.ToList();
                var batchInstructors = (from instructor in Db.Module_Batch_Instructors
                                        join batchId in batchStatusUpdateRequest.batchIds
                                        on instructor.Batch_Id equals batchId
                                        where
                                        instructor.Module_Id == batchStatusUpdateRequest.moduleId
                                        select new ModuleBatchInstructor
                                        {
                                            batchId = instructor.Batch_Id,
                                            instructorId = instructor.Instructor_User_Id
                                        }).ToList();

                var batchParticipants = await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetBatchParticipants), queries =>
                {
                    return _dapperHelper.QueryListAsync<BatchParticipantWithEnrollmentMode>(queries, new
                    {
                        batchIds = JsonConvert.SerializeObject(batchStatusUpdateRequest.batchIds),
                        batchStatusUpdateRequest.moduleId
                    }, dbPointer);
                });

                var batchParticipantIds = batchParticipants.Select(a => a.UserId).ToList();

                var moduleBatchAudiences = (from audience in Db.Module_Audiences
                                            join participantId in batchParticipantIds
                                            on audience.User_Id equals participantId
                                            where
                                            audience.Module_ID
                                            == batchStatusUpdateRequest.moduleId
                                            select audience);

                var batchUsers = moduleBatchAudiences.Select(a =>
                    new MinimalisticUser
                    {
                        Email = a.Users.Email,
                        UserId = a.Users.User_Id
                    }).ToList();

                var batchSessions = (from batchSession in Db.Batch_Sessions
                                     join batchId in batchStatusUpdateRequest.batchIds
                                     on batchSession.Batch_id equals batchId
                                     where
                                     batchSession.Module_Id == batchStatusUpdateRequest.moduleId
                                     select batchSession).ToList();

                if (batchSessions.Any())
                {
                    var sessionIds = batchSessions.Select(a => a.Module_SessionRecord_Id).ToList();
                    await DeleteBatchSession(batchStatusUpdateRequest.moduleId, sessionIds, batchUsers);
                }

                await HandlePublishedBatches(
                    batchModuleSkillDetail.module.Module_State,
                    updateReqBatches.ToList(),
                    batchParticipants,
                    batchInstructors,
                    batchSessions,
                    batchStatusUpdateRequest.moduleId,
                    batchModuleSkillDetail.module.Module_Image_URL,
                    batchModuleSkillDetail.skill.Skill_ID,
                    batchModuleSkillDetail.module.Module_Name);

                var isSurveySubmissionImportant = DBEntityHelper.isCompletionOnlyOnSurveySubmission(Db);
                List<int> usersToUpdateTimeSpent = new List<int>();
                List<int> usersToRemoveFromModule = new List<int>();
                var surveyDetails = DBEntityHelper.getSurveyDetailsOfModule(dbPointer, batchStatusUpdateRequest.moduleId, batchUsers.Select(a => a.UserId).ToList(), accessTokenString);
                var dbSaveNeeded = nominationInvitees.Any();
                bool isAttendanceImportant = DBEntityHelper.isSessionAttendancesAreImportant(Db);
                foreach (var currAudience in moduleBatchAudiences)
                {
                    var currentAudienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(currAudience.Audience_Metadata);
                    var currentParticipantionLog = JsonConvert.DeserializeObject<ClassRoomParticipationLog>(currAudience.Participation_Log);

                    if (currentAudienceMeta.additionalBatches.Count() > 0)
                    {
                        dbSaveNeeded = true;
                        var currAudienceBatchIds = currentAudienceMeta.additionalBatches.Select(m => m.batchId).ToList();
                        while (batchStatusUpdateRequest.batchIds.Contains(currentAudienceMeta.batchId) || batchStatusUpdateRequest.batchIds.Any(t => currAudienceBatchIds.Contains(t)))
                        {
                            if (currentAudienceMeta.additionalBatches.Count() > 0)
                            {
                                if (batchStatusUpdateRequest.batchIds.Contains(currentAudienceMeta.batchId))
                                {
                                    currentAudienceMeta.removeUserFromBatch();
                                    currAudience.Audience_Metadata = JsonConvert.SerializeObject(currentAudienceMeta);

                                    currentParticipantionLog.removeUserBatchParticipationLog();
                                    currAudience.Participation_Log = JsonConvert.SerializeObject(currentParticipantionLog);

                                    bool isPresentAndSurveySubmitted = DBEntityHelper.checkAttendencStatus(Db, currentParticipantionLog, isAttendanceImportant);
                                    var currentBatchDetails = allBatchesList.Where(a => a.Batch_Id == currentAudienceMeta.batchId).Select(a => a).FirstOrDefault();
                                    if (currentBatchDetails != null)
                                    {
                                        if (isSurveySubmissionImportant && surveyDetails.isSurveyAvailable && isPresentAndSurveySubmitted)
                                        {
                                            isPresentAndSurveySubmitted = surveyDetails.userSubmissionStatus.Where(a => a.userId == currAudience.User_Id && a.runEntityId == currentAudienceMeta.batchId).Any();
                                        }
                                        if (isPresentAndSurveySubmitted)
                                        {
                                            currAudience.Is_Complete = true;
                                            currAudience.Completed_On = currentBatchDetails.Batch_End_Date;
                                            currAudience.Completion_Percentage = 100;
                                            currAudience.Started_On = currentBatchDetails.Batch_Start_Date;
                                            usersToUpdateTimeSpent.Add(currAudience.User_Id);

                                        }
                                        else
                                        {
                                            currAudience.Is_Complete = false;
                                            currAudience.Completed_On = null;
                                            currAudience.Completion_Percentage = 0;
                                            currAudience.Cumulative_Time_Spent = 0;
                                            currAudience.Started_On = null;
                                        }
                                    }
                                }
                                else
                                {
                                    currentAudienceMeta.additionalBatches = currentAudienceMeta.additionalBatches.Where(a => !batchStatusUpdateRequest.batchIds.Contains(a.batchId)).ToList();
                                    currAudience.Audience_Metadata = JsonConvert.SerializeObject(currentAudienceMeta);

                                    currentParticipantionLog.additionalParticipationLogs = currentParticipantionLog.additionalParticipationLogs.Where(b => !batchStatusUpdateRequest.batchIds.Contains(b.batchId)).ToList();
                                    currAudience.Participation_Log = JsonConvert.SerializeObject(currentParticipantionLog);
                                }
                                currentAudienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(currAudience.Audience_Metadata);

                            }
                            else
                            {
                                usersToRemoveFromModule.Add(currAudience.User_Id);
                                break;
                            }
                            currAudienceBatchIds = currentAudienceMeta.additionalBatches.Select(m => m.batchId).ToList();
                        }
                    }
                    else
                    {
                        usersToRemoveFromModule.Add(currAudience.User_Id);
                    }
                }
                if (dbSaveNeeded)
                {
                    Db.SaveChanges();
                }

                DeleteModuleBatchesAndInstructors(batchStatusUpdateRequest.batchIds, batchStatusUpdateRequest.moduleId);

                DeleteFileAttachmentsOfBatches(batchStatusUpdateRequest.batchIds);

                if (usersToRemoveFromModule.Any())
                {
                    var userRemoveChunks = AppHelpers.ListPartitionToChunks(usersToRemoveFromModule, 1000);
                    foreach (var userRemoveChunk in userRemoveChunks)
                    {
                        using (var dbCon = new Skilltron_ClientConnection(dbPointer))
                        {
                            DynamicParameters queryParameters = new DynamicParameters();
                            queryParameters.Add("@userIdsJson", JsonConvert.SerializeObject(userRemoveChunk));
                            queryParameters.Add("@moduleId", batchStatusUpdateRequest.moduleId);
                            queryParameters.Add("@isAutoReset", false);
                            queryParameters.Add("@isUnenrollment", true);

                            dbCon.Database.Connection.Query("SelfPacedAudienceBulkReset", queryParameters, commandType: CommandType.StoredProcedure);
                            dbCon.Dispose();
                        }
                    }
                }

                var moduleAudiencesList = moduleBatchAudiences.Where(aud => !usersToRemoveFromModule.Contains(aud.User_Id)).ToList();
                var subscribers = IOCContainer.getAll<IApplicationEvents>();
                TaskWithContext.Run(async () =>
                {
                    foreach (var currAudience in moduleAudiencesList)
                    {
                        if (currAudience.Is_Complete)
                        {
                            try
                            {
                                foreach (var s in subscribers)
                                {
                                    s.onClassroomModuleCompleted(new MinimalisticUser
                                    {
                                        UserId = currAudience.User_Id,
                                        dbPointer = dbPointer
                                    }, currAudience.Module_ID);
                                }
                            }
                            catch (Exception ex)
                            {
                                LogHelper.logError("deleteModuleBatches: Certificate Event Calling failed", ex, new
                                {
                                    userId = currAudience.User_Id,
                                    moduleId = currAudience.Module_ID
                                }, dbPointer);
                            }
                        }
                    }
                    DBModuleEntityHelper.checkAudienceBatchAndSetTimeSpent(batchStatusUpdateRequest.moduleId, usersToUpdateTimeSpent, dbPointer);
                });
                TaskWithContext.Run(() =>
                {
                    IOCContainer
                    .getAll<IModuleEvents>()
                        .ToList()
                        .ForEach(s => s.onModuleUpdate(dbPointer, batchModuleSkillDetail.module.Module_ID));
                });

                await DBEntityHelper.updateModuleChangeInJourneyInSeparateThread(batchStatusUpdateRequest.moduleId, true, dbPointer);
                // Auditlog for classroom batches
                var auditlogEvent = AuditLogEvents.BATCHDELETION;
                var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
                var userName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : "");
                var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
                foreach(var batchId in batchStatusUpdateRequest.batchIds)
                {
                    var auditRequest = new
                    {
                        auditEvent = auditlogEvent.ToString(),
                        auditLogInfo = new
                        {
                            batchId,
                            actionDetail = $"{terminology.batch} - {batchNameDictionary[batchId]} was deleted by {userName}",
                            batchName = Regex.Replace(batchNameDictionary[batchId].ToLower(), @"\s", "")
                        },
                        performedBy = userId,
                        performedByName = userName,
                        performedOn = DateTime.UtcNow,
                        dbPointer,
                        uniqueIdentifier = null as string
                    };
                    await AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                }
                return true;
            }

            return false;
        }

        private void DeleteModuleBatchesAndInstructors(List<int> batchIds, int moduleId)
        {
            _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.DeleteModuleBatchesAndInstructors), queries =>
            {
                return _dapperHelper.Execute(queries, new
                {
                    batchIds = JsonConvert.SerializeObject(batchIds),
                    moduleId
                }, dbPointer);
            });
        }

        private void DeleteFileAttachmentsOfBatches(List<int> batchIds)
        {
            var batchAttachments = (from fileAttachment in Db.File_Attachments
                                    where fileAttachment.Attachment_Context_Type == (int)ContextTypes.BATCH_ATTACHMENT
                                    && batchIds.Contains(fileAttachment.Attachment_Context_Id)
                                    select fileAttachment).ToList();
            if (batchAttachments.Any())
            {
                var ioHelper = AppHelpers.getIoHelper();
                var fileUrlsToDelete = batchAttachments.Where(b => !string.IsNullOrEmpty(b.Orginal_File_Url)).Select(a => a.Orginal_File_Url).ToList();
                fileUrlsToDelete.ForEach(url => ioHelper.moveFilestoDeletedStorage(url, true));
                Db.File_Attachments.RemoveRange(batchAttachments);
            }
        }

        private async Task HandlePublishedBatches(int moduleState,
            List<Module_Batches> batches,
            List<BatchParticipantWithEnrollmentMode> batchParticipants,
            List<ModuleBatchInstructor> batchInstructors,
            List<Batch_Sessions> batchSessions,
            int moduleId,
            string imageUrl,
            int skillId,
            string moduleName
            )
        {
            if (moduleState == (int)ModuleStates.PUBLISHED
                    || moduleState == (int)ModuleStates.COMPLETED)
            {
                // Omitting Batch Deletion event types as notifications appear inconsistently.
                List<int> moduleNotificationTypes = new List<int> {
                        (int)NotificationEventTypes.CLASSROOM_INVITED,
                        (int)NotificationEventTypes.CLASSROOM_BATCH_COMPLETED,
                        (int)NotificationEventTypes.CLASSROOM_INSTRUCTOR_BATCH_DETAIL_CHANGED,
                        (int)NotificationEventTypes.CLASSROOM_LEARNER_BATCH_DETAIL_CHANGED,
                        (int)NotificationEventTypes.CLASSROOM_INSTRUCTOR_INVITED,
                        (int)NotificationEventTypes.CLASSROOM_ENROLLMENT_CHANGED,
                        (int)NotificationEventTypes.CLASSROOM_BATCH_SPACE_AVAILABLE,
                        (int)NotificationEventTypes.CLASSROOM_PUBLISHED_IN_SKILL,
                        (int)NotificationEventTypes.CLASSROOM_NOMINATION_PUBLISHED
                    };
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                var publishedBatches = batches.Where(a => a.Batch_Status == (int)ModuleStates.PUBLISHED || a.Batch_Status == (int)ModuleStates.COMPLETED).ToList();

                if (publishedBatches.Any())
                {
                    var participantsChunk = AppHelpers.ListPartitionToChunks(batchParticipants, 1000);

                    foreach (var chunk in participantsChunk)
                    {
                        await DBModuleEntityHelper.PrepareBatchDeletionEmailPayloadAndSend(publishedBatches,
                        chunk,
                        batchInstructors,
                        batchSessions,
                        moduleId,
                        imageUrl,
                        dbPointer);
                    }
                }

                var batchParticipantIds = batchParticipants.Select(a => a.UserId).ToList();
                batchParticipantIds.AddRange(batchInstructors.Select(a => a.instructorId).ToList());

                var participantIdsChunk = AppHelpers.ListPartitionToChunks(batchParticipantIds, 1000);

                foreach (var chunk in participantIdsChunk)
                {
                    await NotificationService.RemoveNotification(dbPointer, userId, chunk, moduleNotificationTypes, moduleId, accessTokenString);
                }

                var learnerBatchDeleteEventData = new ClassroomLearnerBatchDeleted
                {
                    moduleId = moduleId,
                    moduleName = moduleName,
                    skillId = skillId
                };
                learnerBatchDeleteEventData.PrepareAndInsertNotifications<ClassroomLearnerBatchDeleted>(batchParticipants.Select(a => a.UserId).ToList(), moduleId, dbPointer, accessTokenString);

                var instructorBatchDeleteEventData = new ClassroomInstructorBatchDeleted
                {
                    moduleId = moduleId,
                    moduleName = moduleName,
                    skillId = skillId
                };
                instructorBatchDeleteEventData.PrepareAndInsertNotifications<ClassroomInstructorBatchDeleted>(batchInstructors.Select(a => a.instructorId).ToList(), moduleId, dbPointer, accessTokenString);

                var batchIds = batches.Select(a => a.Batch_Id).ToList();
                await DBModuleEntityHelper.deleteEvaluationRunsOfModuleBatches(batchIds, dbPointer, moduleId, accessTokenString);
            }
        }

        [HttpGet, Route("api/module/deleteModuleBatch/{moduleId}/{batchId}")]
        public async Task<bool> deleteModuleBatch(int moduleId, int batchId)
        {
            var batch = (from batchRow in Db.Module_Batches
                         where batchRow.Batch_Id == batchId && batchRow.Module_Id == moduleId
                         select batchRow);
            var batchRecord = batch.FirstOrDefault();
            if (batchRecord != null)
            {
                var module = batchRecord.Modules;
                var skill = batchRecord.Modules.Skills;
                var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchRecord.Batch_MetaData);

                var batchInstructors = (from instructor in Db.Module_Batch_Instructors
                                        where instructor.Batch_Id == batchRecord.Batch_Id
                                        select instructor).ToList();

                var batchParticipantIds = (from audience in Db.Classroom_Module_Users where audience.Module_Id == moduleId && audience.batch_id == batchId select audience.User_Id).ToList();

                var moduleBatchAudiences = (from audience in Db.Module_Audiences
                                            where audience.Module_ID == moduleId && batchParticipantIds.Contains(audience.User_Id)
                                            select audience);

                var batchAttachments = (from fileAttachment in Db.File_Attachments
                                        where fileAttachment.Attachment_Context_Type == (int)ContextTypes.BATCH_ATTACHMENT
                                        && batchId == fileAttachment.Attachment_Context_Id
                                        select fileAttachment).ToList();
                if (batchAttachments.Any())
                {
                    var ioHelper = AppHelpers.getIoHelper();
                    var fileUrlsToDelete = batchAttachments.Where(b => !string.IsNullOrEmpty(b.Orginal_File_Url)).Select(a => a.Orginal_File_Url).ToList();
                    fileUrlsToDelete.ForEach(url => ioHelper.moveFilestoDeletedStorage(url, true));
                    Db.File_Attachments.RemoveRange(batchAttachments);
                }

                var batchSessions = (from batchSession in Db.Batch_Sessions where batchSession.Batch_id == batchId select batchSession).ToList();
                if (batchSessions.Any())
                {
                    var sessionIds = batchSessions.Select(a => a.Module_SessionRecord_Id).ToList();
                    var batchUsers = moduleBatchAudiences.Select(a => new MinimalisticUser { Email = a.Users.Email, UserId = a.Users.User_Id }).ToList();
                    await DeleteBatchSession(moduleId, sessionIds, batchUsers);
                }

                if (batchRecord.Batch_Status == (int)ModuleStates.PUBLISHED || batchRecord.Batch_Status == (int)ModuleStates.COMPLETED)
                {
                    List<int> moduleNotificationTypes = new List<int> {
                        (int)NotificationEventTypes.CLASSROOM_INVITED,
                        (int)NotificationEventTypes.CLASSROOM_BATCH_COMPLETED,
                        (int)NotificationEventTypes.CLASSROOM_INSTRUCTOR_BATCH_DETAIL_CHANGED,
                        (int)NotificationEventTypes.CLASSROOM_LEARNER_BATCH_DETAIL_CHANGED,
                        (int)NotificationEventTypes.CLASSROOM_INSTRUCTOR_INVITED,
                        (int)NotificationEventTypes.CLASSROOM_ENROLLMENT_CHANGED,
                        (int)NotificationEventTypes.CLASSROOM_INSTRUCTOR_BATCH_DELETED,
                        (int)NotificationEventTypes.CLASSROOM_LEARNER_BATCH_DELETED,
                        (int)NotificationEventTypes.CLASSROOM_BATCH_SPACE_AVAILABLE,
                        (int)NotificationEventTypes.CLASSROOM_PUBLISHED_IN_SKILL,
                        (int)NotificationEventTypes.CLASSROOM_NOMINATION_PUBLISHED
                    };
                    var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                    var notificationsToBeSent = DBEntityHelper.getClassRoomDeletionNotifications(Db, currUser, dbPointer, moduleBatchAudiences, module, skill, batch);

                    var deletionNofications = notificationsToBeSent.participantNotifications;
                    var instructorDeletionNotifications = notificationsToBeSent.instructorNotifications;

                    var notificationsToBeDeletedUserIds = deletionNofications.Select(a => a.userId).ToList();
                    notificationsToBeDeletedUserIds.AddRange(notificationsToBeSent.instructorNotifications.Select(a => a.userId));
                    //if (notificationsToBeDeletedUserIds.Any())
                    //{
                    //    foreach (var userId in notificationsToBeDeletedUserIds)
                    //    {
                    //        foreach (var eventType in moduleNotificationTypes)
                    //        {
                    //            await NotificationService.RemoveNotification(dbPointer, userId, module.Module_ID, eventType, accessTokenString);
                    //        }
                    //    }
                    //}

                    if (deletionNofications.Count() > 0)
                    {
                        var learnerBatchDeleteEventData = new ClassroomLearnerBatchDeleted
                        {
                            moduleId = moduleId,
                            moduleName = module.Module_Name,
                            skillId = module.Skill_ID
                        };
                        var userIds = deletionNofications.Select(a => a.userId).ToList();
                        learnerBatchDeleteEventData.PrepareAndInsertNotifications<ClassroomLearnerBatchDeleted>(userIds, moduleId, dbPointer, accessTokenString);
                        await DBModuleEntityHelper.sendClassroomNotifications(deletionNofications, (int)EmailTemplateTypes.CLASSROOM_MODULE_BATCH_DELETED_NOTIFICATION, dbPointer);
                    }
                    if (instructorDeletionNotifications.Count > 0)
                    {
                        var instructorBatchDeleteEventData = new ClassroomInstructorBatchDeleted
                        {
                            moduleId = moduleId,
                            moduleName = module.Module_Name,
                            skillId = module.Skill_ID
                        };
                        var userIds = instructorDeletionNotifications.Select(a => a.userId).ToList();
                        instructorBatchDeleteEventData.PrepareAndInsertNotifications<ClassroomInstructorBatchDeleted>(userIds, moduleId, dbPointer, accessTokenString);

                        await DBModuleEntityHelper.sendClassroomNotifications(instructorDeletionNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_BATCH_DELETE, dbPointer);
                    }
                }

                Db.Module_Batch_Instructors.RemoveRange(batchInstructors);
                Db.Module_Audiences.RemoveRange(moduleBatchAudiences);
                Db.Module_Batches.Remove(batchRecord);
                Db.SaveChanges();
            }
            TaskWithContext.Run(() =>
            {
                IOCContainer
                  .getAll<IModuleEvents>()
                  .ToList()
                  .ForEach(s => s.onModuleUpdate(dbPointer, moduleId));
            });

            return true;
        }

        private async Task DeleteBatchSession(int moduleId, List<int> sessionIds, List<MinimalisticUser> users)
        {
            if (sessionIds.Any())
            {
                await DeleteBatchSessionsFromDb(moduleId, sessionIds);
                LiveSessionEntityHelper.DeleteLiveSessionModuleAudiences(
                    Db,
                    dbPointer,
                    accessTokenString,
                    users,
                    sessionIds,
                    getGraphAccessToken());
                await LiveSessionEntityHelper.DeleteLiveSessionToEntityMappings(
                    dbPointer,
                    userId,
                    sessionIds);
                await DBModuleEntityHelper.RemoveSessionMeetings(Db, sessionIds, userId);
            }
        }

        private async Task DeleteBatchSessionsFromDb(int moduleId, List<int> sessionIds)
        {
            await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.DeleteBatchSessions), queries =>
            {
                return _dapperHelper.ExecuteAsync(queries, new
                {
                    moduleId,
                    sessionIds = JsonConvert.SerializeObject(sessionIds)
                }, dbPointer);
            });
        }

        private List<ILTBatchSession> DecodeSessionDetailsForEncryptedDB(List<ILTBatchSession> sessions)
        {
            var userIds = new HashSet<int>();
            sessions.ForEach(session =>
            {
                userIds.Add(session.creator.UserId);
                if(session.presenters != null)
                {
                    session.presenters.ForEach(p =>
                    {
                        userIds.Add(p.UserId);
                        if(p.Updated_By_UserId > 0)
                        {
                            userIds.Add(p.Updated_By_UserId);
                        }
                    });
                }
            });
            var userDetails = DBEntityHelper.GetUserDetailsWithEmail(dbPointer, userIds.ToList(), true);
            var usersDict = new Dictionary<int, MinimalisticUser>();
            userDetails.ForEach(user =>
            {
                user.UserName = user.UserName.Decode();
                usersDict.Add(user.UserId, user);
            });
            sessions.ForEach(session =>
            {
                var creator = usersDict[session.creator.UserId];
                if (creator != null)
                {
                    session.creator.UserName = creator.UserName;
                    session.creator.FirstName = creator.FirstName;
                    session.creator.LastName = creator.LastName;
                    session.creator.Email = creator.Email;
                }
                if(session.presenters != null)
                {
                    session.presenters.ForEach(p =>
                    {
                        var presenter = usersDict[p.UserId];
                        if (presenter != null)
                        {
                            p.UserName = presenter.UserName;
                            p.FirstName = presenter.FirstName;
                            p.LastName = presenter.LastName;
                            p.Email = presenter.Email;
                            if (p.Updated_By_UserId > 0)
                            {
                                var updatedBy = usersDict[p.Updated_By_UserId];
                                if(updatedBy != null)
                                {
                                    p.Updated_By = $"{updatedBy.FirstName} {updatedBy.LastName}";
                                }
                            }
                        }
                    });
                }
                session.attendanceMarkedBy = string.IsNullOrEmpty(session.attendanceMarkedBy) ? string.Empty : session.attendanceMarkedBy.Decode();
            });
            return sessions;
        }

        /// <summary>
        /// Endpoint to get module batches
        /// </summary>
        /// <param name="moduleId"></param>
        /// <returns></returns>
        [HttpGet, Route("api/module/getModuleBatches/{moduleId}")]
        public List<ModuleBatchRequest> GetModuleBatchesOptimized(int moduleId, [FromUri]bool excludeDraftBatches = false)
        {
            var ioHelper = AppHelpers.getIoHelper();
            int currentUserContext = int.TryParse(Request.GetQueryString("currentUserContext"), out currentUserContext) ? currentUserContext : (int)UserContexts.SKILLMASTER;
            int offSet = int.TryParse(Request.GetQueryString("offset"), out offSet) ? offSet : 0;
            int fetchCount = int.TryParse(Request.GetQueryString("fetchCount"), out fetchCount) ? fetchCount : 0;
            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);

            string sqlQuery;
            object parameters;

            if (currentUserContext == (int)UserContexts.SKILLMASTER)
            {
                sqlQuery = SQLFileConstants.GetModuleBatchesForSkillmaster;
            }
            else
            {
                sqlQuery = SQLFileConstants.GetModuleBatchesForLearner;
            }

            parameters = new
            {
                moduleId,
                userId,
                excludeDraftBatches = excludeDraftBatches ? 1 : 0,
                skipCount = offSet,
                fetchCount,
                isUserNameEncoded
            };
            
            SqlMapper.AddTypeHandler(new CustomTypeHandler<SessionCreator>());
            SqlMapper.AddTypeHandler(new ListOfObjectTypeHandler<SessionInstructor>());

            var moduleBatchResults = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(sqlQuery), queries =>
            {
                return _dapperHelper.QueryList<ModuleBatchResultDTO>(queries, parameters, dbPointer);
            });

            var moduleBatchesToReturn = moduleBatchResults.AsParallel().Select(batch => {
                var batchAttachments = ParseJsonArray<FileAttachment>(batch.attachments);
                batchAttachments.ForEach(attachment => {
                    attachment.fileUrl = ioHelper.getSharedAccessUrl(attachment.fileUrl);
                });

                return new ModuleBatchRequest
                {
                    batchId = batch.batchId,
                    batchName = batch.batchName,
                    batchStartDate = batch.batchStartDate,
                    batchAuthorId = batch.batchAuthorId,
                    batchEndDate = batch.batchEndDate,
                    batchMetaData = batch.batchMetaData,
                    batchStatus = batch.batchStatus,
                    moduleId = batch.moduleId,
                    batchInstructors = ParseJsonArray<ModuleBatchInstructor>(batch.batchInstructors),
                    iltBatchSessions = ParseJsonArray<ILTBatchSession>(batch.iltBatchSessions),
                    attachments = batchAttachments
                };
            }).ToList();

            if (isUserNameEncoded)
            {
                foreach (var batch in moduleBatchesToReturn)
                {
                    batch.batchInstructors?.Decode(obj => obj.UserName);
                }
            }

            // Handle live session mappings (minimal remaining post-processing)
            HandleLiveSessionMappings(moduleBatchesToReturn);
            SqlMapper.ResetTypeHandlers();

            return moduleBatchesToReturn;
        }
        /// <summary>
        /// Handle live session mappings
        /// </summary>
        /// <param name="moduleBatchesToReturn"></param>
        private void HandleLiveSessionMappings(List<ModuleBatchRequest> moduleBatchesToReturn)
        {
            //// Check if hybrid classroom is enabled for this client
            //if (!AppHelpers.isHybridClassroomEnabled(Db))
            //{
            //    return; // Skip if live sessions are not enabled
            //}

            // Get all session IDs that need live session mapping
            var sessionIds = moduleBatchesToReturn
                .SelectMany(batch => batch.iltBatchSessions)
                .Where(session => session.moduleSessionRecordId > 0)
                .Select(session => session.moduleSessionRecordId)
                .Distinct()
                .ToList();

            if (!sessionIds.Any())
            {
                return; // No sessions to process
            }

            try
            {
                // Fetch live session mappings from external microservice
                var liveSessionEntityMappings = LiveSessionEntityHelper.GetLiveSessionEntityMappings(
                    Db,
                    dbPointer,
                    accessTokenString,
                    sessionIds);

                if (liveSessionEntityMappings?.Any() == true)
                {
                    // Map live session details to each session
                    foreach (var batch in moduleBatchesToReturn)
                    {
                        foreach (var session in batch.iltBatchSessions)
                        {
                            var liveSessionMapping = liveSessionEntityMappings.FirstOrDefault(
                                mapping => mapping.entityId == session.moduleSessionRecordId);

                            if (liveSessionMapping != null)
                            {
                                // Add live provider details to session
                                session.liveProviderDetail = new LiveProviderDetail
                                {
                                    providerType = liveSessionMapping.liveSessionProviderType,
                                    providerMeetingId = liveSessionMapping.liveSessionProviderId,
                                    mappingMetaData = liveSessionMapping.mappingMetaData
                                };

                                // Parse additional metadata if available
                                if (!string.IsNullOrEmpty(liveSessionMapping.mappingMetaData))
                                {
                                    try
                                    {
                                        var metaData = JsonConvert.DeserializeObject<dynamic>(liveSessionMapping.mappingMetaData);

                                        // Extract common live session properties
                                        if (metaData?.guestUrl != null)
                                            session.liveProviderDetail.guestUrl = metaData.guestUrl;

                                        if (metaData?.registrationUrl != null)
                                            session.liveProviderDetail.registrationUrl = metaData.registrationUrl;

                                        if (metaData?.presentUrl != null)
                                            session.liveProviderDetail.presentUrl = metaData.presentUrl;
                                    }
                                    catch (Exception ex)
                                    {
                                        // Log metadata parsing error but don't fail the request
                                        LogHelper.logError($"Failed to parse live session metadata for session {session.moduleSessionRecordId}: {ex.Message}", ex);
                                    }
                                }
                            }
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                // Log error but don't fail the main request
                LogHelper.logError($"Failed to fetch live session mappings: {ex.Message}", ex);
            }
        }
        /// <summary>
        /// Parse Json Array
        /// </summary>
        /// <typeparam name="T"></typeparam>
        /// <param name="jsonString"></param>
        /// <returns></returns>
        private List<T> ParseJsonArray<T>(string jsonString)
        {
            if (string.IsNullOrEmpty(jsonString) || jsonString == "[]")
                return new List<T>();

            try
            {
                // Configure JSON settings to handle type conversion issues
                var settings = new JsonSerializerSettings
                {
                    Error = (sender, args) => {
                        // Log the error but continue deserialization
                        LogHelper.logError($"JSON deserialization error: {args.ErrorContext.Error.Message}",
                            args.ErrorContext.Error,
                            new { jsonPath = args.ErrorContext.Path, objectType = typeof(T).Name },
                            dbPointer);
                        args.ErrorContext.Handled = true;
                    },
                    TypeNameHandling = TypeNameHandling.None,
                    NullValueHandling = NullValueHandling.Ignore
                };

                return JsonConvert.DeserializeObject<List<T>>(jsonString, settings) ?? new List<T>();
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Failed to parse JSON array to {typeof(T).Name}", ex, new { jsonString }, dbPointer);
                return new List<T>();
            }
        }

        private string GetBaseUrl()
        {
            var request = HttpContext.Current?.Request;
            if (request != null)
            {
                return $"{request.Url.Scheme}://{request.Url.Authority}/";
            }
            return "/"; // Fallback
        }

        [HttpGet, Route("api/module/getAvailableBatches")]
        public dynamic getAvailableBatches()
        {
            int moduleId = Int32.Parse(Request.GetQueryString("moduleId"));
            int currentBatchId = Int32.Parse(Request.GetQueryString("batchId"));
            int currentMode = Int32.Parse(Request.GetQueryString("currentMode"));

            var ioHelper = AppHelpers.getIoHelper();
            var moduleBatches = DBModuleEntityHelper.getModuleBatchesForUserByPermission(Db, new List<int> { moduleId }, userId);

            var moduleParticipants = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetParticipantsInModule), queries =>
            {
                return _dapperHelper.QueryList<Classroom_Module_Users>(queries, new { moduleId }, dbPointer);
            });
            // Getting Future Dated Batches with Draft/Published State
            var moduleBatchesToReturn = moduleBatches.Where(a => (a.batchStartDate > DateTime.UtcNow && (a.batchStatus == (int)ModuleStates.DRAFT
            || a.batchStatus == (int)ModuleStates.PUBLISHED))).ToList();
            var batchesToReturn = new List<dynamic>();
            moduleBatchesToReturn.ForEach(moduleBatch =>
            {
                if (!string.IsNullOrEmpty(moduleBatch.batchMetaData))
                {
                    moduleBatch.batchStartDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.batchStartDate);
                    moduleBatch.batchEndDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.batchEndDate);

                    var batchMetaObject = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatch.batchMetaData);

                    if (currentBatchId == moduleBatch.batchId)
                    {
                        if (currentMode == (int)AudienceEnrollmentMode.CONFIRMED)
                        {
                            if (batchMetaObject.allowWaitList)
                            {
                                batchMetaObject.capacity = "1"; // To ensure checking only the waitlist capacity
                                moduleBatch.batchMetaData = JsonConvert.SerializeObject(batchMetaObject);
                                var batchEntry = getBatchEntry(moduleBatch, moduleParticipants, currentMode, true);
                                if (batchEntry != null)
                                {
                                    batchesToReturn.Add(batchEntry);
                                }
                            }
                        }
                        else
                        {
                            batchMetaObject.allowWaitList = false; // To ensure checking only the confirmed list checking
                            var batchEntry = getBatchEntry(moduleBatch, moduleParticipants, currentMode, true);
                            if (batchEntry != null)
                            {
                                batchesToReturn.Add(batchEntry);
                            }
                        }
                    }
                    else if (!batchMetaObject.isNominationBatch)
                    {
                        var batchEntry = getBatchEntry(moduleBatch, moduleParticipants, currentMode, false);
                        if (batchEntry != null)
                        {
                            batchesToReturn.Add(batchEntry);
                        }
                    }
                }
            });
            return batchesToReturn;
        }

        private dynamic getBatchEntry(ModuleBatches moduleBatch, List<Classroom_Module_Users> moduleParticipants, int currentMode = 0, bool isCurrentBatch = false)
        {
            moduleBatch.batchStartDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.batchStartDate);
            moduleBatch.batchEndDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.batchEndDate);
            var batchMetaObject = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatch.batchMetaData);

            var batchParticipants = moduleParticipants.Where(user => user.batch_id == moduleBatch.batchId);
            if (!batchMetaObject.isNominationBatch)
            {
                if (int.Parse(batchMetaObject.capacity) > 0)
                {
                    var participantsCountInConfirmedMode = moduleParticipants.Count(a => a.batch_id == moduleBatch.batchId && a.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED);
                    if (int.Parse(batchMetaObject.capacity) > participantsCountInConfirmedMode)
                    {
                        var availableSeats = int.Parse(batchMetaObject.capacity) - participantsCountInConfirmedMode;
                        var batch = new
                        {
                            batchId = moduleBatch.batchId,
                            batchName = moduleBatch.batchName,
                            startDate = moduleBatch.batchStartDate,
                            endDate = moduleBatch.batchEndDate,
                            batchMetaObject.venue,
                            availableEnrollmentMode = (int)AudienceEnrollmentMode.CONFIRMED,
                            batchMetaObject.capacity,
                            batchMetaObject.waitlistCapacity,
                            availableSeats,
                            batchParticipants
                        };
                        return batch;
                    }
                    else if (batchMetaObject.allowWaitList)
                    {
                        var participantsCountInWaitingMode = moduleParticipants.Count(a => a.batch_id == moduleBatch.batchId && a.Batch_user_status == (int)AudienceEnrollmentMode.WAITING);

                        if (Int32.Parse(batchMetaObject.waitlistCapacity) > 0)
                        {
                            if ((Int32.Parse(batchMetaObject.waitlistCapacity) > participantsCountInWaitingMode) && (currentMode != (int)AudienceEnrollmentMode.WAITING || !isCurrentBatch))
                            {
                                var availableSeats = int.Parse(batchMetaObject.waitlistCapacity) - participantsCountInWaitingMode;
                                var batch = new
                                {
                                    batchId = moduleBatch.batchId,
                                    batchName = moduleBatch.batchName,
                                    startDate = moduleBatch.batchStartDate,
                                    endDate = moduleBatch.batchEndDate,
                                    batchMetaObject.venue,
                                    availableEnrollmentMode = (int)AudienceEnrollmentMode.WAITING,
                                    batchMetaObject.capacity,
                                    batchMetaObject.waitlistCapacity,
                                    availableSeats,
                                    batchParticipants
                                };
                                return batch;
                            }
                        }
                        else if (currentMode != (int)AudienceEnrollmentMode.WAITING || !isCurrentBatch)
                        {
                            var batch = new
                            {
                                batchId = moduleBatch.batchId,
                                batchName = moduleBatch.batchName,
                                startDate = moduleBatch.batchStartDate,
                                endDate = moduleBatch.batchEndDate,
                                batchMetaObject.venue,
                                availableEnrollmentMode = (int)AudienceEnrollmentMode.WAITING,
                                batchMetaObject.capacity,
                                batchMetaObject.waitlistCapacity,
                                availableSeats = 0,
                                batchParticipants
                            };
                            return batch;
                        }
                    }
                }
                else
                {
                    var batch = new
                    {
                        batchId = moduleBatch.batchId,
                        batchName = moduleBatch.batchName,
                        startDate = moduleBatch.batchStartDate,
                        endDate = moduleBatch.batchEndDate,
                        batchMetaObject.venue,
                        availableEnrollmentMode = (int)AudienceEnrollmentMode.CONFIRMED,
                        batchMetaObject.capacity,
                        batchMetaObject.waitlistCapacity,
                        availableSeats = 0,
                        batchParticipants
                    };
                    return batch;
                }
            }
            return null;
        }

        /// <summary>
        /// Method to remove sessions
        /// </summary>
        /// <param name="sessionIds"></param>
        /// <returns></returns>
        [HttpDelete, Route("api/module/removeBatchSession")]
        public async Task<bool> RemoveBatchSession([FromBody] List<int> sessionIds)
        {
            var sessionRecordList = (from session in Db.Batch_Sessions
                                     where sessionIds.Contains(session.Module_SessionRecord_Id)
                                     select new
                                     {
                                         session,
                                         session.Module_Batches.Modules,
                                         session.Module_Batches,
                                         session.Module_Batches.Modules.Skills.Skill_Name
                                     }).ToList();
            if (sessionRecordList.Any())
            {
                var moduleId = sessionRecordList[0].session.Module_Id;
                await DeleteBatchSessionsFromDb(moduleId, sessionIds);

                var liveSessionToEntityMappings = LiveSessionEntityHelper.GetLiveSessionEntityMappings(
                    Db,
                    dbPointer,
                    accessTokenString,
                    sessionIds);
                var batchId = sessionRecordList[0].session.Batch_id;
                if (liveSessionToEntityMappings.Any())
                {
                    var users = (from clUser in Db.Classroom_Module_Users
                                 join dbUser in Db.Users on clUser.User_Id equals dbUser.User_Id
                                 where clUser.batch_id == batchId
                                 && clUser.Module_Id == moduleId
                                 select new MinimalisticUser { Email = dbUser.Email, UserId = dbUser.User_Id }).ToList();
                    LiveSessionEntityHelper.DeleteLiveSessionModuleAudiences(
                        Db,
                        dbPointer,
                        accessTokenString,
                        users,
                        sessionIds,
                        getGraphAccessToken());

                    await LiveSessionEntityHelper.DeleteLiveSessionToEntityMappings(dbPointer,userId, sessionIds);
                    foreach (var liveSession in liveSessionToEntityMappings)
                    {
                        if(liveSession.liveSessionProviderType == (int)MoocPartners.MS_TEAMS)
                        {
                            LiveMicroServiceHelper.deleteLiveSessionByProvider(liveSession.liveSessionProviderId,liveSession.liveSessionProviderType, dbPointer, accessTokenString, getGraphAccessToken());
                        }
                    }
                }
                checkSessionLogsAndRemove(dbPointer, moduleId, sessionIds);
                await DBModuleEntityHelper.RemoveSessionMeetings(Db, sessionIds, userId);

                TaskWithContext.Run(async () =>
                {
                    using (var Db = new Skilltron_ClientConnection(dbPointer))
                    {
                        if (sessionRecordList.Any())
                        {
                            List<Batch_Sessions> sessions = sessionRecordList.Select(sessionRecord => sessionRecord.session).ToList();
                            var skillName = sessionRecordList[0].Skill_Name;
                            Modules moduleRecord = sessionRecordList[0].Modules;
                            await DBModuleEntityHelper.sendSessionRemoveNotification(dbPointer, batchId, moduleId, sessions, skillName, moduleRecord);
                        }
                    }
                });
            }
            return true;
        }

        /// <summary>
        /// Keeping it for App Usage, will remove once all the app updated without calling this method
        /// </summary>
        [HttpGet, Route("api/module/getClassroomModuleSessions/{moduleId}")]
        public List<ILTBatchSession> getClassroomModuleSessions(int moduleId)
        {
            return new List<ILTBatchSession>();
        }

        [HttpGet, Route("api/module/getBatchesToComplete")]
        public BatchListToComplete getBatchesToComplete()
        {
            int skipCount = int.TryParse(Request.GetQueryString("skipCount"), out skipCount) ? skipCount : 0;
            int takeCount = int.TryParse(Request.GetQueryString("takeCount"), out takeCount) ? takeCount : 10;

            // These will be used when we are moving the logic to Microservice
            DateTime startDate = DateTime.TryParse(Request.GetQueryString("startDate"), out startDate) ? startDate : DateTime.UtcNow;
            DateTime endDate = DateTime.TryParse(Request.GetQueryString("endDate"), out endDate) ? endDate : DateTime.UtcNow;
            bool strictAdherence = false, photoProof = false;
            strictAdherence = bool.TryParse(Request.GetQueryString("strictAdherence"), out strictAdherence);
            photoProof = bool.TryParse(Request.GetQueryString("photoProof"), out photoProof);
            //

            int totalCount = 0;
            var appCompletionBatches = new List<ModuleBatchRequest>();
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                var batchesOfUserQuery = @"GetBatchesToComplete";
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@authorUserId", userId);
                queryParameters.Add("@offset", skipCount);
                queryParameters.Add("@rowCount", takeCount);
                queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                appCompletionBatches = sqlConnection.Query<ModuleBatchRequest>(batchesOfUserQuery, queryParameters, commandType: CommandType.StoredProcedure).ToList();

                totalCount = queryParameters.Get<int>("@totalCount");
            }
            appCompletionBatches.ForEach(batch =>
            {
                batch.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batch.batchStartDate);
                batch.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batch.batchEndDate);
            });

            return new BatchListToComplete { batchList = appCompletionBatches, totalCount = totalCount };
        }

        [HttpGet, Route("api/module/getBatchParticipantStatusCount")]
        public BatchParticipantStatusCount getBatchParticipantStatusCount()
        {
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            var batchAudiences = (from audience in Db.Classroom_Module_Users
                                  where audience.batch_id == batchId
                                  && audience.Module_Id == moduleId
                                  select new
                                  {
                                      audience.User_Id,
                                      audience.batch_id,
                                      audience.Batch_user_status,
                                      audience.batchStatus,
                                      audience.Attendance_status
                                  });

            return new BatchParticipantStatusCount
            {
                presentCount = batchAudiences.Count(a => a.Attendance_status == "present"),
                unMarkedCount = batchAudiences.Count(a => a.Attendance_status != "present"),
                totalParticipants = batchAudiences.Count()
            };
        }

        [HttpGet, Route("api/module/getModuleBatchesAndDetail/{moduleId}")]
        public async Task<List<ModuleBatchRequest>> getModuleBatchesAndDetail(int moduleId, [FromUri] List<string> batchIds)
        {
            var publishedBatchCount = await (from batch in Db.Module_Batches
                                             where batch.Module_Id == moduleId
                                             && batch.Batch_Status != 1
                                             select batch).CountAsync();
            var batchesAndDetail = await getModuleBatchesAndDetail(new BatchListQueryParams
            {
                offset = 0,
                fetchCount = publishedBatchCount,
                filter = 1,
                moduleId = moduleId,
                sortOrder = "asc",
                batchIds = batchIds
            }); ;
            return batchesAndDetail.moduleBatch;
        }

        [HttpGet, Route("api/module/getModuleBatchesAndDetail")]
        public async Task<ModuleBatchResponseDTO> getModuleBatchesAndDetail([FromUri(Name = "")] BatchListQueryParams request)
        {
            var moduleBatches = new List<ModuleBatchRequest>();
            var moduleBatchList = new List<ModuleBatchesList>();
            var totalCount = 0;
            var moduleAudiences = new List<ClassRoomAudienceDetail>();
            var approvalPendingsList = new List<ApprovalRequestPending>();
            var moduleRecord = Db.Modules.Find(request.moduleId);
            var ioHelper = AppHelpers.getIoHelper();
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                var moduleBatchListAndDetail = Db.Database.Connection.QueryMultiple("GetBatchDetailListForLearner", new
                {
                    filter = request.filter,
                    userId = userId,
                    moduleId = request.moduleId,
                    fetchCount = request.fetchCount,
                    offset = request.offset,
                    sortOrder = request.sortOrder,
                    batchIds = (request.batchIds != null && request.batchIds.Any()) ? string.Join(",", request.batchIds) : null,
                    sortColumn = request.sortColumn,
                    includeCompletedBatch = request.includeCompletedBatch,
                    searchText = request.searchText
                }, commandType: CommandType.StoredProcedure);
                totalCount = moduleBatchListAndDetail.ReadSingle<int>();
                moduleBatchList = moduleBatchListAndDetail.Read<ModuleBatchesList>().ToList();
                moduleAudiences = moduleBatchListAndDetail.Read<ClassRoomAudienceDetail>().ToList();
                approvalPendingsList = moduleBatchListAndDetail.Read<ApprovalRequestPending>().ToList();
            }
            moduleBatchList.ForEach(modulebatch =>
            {
                if (!string.IsNullOrEmpty(modulebatch.batchSessionsJson))
                {
                    modulebatch.iltBatchSessions = JsonConvert.DeserializeObject<List<ILTBatchSession>>(modulebatch.batchSessionsJson);
                }
                if (!string.IsNullOrEmpty(modulebatch.batchAttachmentsJson))
                {
                    modulebatch.attachments = JsonConvert.DeserializeObject<List<FileAttachment>>(modulebatch.batchAttachmentsJson);
                    modulebatch.attachments.ForEach(attachment => { attachment.fileUrl = ioHelper.getSharedAccessUrl(attachment.fileUrl); });
                }
                moduleBatches.Add(modulebatch);
            });
            if (moduleBatches.Any())
            {
                var sessionIds = new List<int>();

                moduleBatches.ForEach(a =>
                {
                    sessionIds.AddRange(a.iltBatchSessions.Select(b => b.moduleSessionRecordId).ToList());
                });

                var liveSessionAudiences = new List<LiveSessionToEntityModAudiResponse>();

                if (sessionIds.Any())
                {
                    liveSessionAudiences = LiveSessionEntityHelper.GetUserSessionModuleAudienceRecords(sessionIds, userId, dbPointer, accessTokenString);
                }

                var entityDetails = LiveSessionEntityHelper.GetLiveSessionEntityMappings(
                    Db,
                    dbPointer,
                    accessTokenString,
                    sessionIds);

                foreach (var moduleBatch in moduleBatches)
                {
                    var batchId = moduleBatch.batchId;

                    moduleBatch.batchStartDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.batchStartDate);
                    moduleBatch.batchEndDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.batchEndDate);

                    moduleBatch.iltBatchSessions.ForEach(session =>
                    {
                        session.sessionStartDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionStartDate);
                        session.sessionEndDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionEndDate);
                        var entityDetail = entityDetails.FirstOrDefault(a => a.entityId == session.moduleSessionRecordId);

                        var liveSessionAudienceRecord = liveSessionAudiences.Where(a => a.entityID == session.moduleSessionRecordId).FirstOrDefault();
                        if (liveSessionAudienceRecord != null && !string.IsNullOrEmpty(liveSessionAudienceRecord.audienceMetadata))
                        {
                            var sessionAudienceMeta = JsonConvert.DeserializeObject<LiveModuleAudienceMetaData>(liveSessionAudienceRecord.audienceMetadata);
                            session.joinUrl = sessionAudienceMeta.joinUrl;
                        }

                        if (entityDetail != null)
                        {
                            session.liveProviderDetail = new LiveProviderDetail
                            {
                                mappingMetaData = entityDetail.mappingMetaData,
                                providerType = entityDetail.liveSessionProviderType,
                                providerMeetingId = entityDetail.liveSessionProviderId
                            };
                        }
                    });

                    var batchMeta = (!string.IsNullOrEmpty(moduleBatch.batchMetaData)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleBatch.batchMetaData) : new ClassRoomMetaData();

                    var audienceList = moduleAudiences.Select(a => new ModuleAudience { userId = a.UserId, audienceMeta = a.metaInfo }).ToList();
                    if (batchMeta.allowedEnrollmentType == (int)AllowedModuleEnrollmentType.ENROLL_AGAINST_CAPACITY)
                    {
                        if (batchMeta.capacity != null && Int32.Parse(batchMeta.capacity) > 0)
                        {
                            if (Int32.Parse(batchMeta.capacity) > getCountUnderEnrollment(audienceList, (int)AudienceEnrollmentMode.CONFIRMED, batchId))
                            {
                                moduleBatch.availableEnrollmentMode = (int)AudienceEnrollmentMode.CONFIRMED;
                            }
                            else
                            {
                                if (batchMeta.allowWaitList)
                                {
                                    if (batchMeta.waitlistCapacity != null && Int32.Parse(batchMeta.waitlistCapacity) > 0)
                                    {
                                        if (Int32.Parse(batchMeta.waitlistCapacity) > getCountUnderEnrollment(audienceList, (int)AudienceEnrollmentMode.WAITING, batchId))
                                        {
                                            moduleBatch.availableEnrollmentMode = (int)AudienceEnrollmentMode.WAITING;
                                        }
                                        else
                                        {
                                            moduleBatch.availableEnrollmentMode = 0;
                                        }
                                    }
                                    else
                                    {
                                        moduleBatch.availableEnrollmentMode = (int)AudienceEnrollmentMode.WAITING;
                                    }
                                }
                                else
                                {
                                    moduleBatch.availableEnrollmentMode = 0;
                                }
                            }
                        }
                        else
                        {
                            moduleBatch.availableEnrollmentMode = (int)AudienceEnrollmentMode.CONFIRMED;
                        }
                    }
                    else
                    {
                        if (Int64.Parse(batchMeta.waitlistCapacity) > 0)
                        {
                            if (Int64.Parse(batchMeta.waitlistCapacity) > getCountUnderEnrollment(audienceList, (int)AudienceEnrollmentMode.WAITING, batchId))
                            {
                                moduleBatch.availableEnrollmentMode = (int)AudienceEnrollmentMode.WAITING;
                            }
                            else
                            {
                                moduleBatch.availableEnrollmentMode = 0;
                            }
                        }
                        else
                        {
                            moduleBatch.availableEnrollmentMode = (int)AudienceEnrollmentMode.WAITING;
                        }
                    }

                    foreach (var audienceRecord in moduleAudiences)
                    {
                        var metaInfo = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(audienceRecord.metaInfo);
                        var secondaryBatchIds = metaInfo.additionalBatches.Select(a => a.batchId).ToList();
                        //if (metaInfo.batchId == batchId/* && metaInfo.participantMode == (int)AudienceEnrollmentMode.CONFIRMED*/)
                        //{
                        if (metaInfo.batchId == batchId || secondaryBatchIds.Contains(batchId))
                        {
                            moduleBatch.batchParticipants.Add(audienceRecord);
                        }
                    }
                }
            }
            return new ModuleBatchResponseDTO
            {
                totalBatchCount = totalCount,
                moduleBatch = moduleBatches,
                approvalPendingsList = approvalPendingsList
            };
        }
        public async Task syncAttendanceForMSDAsync(string dbPointer, string progressedDataKey, int timezoneOffsetInMins, string getGraphAccessToken)
        {
            var ioHelper = AppHelpers.getIoHelper();
            try
            {
                List<BatchSessionAttendance> msdToSync = new List<BatchSessionAttendance>();
                using (var sqlConnection = new Skilltron_ClientConnection(dbPointer))
                {
                    DynamicParameters queryParameters = new DynamicParameters();
                    queryParameters.Add("@userId", userId);
                    queryParameters.Add("@offset", 0);
                    queryParameters.Add("@limit", 0);
                    queryParameters.Add("@status", 2);
                    queryParameters.Add("@startDate", DateTime.UtcNow);
                    queryParameters.Add("@endDate", DateTime.UtcNow);
                    queryParameters.Add("@timezoneOffsetInMins", timezoneOffsetInMins);
                    queryParameters.Add("@fetchOnlyMSD", 1);

                    var storedProcedureName = @"GetBatchSessionAttendance";
                    msdToSync = (await sqlConnection.Database.Connection.QueryAsync<BatchSessionAttendance>(storedProcedureName, queryParameters, commandType: CommandType.StoredProcedure)).ToList();
                }
                if (msdToSync.Any())
                {
                    var progressedDataValue = RedisHelper.getItem(progressedDataKey);
                    if (progressedDataValue != null)
                    {
                        var progressedDataModel = JsonConvert.DeserializeObject<RedisProcessMeta>(progressedDataValue);
                        progressedDataModel.processStatus = ConvertionStatus.INPROGRESS;
                        AttendanceSyncInfo progressMeta = new AttendanceSyncInfo { totalSessionCount = msdToSync.Count };
                        progressedDataModel.progressedData = JsonConvert.SerializeObject(progressMeta);
                        RedisHelper.saveItem(progressedDataKey, JsonConvert.SerializeObject(progressedDataModel));

                        List<BatchSessionAttendance> completedSessions = new List<BatchSessionAttendance>();
                        List<BatchSessionAttendance> failedSession = new List<BatchSessionAttendance>();
                        foreach (var session in msdToSync)
                        {
                            bool result = LiveMicroServiceHelper.syncSessionAttendance(session.sessionId, (int)MoocPartners.MS_TEAMS_D, dbPointer, accessTokenString, getGraphAccessToken, true);
                            if (result)
                            {
                                completedSessions.Add(session);
                                progressMeta.completedSessions = completedSessions;
                                progressedDataModel.progressedData = JsonConvert.SerializeObject(progressMeta); ;
                                RedisHelper.saveItem(progressedDataKey, JsonConvert.SerializeObject(progressedDataModel));

                            }
                            else
                            {
                                failedSession.Add(session);
                                progressMeta.failedSession = failedSession;
                                progressedDataModel.progressedData = JsonConvert.SerializeObject(progressMeta); ;
                                RedisHelper.saveItem(progressedDataKey, JsonConvert.SerializeObject(progressedDataModel));

                            }
                        }

                        progressedDataModel.processStatus = ConvertionStatus.COMPLETED;
                        RedisHelper.saveItem(progressedDataKey, JsonConvert.SerializeObject(progressedDataModel));
                    }
                }
                else
                {
                    var progressedDataValue = RedisHelper.getItem(progressedDataKey);
                    var progressedDataModel = JsonConvert.DeserializeObject<RedisProcessMeta>(progressedDataValue);
                    AttendanceSyncInfo progressMeta = new AttendanceSyncInfo { totalSessionCount = 0 };

                    if (progressedDataModel != null)
                    {
                        progressedDataModel.progressedData = JsonConvert.SerializeObject(progressMeta); ;
                        progressedDataModel.processStatus = ConvertionStatus.COMPLETED;
                        RedisHelper.saveItem(progressedDataKey, JsonConvert.SerializeObject(progressedDataModel));
                    }
                }
            }
            catch (Exception ex)
            {
                var progressedDataValue = RedisHelper.getItem(progressedDataKey);
                if (progressedDataValue != null)
                {
                    var progressedDataModel = JsonConvert.DeserializeObject<RedisProcessMeta>(progressedDataValue);
                    progressedDataModel.processStatus = ConvertionStatus.ERROR;
                    progressedDataModel.errorMessage = ex.Message;
                    RedisHelper.saveItem(progressedDataKey, JsonConvert.SerializeObject(progressedDataModel));
                }
            }
        }

        [HttpPut, Route("api/module/batch-sessions/attendance/sync")]
        public async Task<HttpResponseMessage> syncAttendanceForMSD(int timezoneOffsetInMins, int sessionId = 0)
        {
            var graphToken = getGraphAccessToken();

            timezoneOffsetInMins = timezoneOffsetInMins * -1;
            if (sessionId > 0)
            {
                bool result = LiveMicroServiceHelper.syncSessionAttendance(sessionId, (int)MoocPartners.MS_TEAMS_D, dbPointer, accessTokenString, graphToken, true);
                return Request.CreateResponse(HttpStatusCode.OK);
            }
            string progressedDataKey = $"cva-sync-{userId}-{dbPointer.ToLower()}";
            var progressedDataValue = RedisHelper.getItem(progressedDataKey);
            if (progressedDataValue != null)
            {
                RedisHelper.removeItem(progressedDataKey);
            }
            RedisProcessMeta processMeta = new RedisProcessMeta { processToken = progressedDataKey, processStatus = ConvertionStatus.NOTSTARTED };
            RedisHelper.saveItem(progressedDataKey, JsonConvert.SerializeObject(processMeta));
            TaskWithContext.Run(() => syncAttendanceForMSDAsync(dbPointer, progressedDataKey, timezoneOffsetInMins, graphToken));
            return Request.CreateResponse(HttpStatusCode.Accepted, JsonConvert.SerializeObject(processMeta));
        }

        [HttpGet, Route("api/module/batch-sessions/attendance")]
        public async Task<BatchSessionAttendanceDetailed> fetchAttandanceForBatchSession(DateTime startDate, DateTime endDate, int timezoneOffsetInMins, int status = 2, int offset = 0, int fetchCount = 25)
        {
            bool isTruncated = false;
            bool isMsTeamDAvailable = false;
            timezoneOffsetInMins = timezoneOffsetInMins * -1;
            List<BatchSessionAttendance> results = new List<BatchSessionAttendance>();
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@userId", userId);
                queryParameters.Add("@offset", offset);
                queryParameters.Add("@limit", fetchCount + 1);
                queryParameters.Add("@status", status);
                queryParameters.Add("@startDate", startDate);
                queryParameters.Add("@endDate", endDate);
                queryParameters.Add("@timezoneOffsetInMins", timezoneOffsetInMins);

                var storedProcedureName = @"GetBatchSessionAttendance";
                var detailedResult = await sqlConnection.QueryMultipleAsync(storedProcedureName, queryParameters, commandType: CommandType.StoredProcedure);
                int isMSDAvailable = 0;
                if (detailedResult != null)
                {
                    isMSDAvailable = detailedResult.Read<int>().FirstOrDefault();
                    results = detailedResult.Read<BatchSessionAttendance>().ToList();
                    if (results != null && results.Count > 0)
                    {
                        foreach (var batch in results)
                        {
                            batch.startDate = AppHelpers.getDateInUTCFormatForClient(batch.startDate).Value;
                            batch.endDate = AppHelpers.getDateInUTCFormatForClient(batch.endDate).Value;
                        }
                        isTruncated = results.Count > fetchCount ? true : false;
                        isMsTeamDAvailable = isMSDAvailable > 0 ? true : false;
                        results = results.Count > fetchCount ? results.Take(results.Count - 1).ToList() : results;

                    }
                }
                return new BatchSessionAttendanceDetailed { isTruncated = isTruncated, isMsTeamDAvailableForSync = isMsTeamDAvailable, batchSessions = results, totalCount = isMSDAvailable };
            }

        }

        [HttpGet, Route("api/module/getBatchListWithCounts")]
        public ModuleBatchResponseDTO getBatchListWithCounts([FromUri] string excludeBatchIds = "")
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;

            CommonResultSetParameters parameters = getCommonResultSetParameters();
            int offset = parameters.offset;
            int limit = parameters.limit;
            string searchText = parameters.searchText;
            string orderBy = Request.GetQueryString("orderBy");
            string orderByType = Request.GetQueryString("orderByType");
            bool fetchFutureBatches = bool.TryParse(Request.GetQueryString("fetchFutureBatches"), out fetchFutureBatches) ? fetchFutureBatches : false;
            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            // advanced search params
            string userName = Request.GetQueryString("userName");
            string email = Request.GetQueryString("email");
            string authorName = Request.GetQueryString("authorName");
            string status = Request.GetQueryString("status");
            string startDate = Request.GetQueryString("startDate");
            string endDate = Request.GetQueryString("endDate");
            string sessionName = Request.GetQueryString("sessionName");
            int timezoneOffsetInMins = int.TryParse(Request.GetQueryString("timezoneOffsetInMins"), out timezoneOffsetInMins) ? timezoneOffsetInMins : -330;

            if (isUserNameEncoded && !string.IsNullOrEmpty(userName))
            {
                userName = userName.ToLower().Encode();
            }
            var ioHelper = AppHelpers.getIoHelper();
            int moduleBatchCount = 0;
            var batchesToExclude = new List<int>();
            if (!string.IsNullOrEmpty(excludeBatchIds))
            {
                var batchIds = excludeBatchIds.Split(',').Select(int.Parse).ToList();
                batchesToExclude.AddRange(batchIds);
            }
            List<ModuleBatchRequest> moduleBatches;
            List<ILTBatchSessionWithCount> ILTBatchSessions;
            List<Classroom_Module_Users> classroomModuleUsers;
            List<Module_Nomination_Invitees> moduleNominationInvitees;
            List<ModuleBatchInstructor> batchInstructors;
            List<FileAttachment> batchAttachments;

            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@searchText", searchText ?? String.Empty);
                queryParameters.Add("@offset", offset);
                queryParameters.Add("@limit", limit);
                queryParameters.Add("@orderBy", orderBy);
                queryParameters.Add("@orderByType", orderByType);
                queryParameters.Add("@fetchFutureBatches", fetchFutureBatches);
                queryParameters.Add("@moduleId", moduleId);
                queryParameters.Add("@batchesToExclude", JsonConvert.SerializeObject(batchesToExclude));
                queryParameters.Add("@userId", userId);
                queryParameters.Add("@batchName", searchText);
                queryParameters.Add("@userName", !string.IsNullOrEmpty(userName) ? userName.ToLower() : null);
                queryParameters.Add("@email", !string.IsNullOrEmpty(email) ? email.ToLower() : null);
                queryParameters.Add("@authorName", !string.IsNullOrEmpty(authorName) ? authorName.ToLower() : null);
                queryParameters.Add("@userNameEncrypted", !string.IsNullOrEmpty(userName) ? userName.ToLower() : null, dbType: DbType.String, size: 150);
                queryParameters.Add("@emailEncrypted", !string.IsNullOrEmpty(email) ? email.ToLower() : null);
                queryParameters.Add("@authorNameEncrypted", !string.IsNullOrEmpty(authorName) ? authorName.ToLower() : null);
                queryParameters.Add("@status", !string.IsNullOrEmpty(status) ? status.ToLower() : null);
                queryParameters.Add("@startDate", !string.IsNullOrEmpty(startDate) ? startDate : null);
                queryParameters.Add("@endDate", !string.IsNullOrEmpty(endDate) ? endDate : null);
                queryParameters.Add("@sessionName", !string.IsNullOrEmpty(sessionName) ? sessionName.ToLower() : null);
                queryParameters.Add("@skillMasterUserContextsId", (int)UserContexts.SKILLMASTER);
                queryParameters.Add("@deliverClassroomModulesSkillLevelPermission", (int)SkillLevelPermissionTypes.DELIVER_CLASSROOM_MODULES);
                queryParameters.Add("@addClassroomModulesSkillLevelPermission", (int)SkillLevelPermissionTypes.ADD_CLASSROOM_MODULES);
                queryParameters.Add("@viewClassroomModulesSkillLevelPermission", (int)SkillLevelPermissionTypes.VIEW_CLASSROOM_MODULES);
                queryParameters.Add("@addClassroomBatchesSkillLevelPermission", (int)SkillLevelPermissionTypes.ADD_CLASSROOM_BATCHES);
                queryParameters.Add("@timezoneOffsetInMins", timezoneOffsetInMins);

                var storedProcedureName = @"GetBatchListWithCounts";
                var results = sqlConnection.QueryMultiple(storedProcedureName, queryParameters, commandTimeout: 120, commandType: CommandType.StoredProcedure);

                moduleBatchCount = results.ReadSingle<int>();
                moduleBatches = results.Read<ModuleBatchRequest>().ToList();
                ILTBatchSessions = results.Read<ILTBatchSessionWithCount>().ToList();
                classroomModuleUsers = results.Read<Classroom_Module_Users>().ToList();
                moduleNominationInvitees = results.Read<Module_Nomination_Invitees>().ToList();
                batchInstructors = results.Read<ModuleBatchInstructor>().ToList();
                batchAttachments = results.Read<FileAttachment>().ToList();
                moduleNominationInvitees = moduleNominationInvitees.DistinctBy(a => (a.User_Id, a.Batch_Id)).ToList();
                moduleNominationInvitees = moduleNominationInvitees.Where(x => !classroomModuleUsers.Any(y => y.User_Id == x.User_Id && y.Batch_user_status == 1 && x.Batch_Id == y.batch_id)).ToList();
            }

            if (moduleBatches.Any())
            {
                foreach (var moduleBatch in moduleBatches)
                {
                    var batchId = moduleBatch.batchId;
                    moduleBatch.batchStartDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.batchStartDate);
                    moduleBatch.batchEndDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.batchEndDate);
                    moduleBatch.iltBatchSessionsCount = ILTBatchSessions.Where(a => a.batchId == batchId).Select(a => a.sessionCount).FirstOrDefault();
                    moduleBatch.attachments = batchAttachments.Where(a => a.attachmentContextId == batchId).ToList();
                    moduleBatch.batchInstructors = batchInstructors.Where(a => a.batchId == batchId).ToList();

                    var batchNominations = moduleNominationInvitees.Where(a => a.Batch_Id == batchId).ToList();

                    if (batchNominations.Any())
                    {
                        var nominationCountDetail = new BatchNominationCounts
                        {
                            confirmed = batchNominations.Count(a => a.User_Status == (int)NominationInviteStatus.NOMINATED),
                            declined = batchNominations.Count(a => a.User_Status == (int)NominationInviteStatus.DECLINED),
                            ignored = batchNominations.Count(a => a.User_Status == (int)NominationInviteStatus.NO_ACTION)
                        };

                        var explicitNomiationsCount = classroomModuleUsers.Count(a => a.batch_id == moduleBatch.batchId && !batchNominations.Any(b => b.User_Id == a.User_Id && b.Batch_Id == a.batch_id));
                        // Adding explicit Nominated users
                        nominationCountDetail.confirmed += explicitNomiationsCount;
                        moduleBatch.batchNominationCounts = nominationCountDetail;
                    }

                    moduleBatch.attachments.ForEach(attachment =>
                    {
                        attachment.fileUrl = ioHelper.getSharedAccessUrl(attachment.fileUrl);
                        attachment.fileSize = ioHelper.getBlobSize(attachment.fileUrl);
                    });

                    moduleBatch.batchParticipantCountDetail = new BatchParticipantsCountDetail
                    {
                        confirmed = classroomModuleUsers.Count(a => a.batch_id == moduleBatch.batchId && a.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED),
                        waitListed = classroomModuleUsers.Count(a => a.batch_id == moduleBatch.batchId && a.Batch_user_status == (int)AudienceEnrollmentMode.WAITING),
                        isAttendanceMarked = (moduleBatch.batchStatus == (int)ModuleStates.COMPLETED && classroomModuleUsers.Any(a => a.batch_id == moduleBatch.batchId && a.Attendance_status != null))
                    };
                }
            }
            return new ModuleBatchResponseDTO
            {
                totalBatchCount = moduleBatchCount,
                moduleBatch = moduleBatches
            };
        }

        /// <summary>
        /// Execution of this api will fetch the detials of the session using
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="batchId"></param>
        /// <returns> List of Session Details</returns>

        [HttpGet, Route("api/module/{moduleId:int}/batches/{batchId:int}/sessions")]
        public async Task<List<ILTBatchSession>> GetSessionDetailsAsync(int moduleId, int batchId)
        {
            var ioHelper = AppHelpers.getIoHelper();
            int sessionId = int.TryParse(Request.GetQueryString("sessionId"), out sessionId) ? sessionId : 0;

            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            SqlMapper.AddTypeHandler(new CustomTypeHandler<SessionCreator>());
            SqlMapper.AddTypeHandler(new ListOfObjectTypeHandler<SessionInstructor>());
            var GetBatchSessionDetailsQuery = isUserNameEncoded ? SQLFileConstants.GetBatchSessionDetailsForEncryptedDb : SQLFileConstants.GetBatchSessionDetails;
            List<ILTBatchSession> ILTBatchSessions = await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(GetBatchSessionDetailsQuery), queries =>
            {
                return _dapperHelper.QueryListAsync<ILTBatchSession>(queries, new { moduleId, batchId, sessionId = sessionId > 0 ? sessionId : (int?)null }, dbPointer);
            });
            SqlMapper.ResetTypeHandlers();

            if (ILTBatchSessions.Any())
            {
                if (isUserNameEncoded)
                {
                    ILTBatchSessions = DecodeSessionDetailsForEncryptedDB(ILTBatchSessions);
                }

                List<int> moduleSessionRecordIds = new List<int>();

                ILTBatchSessions.ForEach(iltBatchSession => { moduleSessionRecordIds.Add(iltBatchSession.moduleSessionRecordId); });
                var liveSessionEntityMappings = LiveSessionEntityHelper.GetLiveSessionEntityMappings(Db, dbPointer, accessTokenString, moduleSessionRecordIds);

                var liveSessionEntityMappingToFetchPresenter = liveSessionEntityMappings.FirstOrDefault
                                                               (liveSessionEntity => ILTBatchSessions.Any(s => s.moduleSessionRecordId == liveSessionEntity.entityId));
                ILTBatchSessions.ForEach(iltBatchSession =>
                {
                    iltBatchSession.sessionStartDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(iltBatchSession.sessionStartDate);
                    iltBatchSession.sessionEndDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(iltBatchSession.sessionEndDate);

                    if (!string.IsNullOrEmpty(iltBatchSession.creator?.ProfilePic))
                    {
                        iltBatchSession.creator.ProfilePic = ioHelper.getAbsoluteUrl(iltBatchSession.creator.ProfilePic, false);
                    }

                    iltBatchSession.presenters?.ForEach(p =>
                    {
                        if (!string.IsNullOrEmpty(p.ProfilePic)) {
                            p.ProfilePic = ioHelper.getAbsoluteUrl(p.ProfilePic, false);
                        }
                    });

                    if (liveSessionEntityMappings != null)
                    {
                        var liveSessionEntityMapping = liveSessionEntityMappings.FirstOrDefault(entity => entity.entityId == iltBatchSession.moduleSessionRecordId);

                        if (liveSessionEntityMapping != null)
                        {
                            var liveModuleMetaData = JsonConvert.DeserializeObject<LiveModuleMetaData>(liveSessionEntityMapping.mappingMetaData);

                            if (liveModuleMetaData != null)
                            {
                                switch (liveSessionEntityMapping.liveSessionProviderType)
                                {
                                    case (int)MoocPartners.MS_TEAMS_D:
                                        iltBatchSession.joinUrl = liveModuleMetaData.guestUrl;
                                        break;

                                    case (int)MoocPartners.GMEET:
                                        iltBatchSession.joinUrl = liveModuleMetaData.presentUrl;
                                        break;
                                }
                            }
                            iltBatchSession.liveProviderDetail = new LiveProviderDetail
                            {
                                providerType = liveSessionEntityMapping.liveSessionProviderType,
                                providerMeetingId = liveSessionEntityMapping.liveSessionProviderId,
                                mappingMetaData = liveSessionEntityMapping.mappingMetaData,
                                presentUrl = liveModuleMetaData?.presentUrl ?? string.Empty,
                                presenterFullName = liveModuleMetaData?.sessionPresenterName ?? string.Empty,
                                presenterId = liveModuleMetaData?.sessionPresenterId ?? 0,
                                presenterName = liveModuleMetaData?.sessionPresenterUserName ?? string.Empty,
                                guestUrl = liveModuleMetaData?.guestUrl ?? string.Empty,
                                registrationUrl = liveModuleMetaData?.registrationUrl ?? string.Empty
                            };
                        }
                    }
                });

            }
            return ILTBatchSessions;
        }

        [HttpGet, Route("api/module/getBatchParticipantList")]
        public dynamic getBatchParticipantList()
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;

            var ioHelper = AppHelpers.getIoHelper();
            var participantsList = new List<ClassroomParticipantDetail>();

            var moduleAudiences = (from moduleAudience in Db.Classroom_Module_Users
                                   join audience in Db.Module_Audiences on
                                   new { userId = moduleAudience.User_Id, moduleId = moduleAudience.Module_Id } equals new { userId = audience.User_Id, moduleId = audience.Module_ID }
                                   join user in Db.Users on moduleAudience.User_Id equals user.User_Id
                                   where moduleAudience.Module_Id.Equals(moduleId)
                                   && moduleAudience.batch_id == batchId
                                   select new BatchUserDetail
                                   {
                                       moduleId = moduleAudience.Module_Id,
                                       enrolledOn = moduleAudience.enrolledOn,
                                       audienceMeta = audience.Audience_Metadata,
                                       participationLog = audience.Participation_Log,
                                       user = user
                                   }).ToList();

            foreach (var moduleUserRecord in moduleAudiences)
            {
                var classroomParticipant = new ClassroomParticipantDetail
                {
                    batchId = batchId,
                    moduleId = moduleUserRecord.moduleId,
                    participantId = moduleUserRecord.user.User_Id,
                    userFirstName = moduleUserRecord.user.First_Name,
                    userLastName = moduleUserRecord.user.Last_Name,
                    userFullName = moduleUserRecord.user.Display_Name,
                    metaInfo = moduleUserRecord.audienceMeta,
                    participationLog = moduleUserRecord.participationLog,
                    userName = moduleUserRecord.user.User_Name,
                    Email = moduleUserRecord.user.Email,
                    UserId = moduleUserRecord.user.User_Id,
                    UserName = moduleUserRecord.user.User_Name
                };
                participantsList.Add(classroomParticipant);
            }

            var batchInstructors = (from instructor in Db.Module_Batch_Instructors
                                    where instructor.Batch_Id == batchId
                                    select new ModuleBatchInstructor
                                    {
                                        batchId = instructor.Batch_Id,
                                        UserId = instructor.Instructor_User_Id,
                                        instructorId = instructor.Instructor_User_Id,
                                        UserName = instructor.Users.User_Name,
                                        instructorName = instructor.Users.Display_Name
                                    }).ToList();

            var batchAttachments = (from fileAttachment in Db.File_Attachments
                                    where fileAttachment.Attachment_Context_Type == (int)ContextTypes.BATCH_ATTACHMENT
                                    && fileAttachment.Attachment_Context_Id == batchId
                                    select fileAttachment).ToList();
            batchAttachments.ForEach(attachment => { attachment.Orginal_File_Url = ioHelper.getSharedAccessUrl(attachment.Orginal_File_Url); });

            return new
            {
                participantsList,
                batchInstructors,
                attachments = batchAttachments.Select(a => new FileAttachment
                {
                    attachmentContextId = a.Attachment_Context_Id,
                    attachmentContextType = a.Attachment_Context_Type,
                    attachmentId = a.Attachment_Id,
                    fileUrl = a.Orginal_File_Url,
                    fileSize = ioHelper.getBlobSize(a.Orginal_File_Url)
                }).ToList()
            };
        }

        [HttpPost, Route("api/module/getBatchInstructors")]
        public async Task<dynamic> getBatchInstructors(GetClassRoomParticipantRequest getClassRoomParticipanRequest)
        {
            var moduleId = getClassRoomParticipanRequest.moduleId;
            var batchId = getClassRoomParticipanRequest.batchId;
            bool isColumnEncryptionEnabled = DBEntityHelper.isColumnEncryptionEnabled(Db);
            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            var ioHelper = AppHelpers.getIoHelper();
            var instructorsQuery = (from instructor in Db.Module_Batch_Instructors
                                    where instructor.Module_Id.Equals(moduleId) && instructor.Batch_Id.Equals(batchId)
                                    select new UserDetails
                                    {
                                        email = instructor.Users.Email,
                                        createdOn = instructor.Users.Created_On,
                                        userFirstName = instructor.Users.First_Name,
                                        userLastName = instructor.Users.Last_Name,
                                        userName = instructor.Users.User_Name,
                                        userId = instructor.Users.User_Id,
                                        profilePic = instructor.Users.Profile_Pic,
                                        status = instructor.Users.User_Status,
                                        userContexts = instructor.Users.User_Contexts
                                    });

            if (!string.IsNullOrEmpty(getClassRoomParticipanRequest.searchString))
            {
                var searchString = getClassRoomParticipanRequest.searchString.ToLowerInvariant();
                var userNameSearchString = getClassRoomParticipanRequest.searchString.ToLowerInvariant();
                if (isUserNameEncoded)
                {
                    userNameSearchString = getClassRoomParticipanRequest.searchString.ToLowerInvariant().Encode();
                }
                if (isColumnEncryptionEnabled)
                {
                    instructorsQuery = instructorsQuery.Where(user => user.userName.Equals(userNameSearchString));
                }
                else
                {
                    if (isUserNameEncoded)
                    {
                        instructorsQuery = instructorsQuery.Where(user => (user.userFirstName.Contains(searchString) || user.userLastName.Contains(searchString) || user.email.Contains(searchString) || user.userName.Equals(userNameSearchString)));
                    }
                    else
                    {
                        instructorsQuery = instructorsQuery.Where(user => (user.userFirstName.Contains(searchString) || user.userLastName.Contains(searchString) || user.email.Contains(searchString) || user.userName.Contains(userNameSearchString)));
                    }
                }
            }
            else if (isColumnEncryptionEnabled)
            {
                if (!String.IsNullOrEmpty(getClassRoomParticipanRequest.email))
                {
                    instructorsQuery = instructorsQuery.Where(user => user.email.Equals(getClassRoomParticipanRequest.email));
                }
                if (!String.IsNullOrEmpty(getClassRoomParticipanRequest.userId))
                {
                    string userNameSearchString = getClassRoomParticipanRequest.userId.ToLower();
                    if (isUserNameEncoded)
                    {
                        userNameSearchString = getClassRoomParticipanRequest.userId.ToLower().Encode();
                    }
                    instructorsQuery = instructorsQuery.Where(user => user.userName.Equals(userNameSearchString));
                }
            }
            else
            {
                if (!String.IsNullOrEmpty(getClassRoomParticipanRequest.firstName))
                {
                    instructorsQuery = instructorsQuery.Where(user => user.userFirstName.ToLower().Contains(getClassRoomParticipanRequest.firstName.ToLower()));
                }
                if (!String.IsNullOrEmpty(getClassRoomParticipanRequest.lastName))
                {
                    instructorsQuery = instructorsQuery.Where(user => user.userLastName.ToLower().Contains(getClassRoomParticipanRequest.lastName.ToLower()));
                }
                if (!String.IsNullOrEmpty(getClassRoomParticipanRequest.email))
                {
                    instructorsQuery = instructorsQuery.Where(user => user.email.ToLower().Contains(getClassRoomParticipanRequest.email.ToLower()));
                }
                if (!String.IsNullOrEmpty(getClassRoomParticipanRequest.userId))
                {
                    string userNameSearchString = getClassRoomParticipanRequest.userId.ToLower();
                    if (isUserNameEncoded)
                    {
                        userNameSearchString = getClassRoomParticipanRequest.userId.ToLower().Encode();
                    }
                    if (isUserNameEncoded)
                    {
                        instructorsQuery = instructorsQuery.Where(user => user.userName.ToLower().Equals(userNameSearchString));
                    }
                    else
                    {
                        instructorsQuery = instructorsQuery.Where(user => user.userName.ToLower().Contains(userNameSearchString));
                    }
                }
            }

            var sortByField = !string.IsNullOrWhiteSpace(getClassRoomParticipanRequest.sortByField) ? getClassRoomParticipanRequest.sortByField.ToLower() : string.Empty;
            var sortOrder = !string.IsNullOrWhiteSpace(getClassRoomParticipanRequest.sortOrder) ? getClassRoomParticipanRequest.sortOrder.ToLower() : "asc";
            IQueryable<SortableUserDetails> sortableUserDetails;
            if (sortByField.StartsWith("udf_"))
            {
                int.TryParse(sortByField.Replace("udf_", string.Empty), out int fieldId);
                sortableUserDetails = (from user in instructorsQuery
                                       join usermeta in Db.User_Meta_Data on user.userId equals usermeta.User_Id into usermeta
                                       from umd in usermeta.Where(x => x.Field_Id == fieldId).DefaultIfEmpty()

                                       join orgmeta in Db.Organisation_Meta_Data_Definitions on umd.Field_Id equals orgmeta.Field_ID into orgmeta
                                       from omdd in orgmeta.DefaultIfEmpty()

                                       join udflist in Db.User_Defined_Fields_List_Master on
                                            new { umd.Field_Id, umd.Field_Value }
                                            equals new { udflist.Field_Id, Field_Value = udflist.List_Item_Id.ToString() }
                                            into udflist
                                       from udflm in udflist.DefaultIfEmpty()
                                       select new SortableUserDetails
                                       {
                                           userDetails = user,
                                           sortByField = omdd.Field_Type.ToLower() == "string" ? umd.Field_Value : udflm.List_Item_Value
                                       });
            }
            else if (!isColumnEncryptionEnabled)
            {
                switch (sortByField)
                {
                    case "username":
                        sortableUserDetails = instructorsQuery.Select(u => new SortableUserDetails
                        {
                            userDetails = u,
                            sortByField = u.userName
                        });
                        break;
                    case "email":
                        sortableUserDetails = instructorsQuery.Select(u => new SortableUserDetails
                        {
                            userDetails = u,
                            sortByField = u.email
                        });
                        break;
                    case "userdisplayname":
                        sortableUserDetails = instructorsQuery.Select(u => new SortableUserDetails
                        {
                            userDetails = u,
                            sortByField = u.userFirstName + " " + u.userLastName
                        });
                        break;
                    default:
                        sortableUserDetails = instructorsQuery.Select(u => new SortableUserDetails
                        {
                            userDetails = u,
                            sortByField = "1"
                        });
                        break;
                }
            }
            else
            {
                sortableUserDetails = instructorsQuery.Select(u => new SortableUserDetails
                {
                    userDetails = u,
                    sortByField = "1"
                });
            }
            if (sortOrder == "asc")
            {
                sortableUserDetails = isColumnEncryptionEnabled ? sortableUserDetails.OrderBy(u => u.sortByField) : sortableUserDetails.OrderBy(u => u.sortByField)
                    .ThenBy(u => u.userDetails.userFirstName)
                    .ThenBy(u => u.userDetails.userLastName);
            }
            else
            {
                sortableUserDetails = isColumnEncryptionEnabled ? sortableUserDetails.OrderByDescending(u => u.sortByField) : sortableUserDetails.OrderByDescending(u => u.sortByField)
                    .ThenBy(u => u.userDetails.userFirstName)
                    .ThenBy(u => u.userDetails.userLastName);
            }

            var filteredUsersList = sortableUserDetails
                    .Skip((getClassRoomParticipanRequest.pagingInfo.pageNumber - 1) * getClassRoomParticipanRequest.pagingInfo.pageSize)
                    .Take(getClassRoomParticipanRequest.pagingInfo.pageSize)
                    .ToList()
                    .Select(su => su.userDetails)
                    .ToList();

            if (filteredUsersList != null && filteredUsersList.Count > 0 && DBEntityHelper.isUserNameEncoded(dbPointer))
            {
                filteredUsersList.Decode(obj => obj.userName);
            }

            var instructors = filteredUsersList.Select(instructor => new ClassroomParticipantDetail
            {
                moduleId = moduleId,
                participantId = instructor.userId,
                emailId = instructor.email,
                userProfileImage = instructor.profilePic,
                participantName = instructor.userFirstName + " " + instructor.userLastName,
                userFirstName = instructor.userFirstName,
                createdOn = (DateTime)instructor.createdOn,
                userLastName = instructor.userLastName,
                userName = instructor.userName,
                FirstName = instructor.userFirstName,
                LastName = instructor.userLastName,
                Email = instructor.email,
                UserId = instructor.userId,
                UserName = instructor.userName
            }).ToList();

            if (getClassRoomParticipanRequest.userFieldFilters.Count > 0)
            {
                var moduleAudienceUserIds = instructors.Select(a => a.UserId).ToList();
                IQueryable<int> allowedUserIds = null;
                var userMetaDataRecords = Db.User_Meta_Data.Where(a => moduleAudienceUserIds.Contains(a.User_Id)).AsQueryable();

                getClassRoomParticipanRequest.userFieldFilters.ForEach(fieldIdRestriction =>
                {
                    var listItemIdStrings = new List<string>();
                    var filteredUserMetaUserIds = Enumerable.Empty<int>().AsQueryable();
                    if (fieldIdRestriction.isListType())
                    {
                        listItemIdStrings = fieldIdRestriction.listItemIds.Select(l => l.ToString()).ToList();
                        filteredUserMetaUserIds = userMetaDataRecords.Where(rec => rec.Field_Id == fieldIdRestriction.fieldId && listItemIdStrings.Contains(rec.Field_Value)).Select(rec => rec.User_Id).Distinct();
                    }
                    else
                    {
                        filteredUserMetaUserIds = userMetaDataRecords.Where(rec => rec.Field_Id == fieldIdRestriction.fieldId && rec.Field_Value.ToLower().Contains(fieldIdRestriction.fieldValueSearchString.ToLower())).Select(rec => rec.User_Id).Distinct();
                    }

                    if (allowedUserIds == null)
                    {
                        allowedUserIds = filteredUserMetaUserIds;
                    }
                    else
                    {
                        allowedUserIds = allowedUserIds.Intersect(filteredUserMetaUserIds).AsQueryable();
                    }
                });
                instructors = instructors.Where(user => allowedUserIds.Contains(user.UserId)).ToList();
            }
            var userMetaData = await DBEntityHelper.getUDFOfUsers(instructors.Select(a => a.UserId).ToList(), dbPointer, Db);
            var orgMetaData = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, false);

            foreach (var user in instructors)
            {
                var currentUdfFields = userMetaData.Where(udfUser => udfUser.userId == user.UserId).FirstOrDefault();
                user.userFields = orgMetaData.Select(field =>
                {
                    var userField = currentUdfFields.userDefinedFields.Where(udf => udf.fieldId == field.fieldId).FirstOrDefault();
                    return new OrganizationMetaFieldBase
                    {
                        fieldId = field.fieldId,
                        fieldType = field.fieldType,
                        fieldName = field.fieldName,
                        fieldValue = userField == null ? null : userField.fieldValue
                    };
                }).ToList();
                var profileDocumentLink = "";
                if (!String.IsNullOrEmpty(user.userProfileLinks))
                {
                    var userProfileLink = new UserProfileUrlInfo(user.userProfileLinks);
                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
                }
                user.ProfilePic = ioHelper.getAbsoluteUrl(user.ProfilePic, false);
                user.createdOn = (DateTime)AppHelpers.getDateInUTCFormatForClient(user.createdOn);
                user.consumableProfileLink = profileDocumentLink;
            }

            return new { userDetails = instructors, totalUserCount = instructorsQuery.Count() };
        }

        /// <summary>
        /// Method to update batch status
        /// </summary>
        /// <param name="batchStatusUpdateRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/module/updateBatchStatus")]
        public async Task<bool> UpdateBatchStatus(BatchStatusUpdateRequest batchStatusUpdateRequest)
        {
            var eventConfig = AppHelpers.getEventConfig();
            var batches = (from batch in Db.Module_Batches where batchStatusUpdateRequest.batchIds.Contains(batch.Batch_Id) select batch).ToList();
            bool isModulePublished = false;
            if (batchStatusUpdateRequest.state == (int)ModuleStates.PUBLISHED)
            {
                var module = (from moduleRecord in Db.Modules where moduleRecord.Module_ID == batchStatusUpdateRequest.moduleId select moduleRecord).FirstOrDefault();
                var moduleState = module.Module_State;
                if (module.Module_State != (int)ModuleStates.PUBLISHED)
                {
                    module.Module_State = (int)ModuleStates.PUBLISHED;
                    module.Module_Publish_Date = DateTime.UtcNow;
                    string evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
                    var moduleEvaluationDetail = DBModuleEntityHelper.getEvaluationAndRunDetails(dbPointer, accessTokenString, evaluationApiUrl, new List<int> { module.Module_ID }).FirstOrDefault();
                    if (moduleEvaluationDetail != null && moduleEvaluationDetail.evaluationId > 0)
                    {
                        DBModuleEntityHelper.checkAndPublishEvaluation(dbPointer, evaluationApiUrl, accessTokenString, moduleEvaluationDetail.evaluationId, module.Module_Name, false);
                    }
                    isModulePublished = true;
                }
            }
            if (batches.Any())
            {
                batches.ForEach(batch =>
                {
                    batch.Batch_Status = batchStatusUpdateRequest.state;
                    batch.Updated_On = DateTime.UtcNow;

                    var metaData = (!string.IsNullOrEmpty(batch.Batch_MetaData))
                        ? JsonConvert.DeserializeObject<ClassRoomMetaData>(batch.Batch_MetaData)
                        : new ClassRoomMetaData();
                    if (batchStatusUpdateRequest.state == (int)ModuleStates.PUBLISHED)
                    {
                        if (metaData.isNominationBatch != null && metaData.isNominationBatch == false && !batch.Batch_Sessions.Any())
                        {
                            //This will create a mandantory session if not created
                            var newSession = CloneBatchIntoToSession(batch);
                            var currentLoggedinUser = DBEntityHelper.getLoggedInUser(userId, Db);
                            List<SessionInstructorDetail> sessionInstructors = new List<SessionInstructorDetail>
                            {
                                new SessionInstructorDetail() {
                                    Session_Id = newSession.Module_SessionRecord_Id,
                                    Type = SessionInstructorType.Primary.ToString(),
                                    UserId = currentLoggedinUser.UserId
                                }
                            };
                            _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.AddSessionInstructors), queries =>
                            {
                                return _dapperHelper.QueryList<int>(queries, new
                                {
                                    json = JsonConvert.SerializeObject(sessionInstructors),
                                    currentUserId = currentLoggedinUser.UserId,
                                }, dbPointer);
                            });
                            var instructors = (from batchInstructor in Db.Module_Batch_Instructors
                                               where batchInstructor.Batch_Id == batch.Batch_Id
                                               select new ModuleBatchInstructor
                                               {
                                                   batchId = batchInstructor.Batch_Id,
                                                   UserId = batchInstructor.Instructor_User_Id,
                                                   instructorId = batchInstructor.Instructor_User_Id,
                                                   UserName = batchInstructor.Users.User_Name,
                                                   instructorName = batchInstructor.Users.Display_Name
                                               }).ToList();
                            var needInstructorAdd = !instructors.Any(i => i.instructorId == currentLoggedinUser.UserId);
                            if (needInstructorAdd)
                            {
                                instructors.Add(new ModuleBatchInstructor
                                {
                                    batchId = batch.Batch_Id,
                                    UserId = currentLoggedinUser.UserId,
                                    instructorId = currentLoggedinUser.UserId,
                                    UserName = currentLoggedinUser.UserName,
                                    instructorName = currentLoggedinUser.DisplayName,
                                    moduleId = batch.Module_Id
                                });
                                var instructorAddReq = new ModuleBatchRequest
                                {
                                    batchId = batch.Batch_Id,
                                    batchName = batch.Batch_Name,
                                    batchStartDate = batch.Batch_Start_Date,
                                    batchEndDate = batch.Batch_End_Date,
                                    batchMetaData = batch.Batch_MetaData,
                                    batchStatus = (int)ModuleStates.DRAFT,
                                    batchAuthorName = currentLoggedinUser.DisplayName,
                                    batchInstructors = instructors,
                                    moduleId = batch.Module_Id,
                                    iltBatchSessions = (from batchSessions in Db.Batch_Sessions
                                                        where batchSessions.Batch_id == batch.Batch_Id
                                                        select new ILTBatchSession
                                                        {
                                                            batchId = batchSessions.Batch_id,
                                                            moduleId = batch.Module_Id,
                                                            moduleSessionRecordId = batchSessions.Module_SessionRecord_Id,
                                                            sessionStartDate = batchSessions.Session_Start_Date,
                                                            sessionEndDate = batchSessions.Session_End_Date,
                                                            sessionName = batchSessions.Session_Name,
                                                            iltBatchSessionMeta = batchSessions.Session_metadata
                                                        }).ToList()
                                };
                                AddInstructorsToBatch(instructorAddReq);
                            }
                        }
                    }
                    if (batchStatusUpdateRequest.state == (int)ModuleStates.CANCELLED)
                    {
                        metaData.cancellationReason = batchStatusUpdateRequest.cancellationReason;
                        batch.Batch_MetaData = JsonConvert.SerializeObject(metaData);
                    }
                });
                Db.SaveChanges();

                var futureDatedBatches = batches.Where(a => a.Batch_Start_Date.HasValue && a.Batch_Start_Date > DateTime.UtcNow).ToList();

                if (batchStatusUpdateRequest.state == (int)ModuleStates.CANCELLED)
                {
                    sendBatchCancellationEmailInThread(batchStatusUpdateRequest.moduleId, batches.Select(a => a.Batch_Id).ToList());
                }
                else if (batchStatusUpdateRequest.state == (int)ModuleStates.PUBLISHED)
                {
                    if (futureDatedBatches.Any())
                    {
                        var batchIdsToNotify = futureDatedBatches.Select(a => a.Batch_Id).ToList();
                        var batchParticipants = GetBatchParticipants(batchIdsToNotify, batchStatusUpdateRequest.moduleId);
                        var batchParticipantIds = batchParticipants.Select(a => a.User_Id).ToList();

                        DBEntityHelper.updateUserWalletBalanceInThread(dbPointer, batchParticipantIds, batchStatusUpdateRequest.moduleId);

                        await DBModuleEntityHelper.notifySpaceToAllWaitingParticipants(dbPointer, batchStatusUpdateRequest.moduleId, batchIdsToNotify, accessTokenString);
                        sendBatchPublishNotifications(batchStatusUpdateRequest.moduleId, batchParticipants, batchIdsToNotify);
                        sendBatchPublishEmailInThread(batchStatusUpdateRequest.moduleId, batchIdsToNotify);

                        DBModuleEntityHelper.checkAndAddLearnersToPreReadModules(dbPointer, accessTokenString, batchStatusUpdateRequest.moduleId, batchParticipantIds);
                    }
                    var allParticipants = GetBatchParticipants(batchStatusUpdateRequest.batchIds, batchStatusUpdateRequest.moduleId);
                    //raising an event if module is published on batch publish
                    if(isModulePublished)
                    {
                        var data = new
                        {
                            performedBy = userId,
                            batchStatusUpdateRequest.batchIds,
                            batchStatusUpdateRequest.moduleId
                        };
                        await DBEntityHelper.PublishEventMessagesAsync(CloudEventTypes.CLASSROOM_MODULE_PUBISHED, dbPointer, new List<dynamic> { data }, userId, errorString: $"Error while publishing event for moduleId : {batchStatusUpdateRequest.moduleId}");
                    }
                    TaskWithContext.Run(() =>
                    {
                        var userSubscribers = IOCContainer.getAll<IApplicationEvents>().ToList();
                        allParticipants.ForEach(participant =>
                        {
                            userSubscribers.ForEach(async us => await us.onClassroomModuleEnrolled(new MinimalisticUser
                            {
                                UserId = participant.User_Id,
                                dbPointer = dbPointer
                            }, batchStatusUpdateRequest.moduleId, 0, false));
                        });
                    });

                }
                TaskWithContext.Run(() =>
                {
                    IOCContainer
                  .getAll<IModuleEvents>()
                  .ToList()
                  .ForEach(s => s.onModuleUpdate(dbPointer, batchStatusUpdateRequest.moduleId));
                });

                return true;
            }
            return false;
        }

        [HttpPost, Route("api/module/addPublishedBatchLearnersToEvaluation")]
        public async Task<bool> addPublishedBatchLearnersToEvaluation(int moduleId)
        {
            var eventConfig = AppHelpers.getEventConfig();
            var module = (from moduleRecord in Db.Modules
                                  where moduleRecord.Module_ID == moduleId
                                  && (moduleRecord.Module_State == (int)ModuleStates.PUBLISHED
                                  || moduleRecord.Module_State == (int)ModuleStates.COMPLETED)
                                  select new {
                                      moduleId = moduleRecord.Module_ID,
                                      moduleState = moduleRecord.Module_State }
                                  ).FirstOrDefault();
            if (module != null)
            {
                var publishedBatchIds = (from batch in Db.Module_Batches
                                        where batch.Module_Id == moduleId
                                        && batch.Batch_Status == (int)ModuleStates.COMPLETED
                                         select batch.Batch_Id).ToList();
                var data = new ClassroomModuleAndBatchDetails
                {
                    moduleState = module.moduleState,
                    moduleID = moduleId,
                    batchIds = publishedBatchIds,
                    accessTokenString = accessTokenString,
                    moduleType = (int)ModuleTypes.CLASSROOM
                };
                try
                {
                    var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.add.evaluation", null, data, new MessageContext(
                       dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], null, AgentType.BACKEND_PROCESS
                    )
                  );
                  await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                }
                catch (Exception e)
                {
                    LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming adding Evaluation ", e, data, dbPointer);
                }
            }
            return true;
        }

        public void sendBatchPublishNotifications(int moduleId, List<Classroom_Module_Users> batchUsers, List<int> batchIds)
        {
            var moduleRecord = (from module in Db.Modules
                                join program in Db.Programs
                                on module.Skills.Program_Id equals program.Program_Id
                                where module.Module_ID == moduleId
                                select new
                                {
                                    module.Module_Name,
                                    module.Skill_ID,
                                    module.Skills.Skill_Name,
                                    module.Skills.Program_Id,
                                    module.Module_Type,
                                    program.Program_Name
                                }).FirstOrDefault();
            var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
            var notifications = new List<ClassroomEmailNotifications>();
            batchUsers.ForEach(user =>
            {
                notifications.Add(new ClassroomEmailNotifications
                {
                    userId = user.User_Id,
                    classroomModuleName = moduleRecord.Module_Name,
                    status = user.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED ? "Confirmed" : "Waitlisted"
                });
            });

            TaskWithContext.Run(() =>
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    var batchInstructors = (from batchInstructor in clientDb.Module_Batch_Instructors
                                            where batchIds.Contains(batchInstructor.Batch_Id)
                                            select new
                                            {
                                                batchInstructor.Batch_Id,
                                                batchInstructor.Instructor_User_Id,
                                                batchInstructor.Module_Batches.Batch_Start_Date
                                            }).ToList();

                    batchIds.ForEach(batchId =>
                    {
                        var currentBatchInstructors = batchInstructors.Where(a => a.Batch_Id == batchId).ToList();
                        if (currentBatchInstructors.Any())
                        {
                            var batchStartTimeInLocal = currentBatchInstructors.First().Batch_Start_Date;
                            DateTime startTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchStartTimeInLocal.HasValue ? DateTime.SpecifyKind((DateTime)batchStartTimeInLocal, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                            var instructorInviteNotificationData = new ClassroomInstructorInvite
                            {
                                moduleId = moduleId,
                                moduleName = moduleRecord.Module_Name,
                                skillId = moduleRecord.Skill_ID,
                                programId = moduleRecord.Program_Id,
                                programName = moduleRecord.Program_Name,
                                skillName = moduleRecord.Skill_Name,
                                moduleType = moduleRecord.Module_Type,
                                batchDate = startTimeLocal.ToString("dd MMM,yyyy hh:mm tt")
                            };
                            var batchInstructorIds = currentBatchInstructors.Select(a => a.Instructor_User_Id).ToList();
                            instructorInviteNotificationData.PrepareAndInsertNotifications<ClassroomInstructorInvite>(batchInstructorIds, moduleId, dbPointer, accessTokenString);
                        }
                    });
                }
            });
            DBEntityHelper.prepareInviteNotifications(dbPointer, accessTokenString, moduleId, moduleRecord.Skill_ID, notifications);
        }

        public void sendBatchPublishEmailInThread(int moduleId, List<int> batchIds)
        {
            TaskWithContext.Run(async () =>
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.CLASSROOM_MODULE_PARTICIPANT_ADDED_NOTIFICATION, Db);
                    var instructorEmailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_ADDED, Db);
                    if ((bool)emailTypePref.IsEnabled || (bool)instructorEmailTypePref.IsEnabled)
                    {
                        var authorEmails = DBModuleEntityHelper.getBatchAuthorEmails(dbPointer, batchIds);

                        var moduleRecord = (from module in Db.Modules
                                            join program in Db.Programs
                                            on module.Skills.Program_Id equals program.Program_Id
                                            where module.Module_ID == moduleId
                                            select new
                                            {
                                                module.Skill_ID,
                                                program.Program_Id,
                                                program.Program_Name,
                                                module.Module_Name,
                                                module.Module_Description,
                                                module.Module_Image_URL,
                                                module.Skills.Skill_Image_URL,
                                                module.Skills.Skill_Name
                                            }).FirstOrDefault();

                        var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                        var defaultOrganizerEmail = DBEntityHelper.getOrganizationFromEmail(dbPointer);
                        var organizerEmail = defaultOrganizerEmail;
                        var batchPublishNotifications = new List<ClassroomEmailNotifications>();
                        var batchPublishInstructorNotifications = new List<ClassroomEmailNotifications>();

                        var addedBy = DBModuleEntityHelper.GetModuleEnrollerName(userId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, Db);

                        // Batch and Module level attachments
                        var batchesAttachments = DBEntityHelper.getILTModuleAndBatchAttachments(moduleId, batchIds, dbPointer);

                        var ioHelper = AppHelpers.getIoHelper();
                        var imageUrl = (!string.IsNullOrEmpty(moduleRecord.Module_Image_URL)) ? ioHelper.getAbsoluteUrl(moduleRecord.Module_Image_URL, false) :
                         ioHelper.getAbsoluteUrl(moduleRecord.Skill_Image_URL, false);

                        var batchSessions = (from session in Db.Batch_Sessions where batchIds.Contains(session.Batch_id) select session).ToList();
                        var sessionJoinDetails = new List<ILTLiveSessionUserDetail>();
                        var sessionBatchIds = batchSessions.Select(a => a.Batch_id).Distinct().ToList();
                        if (sessionBatchIds.Any())
                        {
                            sessionBatchIds.ForEach(batchId =>
                            {
                                sessionJoinDetails.AddRange(DBModuleEntityHelper.getIltUserJoinDetails(dbPointer, moduleId, batchId));
                            });
                        }
                        var optimizeEmailsForOutlook = DBEntityHelper.isEmailOptimizationForOutLookRequired(dbPointer);

                        var batchParticipants = (from moduleUser in Db.Classroom_Module_Users
                                                 join batch in Db.Module_Batches on
                                                 moduleUser.batch_id equals batch.Batch_Id
                                                 join user in Db.Users on
                                                 moduleUser.User_Id equals user.User_Id
                                                 where batchIds.Contains((int)moduleUser.batch_id)
                                                 && moduleUser.Module_Id == moduleId
                                                 select new
                                                 {
                                                     userId = moduleUser.User_Id,
                                                     firstName = user.First_Name,
                                                     lastName = user.Last_Name,
                                                     email = user.Email,
                                                     batchId = batch.Batch_Id,
                                                     batchMeta = batch.Batch_MetaData,
                                                     batchStartDate = batch.Batch_Start_Date,
                                                     batchEndDate = batch.Batch_End_Date,
                                                     participantStatus = moduleUser.Batch_user_status,
                                                     batchName = batch.Batch_Name,
                                                     batchSessions = batch.Batch_Sessions.ToList()
                                                 }).ToList();

                        var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
                        if (batchParticipants.Any())
                        {
                            var preReads = DBModuleEntityHelper.getIltActivitiesUnderSection(dbPointer, moduleId, (int)ActivityMappingTypes.PRE_MODULE);
                            var moduleUrl= AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(moduleId, dbPointer);
                            batchParticipants.ForEach(batchParticipant =>
                            {
                                // Convert this to client specific timezone
                                DateTime startTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchParticipant.batchStartDate.HasValue ?
                                     DateTime.SpecifyKind((DateTime)batchParticipant.batchStartDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                                DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchParticipant.batchEndDate.HasValue ?
                                    DateTime.SpecifyKind((DateTime)batchParticipant.batchEndDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);

                                var batchMeta = (!string.IsNullOrEmpty(batchParticipant.batchMeta)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(batchParticipant.batchMeta) : new ClassRoomMetaData();
                                var userDetail = new User
                                {
                                    UserId = batchParticipant.userId,
                                    Email = batchParticipant.email,
                                    LastName = batchParticipant.lastName,
                                    FirstName = batchParticipant.firstName,
                                };
                                var batchSessionRecords = new List<ILTBatchSessionRecord>();
                                var currentBatchSessions = batchSessions.Where(a => a.Batch_id == batchParticipant.batchId).ToList();
                                if (currentBatchSessions.Any())
                                {
                                    currentBatchSessions.ForEach(a =>
                                    {
                                        var additionalNote = "";
                                        if (!string.IsNullOrEmpty(a.Session_metadata))
                                        {
                                            var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.Session_metadata);
                                            additionalNote = metaObject.additionalNote;
                                        }
                                        DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_Start_Date, DateTimeKind.Utc), timeZoneKey);
                                        DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_End_Date, DateTimeKind.Utc), timeZoneKey);

                                        batchSessionRecords.Add(new ILTBatchSessionRecord
                                        {
                                            sessionName = a.Session_Name,
                                            sessionId = a.Module_SessionRecord_Id,
                                            sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                                            sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                                            additionalNote = additionalNote
                                        });
                                    });
                                }

                                var isConfirmed = batchParticipant.participantStatus == (int)AudienceEnrollmentMode.CONFIRMED;
                                var isSessionLevelInvite = batchSessionRecords.Any() && optimizeEmailsForOutlook;
                                var attachmentFileStrings = new List<string>();
                                var currentBatchAttachments = batchesAttachments.Where(a => a.Attachment_Context_Id == batchParticipant.batchId || a.Attachment_Context_Type == (int)ContextTypes.MODULE_ATTACHMENT).ToList();
                                if (currentBatchAttachments.Any())
                                {
                                    currentBatchAttachments.ForEach(attachment =>
                                    {
                                        attachmentFileStrings.Add(attachment.Orginal_File_Url);
                                    });
                                }
                                var batchRequestCopy = new ModuleBatchRequest
                                {
                                    iltBatchSessions = batchSessions.Select(a =>
                                    new ILTBatchSession
                                    {
                                        moduleSessionRecordId = a.Module_SessionRecord_Id,
                                        sessionName = a.Session_Name,
                                        sessionStartDate = a.Session_Start_Date,
                                        sessionEndDate = a.Session_End_Date
                                    }).ToList(),
                                    batchId = batchParticipant.batchId,
                                    moduleId = moduleId,
                                    batchStartDate = batchParticipant.batchStartDate,
                                    batchEndDate = batchParticipant.batchEndDate,
                                    batchMetaData = batchParticipant.batchMeta,
                                    batchName = batchParticipant.batchName
                                };
                                var authorEmail = authorEmails.Where(a => a.batchId == batchParticipant.batchId).FirstOrDefault()?.emailId;
                                if (authorEmail != null && authorEmail != batchParticipant.email)
                                {
                                    organizerEmail = authorEmail;
                                }
                                else
                                {
                                    organizerEmail = defaultOrganizerEmail;
                                }
                                if (isSessionLevelInvite)
                                {
                                    batchSessionRecords.ForEach(batchSession =>
                                    {
                                        var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                                        var batchRequestSession = new ModuleBatchRequest
                                        {
                                            batchMetaData = batchRequestCopy.batchMetaData,
                                            batchId = batchRequestCopy.batchId,
                                            moduleId = batchRequestCopy.moduleId,
                                            batchStartDate = currentSession?.sessionStartDate,
                                            batchEndDate = currentSession?.sessionEndDate,
                                            iltBatchSessions = new List<ILTBatchSession> { currentSession },
                                            batchName = batchRequestCopy.batchName
                                        };
                                        var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                                        var emailNotification = DBModuleEntityHelper.getEmailNotificationsForLearner(
                                            userDetail,
                                            isConfirmed,
                                            batchSession.sessionName,
                                            moduleRecord.Module_Description,
                                            imageUrl,
                                            moduleUrl,
                                            moduleRecord.Skill_Name,
                                            batchRequestSession,
                                            new List<ILTBatchSessionRecord> { batchSession },
                                            sessionJoinDetails,
                                            sessionJoinDetail?.joinUrl,
                                            attachmentFileStrings,
                                            timeZoneKey,
                                            organizerEmail,
                                            dbPointer,
                                            optimizeEmailsForOutlook,
                                            null,
                                            preReads,
                                            "REQUEST",
                                            addedBy
                                        );
                                        batchPublishNotifications.AddRange(emailNotification);
                                    });
                                }
                                else
                                {
                                    batchPublishNotifications.AddRange(DBModuleEntityHelper.getEmailNotificationsForLearner(
                                        userDetail,
                                        isConfirmed,
                                        moduleRecord.Module_Name,
                                        moduleRecord.Module_Description,
                                        imageUrl,
                                        moduleUrl,
                                        moduleRecord.Skill_Name,
                                        batchRequestCopy,
                                        batchSessionRecords,
                                        sessionJoinDetails,
                                        string.Empty,
                                        attachmentFileStrings,
                                        timeZoneKey,
                                        organizerEmail,
                                        dbPointer,
                                        optimizeEmailsForOutlook,
                                        null,
                                        preReads,
                                        "REQUEST",
                                        addedBy
                                    ));
                                }

                            });
                            if (batchPublishNotifications.Any())
                            {
                                if ((bool)emailTypePref.IsEnabled)
                                {
                                    await DBModuleEntityHelper.sendClassroomNotifications(batchPublishNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_PARTICIPANT_ADDED_NOTIFICATION, dbPointer);
                                }
                            }
                        }

                        var batchInstructors = (from batchInstructor in Db.Module_Batch_Instructors
                                                join batch in Db.Module_Batches on
                                                 batchInstructor.Batch_Id equals batch.Batch_Id
                                                join user in Db.Users on
                                                batchInstructor.Instructor_User_Id equals user.User_Id
                                                where batchIds.Contains(batchInstructor.Batch_Id)
                                                && batchInstructor.Module_Id == moduleId
                                                select new
                                                {
                                                    userId = batchInstructor.Instructor_User_Id,
                                                    firstName = user.First_Name,
                                                    lastName = user.Last_Name,
                                                    email = user.Email,
                                                    batchId = batch.Batch_Id,
                                                    batchMeta = batch.Batch_MetaData,
                                                    batchStartDate = batch.Batch_Start_Date,
                                                    batchEndDate = batch.Batch_End_Date,
                                                    batchName = batch.Batch_Name
                                                });
                        if (batchInstructors.Any())
                        {
                            var instructorPermissions = DBModuleEntityHelper.getInstructorPermissions(batchInstructors.Select(a => a.userId).ToList(), moduleRecord.Skill_ID, dbPointer, Db);
                            var trainingMaterials = DBModuleEntityHelper.getIltActivitiesUnderSection(dbPointer, moduleId, (int)ActivityMappingTypes.TRAINING_MATERIAL);

                            foreach (var instructor in batchInstructors)
                            {
                                var userDetail = new User
                                {
                                    UserId = instructor.userId,
                                    Email = instructor.email,
                                    LastName = instructor.lastName,
                                    FirstName = instructor.firstName
                                };
                                var authorEmail = authorEmails.Where(a => a.batchId == instructor.batchId).FirstOrDefault()?.emailId;
                                if (authorEmail != null && authorEmail != instructor.email)
                                {
                                    organizerEmail = authorEmail;
                                }
                                else
                                {
                                    organizerEmail = defaultOrganizerEmail;
                                }

                                var batchRequestCopy = new ModuleBatchRequest
                                {
                                    iltBatchSessions = batchSessions.Select(a =>
                                    new ILTBatchSession
                                    {
                                        moduleSessionRecordId = a.Module_SessionRecord_Id,
                                        sessionName = a.Session_Name,
                                        sessionStartDate = a.Session_Start_Date,
                                        sessionEndDate = a.Session_End_Date
                                    }).ToList(),
                                    batchId = instructor.batchId,
                                    moduleId = moduleId,
                                    batchStartDate = instructor.batchStartDate,
                                    batchEndDate = instructor.batchEndDate,
                                    batchMetaData = instructor.batchMeta,
                                    batchName = instructor.batchName
                                };

                                var instructorPermission = instructorPermissions.Where(a => a.instructorId == instructor.userId).FirstOrDefault();
                                var permissionIds = new List<int>();
                                if (instructorPermission != null)
                                {
                                    permissionIds = instructorPermission.permissions.Select(a => a.permissionId).ToList();
                                }
                                var metaObject = new
                                {
                                    moduleRecord.Skill_ID,
                                    moduleRecord.Skill_Name,
                                    moduleRecord.Program_Id,
                                    moduleRecord.Program_Name,
                                    skillPermissions = permissionIds
                                };
                                var encodedMetaString = DBModuleEntityHelper.getEncodedMetaForModuleUrl(metaObject);
                                var moduleUrl = $"{clientUrl}#!/classroom/create/{moduleRecord.Skill_ID}/{moduleId}/4/{encodedMetaString}";

                                var isSessionLevelInvite = batchSessions.Any() && optimizeEmailsForOutlook;
                                var batchSessionRecords = new List<ILTBatchSessionRecord>();
                                var currentBatchSessions = batchSessions.Where(a => a.Batch_id == instructor.batchId).ToList();
                                if (currentBatchSessions.Any())
                                {
                                    currentBatchSessions.ForEach(a =>
                                    {
                                        var additionalNote = "";
                                        if (!string.IsNullOrEmpty(a.Session_metadata))
                                        {
                                            var sessionMetaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.Session_metadata);
                                            additionalNote = sessionMetaObject.additionalNote;
                                        }
                                        DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_Start_Date, DateTimeKind.Utc), timeZoneKey);
                                        DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_End_Date, DateTimeKind.Utc), timeZoneKey);

                                        batchSessionRecords.Add(new ILTBatchSessionRecord
                                        {
                                            sessionName = a.Session_Name,
                                            sessionId = a.Module_SessionRecord_Id,
                                            sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                                            sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                                            additionalNote = additionalNote
                                        });
                                    });
                                }
                                if (isSessionLevelInvite)
                                {
                                    batchSessionRecords.ForEach(batchSession =>
                                    {

                                        var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                                        var batchRequestSession = new ModuleBatchRequest
                                        {
                                            batchMetaData = batchRequestCopy.batchMetaData,
                                            batchId = batchRequestCopy.batchId,
                                            moduleId = batchRequestCopy.moduleId,
                                            batchStartDate = currentSession?.sessionStartDate,
                                            batchEndDate = currentSession?.sessionEndDate,
                                            batchName = batchRequestCopy.batchName,
                                            iltBatchSessions = new List<ILTBatchSession> { currentSession }
                                        };
                                        var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                                        var emailNotification = DBModuleEntityHelper.getEmailNotificationsForLearner(
                                            userDetail,
                                            true,
                                            batchSession.sessionName,
                                            moduleRecord.Module_Description,
                                            imageUrl,
                                            moduleUrl,
                                            moduleRecord.Skill_Name,
                                            batchRequestSession,
                                            new List<ILTBatchSessionRecord> { batchSession },
                                            sessionJoinDetails,
                                            sessionJoinDetail?.joinUrl,
                                            null,
                                            timeZoneKey,
                                            organizerEmail,
                                            dbPointer,
                                            optimizeEmailsForOutlook,
                                            null,
                                            trainingMaterials
                                        );
                                        batchPublishInstructorNotifications.AddRange(emailNotification);
                                    });
                                }
                                else
                                {
                                    batchPublishInstructorNotifications.AddRange(DBModuleEntityHelper.getEmailNotificationsForLearner(
                                        userDetail,
                                        true,
                                        moduleRecord.Module_Name,
                                        moduleRecord.Module_Description,
                                        imageUrl,
                                        moduleUrl,
                                        moduleRecord.Skill_Name,
                                        batchRequestCopy,
                                        batchSessionRecords,
                                        sessionJoinDetails,
                                        string.Empty,
                                        null,
                                        timeZoneKey,
                                        organizerEmail,
                                        dbPointer,
                                        optimizeEmailsForOutlook,
                                        null,
                                        trainingMaterials
                                    ));
                                }
                            }
                            if (batchPublishInstructorNotifications.Any())
                            {
                                if ((bool)instructorEmailTypePref.IsEnabled)
                                {
                                    await DBModuleEntityHelper.sendClassroomNotifications(batchPublishInstructorNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_INSTRUCTOR_ADDED, dbPointer);
                                }
                            }
                        }
                    }
                }
            });
        }

        public void sendBatchCancellationEmailInThread(int moduleId, List<int> batchIds)
        {
            TaskWithContext.Run(async () =>
            {
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.CLASSROOM_BATCH_USER_CANCELLATION, Db);
                    var instructorEmailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.CLASSROOM_BATCH_INSTRUCTOR_CANCELLATION, Db);
                    if ((bool)emailTypePref.IsEnabled || (bool)instructorEmailTypePref.IsEnabled)
                    {
                        var moduleRecord = (from module in Db.Modules
                                            where module.Module_ID == moduleId
                                            select new
                                            {
                                                module.Module_Name,
                                                module.Module_Description,
                                                module.Skills.Skill_Name
                                            }).FirstOrDefault();

                        var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                        var organizerEmail = DBEntityHelper.getOrganizationFromEmail(dbPointer);

                        var batchCancellationNotifications = new List<ClassroomEmailNotifications>();
                        var batchCancellationInstructorNotifications = new List<ClassroomEmailNotifications>();
                        if ((bool)emailTypePref.IsEnabled)
                        {
                            var batchParticipants = (from moduleUser in Db.Classroom_Module_Users
                                                     join batch in Db.Module_Batches on
                                                     moduleUser.batch_id equals batch.Batch_Id
                                                     join user in Db.Users on
                                                     moduleUser.User_Id equals user.User_Id
                                                     where batchIds.Contains((int)moduleUser.batch_id)
                                                     && moduleUser.Module_Id == moduleId
                                                     select new
                                                     {
                                                         userId = moduleUser.User_Id,
                                                         firstName = user.First_Name,
                                                         lastName = user.Last_Name,
                                                         email = user.Email,
                                                         batchId = batch.Batch_Id,
                                                         batchMeta = batch.Batch_MetaData,
                                                         batchStartDate = batch.Batch_Start_Date,
                                                         batchEndDate = batch.Batch_End_Date
                                                     }).ToList();

                            if (batchParticipants.Any())
                            {
                                batchParticipants.ForEach(batchParticipant =>
                                {
                                    // Convert this to client specific timezone
                                    DateTime startTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchParticipant.batchStartDate.HasValue ?
                                         DateTime.SpecifyKind((DateTime)batchParticipant.batchStartDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                                    DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchParticipant.batchEndDate.HasValue ?
                                        DateTime.SpecifyKind((DateTime)batchParticipant.batchEndDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);

                                    var batchMeta = (!string.IsNullOrEmpty(batchParticipant.batchMeta)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(batchParticipant.batchMeta) : new ClassRoomMetaData();
                                    ClassroomEmailNotifications classRoomEmailNotification = new ClassroomEmailNotifications
                                    {
                                        userId = batchParticipant.userId,
                                        emailId = batchParticipant.email,
                                        classroomModuleName = moduleRecord.Module_Name,
                                        skillName = moduleRecord.Skill_Name,
                                        learnerLastName = batchParticipant.lastName,
                                        venue = string.IsNullOrEmpty(batchMeta.venue) ? LocaleConstants.TO_BE_ANNOUNCED : batchMeta.venue,
                                        locationName = batchMeta.location.locationName,
                                        lat = batchMeta.location.lat,
                                        lng = batchMeta.location.lng,
                                        startDateAndTime = (!batchParticipant.batchStartDate.HasValue) ? LocaleConstants.TO_BE_ANNOUNCED : startTimeLocal.ToString("dd MMM,yyyy hh:mm tt"),
                                        endDateAndTime = (!batchParticipant.batchEndDate.HasValue) ? "" : endTimeLocal.ToString("dd MMM,yyyy hh:mm tt"),
                                        moduleDescription = moduleRecord.Module_Description,
                                        learnerFirstName = batchParticipant.firstName,
                                        clientTimeZone = timeZoneKey
                                    };
                                    // TO-DO: Should implement session wise invite if we include this feature
                                    classRoomEmailNotification.invitations.Add(new LearnerLiveSessionInvitationData
                                    {
                                        liveModuleName = moduleRecord.Module_Name,
                                        attendee = batchParticipant.email,
                                        eventId = $"{dbPointer}CL{moduleId}B{batchParticipant.batchId}",
                                        organizer = organizerEmail,
                                        location = classRoomEmailNotification.venue,
                                        calendarEndDate = (DateTime)batchParticipant.batchEndDate,
                                        calendarStartDate = startTimeLocal,
                                        icalStartDateTime = (DateTime)batchParticipant.batchStartDate,
                                        icalEndDateTime = (DateTime)batchParticipant.batchEndDate,
                                        method = "CANCEL",
                                        description = moduleRecord.Module_Description,
                                        sessionDate = startTimeLocal.ToString("MMMM dd, yyyy (dddd)"),
                                        sessionStartTime = startTimeLocal.ToString("hh:mm tt"),
                                        sessionEndTime = endTimeLocal.ToString("hh:mm tt"),
                                        skillName = moduleRecord.Skill_Name,
                                        clientTimeZone = timeZoneKey
                                    });
                                    batchCancellationNotifications.Add(classRoomEmailNotification);
                                });
                                if (batchCancellationNotifications.Any())
                                {
                                    await DBModuleEntityHelper.sendClassroomNotifications(batchCancellationNotifications, (int)EmailTemplateTypes.CLASSROOM_BATCH_USER_CANCELLATION, dbPointer);
                                }
                            }
                        }

                        if ((bool)instructorEmailTypePref.IsEnabled)
                        {
                            var batchInstructors = (from batchInstructor in Db.Module_Batch_Instructors
                                                    join batch in Db.Module_Batches on
                                                     batchInstructor.Batch_Id equals batch.Batch_Id
                                                    join user in Db.Users on
                                                    batchInstructor.Instructor_User_Id equals user.User_Id
                                                    where batchIds.Contains(batchInstructor.Batch_Id)
                                                    && batchInstructor.Module_Id == moduleId
                                                    select new
                                                    {
                                                        userId = batchInstructor.Instructor_User_Id,
                                                        firstName = user.First_Name,
                                                        lastName = user.Last_Name,
                                                        email = user.Email,
                                                        batchId = batch.Batch_Id,
                                                        batchMeta = batch.Batch_MetaData,
                                                        batchStartDate = batch.Batch_Start_Date,
                                                        batchEndDate = batch.Batch_End_Date
                                                    });
                            if (batchInstructors.Any())
                            {
                                foreach (var instructor in batchInstructors)
                                {
                                    DateTime startTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(instructor.batchStartDate.HasValue ? DateTime.SpecifyKind((DateTime)instructor.batchStartDate, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);

                                    DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(instructor.batchEndDate.HasValue ? DateTime.SpecifyKind((DateTime)instructor.batchEndDate, DateTimeKind.Utc) : DateTime.Now, timeZoneKey);

                                    var batchMeta = (!string.IsNullOrEmpty(instructor.batchMeta)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(instructor.batchMeta) : new ClassRoomMetaData();

                                    ClassroomEmailNotifications classRoomEmailNotification = new ClassroomEmailNotifications
                                    {
                                        userId = instructor.userId,
                                        emailId = instructor.email,
                                        classroomModuleName = moduleRecord.Module_Name,
                                        skillName = moduleRecord.Skill_Name,
                                        learnerLastName = instructor.lastName,
                                        venue = string.IsNullOrEmpty(batchMeta.venue) ? LocaleConstants.TO_BE_ANNOUNCED : batchMeta.venue,
                                        locationName = batchMeta.location.locationName,
                                        lat = batchMeta.location.lat,
                                        lng = batchMeta.location.lng,
                                        startDateAndTime = (!instructor.batchStartDate.HasValue) ? LocaleConstants.TO_BE_ANNOUNCED : startTimeLocal.ToString("dd MMM,yyyy hh:mm tt"),
                                        endDateAndTime = (!instructor.batchEndDate.HasValue) ? "" : endTimeLocal.ToString("dd MMM,yyyy hh:mm tt"),
                                        moduleDescription = moduleRecord.Module_Description,
                                        learnerFirstName = instructor.firstName,
                                        clientTimeZone = timeZoneKey
                                    };

                                    //Attach cancellation ICS if the batch has dates
                                    if (instructor.batchStartDate.HasValue)
                                    {
                                        classRoomEmailNotification.invitations.Add(new LearnerLiveSessionInvitationData
                                        {
                                            liveModuleName = moduleRecord.Module_Name,
                                            attendee = instructor.email,
                                            eventId = $"{dbPointer}CL{moduleId}B{instructor.batchId}",
                                            organizer = organizerEmail,
                                            location = classRoomEmailNotification.venue,
                                            calendarEndDate = (DateTime)instructor.batchEndDate,
                                            calendarStartDate = startTimeLocal,
                                            icalEndDateTime = (DateTime)instructor.batchEndDate,
                                            icalStartDateTime = (DateTime)instructor.batchStartDate,
                                            method = "CANCEL",
                                            description = moduleRecord.Module_Description,
                                            sessionDate = startTimeLocal.ToString("MMMM dd, yyyy (dddd)"),
                                            sessionStartTime = startTimeLocal.ToString("hh:mm tt"),
                                            sessionEndTime = endTimeLocal.ToString("hh:mm tt"),
                                            skillName = moduleRecord.Skill_Name,
                                            clientTimeZone = timeZoneKey
                                        });
                                    }
                                    batchCancellationInstructorNotifications.Add(classRoomEmailNotification);
                                }
                                if (batchCancellationInstructorNotifications.Any())
                                {
                                    await DBModuleEntityHelper.sendClassroomNotifications(batchCancellationInstructorNotifications, (int)EmailTemplateTypes.CLASSROOM_BATCH_INSTRUCTOR_CANCELLATION, dbPointer);
                                }
                            }
                        }
                    }
                }
            });
        }

        [HttpPost, Route("api/module/enrollMyReporteesToClassRoomModule")]
        public async Task<bool> enrollMyReporteesToClassRoomModule(ClassroomModulePublishReqeust classroomModulePublishReqeust)
        {
            var moduleDetails = (from module in Db.Modules
                                 where module.Module_ID == classroomModulePublishReqeust.moduleId
                                 select new
                                 {
                                     skillId = module.Skill_ID,
                                     moduleDueDate = module.Module_Due_Date,
                                 }).FirstOrDefault();
            if (moduleDetails == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"{classroomModulePublishReqeust.moduleId} is an invalid Module Id.");
            }

            var batchMeta = await Db.Module_Batches
            .Where(b => b.Module_Id == classroomModulePublishReqeust.moduleId
                        && b.Batch_Id == classroomModulePublishReqeust.batchId)
            .Select(b => b.Batch_MetaData)
            .FirstOrDefaultAsync();

            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            List<Classroom_Module_Users> moduleAudiences;
            using (var transaction = Db.Database.BeginTransaction())
            {
                moduleAudiences = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetClassroomBatchAudienceWithLock), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<Classroom_Module_Users>(queries, new { classroomModulePublishReqeust.batchId, classroomModulePublishReqeust.moduleId }, dbPointer);
                });
            }

            var batchMetaObj = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchMeta);

            var metaInfo = new ClassroomAudienceMeta
            {
                enrollmentType = (int)ModuleEnrollmentTypes.MANAGER_ENROLLED,
                batchId = classroomModulePublishReqeust.batchId
            };
            var (isCapacityAvailable, errMsg) = DBModuleEntityHelper.ValidateBatchCapacity(moduleAudiences, classroomModulePublishReqeust.selectedLearnerIds.Count(), batchMetaObj, metaInfo);

            if (!isCapacityAvailable)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.ExpectationFailed, "BATCH_CAPACITY_FULL", $"{errMsg}");
            }
            // Assign reportees to the module's skill if not already mapped
            DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, classroomModulePublishReqeust.selectedLearnerIds, moduleDetails.skillId, accessTokenString);
            var eventConfig = AppHelpers.getEventConfig();
            foreach (var learnerId in classroomModulePublishReqeust.selectedLearnerIds)
            {
                try
                {
                    var dataToSend = new
                    {
                        moduleId = classroomModulePublishReqeust.moduleId,
                        batchId = classroomModulePublishReqeust.batchId,
                        learnerId = learnerId,
                        managerId = userId,
                        enrollingMode = (int)ModuleEnrollmentTypes.MANAGER_ENROLLED,
                        dbPointer = dbPointer,
                        accessTokenString = accessTokenString,
                        graphToken = getGraphAccessToken()
                    };
                    var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.ilt.enroll-reportees", null, dataToSend, new MessageContext(
                            dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], null, AgentType.WEB_UI));
                    await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"ILT Enroll my reportees To Queue is failed for learner {learnerId} and module {classroomModulePublishReqeust.moduleId}", ex, dbPointer);
                }
            }
            TaskWithContext.Run(() =>
            {
                IOCContainer
                                .getAll<IModuleEvents>()
                                .ToList()
                                .ForEach(s => s.onModuleUpdate(dbPointer, classroomModulePublishReqeust.moduleId));
            });

            return true;
        }

        [HttpGet, Route("api/module/enrolltoClassroomModule/{moduleId}/{batchId}/{enrollingUserId}/{enrollingMode}")]
        public async Task<dynamic> enrolltoClassroomModule(int moduleId, int batchId, int enrollingUserId, int enrollingMode, bool bulkEnroll = false, bool isReporteesEnroll = false)
        {
            using(var db = new Skilltron_ClientConnection(Db.DbPointer))
            {
                if (!isReporteesEnroll && !DBEntityHelper.isModuleInJourneyUnLocked(userId, moduleId, db))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "MODULE_LOCKED_IN_JOURNEY", $"Module locked in journey");
                }
                var enrolledUserIds = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetEnrolledUserIds), queries =>
                {
                    return _dapperHelper.QueryList<int>(queries, new { batchId, moduleId }, dbPointer);
                });
                if (enrolledUserIds.Contains(enrollingUserId))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "USER_ALREADY_ENROLLED_IN_BATCH", $"User Already enrolled in this batch");
                }
                var isUserMarkedPresentinAnyBatch = false;
                var isMultiBatchSupportAvailable = DBEntityHelper.isMultiBatchSupportAvailable(Db);
                if (!isMultiBatchSupportAvailable)
                {
                   isUserMarkedPresentinAnyBatch = DBEntityHelper.isUserPresentinAnyBatch(moduleId, userId, Db);
                   if (isUserMarkedPresentinAnyBatch)
                   {
                       throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "USER_MARKED_PRESENT", $"User is already present in another batch");
                   }
                }
                var currUser = DBEntityHelper.getLoggedInUser(userId, db);
                var batchRecord = (from batch in Db.Module_Batches
                                   where batch.Batch_Id == batchId
                                   select new
                                   {
                                       batch.Batch_Start_Date,
                                       batch.Batch_MetaData,
                                       batch.Batch_End_Date
                                   }).FirstOrDefault();
                var batchMeta = (!string.IsNullOrEmpty(batchRecord.Batch_MetaData)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(batchRecord.Batch_MetaData) : new ClassRoomMetaData();
                var batchRequest = new ModuleBatchRequest
                {
                    batchId = batchId,
                    batchStartDate = batchRecord.Batch_Start_Date,
                    batchEndDate = batchRecord.Batch_End_Date,
                    batchMetaData = batchRecord.Batch_MetaData,
                    batchParticipants = new List<ClassRoomAudienceDetail> {
                        new ClassRoomAudienceDetail {
                            UserId = enrollingUserId
                        }
                    }
                };
                var loggedInUser = DBEntityHelper.getLoggedInUser(userId, db);
                var isSuperAdmin = loggedInUser.doesUserhasAdminRights() && !DBModuleEntityHelper.hasRestrictedAdmin(userId, db);
                var customValidationErrorObject = DBEntityHelper.checkCustomValidations(db, db.DbPointer, isSuperAdmin, batchRequest, false, true);
                if (customValidationErrorObject != null && customValidationErrorObject.bannedUserIds.Any())
                {
                    return new { isCustomValidationFailed = true, customValidationErrorObject };
                }
                bool checkOverlaps = false;
                bool.TryParse(Request.GetQueryString("checkOverlaps"), out checkOverlaps);
                if (checkOverlaps)
                {
                    if (!batchMeta.isNominationBatch)
                    {
                        var overlappingRecords = await DBEntityHelper.getBatchOverlaps(db.DbPointer, batchRequest);

                        if (overlappingRecords.Any())
                        {
                            return overlappingRecords.FirstOrDefault(); // We going to display only one batch name in the alert
                        }
                    }
                }
                var moduleBatchInstructors = DBEntityHelper.getILTBatchInstructors(db.DbPointer, moduleId);
                if (moduleBatchInstructors.Contains(enrollingUserId))
                {
                    throw APIResponseErrors.DIS_Module_003.CustomException(HttpStatusCode.ExpectationFailed);
                }
                var enrollmentResult = await DBEntityHelper.enrolltoClassroomModule(db, moduleId, batchId, enrollingUserId, enrollingMode, currUser, db.DbPointer, accessTokenString, getGraphAccessToken());
                DBModuleEntityHelper.checkAndAddLearnersToPreReadModules(db.DbPointer, accessTokenString, moduleId, new List<int> { enrollingUserId });
                await DBEntityHelper.updateModuleChangesToJourneyByUsers(moduleId, db.DbPointer, new List<int> { enrollingUserId });
                return enrollmentResult;
            }
        }

        [HttpPost, Route("api/module/pushClassroomModule")]
        public async Task<bool> pushClassroomModule(ClassroomModulePublishReqeust skillModuleRequest)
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
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            await DBEntityHelper.enrolltoClassroomModule(Db, skillModuleRequest.moduleId, skillModuleRequest.batchId, userId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, currUser, dbPointer, accessTokenString, getGraphAccessToken());
            return true;
        }

        [HttpGet, Route("api/module/requestEnrollmentApproval/{moduleId}/{batchId}/{enrollingUserId}/{enrollingMode}")]
        public dynamic requestEnrollmentApproval(int moduleId, int batchId, int enrollingUserId, int enrollingMode)
        {
            var iltRequest = new ILTRequest
            {
                requestType = 1,
                batchId = batchId,
                userId = userId,
                dbPointer = dbPointer
            };
            string encryptedRequest = HttpUtility.UrlEncode(CryptoHelper.Encrypt(iltRequest));
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json"
                },
                Encoding = Encoding.UTF8
            };

            var userManagersWithoutEmail = (from user in Db.Users
                                            join userManager in Db.User_Managers
                                            on user.User_Id equals userManager.Manager_Id
                                    where userManager.User_Id==userId && string.IsNullOrEmpty(user.Email)
                                            select user
                                    ).Any();

            if (userManagersWithoutEmail)
            {
                return new { errorCode = (int)ModuleAccessabilityErrors.APPROVAL_MANAGER_EMAIL_UNAVAILABLE };
            }

            string response = webClient.DownloadString($"{AppHelpers.getExternalConfigUrl(ExternalConfigs.DISPRZFUNCTIONSDOTNET5APIURL, dbPointer)}ProcessILTRequestV2?request={encryptedRequest}");
            return true;
        }

        [HttpPost, Route("api/module/importParticipantAttendance")] //Request body contains binary data and URL params are used for business logic.
        public async Task<HttpResponseMessage> importParticipantAttendance()
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            int SessionId = int.TryParse(Request.GetQueryString("sessionId"), out SessionId) ? SessionId : 0;

            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var response = new TotalParticipantLogRequest();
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
                return Request.CreateResponse(HttpStatusCode.OK,
                    JsonConvert.SerializeObject(response, new JsonSerializerSettings
                    {
                        ContractResolver = new CamelCasePropertyNamesContractResolver()
                    }));
                // The file might be corrupt or empty so return empty users list
            }
            try
            {
                var attendanceDict = new Dictionary<string, ParticipantLogRequest>();
                var invalidUsersHashset = new HashSet<string>();
                var invalidUsersExcel = new List<Dictionary<string, string>>();
                int totalRecordsImported = 0;

                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    if (!string.IsNullOrWhiteSpace(dr["User Id"].ToString()))
                    {
                        var attendanceValue = dr["Attendance"].ToString().Trim().ToLower();
                        var attendance = (attendanceValue == "present" || attendanceValue == "0") ? 0 : 1;

                        var userName = dr["User Id"].ToString().Trim().ToLower();
                        var comments = dr["Comments"].ToString().Trim().ToLower();
                        totalRecordsImported++;

                        if (!string.IsNullOrEmpty(comments) && comments.Length > 150)
                        {
                            return Request.CreateErrorResponse(HttpStatusCode.NotAcceptable, JsonConvert.SerializeObject(new
                            {
                                errorCode = "COMMENT_LENGTH_EXCEEDS",
                                errorMessage = $"Comments can only be a maximum of 150 Characters. Please make appropriate changes and re-upload the excel"
                            }));
                        }

                        string reason = "";

                        if ((invalidUsersHashset.TryGetValue(userName, out var username) || attendanceDict.ContainsKey(userName)))
                        {
                            reason = "Duplicate";
                        }
                        else if (attendanceValue != "present" && attendanceValue != "absent")
                        {
                            reason = "Invalid Attendance";
                        }

                        if (!string.IsNullOrEmpty(reason))
                        {
                            if (attendanceDict.ContainsKey(userName))
                            {
                                var existingRecord = attendanceDict[userName];
                                var existingAttenndanceValue = existingRecord.attendance == 0 ? "present" : "absent";
                                invalidUsersExcel.Add(new Dictionary<string, string>
                                {
                                    { "userId", existingRecord.userName },
                                    { "attendance", existingAttenndanceValue},
                                    { "comments", existingRecord.comments },
                                    { "reason", "Duplicate" }
                                });
                            }
                            invalidUsersExcel.Add(new Dictionary<string, string>
                            {
                                { "userId", userName },
                                { "attendance", attendanceValue },
                                { "comments", comments },
                                { "reason", reason }
                            });

                            invalidUsersHashset.Add(userName);
                            attendanceDict.Remove(userName);
                            continue;
                        }

                        var participantLogRecord = new ParticipantLogRequest();
                        participantLogRecord.userName = userName;
                        participantLogRecord.attendance = attendance;
                        participantLogRecord.comments = comments;
                        attendanceDict[userName] = participantLogRecord;
                    }
                }
                var existingUsersList = attendanceDict.Keys.ToList();
                var allExistingUsers = DBEntityHelper.getUserInfoFromDetails(dbPointer, existingUsersList);
                var allExistingUserNames = allExistingUsers.Select(u => u.userName.ToLower()).ToHashSet();
                var queryResult = await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetBatchParticipantsUsername), queries =>
                {
                    return _dapperHelper.QueryListAsync<string>(queries, new { batchId, moduleId, participantMode = 1 }, dbPointer);
                });

                var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
                var allBatchParticpantsUsername = new List<string>();

                if (isUserNameEncoded)
                {
                    queryResult.ForEach(u => allBatchParticpantsUsername.Add(u.Decode().ToLower()));
                } else
                {
                    queryResult.ForEach(u => allBatchParticpantsUsername.Add(u.ToLower()));
                }

                foreach (var userName in existingUsersList)
                {
                    bool isExternalUser = !allExistingUserNames.Contains(userName);
                    bool isNotInBatch = !allBatchParticpantsUsername.Contains(userName);

                    if (attendanceDict.TryGetValue(userName, out var userRecord))
                    {
                        string attendanceStatus = userRecord.attendance == 0 ? "Present" : "Absent";

                        if (isExternalUser)
                        {
                            invalidUsersExcel.Add(new Dictionary<string, string>
                            {
                                { "userId", userName },
                                { "attendance", attendanceStatus },
                                { "comments", userRecord.comments },
                                { "reason", "External User" }
                            });
                        }
                        else if (isNotInBatch)
                        {
                            invalidUsersExcel.Add(new Dictionary<string, string>
                            {
                                { "userId", userName },
                                { "attendance", attendanceStatus },
                                { "comments", userRecord.comments },
                                { "reason", "User Not in Batch" }
                            });
                        }

                        if (isExternalUser || isNotInBatch)
                        {
                            attendanceDict.Remove(userName);
                        }
                    }
                }

                response.InvaidUsersCount = totalRecordsImported - attendanceDict.Count;
                response.TotalRecordImported = totalRecordsImported;
                response.ValidUsersCount = attendanceDict.Count;
                response.TotalLearnersInSession = allBatchParticpantsUsername.Count;
                response.participantLogRequest = attendanceDict.Values.ToList();
                if (response.InvaidUsersCount > 0)
                {
                    var ioHelper = AppHelpers.getIoHelper();

                    var exportRequest = new ExportToExcelRequest
                    {
                        excelFields = new List<ExcelField>
                        {
                             new ExcelField
                             {
                                 fieldDisplayName = "User ID",
                                 fieldName = "userId",
                                 dataType = "string"
                             },
                             new ExcelField
                             {
                                 fieldDisplayName = "Comments",
                                 fieldName = "comments",
                                 dataType = "string"
                             },
                             new ExcelField
                             {
                                 fieldDisplayName = "Attendance",
                                 fieldName = "attendance",
                                 dataType = "string"
                             },
                             new ExcelField
                             {
                                 fieldDisplayName = "Reasons for Attendance Import Failure",
                                 fieldName = "reasons",
                                 dataType = "string"
                             }
                        },
                        data = new List<Dictionary<string, string>>()
                    };

                    foreach (var data in invalidUsersExcel.OrderBy(d => d["userId"], StringComparer.OrdinalIgnoreCase))
                    {
                        exportRequest.data.Add(new Dictionary<string, string>
                        {
                            {"userId", data["userId"] },
                            {"comments", data["comments"] ??  "" },
                            {"attendance", data["attendance"] ?? "" },
                            {"reasons", data["reason"] }
                        });
                    };
                    var SessionName = (from session in Db.Batch_Sessions
                                       where session.Module_SessionRecord_Id == SessionId
                                       select session.Session_Name).FirstOrDefault();

                    exportRequest.workSheetName = "Invalid Users";
                    exportRequest.fileName = $"Invalid-Attendace-Import-Summary-{SessionName}-{DateTime.Now.ToString("yyyy-MM-dd-HH_mm_ss")}.xlsx";
                    var excelResponse = AppHelpers.GenerateExcel(exportRequest);

                    Stream excelStream = await excelResponse.Content.ReadAsStreamAsync();
                    var folderPath = ioHelper.getContentFolderPath("", true, dbPointer, true);
                    response.InvalidUsersExcelLink = ioHelper.getAbsoluteUrl(ioHelper.saveFile(String.Format("{0}/{1}", folderPath[0], exportRequest.fileName), excelStream, excelResponse.Content.Headers.ContentType.MediaType, false), false);
                }
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }
            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }

        /// <summary>
        /// Method to clone classroom Module
        /// </summary>
        /// <param name="classroomCloneRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/module/cloneClassroomModule")]
        public async Task<CloneModuleResponse> CloneClassroomModule(ClassroomCloneRequest classroomCloneRequest)
        {
            var response = new CloneModuleResponse();
            var moduleRecord = Db.Modules.Find(classroomCloneRequest.moduleId);
            if (moduleRecord != null)
            {
                response = await DBModuleEntityHelper.cloneModuleToNewSkill(Db,classroomCloneRequest.toSkillId,classroomCloneRequest.moduleId,userId,accessTokenString);
                DBEntityHelper.cloneModuleAttachments(Db, classroomCloneRequest.moduleId, response.newModuleId, (int)ContextTypes.MODULE_ATTACHMENT);
                CloneModuleBatches(classroomCloneRequest.moduleId, response.newModuleId, ((classroomCloneRequest.fromSkillId == classroomCloneRequest.toSkillId) && classroomCloneRequest.audienceToBeCloned));
                Db.SaveChanges();
                TaskWithContext.Run(() =>
                {
                    IOCContainer
                    .getAll<IModuleEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleUpdate(dbPointer, response.newModuleId));
                });

            }

            return response;
        }

        /// <summary>
        /// Method to clone session
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="batchId"></param>
        /// <param name="sessionId"></param>
        /// <param name="toBatchId"></param>
        /// <returns></returns>
        [HttpGet, Route("api/module/{moduleId}/batch/{batchId}/session/{sessionId}/clone/{toBatchId}")]
        public async Task<List<ILTBatchSession>> CloneBatchSession(int moduleId, int batchId, int sessionId, int toBatchId)
        {
            var iltBatchSessions = new List<ILTBatchSession>();
            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            var toBatchDetail = (from batchDetail in Db.Module_Batches
                                 where batchDetail.Module_Id == moduleId && batchDetail.Batch_Id == toBatchId
                                 select new
                                 {
                                     batchDetail.Batch_Id,
                                     batchDetail.Batch_Name,
                                     batchDetail.Batch_MetaData,
                                 }).FirstOrDefault();

            SqlMapper.AddTypeHandler(new CustomTypeHandler<SessionCreator>());
            SqlMapper.AddTypeHandler(new ListOfObjectTypeHandler<SessionInstructor>());
            var GetBatchSessionDetailsQuery = isUserNameEncoded ? SQLFileConstants.GetBatchSessionDetailsForEncryptedDb : SQLFileConstants.GetBatchSessionDetails;
            ILTBatchSession fromBatchSession = await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(GetBatchSessionDetailsQuery), queries =>
            {
                return _dapperHelper.QueryAsync<ILTBatchSession>(queries, new { moduleId, batchId, sessionId = sessionId > 0 ? sessionId : (int?)null }, dbPointer);
            });

            if (fromBatchSession != null && toBatchDetail != null)
            {
                if (isUserNameEncoded)
                {
                    fromBatchSession = DecodeSessionDetailsForEncryptedDB(new List<ILTBatchSession> { fromBatchSession}).FirstOrDefault();
                }
                var ioHelper = AppHelpers.getIoHelper();
                var toBatchSessions = await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(GetBatchSessionDetailsQuery), queries =>
                {
                    return _dapperHelper.QueryListAsync<ILTBatchSession>(queries, new { sessionId = (int?)null, moduleId, batchId = toBatchId }, dbPointer);
                });

                if (isUserNameEncoded && toBatchSessions.Any())
                {
                    toBatchSessions = DecodeSessionDetailsForEncryptedDB(toBatchSessions);
                }

                if (toBatchSessions.Any())
                {
                    var toBatchLiveSessionEntities = LiveSessionEntityHelper.GetLiveSessionEntityMappings(
                        Db,
                        dbPointer,
                        accessTokenString,
                        toBatchSessions.Select(item => item.moduleSessionRecordId).ToList()
                    );

                    toBatchSessions.ForEach((session) =>
                    {
                        var sessionMeta = !string.IsNullOrEmpty(session.iltBatchSessionMeta)
                            ? JsonConvert.DeserializeObject<ILTBatchSessionMeta>(session.iltBatchSessionMeta)
                            : new ILTBatchSessionMeta();
                        sessionMeta.parentSessionId = 0;
                        sessionMeta.isRecurring = false;
                        sessionMeta.jobId = "";

                        if (session.creator?.ProfilePic != null)
                        {
                            session.creator.ProfilePic = ioHelper.getAbsoluteUrl(session.creator.ProfilePic, false);
                        }

                        if (session.presenters != null && session.presenters.Any())
                        {
                            session.presenters.ForEach(p =>
                            {
                                if (!string.IsNullOrEmpty(p.ProfilePic))
                                {
                                    p.ProfilePic = ioHelper.getAbsoluteUrl(p.ProfilePic, false);
                                }
                            });
                        }

                        var toIltBatchSession = new ILTBatchSession
                        {
                            batchId = toBatchDetail.Batch_Id,
                            moduleId = moduleId,
                            moduleSessionRecordId = session.moduleSessionRecordId,
                            sessionName = session.sessionName,
                            iltBatchSessionMeta = JsonConvert.SerializeObject(sessionMeta),
                            sessionEndDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionEndDate),
                            sessionStartDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionStartDate),
                            creator = session.creator,
                            presenters = session.presenters
                        };

                        var toBatchLiveProviderDetail = toBatchLiveSessionEntities.FirstOrDefault((a) => a.entityId == session.moduleSessionRecordId);
                        if (toBatchLiveProviderDetail != null && !string.IsNullOrEmpty(toBatchLiveProviderDetail.liveSessionProviderId) && toBatchLiveProviderDetail.liveSessionProviderType == (int)MoocPartners.DISPRZ_LIVE_V2)
                        {

                            var metaDataObj = JsonConvert.DeserializeObject<LiveModuleMetaData>(toBatchLiveProviderDetail.mappingMetaData);
                            var liveModuleMetaData = JsonConvert.DeserializeObject<LiveModuleMetaData>(toBatchLiveProviderDetail.mappingMetaData);

                            toIltBatchSession.liveProviderDetail = new LiveProviderDetail
                            {
                                providerMeetingId = toBatchLiveProviderDetail.liveSessionProviderId,
                                presenterId = metaDataObj.sessionPresenterId,
                                presenterName = metaDataObj.sessionPresenterUserName,
                                presenterFullName = metaDataObj.sessionPresenterName,
                                presentUrl = metaDataObj.presentUrl,
                                providerType = (int)MoocPartners.DISPRZ_LIVE_V2,
                            };
                        }
                        iltBatchSessions.Add(toIltBatchSession);
                    });
                }

                var liveProviderDetail = LiveSessionEntityHelper.GetLiveSessionEntityMappings(
                    Db,
                    dbPointer,
                    accessTokenString,
                    new List<int> { sessionId }
                ).FirstOrDefault();

                var fromSessionMeta = !string.IsNullOrEmpty(fromBatchSession.iltBatchSessionMeta)
                    ? JsonConvert.DeserializeObject<ILTBatchSessionMeta>(fromBatchSession.iltBatchSessionMeta)
                    : new ILTBatchSessionMeta();
                fromSessionMeta.isCreatedByBulkUpload = false;
                var updatedSessionMeta = JsonConvert.SerializeObject(fromSessionMeta);

                bool IsTrainerConflictDetectionEnabled = DBEntityHelper.IsSessionTrainerConflictDetectionEnabled(Db);
                List<SessionInstructor> presenters = null;
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                if (!IsTrainerConflictDetectionEnabled)
                {
                    presenters = new List<SessionInstructor>()
                    {
                        new SessionInstructor()
                        {
                            UserId = userId,
                            Type = SessionInstructorType.Primary.ToString(),
                            UserName = currUser.UserName,
                            FirstName = currUser.FirstName,
                            LastName = currUser.LastName,
                            Email = currUser.LastName,
                            Status = currUser.Status,
                            DisplayName = currUser.DisplayName,
                            userPreferredLanguage = currUser.userPreferredLanguage,
                            ProfilePic = currUser.UserImage
                        }
                    };
                }

                var iltBatchSession = new ILTBatchSession
                {
                    batchId = toBatchId,
                    iltBatchSessionMeta = updatedSessionMeta,
                    moduleId = moduleId,
                    sessionEndDate = AppHelpers.getDateInUTCFormatForClient(fromBatchSession.sessionEndDate).Value,
                    sessionStartDate = AppHelpers.getDateInUTCFormatForClient(fromBatchSession.sessionStartDate).Value,
                    sessionName = fromBatchSession.sessionName,
                    presenters = presenters,
                    creator = new SessionCreator()
                    {
                        UserId = currUser.UserId,
                        UserName = currUser.UserName,
                        FirstName = currUser.FirstName,
                        LastName = currUser.LastName,
                        Email = currUser.LastName,
                        Status = currUser.Status,
                        DisplayName = currUser.DisplayName,
                        userPreferredLanguage = currUser.userPreferredLanguage,
                        ProfilePic = currUser.UserImage
                    }
                };

                if (liveProviderDetail != null && !string.IsNullOrEmpty(liveProviderDetail.liveSessionProviderId) && liveProviderDetail.liveSessionProviderType == (int)MoocPartners.DISPRZ_LIVE_V2)
                {
                    var clonedMeetingId = LiveMicroServiceHelper.CloneLiveMeeting(
                        liveProviderDetail.liveSessionProviderId,
                        (int)MoocPartners.DISPRZ_LIVE_V2,
                        accessTokenString,
                        dbPointer,
                        getGraphAccessToken());

                    iltBatchSession.liveProviderDetail = new LiveProviderDetail
                    {
                        providerMeetingId = clonedMeetingId,
                        providerType = (int)MoocPartners.DISPRZ_LIVE_V2
                    };
                }
                iltBatchSessions.Add(iltBatchSession);
                if (batchId != toBatchId)
                {
                    var batchSessionRequest = new ModuleBatch
                    {
                        batchId = toBatchId,
                        moduleId = moduleId,
                        batchName = toBatchDetail.Batch_Name,
                        batchMetaData = toBatchDetail.Batch_MetaData,
                        iltBatchSessions = iltBatchSessions
                    };
                    await CreateBatchSessions(batchSessionRequest);
                }
            }
            SqlMapper.ResetTypeHandlers();
            return iltBatchSessions;
        }

        [HttpGet, Route("api/module/getTypeformPreviewUrl/{surveyId}")]
        public string getTypeformPreviewUrl(string surveyId)
        {
            return string.Format("{0}{1}?__dangerous-disable-submissions", CustomConfigurationProvider.AppSettings("TypeFormWebUrl"), surveyId);
        }

        [HttpDelete, Route("api/module/sessions/entity/{entityId}")]
        public async Task<bool> deleteBatchSessionEntity(int entityId)
        {
            if (entityId > 0)
            {
                var entitiesInfo = LiveSessionEntityHelper.GetLiveSessionEntityMappings(Db, dbPointer, accessTokenString, new List<int> { entityId });
                if (entitiesInfo.Count > 0)
                {
                    var entityInfo = entitiesInfo.FirstOrDefault();
                    await LiveSessionEntityHelper.DeleteLiveSessionToEntityMappings(dbPointer, userId, new List<int> { entityId });
                    LiveMicroServiceHelper.deleteLiveSessionByProvider(entityInfo.liveSessionProviderId, entityInfo.liveSessionProviderType, dbPointer, accessTokenString, getGraphAccessToken());
                }
                else
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid entity");
                }

            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid entity");
            }
            return true;
        }

        /// <summary>
        /// Method to Create batch sessions
        /// </summary>
        /// <param name="batchSessionRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/module/createBatchSessions")]
        public async Task<List<ILTBatchSession>> CreateBatchSessions(ModuleBatch batchSessionRequest)
        {
            int timezoneOffsetInMins = Convert.ToInt32(Request.GetQueryString("timezoneOffsetInMins", "0"));
            var sessions = new List<ILTBatchSession>();
            bool IsTrainerConflictDetectionEnabled = DBEntityHelper.IsSessionTrainerConflictDetectionEnabled(Db);
            var sessionInstructor = new List<int>();
            var sessionIndexMap = new Dictionary<int, int>();
            var newSessionIds = new List<int>();
            var meetingReqs = new List<MeetingUpsertRequest>();
            int sessionIndex = 0;

            if (batchSessionRequest.batchId == 0)
            {
                batchSessionRequest.batchId = createModuleBatch(new ModuleBatchRequest
                {
                    moduleId = batchSessionRequest.moduleId,
                    batchStartDate = batchSessionRequest.batchStartDate,
                    batchEndDate = batchSessionRequest.batchEndDate,
                    batchName = batchSessionRequest.batchName,
                    batchMetaData = batchSessionRequest.batchMetaData,
                    batchStatus = (int)ModuleStates.DRAFT
                }, timezoneOffsetInMins);
                batchSessionRequest.iltBatchSessions.ForEach(session =>
                {
                    session.batchId = batchSessionRequest.batchId;
                    var createdSession = createBatchSession(session);
                    sessions.Add(GetBatchSession(createdSession, session));
                    newSessionIds.Add(createdSession.Module_SessionRecord_Id);
                    sessionIndexMap.Add(createdSession.Module_SessionRecord_Id, sessionIndex);
                    if(IsTrainerConflictDetectionEnabled && session.presenters != null)
                    {
                        var presenterUserIds = session.presenters.Select(p => p.UserId).ToList();
                        meetingReqs.Add(new MeetingUpsertRequest
                        {
                            EntityType = MeetingEntityType.Session.ToString(),
                            EntityId = createdSession.Module_SessionRecord_Id,
                            StartTime = createdSession.Session_Start_Date,
                            EndTime = createdSession.Session_End_Date,
                            UserIds = presenterUserIds
                        });
                    }
                    sessionIndex++;
                });
            }
            else
            {
                var existingBatchSessions = (from batchSession in Db.Batch_Sessions where batchSession.Batch_id == batchSessionRequest.batchId select batchSession).ToList();
                var existingBatchSessionIds = existingBatchSessions.Select(a => a.Module_SessionRecord_Id).ToList();
                var sessionIdsToRemove = existingBatchSessionIds.Except(batchSessionRequest.iltBatchSessions.Select(a => a.moduleSessionRecordId).ToList()).ToList();
                if (existingBatchSessions.Any())
                {
                    foreach (var session in batchSessionRequest.iltBatchSessions)
                    {
                        var existingSession = existingBatchSessions.Where(a => a.Module_SessionRecord_Id == session.moduleSessionRecordId).FirstOrDefault();
                        if (existingSession != null)
                        {
                            if (IsTrainerConflictDetectionEnabled && session.presenters != null)
                            {
                                var existingPresenters = from instructors in Db.Session_Instructors
                                                         where instructors.Session_Id == session.moduleSessionRecordId
                                                         select instructors;

                                var existingpresenterUserIds = existingPresenters.Select(p => p.Instructor_Id).ToList();
                                var presenterUserIds = session.presenters.Select(p => p.UserId).ToList();
                                var commonPresenterIds = existingpresenterUserIds.Intersect(presenterUserIds).ToList();

                                if (existingSession.Session_Start_Date != session.sessionStartDate ||
                                    existingSession.Session_End_Date != session.sessionEndDate ||
                                    commonPresenterIds.Count != presenterUserIds.Count )
                                {
                                    meetingReqs.Add(new MeetingUpsertRequest
                                    {
                                        EntityType = MeetingEntityType.Session.ToString(),
                                        EntityId = session.moduleSessionRecordId,
                                        StartTime = session.sessionStartDate,
                                        EndTime = session.sessionEndDate,
                                        UserIds = presenterUserIds
                                    });
                                }
                            }
                            existingSession.Session_End_Date = session.sessionEndDate;
                            existingSession.Session_Start_Date = session.sessionStartDate;
                            existingSession.Session_Name = session.sessionName;
                            existingSession.Session_metadata = session.iltBatchSessionMeta;
                            existingSession.Updated_On = DateTime.UtcNow;
                            sessionIndexMap.Add(existingSession.Module_SessionRecord_Id, sessionIndex);
                            sessions.Add(GetBatchSession(existingSession, session));
                        }
                        else
                        {
                            var createdSession = createBatchSession(session);
                            sessions.Add(GetBatchSession(createdSession, session));
                            newSessionIds.Add(createdSession.Module_SessionRecord_Id);
                            sessionIndexMap.Add(createdSession.Module_SessionRecord_Id, sessionIndex);
                            if (IsTrainerConflictDetectionEnabled && session.presenters != null)
                            {
                                var presenterUserIds = session.presenters.Select(p => p.UserId).ToList();
                                meetingReqs.Add(new MeetingUpsertRequest
                                {
                                    EntityType = MeetingEntityType.Session.ToString(),
                                    EntityId = createdSession.Module_SessionRecord_Id,
                                    StartTime = createdSession.Session_Start_Date,
                                    EndTime = createdSession.Session_End_Date,
                                    UserIds = presenterUserIds
                                });
                            }
                        }
                        sessionIndex++;
                    }
                }
                else
                {
                    foreach (var session in batchSessionRequest.iltBatchSessions)
                    {
                        var createdSession = createBatchSession(session);
                        sessions.Add(GetBatchSession(createdSession, session));
                        newSessionIds.Add(createdSession.Module_SessionRecord_Id);
                        sessionIndexMap.Add(createdSession.Module_SessionRecord_Id, sessionIndex);
                        if(IsTrainerConflictDetectionEnabled && session.presenters != null)
                        {
                            var presenterUserIds = session.presenters.Select(p => p.UserId).ToList();
                            meetingReqs.Add(new MeetingUpsertRequest
                            {
                                EntityType = MeetingEntityType.Session.ToString(),
                                EntityId = createdSession.Module_SessionRecord_Id,
                                StartTime = createdSession.Session_Start_Date,
                                EndTime = createdSession.Session_End_Date,
                                UserIds = presenterUserIds
                            });
                        }
                        sessionIndex++;
                    }
                }
                if (sessionIdsToRemove.Any())
                {
                    await RemoveBatchSession(sessionIdsToRemove);
                }
            }

            if(IsTrainerConflictDetectionEnabled)
            {
                WebClient webClient = new WebClient
                {
                    Headers = {
                        ["Content-Type"] = "application/json",
                        ["Access-Token"] = accessTokenString
                    },
                    Encoding = Encoding.UTF8
                };
                string classroomServiceBaseUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.CLASSROOMMICROSERVICEAPIURL, dbPointer);
                string endpoint = $"{classroomServiceBaseUrl}api/calendar/bulk-update-meetings";
                var request = meetingReqs;
                string requestString = JsonConvert.SerializeObject(request);
                List<MeetingUserBase> conflicts;
                try
                {
                    string response = webClient.UploadString(endpoint, "POST", requestString);
                }
                catch (WebException ex)
                {
                    LogHelper.logError("Error during SearchUserForMeeting", ex, request, dbPointer);
                    await DeleteBatchSessionsFromDb(batchSessionRequest.moduleId, newSessionIds);
                    HttpWebResponse resp = (HttpWebResponse)ex.Response;
                    string responseContent;
                    HttpResponseMessage message;
                    if(resp == null)
                    {
                        message = new HttpResponseMessage(HttpStatusCode.InternalServerError)
                        {
                            Content = new StringContent(JsonConvert.SerializeObject(ex.Message), Encoding.UTF8, "application/json")
                        };
                        throw new HttpResponseException(message);
                    }

                    using (var stream = resp.GetResponseStream())
                    using (var reader = new StreamReader(stream))
                    {
                        responseContent = reader.ReadToEnd();
                    }
                    if((HttpStatusCode)resp.StatusCode == HttpStatusCode.Conflict)
                    {
                        conflicts = JsonConvert.DeserializeObject<List<MeetingUserBase>>(responseContent);
                        List<object> conflictEntities = new List<object>();
                        if (conflicts != null && conflicts.Any())
                        {
                            conflictEntities = conflicts.Select(c => new
                            {
                                EntityId = c.EntityId,
                                EntityType = c.EntityType,
                                UserId = c.UserId,
                                EntityIndex = sessionIndexMap[c.EntityId],
                                BatchId = batchSessionRequest.batchId
                            }).ToList<object>();
                        }
                        message = new HttpResponseMessage((HttpStatusCode)resp.StatusCode)
                        {
                            Content = new StringContent(JsonConvert.SerializeObject(conflictEntities), Encoding.UTF8, "application/json")
                        };
                    } else
                    {
                        message = new HttpResponseMessage((HttpStatusCode)resp.StatusCode)
                        {
                            Content = new StringContent(responseContent, Encoding.UTF8, "application/json")
                        };
                    }

                    throw new HttpResponseException(message);
                }
            }
            Db.SaveChanges();
            var presenterIds = sessions
                .Where(s => s.presenters != null)
                .SelectMany(s => s.presenters.Select(p => p.UserId))
                .ToHashSet()
                .ToList();

            var presenterUsers = new List<MinimalisticUser>();
            var currentLoggedinUser = DBEntityHelper.getLoggedInUser(userId, Db);
            if (presenterIds.Any())
            {
                presenterUsers = (from dbUser in Db.Users
                                  join presenterId in presenterIds on dbUser.User_Id equals presenterId
                                  select new MinimalisticUser
                                  {
                                      UserId = dbUser.User_Id,
                                      dbPointer = dbUser.Organization_Identifier,
                                      UserName = dbUser.User_Name,
                                      LastName = dbUser.Last_Name,
                                      FirstName = dbUser.First_Name,
                                      Email = dbUser.Email,
                                      userPreferredLanguage = dbUser.User_Preferred_Language
                                  }).ToList();

                var existingInstructors = (from batchInstructor in Db.Module_Batch_Instructors
                                           where batchInstructor.Batch_Id == batchSessionRequest.batchId
                                           select batchInstructor.Instructor_User_Id).ToList();
                var instructorsTobeAdded = presenterIds.Except(existingInstructors).ToList();
                if (instructorsTobeAdded.Any())
                {
                    var instructorObjects = new List<ModuleBatchInstructor>();

                    instructorsTobeAdded.ForEach(instructor => instructorObjects.Add(new ModuleBatchInstructor
                    {
                        batchId = batchSessionRequest.batchId,
                        moduleId = batchSessionRequest.moduleId,
                        instructorId = instructor,
                        UserId = instructor
                    }));
                    var batchInstructorsAdditionRequest = new ModuleBatchRequest
                    {
                        moduleId = batchSessionRequest.moduleId,
                        batchId = batchSessionRequest.batchId,
                        iltBatchSessions = batchSessionRequest.iltBatchSessions,
                        batchStatus = batchSessionRequest.batchStatus,
                        batchStartDate = batchSessionRequest.batchStartDate,
                        batchEndDate = batchSessionRequest.batchEndDate,
                        batchName = batchSessionRequest.batchName,
                        batchMetaData = batchSessionRequest.batchMetaData,
                        batchInstructors = instructorObjects
                    };
                    AddInstructorsToBatch(batchInstructorsAdditionRequest);
                }
            }
            var gameinarAVDisabled = true;
            var moduleConfigSettings = (from appSettings in Db.Application_Settings
                                        where appSettings.Setting_Id == (int)ApplicationSettingTypes.MODULES_CONFIGURATION
                                        select appSettings.Setting_Value).FirstOrDefault();

            if (!string.IsNullOrEmpty(moduleConfigSettings))
            {
                var moduleConfig = JsonConvert.DeserializeObject<PlatformModuleConfiguration>(moduleConfigSettings);
                gameinarAVDisabled = moduleConfig.LiveModuleConfig.DisableGameinarAV;
            }

            var orgInfo = DBEntityHelper.getOrganizationalInformation(Db);
            var liveSessionToEntityMappingsRequests = new List<LiveSessionToEntityMappingsRequest>();
            var recurringSessions = new List<ILTBatchSession>();
            var dynamicLinkHelper = AppHelpers.GetDynamicLinkHelper();
            var sessionPresenters = new List<SessionInstructorDetail>();

            sessions.ForEach(session =>
            {
                session.sessionStartDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionStartDate);
                session.sessionEndDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(session.sessionEndDate);
                var sessionMetaData = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(session.iltBatchSessionMeta);

                //Adding only the child recurring sessions,since parent sessions has some calculations in AddLiveSessionsToEntities
                if (sessionMetaData.isRecurring && session.liveProviderDetail?.providerType == (int)MoocPartners.MS_TEAMS_D)
                {
                    recurringSessions.Add(session);
                }
                else
                {
                    if (session.liveProviderDetail != null && session.liveProviderDetail?.providerType > 0)
                    {
                        var user = presenterUsers.Where(a => a.UserId == session.liveProviderDetail.presenterId).FirstOrDefault();
                        if (user is null)
                        {
                            user = currentLoggedinUser;
                        }
                        var isParentSession = false;
                        sessions.ForEach(sessionRecord =>
                        {
                            var sessionRecordMeta = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(sessionRecord.iltBatchSessionMeta);
                            if (!isParentSession)
                            {
                                isParentSession = sessionRecordMeta.parentSessionId == session.moduleSessionRecordId;
                            }
                        });
                        var isRecurring = isParentSession || sessionMetaData.isRecurring;

                        session.liveProviderDetail = LiveSessionEntityHelper.AddLiveSessionsToEntities(
                            Db,
                            dbPointer,
                            accessTokenString,
                            session,
                            isRecurring,
                            session.liveProviderDetail,
                            user,
                            !gameinarAVDisabled,
                            orgInfo.clientUrl,
                            getGraphAccessToken(),
                            dynamicLinkHelper,
                            userId
                        );
                        liveSessionToEntityMappingsRequests.Add(session.liveProviderDetail.liveSessionToEntityMappingsRequest);

                        session.joinUrl = dynamicLinkHelper.GetDeviceNeutralUrl(session.liveProviderDetail.presentUrl, "", dbPointer, useDeeplinkOption: false, encodeUrl: false);
                    }
                }

                if(session.presenters != null && session.presenters?.Count > 0)
                {
                    var presenter = session.presenters
                        .Select(s => new SessionInstructorDetail
                        {
                            Session_Id = session.moduleSessionRecordId,
                            UserId = s.UserId,
                            Type = s.Type
                        });
                    sessionPresenters.AddRange(presenter);
                }
            });

            //Applicable only to MS_D Recurring sessions
            if (recurringSessions.Any())
            {
                var recurringLiveSessionToEntityMappingsRequests = LiveSessionEntityHelper.AddLiveRecurringSessionsToEntities(Db, dbPointer, accessTokenString, recurringSessions, presenterUsers, userId, !gameinarAVDisabled, orgInfo.clientUrl, getGraphAccessToken(), dynamicLinkHelper);
                recurringLiveSessionToEntityMappingsRequests.ForEach(recurringLiveSessionToEntityMappingsRequest =>
                {
                    liveSessionToEntityMappingsRequests.Add(recurringLiveSessionToEntityMappingsRequest.liveSessionToEntityMappingsRequest);
                });
                LiveMicroServiceHelper.onPostUpdateSessions(dbPointer, recurringSessions, accessTokenString, getGraphAccessToken());
            }
            if (liveSessionToEntityMappingsRequests.Any())
            {
                LiveSessionEntityHelper.AddorUpdateLiveSessionToEntityMappings(dbPointer, accessTokenString, liveSessionToEntityMappingsRequests);
            }
            // Save sessions to get the job Id saved in the DB
            _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateSessionMetaWithJob), queries =>
            {
                return _dapperHelper.Execute(queries, new { metaUpdateJson = JsonConvert.SerializeObject(sessions.Select(a => new { moduleId = a.moduleId, sessionId = a.moduleSessionRecordId, metadata = a.iltBatchSessionMeta })) }, dbPointer);
            });

            if (sessionPresenters.Any())
            {
                UpdateSessionInstructors(sessionPresenters);
            }

            var batchParticipantUserIds = (from moduleAudience in Db.Classroom_Module_Users
                                        where moduleAudience.Module_Id.Equals(batchSessionRequest.moduleId)
                                        && moduleAudience.batch_id == batchSessionRequest.batchId
                                        select moduleAudience.User_Id).ToList();

            batchParticipantUserIds = batchParticipantUserIds.Concat(presenterIds).ToList();
            if (batchParticipantUserIds.Any())
            {
                var batchStatus = (from batch in Db.Module_Batches
                                   where batch.Batch_Id.Equals(batchSessionRequest.batchId)
                                   select batch.Batch_Status).FirstOrDefault();
                await LiveSessionEntityHelper.AddParticipantsToClassRoomLiveModule(
                    Db,
                    dbPointer,
                    accessTokenString,
                    batchParticipantUserIds,
                    sessions,
                    orgInfo.clientUrl,
                    getGraphAccessToken(),
                    batchStatus != (int)ModuleStates.PUBLISHED,
                    userId,
                    dynamicLinkHelper);
            };

            return sessions;
        }

        [HttpGet, Route("api/classroom/getBatchSessionsJoinLink")]
        public List<ParticipantSessionLog> getBatchSessionsJoinLink()
        {
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            var sessionJoinLinks = new List<ParticipantSessionLog>();
            var sessionToEntityAudiences = new List<LiveSessionToEntityModAudiResponse>();
            var sessionIds = (from session in Db.Batch_Sessions
                              where session.Batch_id == batchId
                              && session.Module_Id == moduleId
                              select session.Module_SessionRecord_Id).ToList();
            if (sessionIds.Any())
            {
                sessionToEntityAudiences = LiveSessionEntityHelper.GetUserSessionModuleAudienceRecords(sessionIds, userId, dbPointer, accessTokenString);
                if (sessionToEntityAudiences.Any())
                {
                    sessionToEntityAudiences.ForEach(sessionEntityAudience =>
                    {
                        var sessionAudienceMeta = JsonConvert.DeserializeObject<LiveModuleAudienceMetaData>(sessionEntityAudience.audienceMetadata);
                        sessionJoinLinks.Add(new ParticipantSessionLog
                        {
                            sessionId = sessionEntityAudience.entityID,
                            joinUrl = sessionAudienceMeta.joinUrl
                        });
                    });
                }
            }
            return sessionJoinLinks;
        }

        [HttpPost, Route("api/module/batch/sessions/publish/{sessionId}")]
        public bool updateSessionStatus(int sessionId)
        {
            var session = Db.Batch_Sessions.Find(sessionId);
            if (session != null)
            {
                if (!string.IsNullOrEmpty(session.Session_metadata))
                {
                    var sessionMeta = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(session.Session_metadata);
                    sessionMeta.status = (int)SessionStatus.DELIVERED;
                    session.Session_metadata = JsonConvert.SerializeObject(sessionMeta);
                }
                else
                {
                    session.Session_metadata = JsonConvert.SerializeObject(new ILTBatchSessionMeta { additionalNote = string.Empty, status = (int)SessionStatus.DELIVERED });
                }
                Db.SaveChanges();
                var serviceBusQueuePayload = new ILTBatchSessionStartedPayload
                {
                    dbPointer = dbPointer,
                    trainerUserId = userId,
                    moduleSessionRecordId = sessionId,
                    batchId = session.Batch_id,
                    moduleId = session.Module_Id
                };
                DBEntityHelper.generatePayloadAndAddServiceQueue(serviceBusQueuePayload, "iltlivesessionstarted");
            }
            return true;
        }

        /// <summary>
        /// Endpoint to update session instructor attendance
        /// </summary>
        /// <param name="sessionId"></param>
        /// <param name="instructorAttendances"></param>
        /// <returns></returns>
        [HttpPost, Route("api/module/updateSessionInstructorAttendance/{sessionId}")]
        public bool UpdateSessionInstructorAttendance(int sessionId, [FromBody]List<SessionInstructorAttendance> instructorAttendances)
        {
            UpdateSessionInstructorsAttendance(sessionId, instructorAttendances);
            return true;
        }

        private void checkSessionLogsAndRemove(string dbPointer, int moduleId, List<int> sessionIds)
        {
            TaskWithContext.Run(() =>
            {
                string sqlQuery = @"UpdateSessionsParticipationLogs @moduleId,@sessionIds";
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    DynamicParameters queryParameters = new DynamicParameters();
                    queryParameters.Add("@sessionIds", JsonConvert.SerializeObject(sessionIds));
                    queryParameters.Add("@moduleId", moduleId);
                    Db.Database.Connection.Query(sqlQuery, queryParameters);
                }
            });
        }
        private ILTBatchSession GetBatchSession(Batch_Sessions createdSession, ILTBatchSession session)
        {
            return new ILTBatchSession
            {
                liveProviderDetail = session.liveProviderDetail,
                batchId = createdSession.Batch_id,
                moduleId = createdSession.Module_Id,
                moduleSessionRecordId = createdSession.Module_SessionRecord_Id,
                sessionName = createdSession.Session_Name,
                sessionEndDate = createdSession.Session_End_Date,
                sessionStartDate = createdSession.Session_Start_Date,
                iltBatchSessionMeta = createdSession.Session_metadata,
                creator = session.creator,
                presenters = session.presenters,
            };
        }
        private Batch_Sessions createBatchSession(ILTBatchSession batchSession)
        {
            var currentLoggedinUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var newBatchSession = Db.Batch_Sessions.Create();
            newBatchSession.Batch_id = batchSession.batchId;
            newBatchSession.Module_Id = batchSession.moduleId;
            newBatchSession.Session_Name = batchSession.sessionName;
            newBatchSession.Session_End_Date = batchSession.sessionEndDate;
            newBatchSession.Session_Start_Date = batchSession.sessionStartDate;
            newBatchSession.Created_By = currentLoggedinUser.UserId;
            newBatchSession.Updated_On = DateTime.UtcNow;
            newBatchSession.Session_metadata = batchSession.iltBatchSessionMeta;
            Db.Batch_Sessions.Add(newBatchSession);
            Db.SaveChanges();
            return newBatchSession;
        }

        /// <summary>
        /// Done for this ticket DIS-16723 making session as Mandatory so while publishing the Batch it doesnt have a session will clone the basic info of Batch to session
        /// </summary>
        /// <param name="batchInfo"></param>
        private Batch_Sessions CloneBatchIntoToSession(Module_Batches batchInfo)
        {
            var sessionMetaInfo = new SessionMetaBasics
            {
                additionalNote = string.Empty,
                status = (int)SessionStatus.DRAFT,
                parentSessionId = 0,
                isCreatedByBulkUpload = false
            };

            var iltBatchSession = new ILTBatchSession
            {
                batchId = batchInfo.Batch_Id,
                iltBatchSessionMeta = JsonConvert.SerializeObject(sessionMetaInfo),
                moduleId = batchInfo.Module_Id,
                sessionStartDate = (DateTime)batchInfo.Batch_Start_Date,
                sessionEndDate = (DateTime)batchInfo.Batch_End_Date,
                sessionName = $"Session - {batchInfo.Batch_Name}",
            };
            return createBatchSession(iltBatchSession);
        }

        private int createModuleBatch(ModuleBatchRequest moduleBatchRequest, int timezoneOffsetInMins)
        {
            DynamicParameters queryParameters = new DynamicParameters();
            queryParameters.Add("@UserId", userId);
            queryParameters.Add("@ModuleId", moduleBatchRequest.moduleId);
            queryParameters.Add("@BatchStartDate", moduleBatchRequest.batchStartDate);
            queryParameters.Add("@BatchEndDate", moduleBatchRequest.batchEndDate);
            queryParameters.Add("@BatchName", moduleBatchRequest.batchName);
            queryParameters.Add("@BatchStatus", moduleBatchRequest.batchStatus);
            queryParameters.Add("@BatchMetaData", moduleBatchRequest.batchMetaData);
            queryParameters.Add("@OffsetMin", timezoneOffsetInMins);

            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CreateBatch),
                     (query) => UnityConfig.GetService<IDapperHelper>().Query<int>(query, queryParameters));
        }

        /// <summary>
        /// Endpoint to upload batch level attachment
        /// </summary>
        /// <returns></returns>
        /// <exception cref="HttpResponseException"></exception>
        [HttpPost, Route("api/module/uploadBatchAttachment")]
        public async Task<HttpResponseMessage> UploadBatchAttachment()
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);

            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var contextId = Convert.ToInt32(HttpContext.Current.Request.Headers["batchId"]);
            bool isNomination = bool.TryParse(HttpContext.Current.Request.Headers["isNomination"], out isNomination) ? isNomination : false;
            bool isProof = false;
            bool.TryParse(HttpContext.Current.Request.Headers["isProof"], out isProof);

            var contextType = isProof ? (int)ContextTypes_Batch_Proof_Attachment.BATCH_PROOF_ATTACHMENT : (int)ContextTypes.BATCH_ATTACHMENT;
            var moduleId = (from batch in Db.Module_Batches where batch.Batch_Id == contextId select batch.Module_Id).FirstOrDefault();

            var response = new { attachments = await ProcessFileUploads(provider, contextId, contextType, isProof) };

            if (!isNomination && !isProof)
            {
                await sendAttachmentChangeEmail(contextId, moduleId);
            }

            return Request.CreateResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
        }

        /// <summary>
        /// Endpoint to upload batch level attachment
        /// </summary>
        /// <returns></returns>
        [HttpPost, Route("api/module/uploadSessionAttachment")]
        public async Task<HttpResponseMessage> UploadSessionAttachment()
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);

            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var contextId = Convert.ToInt32(HttpContext.Current.Request.Headers["sessionId"]);

            var contextType = (int)ContextTypes.SESSION_ATTENDANCE_PROOF;
            var response = new { attachments = await ProcessFileUploads(provider, contextId, contextType, true) };

            return Request.CreateResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
        }

        /// <summary>
        /// Endpoint to delete batch Attachments
        /// </summary>
        /// <param name="attachmentId"></param>
        /// <returns></returns>
        [HttpGet, Route("api/module/deleteBatchAttachment/{attachmentId}")]
        public bool DeleteBatchAttachment(int attachmentId)
        {
            var attachment = (from fileAttachment in
                                Db.File_Attachments
                              where fileAttachment.Attachment_Id == attachmentId
                              select fileAttachment).FirstOrDefault();

            if (attachment != null)
            {
                IIoHelper ioHelper = AppHelpers.getIoHelper();
                ioHelper.moveFilestoDeletedStorage(attachment.Orginal_File_Url, true);
                var attachmentPages = attachment.File_Attachment_Pages.ToList();
                attachmentPages.ForEach(page => ioHelper.moveFilestoDeletedStorage(page.Page_Url, true));

                Db.File_Attachment_Pages.RemoveRange(attachmentPages);
                Db.File_Attachments.Remove(attachment);
                Db.SaveChanges();
            }
            return true;
        }

        [HttpGet, Route("api/account/downloadBatchesAndSessionsImportTemplate")]
        public HttpResponseMessage downloadBatchesAndSessionsImportTemplate()
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            ExcelPackage package = new ExcelPackage();
            package.Workbook.Worksheets.Add("Batches");
            var sheet = package.Workbook.Worksheets[1];
            sheet.ConditionalFormatting.RemoveAll();

            string dateCommentString = "Date column should be of format Plain Text in MM-dd-yyyy format";
            string timeCommentString = "Time column should be of format Plain Text in HH:mm format";

            sheet.Cells[1, 1].Value = "Batch Name";
            sheet.Cells[1, 2].Value = "Start Date (in MM-dd-yyyy)";
            setColumnDateTimeConfig(sheet, 2, dateCommentString);
            sheet.Cells[1, 3].Value = "Start Time (in HH:mm)";
            setColumnDateTimeConfig(sheet, 3, timeCommentString);
            sheet.Cells[1, 4].Value = "End Date (in MM-dd-yyyy)";
            setColumnDateTimeConfig(sheet, 4, dateCommentString);
            sheet.Cells[1, 5].Value = "End Time (in HH:mm)";
            setColumnDateTimeConfig(sheet, 5, timeCommentString);

            sheet.Cells[1, 6].Value = "Venue(Place or Conference Link)";
            sheet.Cells[1, 7].Value = "Cost per learner";
            sheet.Cells[1, 8].Value = "Action to take on self enrollment";
            sheet.Cells[1, 9].Value = "Last date of registration (in MM-dd-yyyy)";
            setColumnDateTimeConfig(sheet, 9, dateCommentString);
            sheet.Cells[1, 10].Value = "Closing time (in HH:mm)";
            setColumnDateTimeConfig(sheet, 10, timeCommentString);

            if (DBEntityHelper.isSessionEnabledForBatches(Db))
            {
                // Session Fields
                sheet.Cells[1, 11].Value = "Session Name";
                sheet.Cells[1, 12].Value = "Session Start Date (in MM-dd-yyyy)";
                setColumnDateTimeConfig(sheet, 12, dateCommentString);
                sheet.Cells[1, 13].Value = "Session start Time (in HH:mm)";
                setColumnDateTimeConfig(sheet, 13, timeCommentString);
                sheet.Cells[1, 14].Value = "Session end Date (in MM-dd-yyyy)";
                setColumnDateTimeConfig(sheet, 14, dateCommentString);
                sheet.Cells[1, 15].Value = "Session end Time (in HH:mm)";
                setColumnDateTimeConfig(sheet, 15, timeCommentString);
                sheet.Cells[1, 16].Value = "Additional Comments";
            }
            sheet.Row(1).Style.Font.Bold = true; // Make first row BOLD

            package.Save();
            package.Stream.Seek(0, SeekOrigin.Begin);
            string fileName = "Batches_Import_template.xlsx";

            response.Content = new StreamContent(package.Stream);
            response.Content.Headers.ContentType =
                new MediaTypeHeaderValue(MimeMapping.GetMimeMapping(fileName));
            response.Content.Headers.ContentDisposition = new ContentDispositionHeaderValue("attachment")
            {
                FileName = fileName
            };
            return response;
        }

        [HttpPost, Route("api/module/importBatchesAndSessionsForModule")]
        public async Task<HttpResponseMessage> importBatchesAndSessionsForModule()
        {
            int moduleId = int.TryParse(Request.GetQueryString("moduleId"), out moduleId) ? moduleId : 0;
            if (moduleId != 0)
            {
                if (!Request.Content.IsMimeMultipartContent())
                    throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
                var provider = new MultipartMemoryStreamProvider();
                await Request.Content.ReadAsMultipartAsync(provider);
                var file = provider.Contents[0]; // Taking the first file
                string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
                var buffer = await file.ReadAsStreamAsync();
                var response = new List<ModuleBatchRequest>();

                var invalidRecordsCount = 0;
                if (buffer == null)
                {
                    return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                    // The file might be corrupt or empty so return empty users list
                }
                AppHelpers.validateMultiExtension(fileName);
                string[] fileDetails = fileName.Split('.');
                var fileType = fileDetails.Last().ToLower();
                var isSessionEnabled = DBEntityHelper.isSessionEnabledForBatches(Db);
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

                    var batchNames = new List<string>();
                    foreach (DataRow dr in dataset.Tables[0].Rows)
                    {
                        var batchName = dr["Batch Name"].ToString().TrimStart().TrimEnd();
                        if (!string.IsNullOrEmpty(batchName))
                        {
                            batchNames.Add(batchName);
                        }
                    }
                    checkForDuplicateBatchNames(moduleId, batchNames);
                }
                catch (Exception ex)
                {
                    throw;
                }
                try
                {
                    foreach (DataRow dr in dataset.Tables[0].Rows)
                    {
                        var batchName = dr["Batch Name"].ToString().Trim();
                        if (!string.IsNullOrEmpty(batchName))
                        {
                            string batchStartTime = dr["Start Time (in HH:mm)"].ToString();
                            string batchStartDateString = dr["Start Date (in MM-dd-yyyy)"].ToString();
                            string batchEndTime = dr["End Time (in HH:mm)"].ToString();
                            string batchEndDateString = dr["End Date (in MM-dd-yyyy)"].ToString();

                            if (!string.IsNullOrEmpty(batchStartTime) && !string.IsNullOrEmpty(batchStartDateString)
                               && !string.IsNullOrEmpty(batchEndTime) && !string.IsNullOrEmpty(batchEndDateString))
                            {
                                string[] startTimeStrings = batchStartTime.Split(':');
                                string[] startDateStrings = batchStartDateString.Split('-');
                                string[] endTimeStrings = batchEndTime.Split(':');
                                string[] endDateStrings = batchEndDateString.Split('-');

                                try
                                {
                                    DateTime batchStartDate = new DateTime(int.Parse(startDateStrings[2]), int.Parse(startDateStrings[0]), int.Parse(startDateStrings[1]), int.Parse(startTimeStrings[0]), int.Parse(startTimeStrings[1]), 0);
                                    DateTime batchEndDate = new DateTime(int.Parse(endDateStrings[2]), int.Parse(endDateStrings[0]), int.Parse(endDateStrings[1]), int.Parse(endTimeStrings[0]), int.Parse(endTimeStrings[1]), 0);

                                    var sessionName = "";
                                    var isValidSession = false;
                                    var sessionDetail = new ILTBatchSession();
                                    if (isSessionEnabled)
                                    {
                                        // Session Details
                                        sessionName = dr["Session Name"].ToString().Trim();
                                        if (!string.IsNullOrEmpty(sessionName))
                                        {
                                            var additionalComments = dr["Additional Comments"].ToString().Trim();

                                            var sessionStartDateString = dr["Session Start Date (in MM-dd-yyyy)"].ToString();
                                            var sessionStartTimeString = dr["Session start Time (in HH:mm)"].ToString();
                                            var sessionEndDateString = dr["Session end Date (in MM-dd-yyyy)"].ToString();
                                            var sessionEndTimeString = dr["Session end Time (in HH:mm)"].ToString();
                                            isValidSession = (!string.IsNullOrEmpty(sessionStartDateString) && !string.IsNullOrEmpty(sessionStartTimeString)
                                                && !string.IsNullOrEmpty(sessionEndDateString) && !string.IsNullOrEmpty(sessionEndTimeString));
                                            if (isValidSession)
                                            {
                                                string[] sessionEndTimeStrings = sessionEndTimeString.Split(':');
                                                string[] sessionEndDateStrings = sessionEndDateString.Split('-');
                                                string[] sessionStartTimeStrings = sessionStartTimeString.Split(':');
                                                string[] sessionStartDateStrings = sessionStartDateString.Split('-');

                                                DateTime sessionEndDate = new DateTime(int.Parse(sessionEndDateStrings[2]), int.Parse(sessionEndDateStrings[0]), int.Parse(sessionEndDateStrings[1]), int.Parse(sessionEndTimeStrings[0]), int.Parse(sessionEndTimeStrings[1]), 0);
                                                DateTime sessionStartDate = new DateTime(int.Parse(sessionStartDateStrings[2]), int.Parse(sessionStartDateStrings[0]), int.Parse(sessionStartDateStrings[1]), int.Parse(sessionStartTimeStrings[0]), int.Parse(sessionStartTimeStrings[1]), 0);

                                                sessionDetail = new ILTBatchSession
                                                {
                                                    iltBatchSessionMeta = JsonConvert.SerializeObject(new ILTBatchSessionMeta
                                                    {
                                                        additionalNote = additionalComments
                                                    }),
                                                    sessionName = sessionName,
                                                    moduleId = moduleId,
                                                    sessionStartDate = sessionStartDate,
                                                    sessionEndDate = sessionEndDate
                                                };
                                            }
                                            else
                                            {
                                                invalidRecordsCount++;
                                            }
                                        }
                                    }

                                    var existingRecord = response.Where(a => a.batchName.Equals(batchName)
                                    && a.batchStartDate == batchStartDate
                                    && a.batchEndDate == batchEndDate && sessionName != "" && a.iltBatchSessions.Any()).FirstOrDefault();
                                    // If a batch record has same name, dates and has sessions its for creating multiple sessions in a batch
                                    if (existingRecord == null)
                                    {
                                        var availableEnrollmentMode = (dr["Action to take on self enrollment"].ToString().ToLower().Trim() == "always waitlist") ? (int)AllowedModuleEnrollmentType.ALWAYS_WAITLIST : (int)AllowedModuleEnrollmentType.ENROLL_AGAINST_CAPACITY;

                                        var costPerLearner = (dr["Cost per learner"].ToString().Trim() != "") ? int.Parse(dr["Cost per learner"].ToString().Trim()) : 0;

                                        DateTime? registrationClosingDate = null;
                                        if (dr["Last date of registration (in MM-dd-yyyy)"].ToString().Trim() != "")
                                        {
                                            string[] registrationCloseTimeStrings = dr["Closing time (in HH:mm)"].ToString().Split(':');
                                            string[] registrationCloseDateStrings = dr["Last date of registration (in MM-dd-yyyy)"].ToString().Split('-');
                                            registrationClosingDate = new DateTime(int.Parse(registrationCloseDateStrings[2]), int.Parse(registrationCloseDateStrings[0]), int.Parse(registrationCloseDateStrings[1]), int.Parse(registrationCloseTimeStrings[0]), int.Parse(registrationCloseTimeStrings[1]), 0);
                                        }

                                        var venue = dr["Venue(Place or Conference Link)"].ToString().Trim();

                                        var batchRequest = new ModuleBatchRequest
                                        {
                                            batchName = batchName,
                                            batchStartDate = batchStartDate,
                                            batchEndDate = batchEndDate,
                                            isDateConflicted = batchEndDate.CompareTo(batchStartDate) < 0,
                                            moduleId = moduleId,
                                            batchMetaData = JsonConvert.SerializeObject(new ClassRoomMetaData
                                            {
                                                allowedEnrollmentType = availableEnrollmentMode,
                                                costPerLearner = costPerLearner,
                                                venue = venue,
                                                registrationClosingDate = registrationClosingDate
                                            })
                                        };
                                        if (sessionName != "")
                                        {
                                            batchRequest.isDateConflicted = sessionDetail.sessionEndDate.CompareTo(sessionDetail.sessionStartDate) < 0;
                                            batchRequest.iltBatchSessions.Add(sessionDetail);
                                        }
                                        response.Add(batchRequest);
                                    }
                                    else
                                    {
                                        if (sessionDetail.sessionName != null)
                                        {
                                            existingRecord.iltBatchSessions.Add(sessionDetail);
                                        }
                                    }

                                }
                                catch (Exception ex)
                                {
                                    invalidRecordsCount++;
                                }

                            }
                            else
                            {
                                invalidRecordsCount++;
                            }
                        }
                    }
                }
                catch (Exception ex)
                {
                    return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, "One or more records in your excel is invalid or doesn't follow the format, Please ensure that you follow the exact format.");
                }

                if (invalidRecordsCount > 0)
                {
                    return Request.CreateResponse(HttpStatusCode.OK,
                    JsonConvert.SerializeObject(new { errorCode = "INVALID_FORMAT_ERROR" }, new JsonSerializerSettings
                    {
                        ContractResolver = new CamelCasePropertyNamesContractResolver()
                    }));
                }

                return Request.CreateResponse(HttpStatusCode.OK,
                    JsonConvert.SerializeObject(response, new JsonSerializerSettings
                    {
                        ContractResolver = new CamelCasePropertyNamesContractResolver()
                    }));
            }
            else
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, $"No module with {moduleId}");
            }
        }

        /// <summary>
        /// Method to clone module batch
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="batchId"></param>
        /// <returns></returns>
        [HttpGet, Route("api/module/cloneModuleBatch/{moduleId}/{batchId}")]
        public async Task<ModuleBatchRequest> CloneModuleBatch(int moduleId, int batchId)
        {
            ModuleBatchRequest request = new ModuleBatchRequest();
            var batchDetail = (from moduleBatches in Db.Module_Batches
                               where moduleBatches.Module_Id == moduleId && moduleBatches.Batch_Id == batchId
                               select moduleBatches).FirstOrDefault();
            if(batchDetail == null)
            {
                return request;
            }

            var batchMeta = !string.IsNullOrEmpty(batchDetail.Batch_MetaData)
                ? JsonConvert.DeserializeObject<ClassRoomMetaData>(batchDetail.Batch_MetaData)
                : new ClassRoomMetaData();
            batchMeta.isCreatedByBulkUpload = false;
            var updatedBatchMeta = JsonConvert.SerializeObject(batchMeta);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            var batchRecord = Db.Module_Batches.Create();
            batchRecord.Batch_End_Date = AppHelpers.getDateInUTCFormatForClient(batchDetail.Batch_End_Date);
            batchRecord.Batch_MetaData = updatedBatchMeta;
            batchRecord.Batch_Name = batchDetail.Batch_Name + " - cloned";
            batchRecord.Batch_Start_Date = AppHelpers.getDateInUTCFormatForClient(batchDetail.Batch_Start_Date);
            batchRecord.Batch_Status = (int)ModuleStates.DRAFT;
            batchRecord.Module_Id = moduleId;
            batchRecord.Updated_On = DateTime.UtcNow;
            batchRecord.Created_By = currUser.UserId;
            batchRecord.Created_On = DateTime.UtcNow;
            Db.Module_Batches.Add(batchRecord);
            Db.SaveChanges();

            DBEntityHelper.cloneModuleAttachments(Db, batchDetail.Batch_Id, batchRecord.Batch_Id, (int)ContextTypes.BATCH_ATTACHMENT);
            var currentBatchSessions = batchDetail.Batch_Sessions.ToList();

            if (currentBatchSessions.Any())
            {
                var batchSessionRequest = new ModuleBatch
                {
                    batchId = batchRecord.Batch_Id,
                    moduleId = moduleId,
                    batchName = batchRecord.Batch_Name,
                    batchMetaData = batchRecord.Batch_MetaData,
                    iltBatchSessions = CloneBatchSessions(currentBatchSessions, batchRecord.Batch_Id, moduleId, currUser, true)
                };
                var iltBatchSessions = await CreateBatchSessions(batchSessionRequest);
                request.iltBatchSessions = iltBatchSessions;
                request.iltBatchSessionsCount = iltBatchSessions.Count;
            }
            request.batchId = batchRecord.Batch_Id;
            request.batchStartDate = batchRecord.Batch_Start_Date;
            request.moduleId = moduleId;
            request.batchAuthorId = (int)batchRecord.Created_By;
            request.batchName = batchRecord.Batch_Name;
            request.batchMetaData = batchRecord.Batch_MetaData;
            request.batchEndDate = batchRecord.Batch_End_Date;
            request.batchStatus = batchRecord.Batch_Status;
            request.batchInstructors = (from instructor in Db.Module_Batch_Instructors
                                        where instructor.Batch_Id == batchRecord.Batch_Id && instructor.Module_Id == moduleId
                                        select new ModuleBatchInstructor()
                                        {
                                            UserId = instructor.Instructor_User_Id,
                                            batchId = instructor.Batch_Id,
                                            moduleId = moduleId,
                                        }).ToList();

            return request;
        }

        /// <summary>
        /// Method to clone module batches
        /// </summary>
        /// <param name="fromModuleId"></param>
        /// <param name="toModuleId"></param>
        /// <param name="cloneAudiences"></param>
        /// <returns></returns>
        private void CloneModuleBatches(int fromModuleId, int toModuleId, bool cloneAudiences)
        {
            var moduleDetail = (from module in Db.Modules
                                where module.Module_ID == fromModuleId
                                select new
                                {
                                    moduleBatches = module.Module_Batches,
                                    batchSessions = module.Module_Batches.Select(a => a.Batch_Sessions),
                                    audiences = module.Module_Audiences
                                }).FirstOrDefault();
            if (moduleDetail != null)
            {
                var moduleBatches = moduleDetail.moduleBatches.ToList();
                var moduleAudiences = moduleDetail.audiences.ToList();
                var batchSessions = moduleDetail.batchSessions.ToList();
                Dictionary<int, int> newBatchMapping = new Dictionary<int, int>();
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                if (moduleBatches.Count > 0)
                {
                    foreach (var batch in moduleBatches)
                    {
                        var batchMeta = !string.IsNullOrEmpty(batch.Batch_MetaData) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(batch.Batch_MetaData) : new ClassRoomMetaData();
                        batchMeta.isCreatedByBulkUpload = false;
                        var updatedBatchMeta = JsonConvert.SerializeObject(batchMeta);

                        var batchRecord = Db.Module_Batches.Create();
                        batchRecord.Batch_End_Date = batch.Batch_End_Date;
                        batchRecord.Batch_MetaData = updatedBatchMeta;
                        batchRecord.Batch_Name = batch.Batch_Name;
                        batchRecord.Batch_Start_Date = batch.Batch_Start_Date;
                        batchRecord.Batch_Status = (int)ModuleStates.DRAFT;
                        batchRecord.Module_Id = toModuleId;
                        batchRecord.Updated_On = DateTime.UtcNow;
                        batchRecord.Created_By = currUser.UserId;
                        batchRecord.Created_On = DateTime.UtcNow;
                        Db.Module_Batches.Add(batchRecord);
                        Db.SaveChanges();

                        DBEntityHelper.cloneModuleAttachments(Db, batch.Batch_Id, batchRecord.Batch_Id, (int)ContextTypes.BATCH_ATTACHMENT);

                        newBatchMapping[batch.Batch_Id] = batchRecord.Batch_Id;

                        var currentBatchSessions = batchSessions.SelectMany(a => a).Where(b => b.Batch_id == batch.Batch_Id).ToList();
                        if (currentBatchSessions.Any())
                        {
                            var batchSessionRequest = new ModuleBatch
                            {
                                batchId = batchRecord.Batch_Id,
                                moduleId = toModuleId,
                                batchName = batchRecord.Batch_Name,
                                batchMetaData = batchRecord.Batch_MetaData,
                                iltBatchSessions = CloneBatchSessions(currentBatchSessions, batchRecord.Batch_Id, toModuleId, currUser)
                            };
                            CreateBatchSessions(batchSessionRequest);
                        }

                        if (cloneAudiences)
                        {
                            if (moduleAudiences.Count > 0)
                            {
                                foreach (var audience in moduleAudiences)
                                {
                                    if (!string.IsNullOrEmpty(audience.Audience_Metadata))
                                    {
                                        var moduleAudienceMeta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(audience.Audience_Metadata);
                                        var participationLog = JsonConvert.DeserializeObject<ClassRoomParticipationLog>(audience.Participation_Log);
                                        if (newBatchMapping.Count == moduleBatches.Count)
                                        {
                                            for (int i = 0; i < moduleAudienceMeta.additionalBatches.Count; i++)
                                            {
                                                moduleAudienceMeta.additionalBatches[i].batchId = newBatchMapping[moduleAudienceMeta.additionalBatches[i].batchId];
                                                participationLog.additionalParticipationLogs[i].batchId = newBatchMapping[participationLog.additionalParticipationLogs[i].batchId];
                                                participationLog.additionalParticipationLogs[i].isByQrCode = false;
                                                participationLog.additionalParticipationLogs[i].scannedOn = null;
                                                participationLog.additionalParticipationLogs[i].attendance = 2;
                                                participationLog.additionalParticipationLogs[i].sessionParticipationLog = new List<ParticipantSessionLog>();
                                            }
                                            participationLog.sessionParticipationLog = new List<ParticipantSessionLog>();
                                            moduleAudienceMeta.batchId = newBatchMapping[moduleAudienceMeta.batchId];
                                            participationLog.batchId = newBatchMapping[participationLog.batchId]; // Need to fix for Multi batch
                                            participationLog.isByQrCode = false;
                                            participationLog.scannedOn = null;
                                            participationLog.attendance = 2;
                                            moduleAudienceMeta.webhookResponse = "";
                                            var audienceRecord = Db.Module_Audiences.Create();
                                            audienceRecord.Audience_Metadata = JsonConvert.SerializeObject(moduleAudienceMeta);
                                            audienceRecord.Completed_On = null;
                                            audienceRecord.Completion_Due_Date = audience.Completion_Due_Date;
                                            audienceRecord.Completion_Percentage = 0;
                                            audienceRecord.Cumulative_Time_Spent = 0;
                                            audienceRecord.Enrollment_Type = audience.Enrollment_Type;
                                            audienceRecord.Is_Complete = false;
                                            audienceRecord.Is_Replay_Accessible = audience.Is_Replay_Accessible;
                                            audienceRecord.Module_ID = toModuleId;
                                            audienceRecord.Participant_Duration = audience.Participant_Duration;
                                            audienceRecord.Participation_Log = JsonConvert.SerializeObject(participationLog);
                                            audienceRecord.Published_On = DateTime.UtcNow;
                                            audienceRecord.Updated_On = DateTime.UtcNow;
                                            audienceRecord.User_Id = audience.User_Id;
                                            Db.Module_Audiences.Add(audienceRecord);
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Db.SaveChanges();
                }
            }
            TaskWithContext.Run(() =>
            {
                IOCContainer.getAll<IModuleEvents>()
                                   .ToList()
                                   .ForEach(s => s.onModuleUpdate(dbPointer, toModuleId));
            });

        }

        private async Task<bool> sendAttachmentChangeEmail(int batchId, int moduleId)
        {
            var batchRecord = (from batch in Db.Module_Batches
                               where batch.Batch_Id == batchId
                               select new
                               {
                                   batch,
                                   sessions = batch.Batch_Sessions.ToList()
                               }).FirstOrDefault();
            if (batchRecord != null)
            {
                var moduleAndAudiences = (from audience in Db.Classroom_Module_Users
                                          join module in Db.Modules on audience.Module_Id equals module.Module_ID
                                          join user in Db.Users on audience.User_Id equals user.User_Id
                                          where audience.batch_id == batchId && audience.Module_Id == moduleId
                                          select new
                                          {
                                              audience,
                                              module.Module_ID,
                                              module.Module_State,
                                              module.Module_Name,
                                              module.Skills.Skill_Name,
                                              module.Module_Image_URL,
                                              module.Skills.Skill_Image_URL,
                                              module.Module_Description,
                                              user
                                          }).ToList();
                if (moduleAndAudiences.Any())
                {
                    if (batchRecord.batch.Batch_Status == (int)ModuleStates.PUBLISHED)
                    {
                        var organizerEmail = DBEntityHelper.getOrganizationFromEmail(dbPointer);
                        var authorAndEmail = DBModuleEntityHelper.getBatchAuthorEmails(dbPointer, new List<int> { batchId });
                        if (authorAndEmail.Any())
                        {
                            organizerEmail = authorAndEmail.FirstOrDefault().emailId;
                        }
                        var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchRecord.batch.Batch_MetaData);
                        var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
                        var ioHelper = AppHelpers.getIoHelper();
                        var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
                        var moduleRecord = moduleAndAudiences[0];
                        var imageUrl = !string.IsNullOrEmpty(moduleRecord.Module_Image_URL) ? ioHelper.getAbsoluteUrl(moduleRecord.Module_Image_URL, false) :
                            ioHelper.getAbsoluteUrl(moduleRecord.Skill_Image_URL, false);
                        // Batch and Module Level attachments
                        var batchAttachments = DBEntityHelper.getILTModuleAndBatchAttachments(moduleId, new List<int> { batchId }, dbPointer);

                        var attachmentFileStrings = new List<string>();
                        if (batchAttachments.Any())
                        {
                            batchAttachments.ForEach(attachment =>
                            {
                                attachmentFileStrings.Add(attachment.Orginal_File_Url);
                            });
                        }
                        // Convert this to client specific timezone
                        DateTime startTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchRecord.batch.Batch_Start_Date.HasValue ?
                             DateTime.SpecifyKind((DateTime)batchRecord.batch.Batch_Start_Date, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);
                        DateTime endTimeLocal = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(batchRecord.batch.Batch_End_Date.HasValue ?
                            DateTime.SpecifyKind((DateTime)batchRecord.batch.Batch_End_Date, DateTimeKind.Utc) : DateTime.UtcNow, timeZoneKey);

                        var preReads = DBModuleEntityHelper.getIltActivitiesUnderSection(dbPointer, moduleRecord.Module_ID, (int)ActivityMappingTypes.PRE_MODULE);
                        var sessionJoinDetails = new List<ILTLiveSessionUserDetail>();
                        if (batchRecord.sessions.Any())
                        {
                            sessionJoinDetails = DBModuleEntityHelper.getIltUserJoinDetails(dbPointer, moduleId, batchId);
                        }
                        var optimizeEmailsForOutlook = DBEntityHelper.isEmailOptimizationForOutLookRequired(dbPointer);
                        var changeEmailNotifications = new List<ClassroomEmailNotifications>();
                        var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;
                        var moduleUrl = AppHelpers.GetDynamicLinkHelper().GetShareableLinkForModule(moduleId, dbPointer);
                        var batchSessionRecords = new List<ILTBatchSessionRecord>();
                        batchRecord.sessions.ForEach(a =>
                        {
                            var additionalNote = "";
                            if (!string.IsNullOrEmpty(a.Session_metadata))
                            {
                                var sessionMetaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.Session_metadata);
                                additionalNote = sessionMetaObject.additionalNote;
                            }
                            DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_Start_Date, DateTimeKind.Utc), timeZoneKey);
                            DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_End_Date, DateTimeKind.Utc), timeZoneKey);

                            batchSessionRecords.Add(new ILTBatchSessionRecord
                            {
                                sessionName = a.Session_Name,
                                sessionId = a.Module_SessionRecord_Id,
                                sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                                sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                                additionalNote = additionalNote
                            });
                        });

                        foreach (var existing in moduleAndAudiences)
                        {
                            var isConfirmed = existing.audience.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED;
                            var isSessionLevelInvite = batchSessionRecords.Any() && optimizeEmailsForOutlook;
                            var userDetail = new User
                            {
                                UserId = existing.audience.User_Id,
                                Email = existing.user.Email,
                                LastName = existing.user.Last_Name,
                                FirstName = existing.user.First_Name
                            };
                            var batchRequestCopy = new ModuleBatchRequest
                            {
                                iltBatchSessions = batchRecord.sessions.Select(a =>
                                new ILTBatchSession
                                {
                                    moduleSessionRecordId = a.Module_SessionRecord_Id,
                                    sessionName = a.Session_Name,
                                    sessionStartDate = a.Session_Start_Date,
                                    sessionEndDate = a.Session_End_Date
                                }).ToList(),
                                batchId = batchId,
                                moduleId = moduleId,
                                batchStartDate = batchRecord.batch.Batch_Start_Date,
                                batchEndDate = batchRecord.batch.Batch_End_Date,
                                batchMetaData = batchRecord.batch.Batch_MetaData,
                                batchName = batchRecord.batch.Batch_Name
                            };
                            if (isSessionLevelInvite)
                            {
                                batchSessionRecords.ForEach(batchSession =>
                                {
                                    var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                                    var batchRequestSession = new ModuleBatchRequest
                                    {
                                        batchMetaData = batchRequestCopy.batchMetaData,
                                        batchId = batchRequestCopy.batchId,
                                        moduleId = batchRequestCopy.moduleId,
                                        batchStartDate = currentSession?.sessionStartDate,
                                        batchEndDate = currentSession?.sessionEndDate,
                                        batchName = batchRequestCopy.batchName,
                                        iltBatchSessions = new List<ILTBatchSession> { currentSession }
                                    };
                                    var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                                    var emailNotification = DBModuleEntityHelper.getEmailNotificationsForLearner(
                                        userDetail,
                                        isConfirmed,
                                        batchSession.sessionName,
                                        moduleRecord.Module_Description,
                                        imageUrl,
                                        moduleUrl,
                                        moduleRecord.Skill_Name,
                                        batchRequestSession,
                                        new List<ILTBatchSessionRecord> { batchSession },
                                        sessionJoinDetails,
                                        sessionJoinDetail?.joinUrl,
                                        attachmentFileStrings,
                                        timeZoneKey,
                                        organizerEmail,
                                        dbPointer,
                                        optimizeEmailsForOutlook,
                                        null,
                                        preReads
                                    );
                                    changeEmailNotifications.AddRange(emailNotification);
                                });
                            }
                            else
                            {
                                changeEmailNotifications.AddRange(DBModuleEntityHelper.getEmailNotificationsForLearner(
                                    userDetail,
                                    isConfirmed,
                                    moduleRecord.Module_Name,
                                    moduleRecord.Module_Description,
                                    imageUrl,
                                    moduleUrl,
                                    moduleRecord.Skill_Name,
                                    batchRequestCopy,
                                    batchSessionRecords,
                                    sessionJoinDetails,
                                    string.Empty,
                                    attachmentFileStrings,
                                    timeZoneKey,
                                    organizerEmail,
                                    dbPointer,
                                    optimizeEmailsForOutlook,
                                    null,
                                    preReads
                                ));
                            }
                        }
                        if (changeEmailNotifications.Any())
                        {
                            await DBModuleEntityHelper.sendClassroomNotifications(changeEmailNotifications, (int)EmailTemplateTypes.CLASSROOM_MODULE_BATCH_UPDATED_NOTIFICATION, dbPointer);
                        }
                    }
                    return true;
                }
            }
            return false;
        }

        [HttpPost, Route("api/classroom/session/{sessionId}/attendance/{providerType}/sync")]
        public bool syncAttendance(int sessionId, int providerType)
        {
            if (providerType == (int)MoocPartners.MS_TEAMS_D)
            {
                DBEntityHelper.UpdateSyncType(sessionId, (int)syncTypes.LIVE_PROVIDER, dbPointer);
                DBEntityHelper.UpdateSyncStatus(sessionId, (int)syncStatus.INITIATED, dbPointer);
            }
            LiveMicroServiceHelper.syncSessionAttendance(sessionId, providerType, dbPointer, accessTokenString, getGraphAccessToken());
            return true;
        }

        [HttpGet, Route("api/classroom/participants/attendance")]
        public dynamic getParticipantAttendance([FromUri(Name = "")] IltParticipantAttendanceRequest request)
        {
            if (request.toGetUnmarkedUsersCount)
            {
                var isUnmarkedUserPresent = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.isUnmarkedUsersAvailable), queries =>
                {
                    return _dapperHelper.Query<bool>(queries, new
                    {
                        sessionId = request.sessionId,
                        batchId = request.batchId,
                        moduleId = request.moduleId
                    }, dbPointer);
                });
                return new { isUnmarkedUserPresent };

            }
            var sqlQuery = @"GetIltParticipantsAttendanceDetails";

            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@batchId", request.batchId);
                queryParameters.Add("@moduleId", request.moduleId);
                queryParameters.Add("@userId", userId);
                queryParameters.Add("@offset", request.offset > 0 ? (object)request.offset : 0);
                queryParameters.Add("@fetchCount", request.fetchCount > 0 ? (object)request.fetchCount : null);
                queryParameters.Add("@orderBy", !string.IsNullOrEmpty(request.orderBy) ? (object)request.orderBy : null);
                queryParameters.Add("@orderByType", !string.IsNullOrEmpty(request.orderByType) ? (object)request.orderByType : null);
                queryParameters.Add("@isReport", false);
                queryParameters.Add("@sessionId", request.sessionId > 0 ? (object)request.sessionId : 0);
                queryParameters.Add("filterValue", request.filter >= 0 ? (object)request.filter : null);
                queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                var participantAttendane = sqlConnection.Query(sqlQuery, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure).Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();

                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                {
                    AppHelpers.DecodeEncryptedColumns<object>(participantAttendane, new List<string> { "userName" });
                }
                int? totalUserCount = queryParameters.Get<int?>("@totalCount");
                return new { data = participantAttendane, totalUserCount };
            }

        }
        /// <summary>
        /// Endpoint to get attendance Marking status
        /// </summary>
        /// <param name="batchId"></param>
        /// <param name="sessionId"></param>
        /// <returns></returns>
        [HttpGet, Route("api/module/session/getAttendanceMarkingStatus")]
        public int GetAttendanceMarkingStatus(int batchId, int sessionId)
        {
            string cacheKeyNameForAttendanceMarking = $"AttendanceMarking~{dbPointer.ToLower()}~{batchId}-{sessionId}";
            var status = RedisHelper.getItem(cacheKeyNameForAttendanceMarking);
            return int.TryParse(status, out var result) ? result : 0;
        }

        /// <summary>
        /// Endpoint to remove instructor from batch
        /// </summary>
        /// <param name="moduleBatchInstructors"></param>
        /// <returns></returns>
        [HttpPost, Route("api/module/removeBatchInstructors")]
        public async Task<bool> RemoveBatchInstructors(List<ModuleBatchInstructor> moduleBatchInstructors)
        {
            var batchId = moduleBatchInstructors.Select(a => a.batchId).FirstOrDefault();
            var instructorIds = moduleBatchInstructors.Select(a => a.instructorId).ToList();

            var defaultOrganizerEmail = DBEntityHelper.getOrganizationFromEmail(dbPointer);
            var organizerEmail = defaultOrganizerEmail;
            var authorEmailId = DBModuleEntityHelper.getBatchAuthorEmails(dbPointer, new List<int> { batchId }).FirstOrDefault()?.emailId;

            var instructorRecords = (from batchInstructor in Db.Module_Batch_Instructors
                                     where batchInstructor.Batch_Id == batchId
                                     && instructorIds.Contains(batchInstructor.Instructor_User_Id)
                                     select new
                                     {
                                         instructor = batchInstructor,
                                         batch = batchInstructor.Module_Batches,
                                         module = batchInstructor.Modules,
                                         skill = batchInstructor.Modules.Skills,
                                         user = batchInstructor.Users
                                     }).ToList();

            var batchRecord = instructorRecords.FirstOrDefault().batch;
            var batchSessions = (from session in Db.Batch_Sessions
                                 where session.Batch_id == batchRecord.Batch_Id
                                 && session.Module_Id == batchRecord.Module_Id
                                 select session).ToList();

            var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(Db);
            var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batchRecord.Batch_MetaData);

            var instructorDeleteNotifications = new List<ClassroomEmailNotifications>();

            Db.Module_Batch_Instructors.RemoveRange(instructorRecords.Select(a => a.instructor));
            Db.SaveChanges();
            List<int> moduleNotificationTypes = new List<int> {
                    (int)NotificationEventTypes.CLASSROOM_INSTRUCTOR_BATCH_DETAIL_CHANGED,
                    (int)NotificationEventTypes.CLASSROOM_INSTRUCTOR_INVITED,
                    (int)NotificationEventTypes.CLASSROOM_INSTRUCTOR_BATCH_DELETED
                };

            var ioHelper = AppHelpers.getIoHelper();
            var module = instructorRecords[0].module;
            var skill = instructorRecords[0].skill;
            var imageUrl = !string.IsNullOrEmpty(module.Module_Image_URL) ? ioHelper.getAbsoluteUrl(module.Module_Image_URL, false) :
                ioHelper.getAbsoluteUrl(skill.Skill_Image_URL, false);
            var sessionJoinDetails = new List<ILTLiveSessionUserDetail>();
            if (batchRecord.Batch_Status == (int)ModuleStates.PUBLISHED || batchRecord.Batch_Status == (int)ModuleStates.COMPLETED && batchSessions.Any())
            {
                sessionJoinDetails = DBModuleEntityHelper.getIltUserJoinDetails(dbPointer, batchRecord.Module_Id, batchRecord.Batch_Id);
            }
            var batchRequestCopy = new ModuleBatchRequest
            {
                iltBatchSessions = batchSessions.Select(a =>
                new ILTBatchSession
                {
                    moduleSessionRecordId = a.Module_SessionRecord_Id,
                    sessionName = a.Session_Name,
                    sessionStartDate = a.Session_Start_Date,
                    sessionEndDate = a.Session_End_Date
                }).ToList(),
                batchId = batchRecord.Batch_Id,
                moduleId = batchRecord.Module_Id,
                batchStartDate = batchRecord.Batch_Start_Date,
                batchEndDate = batchRecord.Batch_End_Date,
                batchMetaData = batchRecord.Batch_MetaData,
                batchName = batchRecord.Batch_Name
            };
            var batchSessionRecords = new List<ILTBatchSessionRecord>();
            batchSessions.ForEach(a =>
            {
                var additionalNote = "";
                if (!string.IsNullOrEmpty(a.Session_metadata))
                {
                    var metaObject = JsonConvert.DeserializeObject<ILTBatchSessionMeta>(a.Session_metadata);
                    additionalNote = metaObject.additionalNote;
                }
                DateTime sessionStart = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_Start_Date, DateTimeKind.Utc), timeZoneKey);
                DateTime sessionEnd = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(a.Session_End_Date, DateTimeKind.Utc), timeZoneKey);

                batchSessionRecords.Add(new ILTBatchSessionRecord
                {
                    sessionName = a.Session_Name,
                    sessionId = a.Module_SessionRecord_Id,
                    sessionStartDate = sessionStart.ToString("dd MMM,yyyy hh:mm tt"),
                    sessionEndDate = sessionEnd.ToString("dd MMM,yyyy hh:mm tt"),
                    additionalNote = additionalNote
                });
            });

            var trainingMaterial = DBModuleEntityHelper.getIltActivitiesUnderSection(dbPointer, module.Module_ID, (int)ActivityMappingTypes.TRAINING_MATERIAL);

            foreach (var instructorRecord in instructorRecords)
            {
                if (authorEmailId != null && authorEmailId != instructorRecord.user.Email)
                {
                    organizerEmail = authorEmailId;
                }
                else
                {
                    organizerEmail = defaultOrganizerEmail;
                }
                if (batchRecord.Batch_Status == (int)ModuleStates.PUBLISHED || batchRecord.Batch_Status == (int)ModuleStates.COMPLETED)
                {
                    await NotificationService.RemoveNotification(dbPointer, instructorRecord.user.User_Id, instructorRecord.instructor.Module_Id, moduleNotificationTypes, accessTokenString);
                    var optimizeEmailsForOutlook = DBEntityHelper.isEmailOptimizationForOutLookRequired(dbPointer);
                    var isSessionLevelInvite = batchSessionRecords.Any() && optimizeEmailsForOutlook;
                    var userDetail = new User
                    {
                        UserId = instructorRecord.user.User_Id,
                        Email = instructorRecord.user.Email,
                        LastName = instructorRecord.user.Last_Name,
                        FirstName = instructorRecord.user.First_Name
                    };
                    if (isSessionLevelInvite)
                    {
                        batchSessionRecords.ForEach(batchSession =>
                        {

                            var currentSession = batchRequestCopy.iltBatchSessions.Where(a => a.moduleSessionRecordId == batchSession.sessionId).FirstOrDefault();
                            var batchRequestSession = new ModuleBatchRequest
                            {
                                batchMetaData = batchRequestCopy.batchMetaData,
                                batchId = batchRequestCopy.batchId,
                                moduleId = batchRequestCopy.moduleId,
                                batchStartDate = currentSession?.sessionStartDate,
                                batchEndDate = currentSession?.sessionEndDate,
                                iltBatchSessions = new List<ILTBatchSession> { currentSession },
                                batchName = batchRequestCopy.batchName
                            };
                            var sessionJoinDetail = sessionJoinDetails.Where(a => a.sessionId == batchSession.sessionId).FirstOrDefault();
                            var emailNotification = DBModuleEntityHelper.getEmailNotificationsForLearner(
                                userDetail,
                                true,
                                batchSession.sessionName,
                                module.Module_Description,
                                imageUrl,
                                string.Empty,
                                skill.Skill_Name,
                                batchRequestSession,
                                new List<ILTBatchSessionRecord> { batchSession },
                                sessionJoinDetails,
                                sessionJoinDetail?.joinUrl,
                                null,
                                timeZoneKey,
                                organizerEmail,
                                dbPointer,
                                false,
                                null,
                                trainingMaterial,
                                "CANCEL"
                            );
                            instructorDeleteNotifications.AddRange(emailNotification);
                        });
                    }
                    else
                    {
                        instructorDeleteNotifications.AddRange(DBModuleEntityHelper.getEmailNotificationsForLearner(
                            userDetail,
                            true,
                            module.Module_Name,
                            module.Module_Description,
                            imageUrl,
                            string.Empty,
                            skill.Skill_Name,
                            batchRequestCopy,
                            batchSessionRecords,
                            sessionJoinDetails,
                            string.Empty,
                            null,
                            timeZoneKey,
                            organizerEmail,
                            dbPointer,
                            false,
                            null,
                            trainingMaterial,
                            "CANCEL"
                        ));
                    }
                }
            }
            if (instructorDeleteNotifications.Any())
            {
                DBModuleEntityHelper.sendClassroomNotifications(instructorDeleteNotifications, (int)EmailTemplateTypes.CLASSROOM_INSTRUCTOR_REMOVED_NOTIFICATION, dbPointer);
            }
            return true;
        }

        private int getCountUnderEnrollment(List<ModuleAudience> moduleAudiences, int type, int batchId)
        {
            var moduleAudienceMeta = moduleAudiences.Select(a => new
            {
                userId = a.userId,
                meta = JsonConvert.DeserializeObject<ClassroomAudienceMeta>(a.audienceMeta)
            }).ToList();

            var participantCount = moduleAudienceMeta.Where(b => b.meta.participantMode == type && b.meta.batchId == batchId).Count();
            return participantCount;
        }

        private void validateBatchName(int moduleId, int batchId, string batchName)
        {
            var batchIdsWithSameName = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.IsBatchNameExists), queries =>
            {
                return _dapperHelper.QueryList<int>(queries, new
                {
                    batchName = batchName.TrimEnd().TrimStart(),
                    batchId = batchId,
                    moduleId = moduleId
                }, dbPointer);
            });
            if (batchIdsWithSameName.Any())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "", "Duplicate batch name found");
            }
        }

        private List<string> getDuplicateBatchInputs(List<string> batchNames)
        {
            var duplicateKeys = batchNames.GroupBy(x => x)
                        .Where(group => group.Count() > 1)
                        .Select(group => group.Key).ToList();
            return duplicateKeys;
        }

        private void checkForDuplicateBatchNames(int moduleId, List<string> batchNames)
        {
            var batchesWithSameName = new List<string>();
            if (getDuplicateBatchInputs(batchNames).Any())
            {
                batchesWithSameName = getDuplicateBatchInputs(batchNames);
            }
            else
            {
                var batchNameString = string.Join(",", batchNames);
                batchesWithSameName = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckBatchNamesExists), queries =>
                {
                    return _dapperHelper.QueryList<string>(queries, new
                    {
                        batchNames = batchNameString,
                        moduleId = moduleId
                    }, dbPointer);
                });
            }
            if (batchesWithSameName.Any())
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.NotAcceptable)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new
                    {
                        message = "Duplicate batches found",
                        duplicateBatchNames = batchesWithSameName
                    }), Encoding.UTF8, "application/json")
                });
            }
        }

        private void setColumnDateTimeConfig(ExcelWorksheet sheet, int columnIndex, string commentText)
        {
            sheet.Cells[1, columnIndex].AddComment(commentText, "Administrator");
            sheet.Column(columnIndex).Style.Numberformat.Format = "@";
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
        private List<Classroom_Module_Users> GetBatchParticipants(List<int> batchIds, int moduleId)
        {
            var batchParticipants = (
                from moduleUser in Db.Classroom_Module_Users
                where batchIds.Contains((int)moduleUser.batch_id)
                && moduleUser.Module_Id == moduleId
                && moduleUser.Batch_user_status == (int)AudienceEnrollmentMode.CONFIRMED
                select moduleUser
            ).ToList();
            return batchParticipants;
        }

        private List<SessionInstructorDetail> UpdateSessionInstructors(List<SessionInstructorDetail> sessionInstructors)
        {
            var deletedInstructors = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateSessionInstructors),
                queries => _dapperHelper.QueryList<SessionInstructorDetail>(queries, new
                {
                    json = JsonConvert.SerializeObject(sessionInstructors),
                    currentUserId = userId
                }, dbPointer));
            return deletedInstructors;
        }

        private void UpdateSessionInstructorsAttendance(int sessionId, List<SessionInstructorAttendance> instructorAttendances)
        {
            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateSessionInstructorsAttendance),
                queries => _dapperHelper.QueryList<SessionInstructorDetail>(queries, new
                {
                    json = JsonConvert.SerializeObject(instructorAttendances),
                    sessionId = sessionId,
                    currentUserId = currentUser.UserId
                }, dbPointer));
        }

        private async Task<List<FileAttachment>> ProcessFileUploads(MultipartMemoryStreamProvider provider, int contextId, int contextType, bool isProof = false)
        {
            var tempAttachmentsCollection = new List<File_Attachments>();
            var responseAttachments = new List<FileAttachment>();

            foreach (var file in provider.Contents)
            {
                var buffer = await file.ReadAsStreamAsync();
                if (buffer == null)
                {
                    throw new HttpResponseException(HttpStatusCode.OK);
                }
                var ioHelper = AppHelpers.getIoHelper();
                string[] contentPaths = ioHelper.getContentFolderPath("ILT_Batch_Attachments", true, dbPointer, false);
                var folderPath = contentPaths[0];
                string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
                fileName = fileName.Replace(" ", "");
                AppHelpers.validateMultiExtension(fileName);
                string[] fileDetails = fileName.Split('.');
                var fileType = fileDetails.Last().ToLower();
                if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Buzz))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
                }

                string savedFilePath = $"{folderPath}/{fileName}";
                ioHelper.saveFile(savedFilePath, buffer, MimeMapping.GetMimeMapping(fileName), true);
                var fileAttachmentRecord = Db.File_Attachments.Create();
                fileAttachmentRecord.Attachment_Context_Id = contextId;
                fileAttachmentRecord.Attachment_Context_Type = contextType;
                fileAttachmentRecord.Orginal_File_Url = savedFilePath;
                fileAttachmentRecord.File_Extn = fileName.Substring(fileName.LastIndexOf(".", StringComparison.Ordinal) + 1);
                fileAttachmentRecord.Is_Downloadable = true;
                fileAttachmentRecord.Attachment_MetaData = "";
                fileAttachmentRecord.Updated_On = DateTime.UtcNow;
                fileAttachmentRecord.Uploaded_By = userId;
                Db.File_Attachments.Add(fileAttachmentRecord);
                tempAttachmentsCollection.Add(fileAttachmentRecord);
                responseAttachments.Add(new FileAttachment
                {
                    fileUrl = ioHelper.getSharedAccessUrl(savedFilePath),
                    attachmentContextType = fileAttachmentRecord.Attachment_Context_Type,
                    fileExtension = fileAttachmentRecord.File_Extn,
                    attachmentMetaData = fileAttachmentRecord.Attachment_MetaData,
                    isDownloadable = fileAttachmentRecord.Is_Downloadable,
                    fileSize = ioHelper.getBlobSize(savedFilePath),
                });
            }

            Db.SaveChanges();

            tempAttachmentsCollection.ForEach((attachment) =>
            {
                responseAttachments.ElementAt(tempAttachmentsCollection.IndexOf(attachment)).attachmentId = attachment.Attachment_Id;
            });

            return responseAttachments;
        }

        private List<ILTBatchSession> CloneBatchSessions(
            List<Batch_Sessions> batchSessions,
            int toBatchId,
            int toModuleId,
            MinimalisticUser currUser,
            bool cloneGaminar = false)
        {

            var creator = new SessionCreator()
            {
                UserId = currUser.UserId,
                UserName = currUser.UserName,
                FirstName = currUser.FirstName,
                LastName = currUser.LastName,
                Email = currUser.LastName,
                Status = currUser.Status,
                DisplayName = currUser.DisplayName,
                userPreferredLanguage = currUser.userPreferredLanguage
            };

            bool IsTrainerConflictDetectionEnabled = DBEntityHelper.IsSessionTrainerConflictDetectionEnabled(Db);
            List<SessionInstructor> presenters = null;
            if (!IsTrainerConflictDetectionEnabled)
            {
                presenters = new List<SessionInstructor>()
                    {
                        new SessionInstructor()
                        {
                            UserId = userId,
                            Type = SessionInstructorType.Primary.ToString()
                        }
                    };
            }

            List<LiveSessionToEntityMappingsResponse> liveSessionEntityMappings = null;
            if (cloneGaminar)
            {
                liveSessionEntityMappings = LiveSessionEntityHelper.GetLiveSessionEntityMappings(
                    Db,
                    dbPointer,
                    accessTokenString,
                    batchSessions.Select(item => item.Module_SessionRecord_Id).ToList()
                );
            }
            int gaminarPartnerId = (int)MoocPartners.DISPRZ_LIVE_V2;
            var newSessions = new List<ILTBatchSession>();
            foreach (var session in batchSessions)
            {
                var sessionMeta = !string.IsNullOrEmpty(session.Session_metadata)
                    ? JsonConvert.DeserializeObject<ILTBatchSessionMeta>(session.Session_metadata)
                    : new ILTBatchSessionMeta();

                sessionMeta.parentSessionId = 0;
                sessionMeta.isRecurring = false;
                sessionMeta.jobId = "";
                sessionMeta.isCreatedByBulkUpload = false;
                sessionMeta.status = (int)SessionStatus.DRAFT;

                var iltBatchSession = new ILTBatchSession
                {
                    batchId = toBatchId,
                    iltBatchSessionMeta = JsonConvert.SerializeObject(sessionMeta),
                    moduleId = toModuleId,
                    sessionEndDate = session.Session_End_Date,
                    sessionStartDate = session.Session_Start_Date,
                    sessionName = session.Session_Name,
                    presenters = presenters,
                    creator = creator
                };

                if (cloneGaminar)
                {
                    var liveProviderDetail = liveSessionEntityMappings?.FirstOrDefault(a => a.entityId == session.Module_SessionRecord_Id);
                    if (liveProviderDetail != null &&
                        !string.IsNullOrEmpty(liveProviderDetail.liveSessionProviderId) &&
                        liveProviderDetail.liveSessionProviderType == gaminarPartnerId)
                    {
                        var clonedMeetingId = LiveMicroServiceHelper.CloneLiveMeeting(
                            liveProviderDetail.liveSessionProviderId,
                            gaminarPartnerId,
                            accessTokenString,
                            dbPointer,
                            getGraphAccessToken());

                        iltBatchSession.liveProviderDetail = new LiveProviderDetail
                        {
                            providerMeetingId = clonedMeetingId,
                            providerType = gaminarPartnerId
                        };
                    }
                }

                newSessions.Add(iltBatchSession);
            }

            return newSessions;
        }

        #endregion
    }
}
