using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using Newtonsoft.Json.Converters;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Net;
using System.Web;
using System.Web.Helpers;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate.Interface;
using WebApiService.DTOs.Corporate.Versioning;
using WebApiService.DTOs.Leaderboard;
using WebApiService.DTOs.Notification;
using WebApiService.DTOs.SSO;

namespace WebApiService.DTOs.Corporate
{
    [Serializable]
    public class SkillModuleInfo
    {
        public int moduleId { get; set; }
        [FormulaInjectionValidtor]
        public string name { get; set; }
        [FormulaInjectionValidtor]
        public string description { get; set; }
    }

    [Serializable]
    public class SkillModuleRequest : SkillModuleInfo
    {
        public int skillId { get; set; }
        public int topicId { get; set; }
        public string topicName { get; set; }
        public int moduleType { get; set; }
        public int? lessonId { get; set; }
        public int author { get; set; }
        public List<int> learnerIds { get; set; }
        public string metaInformation { get; set; }

        #region verioning
        /// <summary>
        /// Version number
        /// </summary>
        public int versionNumber { get; set; } = 1;
        /// <summary>
        /// Version Name
        /// </summary>
        public string versionName { get; set; } = "1.0";
        /// <summary>
        /// Parent module Id
        /// </summary>
        public int parentModuleId { get; set; }
        /// <summary>
        /// Latest version Id
        /// </summary>
        public int latestVersionId { get; set; } = 0;
        #endregion

        public string providerMeta { get; set; }
        public string moduleImageUrl { get; set; }
        // Specific to Live Module
        public bool canSendUpdateEmail { get; set; } = false;
        public bool isReplayAccessible { get; set; }
        public bool isModuleVisibleToNewLearners { get; set; }
        public bool toAllLearnersUnderSkill { get; set; }
        public string logoIdentifier { get; set; }
        public bool allowSelfEnrollment { get; set; }

        // Learner Wallet
        public decimal? modulePrice { get; set; }
        public decimal? rewardPoint { get; set; }

        public DiscoverabilitySettings discoverabilityData { get; set; }
        public int estimatedTime { get; set; }
        public string providerMeetingId { get; set; }
        public MoocPartners moduleCourseType { get; set; }

        public DateTime? enrollmentDate { get; set; }

        public SkillModuleRequest()
        {
            this.isModuleVisibleToNewLearners = true;
        }

        public DateTime? fetchLiveModuleDate()
        {
            if (String.IsNullOrEmpty(metaInformation))
            {
                return null;
            }

            // TODO: Check for UTC here
            var metaInfoObject = Json.Decode(metaInformation);
            return !string.IsNullOrEmpty(metaInfoObject.scheduledDate) ?
                DateTime.Parse(metaInfoObject.scheduledDate, null, DateTimeStyles.RoundtripKind) : null;
        }
        public bool isLiveV2()
        {
            if (!String.IsNullOrEmpty(metaInformation) && this.moduleType == (int)ModuleTypes.LIVE)
            {
                var metaInfoObject = Json.Decode(metaInformation);
                this.moduleCourseType = (MoocPartners)metaInfoObject.moduleCourseType;
            }
            return this.moduleCourseType == MoocPartners.DISPRZ_LIVE_V2;
        }

        public string getLearnerJoinUrl(string dbPointer, string clientUrl)
        {
            var dynamicLinkHelper = AppHelpers.GetDynamicLinkHelper();
            var moduleUrl = $"/l/module/join/livesession/{moduleId}";
            if (this.isLiveV2())
            {
                moduleUrl = $"/module/disprzlive/join/{moduleId}";
            }
            return dynamicLinkHelper.GetDeviceNeutralUrl(moduleUrl, clientUrl, dbPointer);
        }
        public string getPresenterStartUrl(string dbPointer, string clientUrl)
        {
            var dynamicLinkHelper = AppHelpers.GetDynamicLinkHelper();
            var moduleUrl = $"/module/join/livesession/{moduleId}/2";
            if (this.isLiveV2())
            {
                moduleUrl = $"/module/disprzlive/start/{moduleId}";
            }
            return dynamicLinkHelper.GetDeviceNeutralUrl(moduleUrl, clientUrl, dbPointer);
        }

        public string cloneModuleImages()
        {
            var ioHelper = AppHelpers.getIoHelper();
            var cloneModuleImageUrl = string.Empty;

            var identifier = Guid.NewGuid().ToString();
            string sourceModuleImage = moduleImageUrl.ToString();

            if (!string.IsNullOrEmpty(sourceModuleImage))
            {
                string sourcePosterImage = sourceModuleImage.Split('.')[0] + "_Poster" + Path.GetExtension(sourceModuleImage);
                string sourceMobilePosterImage = sourceModuleImage.Split('.')[0] + "_Poster_Mobile" + Path.GetExtension(sourceModuleImage);
                string sourceThumbnailImage = sourceModuleImage.Split('.')[0] + "_th" + Path.GetExtension(sourceModuleImage);
                // This will replace the GUID part (i.e) File name with the new GUID.
                // Example : SkillsPosters/efe9b0e6-00a6-e464-818e-3447910e5040.jpg this will be changed as
                // SkillsPosters/9055e1e7-a321-44f4-97e9-67ba9745b6f6.jpg
                cloneModuleImageUrl = sourceModuleImage.Replace(sourceModuleImage.Split('/')[1], identifier) + Path.GetExtension(sourceModuleImage);
                var cloneModulePosterUrl = sourcePosterImage.Replace(sourcePosterImage.Split('/')[1], identifier) + "_Poster" + Path.GetExtension(sourcePosterImage);
                var cloneModuleMobilePosterUrl = sourcePosterImage.Replace(sourcePosterImage.Split('/')[1], identifier) + "_Poster_Mobile" + Path.GetExtension(sourcePosterImage);
                var clonedThumbnailImageUrl = sourcePosterImage.Replace(sourcePosterImage.Split('/')[1], identifier) + "_th" + Path.GetExtension(sourcePosterImage);

                ioHelper.cloneFileToPath(sourceModuleImage, cloneModuleImageUrl, false, false);
                ioHelper.cloneFileToPath(sourcePosterImage, cloneModulePosterUrl, false, false);
                ioHelper.cloneFileToPath(sourceMobilePosterImage, cloneModuleMobilePosterUrl, false, false);
                ioHelper.cloneFileToPath(sourceThumbnailImage, clonedThumbnailImageUrl, false, false);
            }
            return cloneModuleImageUrl;
        }

        public string getLeaderboardEventNameByType()
        {
            string eventName = string.Empty;
            switch (moduleType)
            {
                case (int)ModuleTypes.SELFPACED:
                    eventName = "selfPacedModuleCompletion";
                    break;
                case (int)ModuleTypes.MOOC:
                    eventName = "moocModuleCompletion";
                    break;
                case (int)ModuleTypes.CLASSROOM:
                    eventName = "classroomModuleCompletion";
                    break;
            }
            return eventName;
        }

        public int fetchLiveModuleDuration()
        {
            if (String.IsNullOrEmpty(metaInformation))
            {
                return 0;
            }

            var metaInfoObject = Json.Decode(metaInformation);
            return metaInfoObject.sessionDuration ?? 0;
        }

        public int fetchPresenterId()
        {
            if (String.IsNullOrEmpty(metaInformation))
            {
                return 0;
            }

            var metaInfoObject = Json.Decode(metaInformation);
            return metaInfoObject.sessionPresenterId ?? 0;
        }

