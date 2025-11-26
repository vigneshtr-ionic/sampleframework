using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.MyJourney;

namespace WebApiService.DTOs.MyJourney
{
    public class JourneyEntity: JourneyScoreCard
    {
        public int journeyId { set; get; }
        public string journeyName { set; get; }
        public string journeyDescription { set; get; }
        public double journeyDays { set; get; }
        public int journeyType { set; get; }
        public DateTime createdOn { set; get; }
        public int createdBy { set; get; }
        public string authorFullName { get; set; }
        public int? status { set; get; }
        public string journeyMetaData { get; set; }
        public int elementsCount { get; set; }
        public int ojtCount { get; set; }
        public List<JourneyCommentForLearner> managerComments { set; get; } = new List<JourneyCommentForLearner>();

        public List<JourneyModule> moduleCollection { set; get; }
        public int moduleCount { set; get; }

        public int usersCount { set; get; }
        public int completedUserCount { set; get; }

        public int currentUserCompletion { set; get; }
        public int averageJourneyCompletion { set; get; }

        public string managerCommentsJson { get; set; }
        public List<ModuleTypeAndImage> journeyModuleImages { get; set; } = new List<ModuleTypeAndImage>();
        public bool isReadOnly { get; set; }
        public int? defaultSkillMappingId { get; set; }
        public bool isSelfEnrollmentAllowed { get; set; } = false;
        public bool canUpdatePoints { get; set; }
        public int points { get; set; }
        public bool isCompletedUserExists { get; set; }
    }

    public class JourneyScoreCard
    {
        public int scorecardId { get; set; }
        public string scorecardMetaData { get; set; }
    }

    public class JourneyEntityRequest : JourneyEntity
    {
        public bool sendNotificationToLearner { get; set; } = false;
    }

    public class JourneyDetailObject : JourneyEntity
    {
        public List<int> journeyUsers { get; set; } = new List<int>();
    }

    public class JourneyUsersCount
    {
        public int journeyId { get; set; }
        public int journeyUsersCount { get; set; }
    }

    public class JourneyMetaData
    {
        public bool isIdap { get; set; }
        public bool isPushedJourney { get; set; }
        public int assignmentType { get; set; }
        public int assignmentFlow { get; set; }
        public string surveyId { get; set; }
        public string previewUrl { get; set; }
        public bool syncedToEvaluations { get; set; }
        public bool isPublished { get; set; }
        public bool isSurveyDisabled {  get; set; }
    }

    public class PendingSurveyJourney : JourneyEntity
    {
        public string surveyId { get; set; }
    }

    public class ModuleTypeAndImage
    {
        public int moduleType { get; set; }
        public string moduleImageUrl { get; set; }
        public int? lessonId { get; set; }
    }

    public class JourneyModuleImageListing
    {
        public int journeyId { get; set; }
        public string moduleDetails { get; set; }
    }

    public class ManagerJourneyEntity : JourneyEntity
    {
        public string learnerName { set; get; }
        public int learnerId { set; get; }
        public string learnerUserName { get; set; }
        public string learnerImageUrl { set; get; }
        public Object managerUser { set; get; }
        public string journeyUserMetaData { get; set; }
        public string userSurveyUrl { get; set; }

        public LiveClassConfig liveConfig { set; get; }
        public int completedModulesCount { set; get; }
        public bool isSelfEnrollmentAllowed { get; set; }
    }

    public class JourneyModule : BasicModuleInfo
    {
        public int journeyModuleKey { set; get; }
        public int journeyId { set; get; }
        public int sequenceNumber { set; get; }
        public DateTime? moduleStartDate { set; get; }
        public DateTime? moduleEndDate { set; get; }
        public string metaData { set; get; } // Will be serialized form of JourneyModuleMeta class below
        public bool isSequenced { set; get; }
        public int learnerStatus { set; get; }
        public bool isAssigned { set; get; }
        public DateTime? moduleCompletionDate { set; get; }
        public DateTime? moduleCompletionDueDate { set; get; }
        public int batchStatus { set; get; }
        public int participantBatchStatus { set; get; }
        public bool isLiveAttended { set; get; } = false;
        public string moduleMeta { set; get; }
        public int moduleState { set; get; }
        public string batchMeta { set; get; }
        public List<ModuleBatch> moduleBatches { get; set; } = new List<ModuleBatch>();
        public int? orderNo { set; get; } = 0;
        public string participantModuleMeta { get; set; }
        public double currUserCompletion { get; set; }
        public bool isEnrolledInSkill { get; set; } = false;
    }

    public class JourneyModuleCompletion
    {
        public int userId { get; set; }
        public int itemId { get; set; }
        public int itemType { get; set; }
        public double completionPercentage { get; set; }
    }

    public class JourneyStartDateList
    {
        public int userId { get; set; }
        public DateTime? startedOn { get; set; }
    }