        public List<int> fetchModeratorsIds()
        {
            if (String.IsNullOrEmpty(metaInformation))
            {
                return new List<int> { 0 };
            }

            var metaInfoObject = Json.Decode(metaInformation);
            var moderators = metaInfoObject.moderators;
            var moderatorIds = new List<int>();
            for (int i = 0; i < moderators.Length; i++)
            {
                moderatorIds.Add(moderators[i]);
            }
            return moderatorIds;
        }
    }

    [Serializable]
    public class SkillModule : SkillModuleRequest
    {
        public int authorUserId { get; set; }
        public string authorName { get; set; }
        public int estimatedTime { get; set; }
        public int activityCount { get; set; }
        public int state { get; set; }
        public DateTime? publishDate { get; set; }
        public DateTime? moduleDueDate { get; set; }
        public int moduleCompletionDays { get; set; }
        public bool autoPublish { get; set; }
        public bool isRepublishSave { get; set; }
        public List<ModuleActivity> activities { get; set; }
        public List<SkillModule> preRequisiteModules { get; set; }
        public int preRequisiteCount { get; set; }
        public List<SkillModule> moduleRemedials { get; set; }
        public int skillCourseId { get; set; }
        public string skillName { get; set; }
        public string imageUrl { get; set; }

        public int completedLearnersCount { get; set; }
        public int allLearnersCount { get; set; }
        public int programId { get; set; }
        public int programType { get; set; }
        public string programName { get; set; }
        public AppLevelRole userSkillRoleInfo { get; set; }
        public int preModuleCount { get; set; }
        public int postModuleCount { get; set; }
        public int materialCount { get; set; }
        public int moocPartnerId { get; set; } = 0;
        public string moocCourseProviderName { get; set; }
        public string enrollmentUrl { get; set; }
        public int numberOfLivePages { get; set; }
        public DateTime? liveSessionEndTime { get; set; }
        public ModuleBatch batchInfo { get; set; }
        public int skillLearnerCount { get; set; }
        public string recordingUrl { get; set; }
        public bool isAccessible { get; set; }
        public int evaluationId { get; set; }
        public decimal? moduleCost { get; set; }
        /// <summary>
        /// Current module version detail
        /// </summary>
        public VersionDetail versionDetail { get; set; }

        /// <summary>
        /// All available list of versions of module
        /// </summary>
        public List<VersionDetail> versionList { get; set; } = new List<VersionDetail>();

        public List<FileAttachment.FileAttachment> attachments { get; set; }

        public LeaderBoardOverrideRequest moduleLeaderboardPoints { get; set; }

        /// <summary>
        /// Gets or sets a boolean value indicating whether the user is enrolled in a skill.
        /// </summary>
        public bool isEnrolledInSkill { get; set; }
        public string moduleTypeImageUrl { get; set; }
        public List<SkillUserDetails> skillUserDetails { get; set; }

        public SkillModule()
        {
        }

        public SkillModule(Modules module)
        {
            this.moduleId = module.Module_ID;
            this.moduleType = module.Module_Type;
            this.estimatedTime = module.Module_Est_Time;
            this.state = module.Module_State;
            this.author = module.Module_Author;
            this.authorUserId = module.Users.User_Id;
            this.authorName = module.Users.Display_Name;
            this.lessonId = module.Module_LessonId;
            this.name = module.Module_Name;
            this.description = module.Module_Description;
            this.activityCount = module.Module_Activity_Count;
            this.metaInformation = module.Module_Metadata;
            this.publishDate = AppHelpers.getDateInUTCFormatForClient(module.Module_Publish_Date);
            this.moduleImageUrl = !String.IsNullOrEmpty(module.Module_Image_URL) ?
                AppHelpers.getIoHelper().getAbsoluteUrl(module.Module_Image_URL, false) : "";

            this.activities = new List<ModuleActivity>();
        }

        public static MoocCourseUrls getMoocModuleUrlForUser(string skilltronHostName, MinimalisticUser currUser, string moocCourseUrl, MoocPartners partnerId, string courseMetaData, string partnerMetaData, string partnerCourseId)
        {
            var userRefValue = HttpUtility.UrlEncode(currUser.getEncryptedUserRefString());
            var programLandingPage = HttpUtility.UrlEncode(moocCourseUrl);
            skilltronHostName = (skilltronHostName.EndsWith("/")) ? skilltronHostName : skilltronHostName + "/";
            if (partnerId == MoocPartners.ECORNELL)
            {
                programLandingPage = HttpUtility.UrlEncode(moocCourseUrl.Replace("<username>", currUser.UserName));
            }
            else if (partnerId == MoocPartners.SMARTMONEY)
            {
                string encryptionKey = "LEnqR1KjgxuyLw2teRF0u6mAErl9foZI";
                string iv = "DLEYgS1OQEOtsJhI";
                var request = new SmartMoneyRequest
                {
                    ginfo = AppHelpers.doAESCBCEncryption(currUser.Email, encryptionKey, iv),
                    name = AppHelpers.doAESCBCEncryption(currUser.UserName, encryptionKey, iv),
                    slug = partnerCourseId
                };
                try
                {
                    using (var webclient = new WebClient())
                    {
                        webclient.Headers.Add("Content-Type", "application/json");
                        var response = webclient.UploadString("https://smartmoney.angelone.in/api/single-sign-on-v1/",
                            JsonConvert.SerializeObject(request));
                        if (!string.IsNullOrEmpty(response))
                        {
                            var smResponse = JsonConvert.DeserializeObject<SmartMoneyResponse>(response);
                            return new MoocCourseUrls
                            {
                                redirectUrl = smResponse.redirect_url,
                                partnerRedirectUrl = smResponse.redirect_url
                            };
                        }
                    }
                }
                catch (Exception ex)
                {
                    return new MoocCourseUrls
                    {
                        redirectUrl = "",
                        partnerRedirectUrl = ""
                    };
                }
            }

            return new MoocCourseUrls
            {
                redirectUrl = $"{skilltronHostName}/handleauth.html?code={userRefValue}&redirectUrl={programLandingPage}",
                partnerRedirectUrl = HttpUtility.UrlDecode(programLandingPage)
            };
        }
    }
    public class SkillModuleEntities : SkillMasterDetailedModuleInfo
    {
        public List<UserDefinedFieldListItem> moduleUdfMappings { get; set; } = new List<UserDefinedFieldListItem>();
        public List<ModuleTag> moduleTagMappings { get; set; } = new List<ModuleTag>();
        public string prerequisiteToModulesList { get; set; }
        public string remedialToModulesList { get; set; }
        public string providerMeetingId { get; set; }
        [JsonIgnore]
        public string activitiesJson { get; set; }
        [JsonIgnore]
        public string moduleUdfMappingJson { get; set; }
        [JsonIgnore]
        public string moduleTagMappingsJson { get; set; }
    }
    public class LiveSessionCompletionDetails
    {
        public int moduleId { get; set; }
        public DateTime? livesessionEndTime { get; set; }
        public int liveparticipantCount { get; set; }
    }
    public class RecordedLiveModuleRequest
    {
        public int moduleId { get; set; }
        public List<int> learnerIds { get; set; }
    }

    public class SkillModuleUpdateRequest : SkillModule
    {
        public List<int> prerequisiteModuleIds { get; set; }
        public List<int> moduleRemedialIds { get; set; }
    }

    [Serializable]
    public class LearnerSkillModule : SkillModule
    {
        public LearnerSkillModule() : base()
        {
        }

        public LearnerSkillModule(Modules module) : base(module)
        {
        }

        public DateTime? completionDueDate { get; set; }
        public int completedActivitiesCount { get; set; }
        public DateTime? completedOn { get; set; }
        public DateTime? startedOn { get; set; }
        public bool isComplete { get; set; }
        public int peersCount { get; set; }
        public int peersAheadCount { get; set; }
        public bool isInWaitlist { get; set; }
        public bool canViewReplay { get; set; }
        public int enrollmentType { get; set; }
        public double completionPercentage { get; set; }
        public bool isRetired { get; set; } = false;
        public DateTime? removedOn { get; set; }
    }

    [Serializable]
    public class LearnerSkillModuleWithActivities : LearnerSkillModule
    {
        public List<LearnerModuleActivity> activities;
        public string audienceMeta { get; set; }
        public string participationLog { get; set; }
        public ModuleCompletionPoints moduleCompletionPoints { get; set; }
        public List<LearnerDetailedModuleInfo> preReadModules { get; set; }
        public bool isMappedUnderJourney { get; set; }
        public List<SkillUserDetails> skillUserDetails { get; set; }
        public LearnerSkillModuleWithActivities() : base()
        {
            activities = new List<LearnerModuleActivity>();
        }

        public int activityIdToTrigger { get; set; }
        /// <summary>
        /// Module rating given by the learner
        /// </summary>
        public int? moduleRating { get; set; }
    }

    public class LiveModuleLearnerDetails
    {
        public List<int> removedUsers { get; set; }
        public List<int> newUsers { get; set; }
        public List<int> existingUsers { get; set; }
    }

    [Serializable]
    public class LiveModuleLearners
    {
        public int skillId { get; set; }
        public int moduleId { get; set; }
        public string audienceMeta { get; set; }
        public List<int> learnerIds { get; set; }
        public int moduleEnrollmentType { get; set; }
        public string dbPointer { get; set; }
    }
    public class LiveModuleJoiningResponse
    {
        public string liveClassUrl { get; set; }
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public int activitiesCount { get; set; }
    }

    public class LiveModuleJoiningDetail
    {
        public int? sessionId { get; set; }
        public string programName { get; set; }
        public string skillName { get; set; }
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public string liveModuleUrl { get; set; }
        public string instructorName { get; set; }
        public string liveModuleMeta { get; set; }
        public bool disallowPresenterFromModerating { get; set; }
    }


    [Serializable]
    public class AdministratorSkillModule : SkillModule
    {
        public AdministratorSkillModule() : base()
        {
        }

        public AdministratorSkillModule(Modules module) : base(module)
        {
        }

        public SkillInfo skillDetails { get; set; }
    }

    public class ClassroomModuleEnrolment
    {
        public int enrolmentType { get; set; }
        public DateTime enrolledOn { get; set; }
        public int enrolmentStatus { get; set; }
    }




    public class BatchLocation
    {
        public string locationName { get; set; }
        public decimal lat { get; set; }
        public decimal lng { get; set; }
    }

    public class ClassRoomAudienceDetail : UserWithMetaData
    {
        public int moduleId { get; set; }
        public int batchId { get; set; }
        public int participantId { get; set; }
        public string participantName { get; set; }
        public string userFirstName { get; set; }
        public string userLastName { get; set; }
        public string userName { get; set; }
        public string userProfileImage { get; set; }
        public string emailId { get; set; }
        public string metaInfo { get; set; }
        public DateTime enrolledDate { get; set; }
        public string participationLog { get; set; }
        public string division { get; set; }
        public string grade { get; set; }
        public string location { get; set; }
        public bool isSurveyTaken { get; set; }
        public int currentBatchId { get; set; }
    }

    public class ApprovalRequestPending
    {
        public int batchId { get; set; }
        public bool isApprovalPending { get; set; } = false;
    }

    public class GetClassRoomParticipantRequest : UserSearchRequest
    {
        public int batchId { get; set; }
        public int participantMode { get; set; }
        public bool isInviteSection { get; set; }
        public bool isInstructorList { get; set; }
        public int timezoneOffsetInMins { get; set; }
    }

    public class ClassroomParticipantDetail : ClassRoomAudienceDetail
    {
        public List<OrganizationMetaFieldBase> userFields { get; set; }
    }

    public class ClassroomNotificationDTO
    {
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public string skillName { get; set; }
        public List<int> usersToNotify { get; set; }
        public int totalLearnerCount { get; set; }
        public List<string> attachments { get; set; }
        public ClassroomPublishedInSkill publishNotificationData { get; set; }
        public ClassroomNominationBatchNotification classroomNominationBatchNotification { get; set; }
    }

    public class ModuleNotifyRequest
    {
        public int notifyType { get; set; }
        public List<int> usersToNotify { get; set; }
        public int moduleId { get; set; }
        public int batchId { get; set; }
        public int skillId { get; set; }
        public bool isNominationBatch { get; set; }
        public bool isReInvite { get; set; } = false;
    }

    public class ParticipantLog
    {
        public Nullable<int> attendance { get; set; }
        public string comments { get; set; }
        public List<ParticipantSessionLog> sessionParticipationLog { get; set; } = new List<ParticipantSessionLog>();
        public bool isByQrCode { get; set; }
        public DateTime? scannedOn { get; set; }

        public bool isLearnerPresentInSessions(List<ParticipantSessionLog> participantSessionLogs, bool isSessionAttendancesAreImport)
        {
            var isUserMarkedAsPresent = false;
            if (participantSessionLogs.Any())
            {
                var presentSessionCount = 0;
                participantSessionLogs.ForEach(sessionLog =>
                {
                    if (sessionLog.attendance == (int)Attendance.PRESENT)
                    {
                        presentSessionCount++;
                    }
                });
                if (isSessionAttendancesAreImport)
                {
                    isUserMarkedAsPresent = presentSessionCount == participantSessionLogs.Count;
                }
                else
                {
                    isUserMarkedAsPresent = presentSessionCount > 0;
                }
            }
            return isUserMarkedAsPresent;
        }
    }

    public class ParticipantSessionLog : ParticipantLog
    {
        public int sessionId { get; set; }
        public string joinUrl { get; set; }
    }

    public class ParticipantLogRequest : ParticipantLog
    {
        public string userName { get; set; }
        public int batchId { get; set; }
    }

    public class TotalParticipantLogRequest
    {
        public List<ParticipantLogRequest> participantLogRequest { get; set; }
        public int InvaidUsersCount { get; set; }
        public int ValidUsersCount { get; set; }
        public int TotalRecordImported { get; set; }
        public int TotalLearnersInSession { get; set; }
        public string InvalidUsersExcelLink { get; set; }
    }

    public class ClassRoomParticipationLog : ParticipantLogRequest
    {
        public List<ParticipantLogRequest> additionalParticipationLogs { get; set; } = new List<ParticipantLogRequest>();

        public bool isUserPresentInAnyBatch(int batchId)
        {
            var isUserMarkedAsPresent = false;
            if (sessionParticipationLog.Any())
            {
                sessionParticipationLog.ForEach(sessionLog =>
                {
                    if (sessionLog.attendance == 0)
                    {
                        isUserMarkedAsPresent = true;
                    }
                });
            }
            else if (attendance == 0)
            {
                isUserMarkedAsPresent = true;
            }
            if (additionalParticipationLogs.Any(a => (batchId == 0 || a.batchId == batchId)))
            {
                additionalParticipationLogs.Where(a => (batchId == 0 || a.batchId == batchId)).ToList().ForEach(additionalLog =>
                {
                    if (additionalLog.sessionParticipationLog.Any())
                    {
                        additionalLog.sessionParticipationLog.ForEach(sessionLog =>
                        {
                            if (sessionLog.attendance == 0)
                            {
                                isUserMarkedAsPresent = true;
                            }
                        });
                    }
                    else if (additionalLog.attendance == 0)
                    {
                        isUserMarkedAsPresent = true;
                    }
                });
            }
            return isUserMarkedAsPresent;
        }