    public class JourneyModuleCount
    {
        public int journeyId { get; set; }
        public int moduleCount { get; set; }
    }

    public class JourneyModuleMeta
    {
        public int batchId { get; set; }
        public int order { get; set; }
    }

    public class ModuleScheduledInfo
    {
        public int availableEnrollmentMode;
        public int moduleId { set; get; }
        public DateTime? batchStartDate { set; get; }
        public DateTime? batchEndDate { set; get; }
        public int batchId { set; get; }
        public string batchName { set; get; }

        public string batchMetaData { set; get; }
        public string scheduleMetaDate { set; get; }
        public List<string> audienceMetaDataCollection { set; get; }
        public int batchStatus { set; get; }
    }

    public class JourneyItems
    {
        public int journeyId { get; set; }
        public int itemId { get; set; }
    }
    public class JourneyUser
    {
        public int journeyId { set; get; }
        public int learnerUserId { set; get; }
        public int status { set; get; }
        public string comments { set; get; }
        public int managerId { set; get; }
        public DateTime startedOn { set; get; }
        public string logoIdentifier { get; set; }
    }

    public class JourneyComment
    {
        public int managerUserId { set; get; }
        public bool isLearner { set; get; }
        public string comments { set; get; }
        public int approvalStatus { set; get; }
        public DateTime date { set; get; }
    }

    public class JourneyCommentForLearner : JourneyComment
    {
        public string managerName { set; get; }
        public string userImage { set; get; }
    }


    public class JourneyAssignmentRequest
    {
        public List<int> userIds;
        public List<UserBaseClass> selectedUsers;
        public int journeyId { get; set; }
        public bool isUserTobeNotified { get; set; }
        public string logoIdentifier { get; set; }
        public string dbPointer { get; set; }
        public int enrollmentType { get; set; } = 1;
    }

    public class JourneyRequestObject
    {
        public JourneyAssignmentRequest request { get; set; }
        public UserBaseClass selectedUsers;
        public MinimalisticUser journeyAssignedBy { get; set; }
        public RedisProcessMeta processMeta { get; set; }
    }

    public class JourneyAssignmentStatus
    {
        public int totalProcessCount { get; set; }
        public int processCompleted { get; set; }
        public bool isManagerNotAvailable { get; set; }
    }

    public class JourneyPublishRequest
    {
        public List<int> userIds;
        public int journeyId { get; set; }
        public string journeyName { get; set; }
        public bool isUserTobeNotified { get; set; }
        public string logoIdentifier { get; set; }
        public string dbPointer { get; set; }
        public int userId { get; set; }
    }

    public class JourneyUserRequest
    {
        public int? offset { get; set; }
        public int? fetchCount { get; set; }
        public int?[] fieldId { get; set; }
        public string[] fieldValue { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string userName { get; set; }
        public string email { get; set; }
        public int? journeyId { get; set; }
        public string searchText { get; set; }
        public bool includeInActiveUsers { get; set; } = true;
        public string[] launchDateFilter { get; set; }
    }

    public class JourneyUserDeletionRequest
    {
        public int journeyId { get; set; }
        public List<int> userIdsToRemove { get; set; } = new List<int>();
        public bool isTrainer { get; set; }
    }

    public class JourneyAnalytics
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public int skillCount { get; set; }
        public int moduleCount { get; set; }
        public int completionRatio { get; set; }
    }
    public class Evaluations
    {
        public int journeyId { get; set; }
        public int Id { get; set; }
        public string name { get; set; }
    }
    public class ArtifactsDetails
    {
        public int journeyId { get; set; }
        public string artifactId { get; set; }
        public int Id { get; set; }
        public string name { get; set; }
        public string artifactType { get; set; }
    }
    public class OjtDetails
    {
        public int journeyId { get; set; }
        public string ojtId { get; set; }
        public string ojtName { get; set; }
        public string ojtLink { get; set; }
        public int evaluationId { get; set; }

    }

    public class JourneyCompletionAnalytics
    {
        public int journeyId { get; set; }
        public int userId { get; set; }
        public int currentUserCompletion { get; set; } = 0;
        public int averageJouneyComletion { get; set; } = 0;
        public int completedUserCount { get; set; } = 0;
    }

    public class LearnerJourneyItem
    {
        public int journeyId { get; set; }
        public string itemId { get; set; }
        public int itemType { get; set; }
        public int orderNo { get; set; }
        public int launchDay { get; set; }
        public int skillId { get; set; }
        public int moduleCount { get; set; }
        public int completedModulesCount { get; set; }
    }

    public class ItemResponse
    {
        public int itemId { get; set; }
        public int userId { get; set; }

    }

    public class JourneyAnalyticsByModule
    {
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public int moduleType { get; set; }
        public DateTime? moduleAddedOn { get; set; }
        public int assignedLearnersCount { get; set; }
        public int completedLearnersCount { get; set; }
        public float completionPercentage { get; set; }
    }