        public void swapParticipantsLog(ParticipantLogRequest newPrimaryLog)
        {
            ParticipantLogRequest oldParticipationLog = new ParticipantLogRequest();
            oldParticipationLog.batchId = batchId;
            oldParticipationLog.attendance = attendance;
            oldParticipationLog.comments = comments;
            oldParticipationLog.sessionParticipationLog = sessionParticipationLog;
            oldParticipationLog.userName = userName;
            oldParticipationLog.isByQrCode = isByQrCode;
            oldParticipationLog.scannedOn = scannedOn;

            batchId = newPrimaryLog.batchId;
            attendance = newPrimaryLog.attendance;
            comments = newPrimaryLog.comments;
            sessionParticipationLog = newPrimaryLog.sessionParticipationLog;
            userName = newPrimaryLog.userName;
            isByQrCode = false;
            scannedOn = null;


            additionalParticipationLogs.Add(oldParticipationLog);
        }

        public void removeUserBatchParticipationLog()
        {
            ParticipantLogRequest latestParticipationLog = new ParticipantLogRequest();
            latestParticipationLog = additionalParticipationLogs[additionalParticipationLogs.Count() - 1];
            additionalParticipationLogs = additionalParticipationLogs.Where((b, id) => id != (additionalParticipationLogs.Count() - 1)).ToList();

            batchId = latestParticipationLog.batchId;
            attendance = latestParticipationLog.attendance;
            comments = latestParticipationLog.comments;
            sessionParticipationLog = latestParticipationLog.sessionParticipationLog;
            userName = latestParticipationLog.userName;
        }
    }

    public class AudienceMetaInfo
    {
        public int enrollmentType { get; set; }
        public int participantMode { get; set; }
        public string webhookResponse { get; set; }
        public int batchId { get; set; }
        public string viewSource { get; set; }
        public bool isParticipantConfirmed()
        {
            return this.participantMode == (int)AudienceEnrollmentMode.CONFIRMED;
        }
    }

    public class ClassroomAudienceMeta : AudienceMetaInfo
    {
        public List<AudienceMetaInfo> additionalBatches { get; set; } = new List<AudienceMetaInfo>();

        public bool hasUserAnsweredPrimaryBatchSurvey()
        {
            return !string.IsNullOrEmpty(webhookResponse);
        }
        public bool hasUserAnsweredAnyAdditionalBatchSurvey()
        {
            return additionalBatches.Where(a => (batchId == 0 || a.batchId == batchId)
                            && !string.IsNullOrEmpty(a.webhookResponse)).Any();
        }

        public void changePrimaryBatchForUser(AudienceMetaInfo newPrimaryBatchInfo)
        {
            AudienceMetaInfo oldBatch = new AudienceMetaInfo();
            oldBatch.batchId = batchId;
            oldBatch.enrollmentType = enrollmentType;
            oldBatch.participantMode = participantMode;
            oldBatch.webhookResponse = webhookResponse;
            additionalBatches.Add(oldBatch);

            batchId = newPrimaryBatchInfo.batchId;
            enrollmentType = newPrimaryBatchInfo.enrollmentType;
            participantMode = newPrimaryBatchInfo.participantMode;
            webhookResponse = newPrimaryBatchInfo.webhookResponse;
        }

        public void removeUserFromBatch()
        {
            AudienceMetaInfo latestBatch = new AudienceMetaInfo();
            latestBatch = additionalBatches[additionalBatches.Count() - 1];
            additionalBatches = additionalBatches.Where((a, idx) => idx != (additionalBatches.Count() - 1)).ToList();

            batchId = latestBatch.batchId;
            enrollmentType = latestBatch.enrollmentType;
            participantMode = latestBatch.participantMode;
            webhookResponse = latestBatch.webhookResponse;
        }
    }

    public class ILTRequest
    {
        public int requestType { get; set; }
        public int batchId { get; set; }
        public int userId { get; set; }
        public string dbPointer { get; set; }
        public int rejectBy { get; set; }
    }

    public class ClassroomCloneRequest
    {
        public int fromSkillId { get; set; }
        public int toSkillId { get; set; }
        public int moduleId { get; set; }
        public bool audienceToBeCloned { get; set; }
    }


    public class ModuleActivityCompletion : ClassRoomAudienceDetail
    {
        public int totalCount { get; set; }
        public bool isCompleted { get; set; }
        public int mappingType { get; set; }
        public int completedCount { get; set; }
        public int preModuleCompletionCount { get; set; }
        public int postModuleCompletionCount { get; set; }
        public int materialCompletionCount { get; set; }
        public int buzzPostId { get; set; } = 0;
        public List<OrganizationMetaFieldBase> userFields { get; set; }
    }

    public class ClassRoomModuleAudience
    {
        public int moduleId { get; set; }
        public int batchId { get; set; }
        public int sessionId { get; set; }
        public int attendanceToMarkForAllLearners { get; set; } = -1;
        public int syncStatus { get; set; }
        public List<ClassRoomAudienceDetail> classRoomAudiences { get; set; } = new List<ClassRoomAudienceDetail>();

        public bool isUnmarkedUserCountCheck { get; set; }

        public bool toMarkUnmarkedUsersAsAbsent { get; set; }
    }

    public class ClassRoomModuleAudienceWebhookRequest : ClassRoomModuleAudience
    {
        public string dbPointer { get; set; }
        public int userId { get; set; }
    }

    public class ModuleAudience
    {
        public int moduleId { get; set; }
        public int userId { get; set; }
        public string email { get; set; }
        public string userFullName { get; set; }
        public DateTime completionDueDate { get; set; }
        public DateTime publishedDate { get; set; }
        public bool isCompleted { get; set; }
        public DateTime? completedOn { get; set; }
        public DateTime? startedOn { get; set; }
        public string audienceMeta { get; set; }
        public int enrollmentType { get; set; }
        public string participationLog { get; set; }
        public double completionPercentage { get; set; }
        public DateTime? updatedOn { get; set; }
        public string userName { get; set; }
        /// <summary>
        /// Preferred language of the user, which will be used to pick the email template
        /// </summary>
        public string preferredLanguage { get; set; }
    }

    /// <summary>
    /// Module Audience details with module metadata
    /// </summary>
    public class ModuleAudienceWithMetaTnfo : ModuleAudience
    {
        /// <summary>
        /// Module metadata
        /// </summary>
        public string moduleMeta { get; set; }

        /// <summary>
        /// Id of the skill
        /// </summary>
        public int skillId { get; set; }
    }

    public class ClassroomModuleAudience : ModuleAudience
    {
        public string moduleName { get; set; }
        public string batchName { get; set; }
        public int batchId { get; set; }
        public int batchStatus { get; set; }
        public int moduleType { get; set; }
        public string surveyId { get; set; }
    }

    public class ClassroomEmailNotifications
    {
        public int userId { get; set; }
        public string emailId { get; set; }
        public string trainerFirstName { get; set; }
        public string trainerLastName { get; set; }
        public string learnerFirstName { get; set; }
        public string learnerLastName { get; set; }
        public string classroomModuleName { get; set; }
        public string skillName { get; set; }
        public string fromStatus { get; set; }
        public string toStatus { get; set; }
        public string status { get; set; }
        public string venue { get; set; }
        public string locationName { get; set; }
        public decimal lat { get; set; }
        public decimal lng { get; set; }
        public string locationUrl { get; set; }
        public string moduleDescription { get; set; }
        public string batchName { get; set; }
        public string startDateAndTime { get; set; }
        public string endDateAndTime { get; set; }
        public DateTime? batchStartDate { get; set; }
        public DateTime? batchEndDate { get; set; }
        public string classroomModuleUrl { get; set; }
        public string instructors { get; set; }
        public string moduleTypeName { get; set; }
        public string registrationClosingDate { get; set; }
        /// <summary>
        /// To convert the date into user preferred language
        /// </summary>
        public DateTime? registrationClosingDateTime { get; set; }
        public string moduleUrl { get; set; }
        public string moduleImageUrl { get; set; }
        public string skillImageUrl { get; set; }
        public List<LearnerLiveSessionInvitationData> invitations { get; set; } = new List<LearnerLiveSessionInvitationData>();
        public List<string> attachments { get; set; }
        public List<ILTBatchSessionRecord> iltBatchsessions { get; set; }
        public string invitationString { get; set; }
        public List<LearnerPublishedModuleData> preReadModules { get; set; }

        public string skillTerminology { get; set; }
        public string moduleTerminology { get; set; }
        public string modulesTerminology { get; set; }
        public string clientTimeZone { get; set; }
        public List<ActivityEntityDTO> activities { get; set; }
        public string joinLink { get; set; }

        /// <summary>
        /// Preferred language of the user, which will be used to pick the email template
        /// </summary>
        public string preferredLanguage { get; set; }

        /// <summary>
        /// Gets or sets the username of the person who added a user to the module.
        /// </summary>
        public string addedBy { get; set; }

        /// <summary>
        /// Module ID
        /// </summary>
        public int moduleId { get; set; }

        /// <summary>
        /// Batch Id
        /// </summary>
        public int batchId { get; set; }

        /// <summary>
        /// Represents batch contains more than 1 participant
        /// </summary>
        public bool isMultiAttendee { get; set; } = false;

    }

    public class ClassRoomDeletionNotifications
    {
        public List<ClassroomEmailNotifications> instructorNotifications { get; set; }
        public List<ClassroomEmailNotifications> participantNotifications { get; set; }
    }

    public class ILTBatchSessionRecord
    {
        public int sessionId { get; set; }
        public string sessionName { get; set; }
        public string sessionStartDate { get; set; }
        public string sessionEndDate { get; set; }
        public string additionalNote { get; set; }
        public string sessionJoinLink { get; set; }