    public class JourneyAnalyticsRequest : FileDetail
    {
        public int journeyId { get; set; }
        public string workSheetName { get; set; }
        public int timezoneOffsetInMins { get; set; }
    }

    public class JourneyAssignmentData
    {
        public string journeyMeta { get; set; }
        public string journeyName { get; set; }
        public double journeyDuration { get; set; }
        public string journeyDescription { get; set; }
        public int moduleId { get; set; }
        public string itemId { get; set; }
        public int? lessonId { get; set; }
        public string moduleName { get; set; }
        public string moduleDescription { get; set; }
        public int moduleType { get; set; }
        public int itemType { get; set; }
        public string skillName { get; set; }
        public string moduleUrl { get; set; }
        public int? orderNo { get; set; } = 0;
        public DateTime completedOn { get; set; }
        public int enrollmentType { get; set; }
        public int journeyId { get; set; }
        public string moduleMetadata { get; set; }
        public int versionNumber { get; set; }
    }

    public class JourneyModuleLocked
    {
        public int journeyId { get; set; }
        public bool isjourneyModuleLocked { get; set; }
    }

    public class ModuleConfigureParam
    {
        public int journeyId { get; set; }
        public int defaultSkillMappingId { get; set; }
        public bool isAllUsersSelected { get; set; } = true;
        public string journeyMetaData { get; set; }
        public List<int> selectedUserIds { get; set; } = new List<int>();
        public string logoIdentifier { get; set; }
    }

    public class JourneyMandatoryItemsRequest
    {
        public List<int> moduleIds { get; set; } = new List<int>();
        public List<string> artifactIds { get; set; } = new List<string>();
    }

    public class JourneyUserMeta
    {
        public string webhookResponse { get; set; }
    }
    public class ItemCompletedDetails
    {
        public int itemCompleted { get; set; }
        public int itemCount { get; set; }
    }
    public class JourneyBulkImportResult
    {
        public string UserName { get; set; }
        public string Result { get; set; }
        public string ReasonForFailure { get; set; }
    }

    public class JourneyStatus
    {
        public int journeyId { get; set; }
        public string journeyName { get; set; }
        public int userId { get; set; }
        public bool isComplete { get; set; }
    }

    public class JourneySyncRequest
    {
        public int userId { get; set; }
        public int LearningItemId { get; set; }
        public int LearningItemType { get; set; }
        public string dbPointer { get; set; }
    }
    /// <summary>
    /// Request dto for journey assignment to users
    /// </summary>
    public class JourneyUserAssignmentRequest
    {
        /// <summary>
        /// User Id of a user (for manual user assignment)
        /// </summary>
        public int UserId { get; set; }
        /// <summary>
        /// User name of a user (for excel upload)
        /// </summary>
        public string UserName { get; set; }
        /// <summary>
        /// Email id of a user (for excel upload)
        /// </summary>
        public string Email { get; set; }
    }
    /// <summary>
    /// Dto object for Journey assignment request data
    /// </summary>
    public class JourneyAssignmentRequestData : JourneyPublishRequest
    {
        /// <summary>
        /// Enrollment type (Self/Push)
        /// </summary>
        public int enrollmentType { get; set; }
        /// <summary>
        /// Journey author details
        /// </summary>
        public MinimalisticUser journeyAssignedBy { get; set; }
    }
    public enum MyJourneyStatus
    {
        DRAFT = 1,
        SUBMITTED = 2,
        APPROVED = 3,
        REJECTED = 4,
        STARTED = 5,
        COMPLETED = 6,
        RESUBMITTED = 7,
        REOPENED = 8

    }

    public enum JourneyTypes
    {
        NORMAL = 1,
        PERSONALISED = 2
    }


    public enum AssignmentTypes
    {
        ALL_AT_ONCE = 1,
        AS_I_LEARN = 2
    };
    public enum JourneyEnrollmentType
    {
        PUSH = 1,
        SELF = 2
    }

    public enum AssignmentFlows
    {
        FLEXIBLE = 1,
        RIGID = 2,
        DRIP = 3
    };

    public enum JourneyLearningItems
    {
        MODULES = 1,
        ARTIFACTS = 2,
        COACHING = 3,
        EVALUATIONS = 4,
        OJT = 5
    };

    /// <summary>
    /// Enumerates the types of periodic reminder enrollments.
    /// </summary>
    public enum PeriodicReminderEnrollmentType
    {
        /// <summary>
        /// Mandatory journey enrollment
        /// </summary>
        MANDATORY_JOURNEY = 1,

        /// <summary>
        /// Self-enrolled journey
        /// </summary>
        SELF_ENROLLED_JOURNEY = 2,

        /// <summary>
        /// Include both MANDATORY_JOURNEY and SELF_ENROLLED_JOURNEY
        /// </summary>
        BOTH = 3
    };

}