        public static ILTBatchSessionRecord FromBatchSession(Batch_Sessions session, string timeZoneKey)
        {
            return new ILTBatchSessionRecord
            {
                sessionId = session.Id,
                sessionName = session.Session_Name,
                sessionStartDate = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind((DateTime)session.Session_Start_Date, DateTimeKind.Utc), timeZoneKey).ToString(),
                sessionEndDate = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind((DateTime)session.Session_End_Date, DateTimeKind.Utc), timeZoneKey).ToString()
            };
        }
    }

    public class ClassRoomDeletionNotificationUserIds
    {
        public List<int> participantIdsToBeNotified { get; set; } = new List<int>();
        public List<int> instructorIdsToBeNotified { get; set; } = new List<int>();
    }

    public class ModuleSearchResult : SkillModuleInfo
    {
        public int moduleType { get; set; }
        public string moduleTypeImageUrl { get; set; }
        public string moocCourseProviderName { get; set; }
        public int skillId { get; set; }
        public string enrollmentUrl { get; set; }
        public bool isEnrolledAlready { get; set; } = false;
        public bool isEnrolledInSkill { get; set; } = false;
        public int? lessonId { get; set; }
        public string metaInformation { get; set; }
        public string programName { set; get; }
        public string skillName { set; get; }
        public int moocPartnerId { get; set; } = 0;
        public int skillCompetencyLevel { get; set; } = 0;
        public bool allowSelfEnrollment { get; set; }
        public bool isStrictlyEnforced { get; set; }

        public List<CompetencyLevel> allCompetencyLevels { get; set; } = new List<CompetencyLevel>(); // TO BE MOVED OUTSIDE THIS CLASS

        public string moduleImageUrl { set; get; }
    }

    public class ExplorableModulesCollection
    {
        public List<ModuleSearchingResult> recommendedModules { get; set; } = new List<ModuleSearchingResult>();
        public List<ModuleSearchResult> peerModules { get; set; } = new List<ModuleSearchResult>();
        public List<ModuleSearchResult> otherTrendingModules { get; set; } = new List<ModuleSearchResult>();
        public ArtifactSearchResult recommendedArtifactResult { get; set; }
    }

    public class LiveModuleParticipantsMinimalInfo
    {
        public int moduleId { get; set; }
        public List<string> userNames { get; set; }
        public int guestUsersCount { get; set; }
    }

    public class BasicModuleInfo
    {
        public int moduleId { get; set; }
        public string name { get; set; }
        public string description { get; set; } = "";
        public int skillId { get; set; }
        public string skillName { get; set; }
        public List<AssociatedSkillInfo> allSkills { get; set; } = new List<AssociatedSkillInfo>();
        public int programId { get; set; }
        public string programName { get; set; }
        public int topicId { get; set; }
        public string topicName { get; set; }
        public int moduleType { get; set; }
        public int? lessonId { get; set; }
        public int author { get; set; }
        public int authorUserId { get; set; }
        public string authorName { get; set; }
        public string authorProfileImage { get; set; }
        public string metaInformation { get; set; }
        public DateTime? publishDate { get; set; }
        public DateTime? moduleDueDate { get; set; }
        public DateTime? updatedOn { get; set; }
        public bool isRetired { get; set; } = false;
        public DateTime? retiredOn { get; set; }
        public DateTime? removedOn { get; set; }
        public bool autoPublish { get; set; }
        public string moduleImageUrl { get; set; }
        public int estimatedTime { get; set; }
        public int activityCount { get; set; }
        public int state { get; set; }
        public bool allowSelfEnrollment { get; set; }
        public bool isStrictlyEnforced { get; set; }
        public int targetCompetencyLevel { get; set; } = 0;
        public int moocPartnerId { get; set; } = 0;
        public string moduleTypeImageUrl { get; set; }
        public string moocCourseProviderName { get; set; }
        public string providerMeta { get; set; }
        public string enrollmentUrl { get; set; }
        public string partnerRedirectUrl { get; set; }
        public int allLearnersCount { get; set; }
        public int enrollmentType { get; set; }
        public ModuleBatch batchInfo { get; set; }
        public string audienceMeta { get; set; }
        public DiscoverabilitySettings discoverabilityData { get; set; } = new DiscoverabilitySettings();
        public LiveClassConfig liveClassConfig { get; set; }
        public List<ModuleActivity> activities;
        public List<BasicModuleInfo> preRequisiteModules { get; set; }
        public List<BasicModuleInfo> remedialModules { get; set; }
        public int completedLearnersCount { get; set; }
        public string participationLog { get; set; }

        public DateTime? liveSessionEndTime { get; set; }
        // New props to check due date enforcement
        public bool isAccessible { get; set; }

        public bool isHostedModule { get; set; }

        public int guestUsersCount { get; set; }
        public int confirmedUsersCount { get; set; }
        public int waitlistedUsersCount { get; set; }
        public int nominatedUsersCount { get; set; }
        public int moduleCompletionDays { get; set; }

        // Learner Wallet
        public decimal? modulePrice { get; set; }
        public decimal? rewardPoint { get; set; }
        public decimal? moduleCost { get; set; }


        #region verioning
        /// <summary>
        /// Version number
        /// </summary>
        public int? versionNumber { get; set; }
        /// <summary>
        /// Version Name
        /// </summary>
        public string versionName { get; set; }
        /// <summary>
        /// Parent module Id
        /// </summary>
        public int? parentModuleId { get; set; }
        #endregion
       
        public LeaderBoardOverrideRequest moduleLeaderboardPoints { get; set; }

        public BasicModuleInfo()
        {
            activities = new List<ModuleActivity>();
            preRequisiteModules = new List<BasicModuleInfo>();
        }


        public BasicModuleInfo(Modules module)
        {
            this.moduleId = module.Module_ID;
            this.moduleType = module.Module_Type;
            this.estimatedTime = module.Module_Est_Time;
            this.state = module.Module_State;
            this.author = module.Module_Author;
            this.author = module.Users.User_Id;
            this.authorName = module.Users.Display_Name;
            this.lessonId = module.Module_LessonId;
            this.name = module.Module_Name;
            this.description = module.Module_Description;
            this.activityCount = module.Module_Activity_Count;
            this.metaInformation = module.Module_Metadata;
            this.publishDate = AppHelpers.getDateInUTCFormatForClient(module.Module_Publish_Date);
            this.moduleImageUrl = !String.IsNullOrEmpty(module.Module_Image_URL) ?
                AppHelpers.getIoHelper().getAbsoluteUrl(module.Module_Image_URL, false) : "";

            this.activities = new List<ModuleActivity>();
            this.moduleCost = module.Module_Cost;
        }

        public static string getMoocModuleUrlForUser(string skilltronHostName, MinimalisticUser user, string moocCourseUrl, MoocPartners partnerId, string courseMetaData)
        {
            var userRefValue = HttpUtility.UrlEncode(user.getEncryptedUserRefString());
            var programLandingPage = HttpUtility.UrlEncode(moocCourseUrl);
            skilltronHostName = (skilltronHostName.EndsWith("/")) ? skilltronHostName : skilltronHostName + "/";
            /* //remote this later. Did only for testing in my machine - Prasanna
             skilltronHostName = "http://prasanna.learntron.net/skilltron/";*/
            if (partnerId == MoocPartners.ROSETTA_STONE)
            {
                RosettaStoneMetaData rosettaCourseMetaData =
                    JsonConvert.DeserializeObject<RosettaStoneMetaData>(courseMetaData);
                var datatoEncrypt = new RosettaSSODetail
                {
                    userName = user.UserName,
                    lang = rosettaCourseMetaData.lang,
                    email = user.Email,
                    firstName = user.FirstName,
                    lastName = user.LastName
                };
                return $"{skilltronHostName}Rosetta.html?q={AppHelpers.EncodeTo64(JsonConvert.SerializeObject(datatoEncrypt))}";
            }
            return $"{skilltronHostName}#!/auth/{userRefValue}/{programLandingPage}/0";
        }
    }
    /// <summary>
    /// Model for the Skills associated with a module
    /// </summary>
    public class AssociatedSkillInfo
    {
        /// <summary>
        /// Holds the id of the skill
        /// </summary>
        public int SkillId { get; set; }
        /// <summary>
        /// Holds the name of the skill
        /// </summary>
        public string SkillName { get; set; }
    }
    /// <summary>
    /// Skill module info dto for dapper query conversion
    /// </summary>
    public class SkillModuleInfoDto : ModuleSearchingResult
    {
        /// <summary>
        /// Search keywords string values
        /// </summary>
        public string searchKeywords { get; set; }
    }
    public class ModuleSearchingResult : BasicModuleInfo, ISearchScorable
    {
        public bool isEnrolledAlready { get; set; } = false;
        public bool isComplete { get; set; }
        public bool isEnrolledInSkill { get; set; } = false;
        public bool isInWaitlist { get; set; }
        public List<CompetencyLevel> allCompetencyLevels { get; set; } = new List<CompetencyLevel>();
        public float searchScore { get; set; } = 0; //Set from Azure Search
        public int searchPriority { get; set; } = 0; //Set from Azure Search
        public List<ModuleBatch> classRoomBatches { get; set; }
        public decimal rating { get; set; } = -1;
        public Dictionary<string, string> highlights { get; set; }
        public string matchedActivityName { get; set; }
        public int preRequisiteCount { get; set; }
        public List<ActivityInfo> matchedActivities { get; set; }
        public DateTime? startedOn { get; set; }
        public DateTime? completedOn { get; set; }
        public double completionPercentage { get; set; }
        public DateTime? completionDueDate { get; set; }
        public bool isMappedUnderJourney { get; set; }
        public int enrolledUsers { get; set; }
        public int programType { get; set; }
        public List<SkillUserDetails> skillUserDetails { get; set; }
        public ModuleSearchingResult() : base()
        {

        }
    }

    public enum ProgramType
    {
        ContentFolder = 1,
        Skill = 2
    }

    public class ModuleSearchAndFacetResult
    {
        public List<ModuleSearchingResult> results { get; set; }
        public List<FilterFacet> facets { get; set; }
        public int totalRecordsCount { get; set; }

    }

    public class LearnerPendingModuleInfo : BasicModuleInfo
    {
        public DateTime? completionDueDate { get; set; }
        public DateTime? startedOn { get; set; }
        public bool isMandatory { get; set; } = false;
        public double completedActivitiesCount { get; set; }
        public bool isComplete { get; set; }
        public bool isInWaitlist { get; set; }
        public bool isRecordingAvailable { get; set; }
        public double completionPercentage { get; set; }
        public bool isEnrolledAlready { get; set; }
        public bool isMappedUnderJourney { get; set; }
        public LearnerPendingModuleInfo() : base()
        {

        }

        public LearnerPendingModuleInfo(Modules module) : base(module)
        {

        }
    }

    public class AudienceParticipationLog
    {
        public int attendance { get; set; }
        public string comments { get; set; }
    }

    public class LearnerDetailedModuleInfo : LearnerPendingModuleInfo
    {
        public DateTime? completedOn { get; set; }
        public int peersCount { get; set; }
        public int peersAheadCount { get; set; }
        public bool canViewReplay { get; set; }


        public int activityIdToTrigger { get; set; }
        public bool? isRetired { get; set; }
        public DateTime? removedOn { get; set; }

        public LearnerDetailedModuleInfo() : base()
        {

        }

        public LearnerDetailedModuleInfo(Modules module) : base(module)
        {

        }
        public bool isMappedUnderJourney { get; set; }

    }

    public class SkillMasterDetailedModuleInfo : BasicModuleInfo
    {
        public List<ModuleBatch> moduleBatches { get; set; }
        public Boolean isComplete { get; set; }
        public List<string> prerequisiteToModules { get; set; }
        public List<string> remedialToModules { get; set; }
    }

    public class ModuleAttachmentRequest
    {
        public int moduleId { get; set; }
        public List<FileResponseDetail> fileDetails { get; set; }
    }
    public class FileResponseDetail
    {
        public string url { get; set; }
        public string fileExtension { get; set; }
        public string fileName { get; set; }
        public long fileSize { get; set; }
    }
    public class ModuleSearchRequest : SafeHttpStringParameterWrapper
    {
        public int skillId { get; set; }
        public int pageSize { get; set; }
        public int skipCount { get; set; }
        public Boolean isJourneyMode { get; set; } = false;
        public List<FilterFacet> filters { get; set; }
        public List<FilterFacet> defaultFilters { get; set; }
        public bool isTrainerSearch { get; set; } = false;
        public List<int> moduleIdsToExclude { get; set; } = new List<int>();
        public string sortType { get; set; }
        public bool isActivitySearch { get; set; } = false;
        public bool toExcludeEnrolledModules { get; set; } = false;
        public bool toIncludeNonPublishedModules { get; set; } = false;
        public bool toIncludeProficiecyLevelFilter { get; set; } = false;
        public bool capSkillFacetOptions { get; set; } = true;
        public bool includeClassRoomBatchDetails { get; set; } = true;
    }

    public class ModulesDetailWithSkillAndProgram
    {
        public SkillInfo skillDetail { get; set; }
        public List<SkillMasterDetailedModuleInfo> modules { get; set; }
    }

    public class MoocPartner
    {
        public int partnerId { get; set; }
        public string partnerName { get; set; }
        public string partnerMeta { get; set; }

    }

    public class MoocDetails : MoocPartner
    {
        public int moocCourceId { get; set; }
        public string courseUrl { get; set; }
        public string courseMetaData { get; set; }
        public string coursePosterImage { get; set; }
        public string partnerCourseId { get; set; }
    }

    /// <summary>
    ///     <para>Class with common property of Mooc Partner Meta Data</para>
    /// </summary>
    public class MoocPartnerMeta
    {
        public string entityId { get; set; }
        public string imageUrl { get; set; }
        public bool isGoOneModule { get; set; }
        public string teamsEntityUrl { get; set; }
        public string teamsAppId { get; set; }
        public string teamsEntityId { get; set; }
        /// <value>Property <c>considerAsMoocModule</c> denotes this provider is a MOOC module provider or not</value>
        public bool considerAsMoocModule { get; set; } = false;
    }

    public class LiveProviderConfig : MoocPartnerMeta
    {
        public string apiKey { get; set; } = "";
        public string apiSecret { get; set; } = "";
        public string clientId { get; set; }
        public string redirectUri { get; set; }
        public string tenantId { get; set; }
        public bool autoRecord { get; set; }
        public bool isBasicGmeet { get; set; } = false;
    }

    public class LearningPartnerInfo : MoocPartner
    {
        public string partnerCaption { get; set; }
        public string partnerDescription { get; set; }
        public string partnerKeyword { get; set; }
        public string imageUrl { get; set; }
        public string partnerPosterImage { get; set; }
        public int displayOrder { get; set; } = 0;
        public int moduleCount { get; set; }
        public string searchFilter { get; set; }

    }

    public class ModuleRecommendations
    {
        public List<ModuleSearchingResult> similar { get; set; }
        public List<ModuleSearchingResult> sameTrack { get; set; }
        public List<ModuleSearchingResult> interesting { get; set; }
    }

    public class ModuleChangeRequest
    {
        public int moduleId { get; set; }
        public int moduleType { get; set; }
        public List<int> userIds { get; set; }
        public DateTime modifiedDueDate { get; set; }
    }

    public class ModuleCompletionRequest : ModuleChangeRequest
    {
        public int skillId { get; set; }
        public DateTime? completionDate { get; set; }
        public string userIdsList { get; set; }
    }

    public class ModulePrerequisites
    {
        public int? PrerequesiteModuleId { get; set; }
        public int? ModuleId { get; set; }
        public string name { get; set; }
        public bool isComplete { get; set; }

        /// <summary>
        /// Parent module Id of the prerequisite module
        /// </summary>
        public int? PrerequesiteParentModuleId {  get; set; }
    }

    public class UnCompletedLearner
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string email { get; set; }
        public string mobileNumber { get; set; }
        public string moduleName { get; set; }
        public string skillName { get; set; }
        public DateTime completionDueDate { get; set; }
        public int programId { get; set; }
        public string moduleImageUrl { get; set; }
        public string skillImageUrl { get; set; }
        public int moduleId { get; set; }
        /// <summary>
        /// Language preference by the user
        /// </summary>
        public string userPreferredLanguage { get; set; }
        public double completionPercentage { get; set; }
        public string moduleMetadata { get; set; }
        public int versionNumber { get; set; }
    }

    public class UserModuleEnrolment
    {
        public int moduleId { get; set; }
        public int? lessonId { get; set; }
        public bool isEnrolled { get; set; }
        public int moduleType { get; set; }
        public string moduleUrl { get; set; }
        public string partnerRedirectUrl { get; set; }
        public string moduleImageUrl { get; set; }
    }

    public class TodoModuleSet
    {
        public int moduleId { get; set; }
        public int moduleType { get; set; }
        public int modulePriority { get; set; }
        public DateTime? dueDate { get; set; }
        public DateTime? lastAccessedOn { get; set; }
        public DateTime? enrolledOn { get; set; }
        public string moduleAudienceJSON { get; set; }
        public string moduleJSON { get; set; }
        public string modulePrerequisitesJSON { get; set; }
        public string activitiesJSON { get; set; }
        public string moduleSkillJSON { get; set; }

        /// <summary>
        /// Parent Id of a module
        /// </summary>
        public int parentModuleId { get; set; }
    }

    public class TodoModuleResultSet
    {
        public ModuleAudience moduleAudience { get; set; }
        public LearnerSkillModule module { get; set; }
        public List<ModulePrerequisites> modulePrerequisites { get; set; }
        public List<ModuleActivity> activities { get; set; }
        public SkillInfo moduleSkill { get; set; }
    }

    public class BatchUserDetail
    {
        public int moduleId { get; set; }
        public DateTime enrolledOn { get; set; }
        public string audienceMeta { get; set; }
        public string participationLog { get; set; }
        public Users user { get; set; }
    }

    public class ClassroomModulesWithBatchStatus
    {
        public int moduleId { get; set; }
        public bool hasPublishedBatch { get; set; }
    }

    public class SortableBatchParticipants
    {
        public BatchUserDetail userDetails { get; set; }
        public string sortByField { get; set; }
    }

    public class SkillUserWithRole
    {
        public string userRoleName { get; set; }
        public int userId { get; set; }
        public int userContext { get; set; }
    }

    public class skillUserUnmapParam
    {
        public int skillId { get; set; }
        public List<SkillUserWithRole> users { get; set; } = new List<SkillUserWithRole>();

    }

    public class SelfChangeBatchRequest
    {
        public int moduleId { get; set; }
        public int batchId { get; set; }
        public int currentBatchId { get; set; }
    }
    public enum TargetAudienceOptions
    {
        SELF_ONLY = 1,
        PUSH_ONLY = 2,
        BOTH = 3
    };

    public class LearnerRecommendations
    {
        public string learnerFirstName { get; set; }
        public string learnerLastName { get; set; }
        public List<RecommendationModule> modules { get; set; }
        public List<RecommendationModule> moreModules { get; set; }
        public string recommendationViewUrl { get; set; }
        public string emailTrackingPixelUrl { get; set; }
        public string headerLabel { get; set; }
        public string headerTag { get; set; }
        public string headerTagAuthor { get; set; }
        public string subHeaderLabel { get; set; }
        public string headerImageUrl { get; set; }
    }

    public class RecommendationCategories
    {
        public int id { get; set; } = 0;
        public string value { get; set; }
        public string headerLbl { get; set; }
        public string subHeaderLbl { get; set; }
        public Dictionary<string, string> locale { get; set; }
    }

    public class RecommendationModule
    {
        public string name { get; set; }
        public string provider { get; set; }
        public string thumbnailUrl { get; set; }
        public string sharableUrl { get; set; }
        public string skill { get; set; }
        public int enrolledCount { get; set; } = 0;
        public string description { get; set; }
    }

    public class CloneModuleResponse
    {
        public int newModuleId { get; set; }
        public bool assignmentEvaluatorsPresentInModule { get; set; }
    }

    public class ResetModule
    {
        public int moduleId { get; set; }
        public int authorUserId { get; set; }
        public int skillId { get; set; }
        public string surveyId { get; set; }
    }
    public class ModuleCompletionPoints
    {
        public decimal modulePoints { get; set; }
        public decimal earlyCompletionPoints { get; set; }
        public decimal assessmentPoints { get; set; }
    }
    public class EnrollableModulesRequest
    {
        public List<int> skillIds { get; set; }
        public int userId { get; set; }
    }

    public class EvaluationAndRunDetail
    {
        public int evaluationEntityId { get; set; }
        public int evaluationId { get; set; }
        public int evaluationRunId { get; set; }
        public int? evaluationRunEntityId { get; set; }
    }

    public class EvaluationUserRunStatus
    {
        public int userId { get; set; }
        public int runId { get; set; }
        public bool isCompleted { get; set; }
        public int runEntityId { get; set; }
    }

    public class DeleteEvaluationResponsesRequest
    {
        public int evaluationId { get; set; }
        public int? evaluationRunId { get; set; }
        public List<int> evaluationAudiences { get; set; }
    }

    public class LearningItem
    {

        public string id { get; set; }
        public LearningItemType learningItemType { get; set; }
        public int rank { get; set; } = 0;
        public bool isEnrolled { get; set; }
    }

    public class SearchResultEventPayload
    {
        public string searchTerm { get; set; }
        public string learningItemType { get; set; }
        public List<string> learningItemIds { get; set; }
    }

    public class LearningResourceHistory
    {
        public string provider { get; set; }
        public int providerId { get; set; }
        public string providerContentId { get; set; }
        public decimal timeSpent { get; set; }
        public decimal tompletionPercent { get; set; }
        public string lastSessionDate { get; set; }
        public int skillId { get; set; }
    }

    public class ModuleIdWithContentId
    {
        public int moduleId { get; set; }
        public string contentId { get; set; }
    }

    public class SkillGapLearningItem
    {
        public int skillId { get; set; }
        public int disprzSkillId { get; set; }
        public double? skillFeedbackScore { get; set; }
        public int targetProficiencyLevel { get; set; }
        public int currentProficiencyLevel { get; set; }
        public List<LearningResourceHistory> learningHistory { get; set; }
    }

    public class SkillGapLearningRequest
    {
        public List<SkillGapLearningItem> skills { get; set; }
    }

    public class SkillGapLearningResponse
    {
        public string contentId { get; set; }
        public string contentType { get; set; }
        public int proficiencyLevel { get; set; }
        public string title { get; set; }
        public string provider { get; set; }
        public int providerId { get; set; }
        public string providerContentId { get; set; }
        public decimal score { get; set; }
    }


    public class RecommendationQuote
    {
        public string author { get; set; } = "BB King";
        public string quote { get; set; } = "The most beautiful thing about learning is that no one takes is away from you";
    }

    public class RecommendationSearchResult
    {
        public List<LearningItem> learningItems { get; set; }
        public List<Artifact> artefacts { get; set; }
        public List<ModuleSearchingResult> modules { get; set; }

    }


    public enum LearningItemType
    {
        MODULE = 1,
        ARTIFACT = 2,
        COACHING = 3,
        EVALUATION = 4,
        OJT = 5
    }

    public class ModuleActionLoggerRequest
    {

        public string action { get; set; }
        public string viewSource { get; set; }
        public string itemType { get; set; }
        public string itemId { get; set; }
        public string category { get; set; }
        public int? sessionDuration { get; set; }
    }

    public class LoggerViewSource
    {
        public string viewSource { get; set; }
        public string category { get; set; }
        public int? timeSpent { get; set; }
    }

    public sealed class UserEventLoggerActionTypes
    {
        public static readonly string CLICK = "clicked";
        public static readonly string ENROLL = "enrolled";
        public static readonly string COMPLETE = "completed";
    }

    public sealed class UserEventLoggerViewSource
    {
        public static readonly string RECOMMENDATION = "recommendation";
        public static readonly string SEARCH = "search";
        public static readonly string EMAIL = "email";
    }

    public sealed class UserEventLoggerItemType
    {
        public static readonly string MODULE = "module";
        public static readonly string ARTIFACT = "artifact";
        public static readonly string JOURNEY = "journey";
    }

    public class ModuleIndexRecommendations
    {
        public int ModuleId { get; set; }
        public int Index { get; set; }
    }

    public class ModuleCompletionType
    {
        public bool Is_Complete { get; set; }
        public int Module_Type { get; set; }
    }

    public class BatchCompletionWithBuzzPost
    {
        public int buzzPostId { get; set; } = 0;
        public int batchId { get; set; }
        public int participantId { get; set; }
    }
    public class ModuleAudienceDetails
    {
        public int ModuleId { get; set; }
        public int UserId { get; set; }
        public string ModuleName { get; set; }
        public DateTime StartedOn { get; set; }
        public DateTime? CompletedOn { get; set; }
        public int TimeSpent { get; set; }
        public int ActualDuration { get; set; }
        public double ProgressPercentage { get; set; }
        public int SkillId { get; set; }
        public string SkillName { get; set; }
    }
    public class ModuleActivityUserStatus
    {
        public int ModuleActivityViewCount { get; set; }
        public DateTime ModuleStartedOn { get; set; }
    }

    public class LanguageCode
    {
        public const string ENGLISH = "en";
    }

    public enum QRTimingOption
    {
        SESSION_START,
        SESSION_END,
        SESSION_BOTH
    }

    /// <summary>
    /// Class for QR code validity setting
    /// </summary>
    public class QrValiditySetting
    {
        public bool Enabled { get; set; } = false;

        [JsonConverter(typeof(StringEnumConverter))]
        public QRTimingOption TimingOption { get; set; }
        public int MinutesBefore { get; set; }
        public int MinutesAfter { get; set; }

        /// <summary>
        /// Method to get QrValiditySetting from module meta
        /// </summary>
        /// <param name="moduleMeta"></param>
        /// <returns></returns>
        public static QrValiditySetting FromModuleMeta(string moduleMeta)
        {
            JObject jsonObj = JObject.Parse(moduleMeta);

            return jsonObj["qrValiditySetting"]?.ToObject<QrValiditySetting>();
        }

        /// <summary>
        /// Method to check the session QR Validity
        /// </summary>
        /// <param name="Session_Start_Date"></param>
        /// <param name="Session_End_Date"></param>
        /// <returns></returns>
        public bool IsSessionQRValid(DateTime Session_Start_Date, DateTime Session_End_Date)
        {
            DateTime now = DateTime.Now;
            DateTime from = Session_Start_Date, to = Session_End_Date;
            if (!Enabled)
            {
                return from <= now;
            }

            switch (TimingOption)
            {
                case QRTimingOption.SESSION_START:
                    from = Session_Start_Date.AddMinutes(-MinutesBefore);
                    to = Session_Start_Date.AddMinutes(MinutesAfter);
                    break;

                case QRTimingOption.SESSION_END:
                    from = Session_End_Date.AddMinutes(-MinutesBefore);
                    to = Session_End_Date.AddMinutes(MinutesAfter);
                    break;

                case QRTimingOption.SESSION_BOTH:
                    from = Session_Start_Date.AddMinutes(-MinutesBefore);
                    to = Session_End_Date.AddMinutes(MinutesAfter);
                    break;

                default:
                    break;
            }
            return now >= from && now <= to;
        }
    }

}
