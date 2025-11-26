using System;
using System.Collections.Generic;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Notification;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Corporate
{
    public class ModuleBatch : ModuleDetailedInfo
    {
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public int batchId { get; set; }
        [FormulaInjectionValidtor]
        public string batchName { get; set; }
        public Nullable<System.DateTime> batchStartDate { get; set; }
        public Nullable<System.DateTime> batchEndDate { get; set; }
        public string batchMetaData { get; set; }
        public int batchStatus { get; set; }
        public List<FileAttachment.FileAttachment> attachments { get; set; } = new List<FileAttachment.FileAttachment>();
        public List<ILTBatchSession> iltBatchSessions { get; set; } = new List<ILTBatchSession>();
        public int iltBatchSessionsCount { get; set; }
    }

    public class ILTBatchSessionWithCount
    {
        public int batchId { get; set; }
        public int sessionCount { get; set; }
    }

    public class CalendarModuleBatch : ModuleBatch
    {
        public int sessionId { get; set; }
    }

    public class ModuleBatchInstructor : UserWithMetaData
    {
        public int moduleId { get; set; }
        public int batchId { get; set; }
        public int instructorId { get; set; }
        public string instructorName { get; set; }
    }

    public class ModuleBatchLearners : UserWithMetaData
    {
        public int Batch_user_status { get; set; }
    }

    public class ModuleBatchResponseDTO
    {
        public int totalBatchCount { get; set; }
        public List<ModuleBatchRequest> moduleBatch { get; set; } = new List<ModuleBatchRequest>();
        public List<ApprovalRequestPending> approvalPendingsList { get; set; } = new List<ApprovalRequestPending>();
    }

    public class ModuleBatchRequest : ModuleBatch
    {
        public List<ClassRoomAudienceDetail> batchParticipants { get; set; } = new List<ClassRoomAudienceDetail>();
        public List<ModuleBatchInstructor> batchInstructors { get; set; } = new List<ModuleBatchInstructor>();
        public int availableEnrollmentMode { get; set; }
        public bool isNewBatch { get; set; }
        public BatchNominationCounts batchNominationCounts { get; set; }
        public BatchParticipantsCountDetail batchParticipantCountDetail { get; set; }
        public string batchAuthorName { get; set; }
        public int batchAuthorId { get; set; }
        public bool isDateConflicted { get; set; }

        public bool isBackDatedBatch(ClassRoomMetaData metaData = null)
        {
            if (metaData != null && metaData.isNominationBatch)
            {
                return metaData.registrationClosingDate.HasValue && metaData.registrationClosingDate < DateTime.UtcNow;
            }
            return this.batchStartDate.HasValue && this.batchStartDate < DateTime.UtcNow;
        }
    }

    public class ModuleDetailedInfo
    {
        public int skillId { get; set; }
        public string skillName { get; set; }
        public int programId { get; set; }
        public string programName { get; set; }
    }

    public class ModuleBatchesList : ModuleBatchRequest
    {
        public string batchSessionsJson { get; set; }
        public string batchAttachmentsJson { get; set; }
        public int availableSeatsCount { get; set; }
        public int waitlistSeatsCount { get; set; }
    }

    public class BatchListToComplete
    {
        public List<ModuleBatchRequest> batchList { get; set; }
        public int totalCount { get; set; }
    }

    public class BatchOverlapRecord : ModuleBatch
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public string userFullName { get; set; }
        public string moduleName { get; set; }
        public List<OrganizationMetaFieldBase> userFields { get; set; }
    }

    public class BatchNominationCounts
    {
        public int confirmed { get; set; }
        public int ignored { get; set; }
        public int declined { get; set; }
    }

    public class BatchParticipantsCountDetail
    {
        public int confirmed { get; set; }
        public int waitListed { get; set; }
        public bool isAttendanceMarked { get; set; }
    }

    public class JourneyMetaObject : ModuleBatch
    {
        public string attendanceStatus { get; set; }
    }

    public class JourneyUserBatchObject : ModuleBatch
    {
        public int? userId { get; set; }
        public int? userStatus { get; set; }
    }

    public class ModuleBatchWithUser : ModuleBatch
    {

        public int batchNumber { get; set; }
        public string venue { get; set; }
        public string learnerEmail { get; set; }
        public string trainerEmail { get; set; }
        public int costPerLearner { get; set; }
        public int capacity { get; set; }
    }

    public class BatchExportRow : ModuleBatchWithUser
    {
        public new string batchNumber { get; set; }
        public string startDate { get; set; }
        public string startTime { get; set; }
        public string endDate { get; set; }
        public string endTime { get; set; }
        public object ShallowCopy()
        {
            return this.MemberwiseClone();
        }

    }

    public class BatchImportErrorInfo
    {
        public string errorCode { get; set; } = "";
        public dynamic data { get; set; }
    }

    public class MultiBatchWithUsers : ModuleBatchRequest
    {
        public string location { get; set; }
        public int costPerLearner { get; set; }
        public int capacity { get; set; }
        public string venue { get; set; }
        public List<BatchImportErrorInfo> importErrorInfos { get; set; } = new List<BatchImportErrorInfo> { };
        public bool isComplete { get; set; } = false;
    }

    public class BatchParticipant
    {
        public int userId { get; set; }
        public string emailId { get; set; }
        public int batchId { get; set; }
    }

    public class CustomValidationResponseDTO
    {
        public ExportToExcelRequest excelDto { get; set; }
        public List<int> approvedUserIds { get; set; }
        public List<int> bannedUserIds { get; set; }
        public string errorMessage { get; set; }
    }

    public class BatchParticipantStatusCount
    {
        public int totalParticipants { get; set; }
        public int presentCount { get; set; }
        public int unMarkedCount { get; set; }
    }
    public class ILTAudienceAttendance
    {
        public int userId { get; set; }
        public int attendance { get; set; }
    }

    public enum NominationInviteStatus
    {
        NO_ACTION = 0,
        NOMINATED = 1,
        DECLINED = 2
    }
    public class BatchSessionAttendanceDetailed
    {
        public bool isTruncated { get; set; }
        public bool isMsTeamDAvailableForSync { get; set; }
        public List<BatchSessionAttendance> batchSessions { get; set; }
        /// <summary>
        /// Totalcount for session
        /// </summary>
        public int totalCount { get; set; }

    }
    public class BatchSessionAttendance
    {
        public string batchName { get; set; }
        public string sessionName { get; set; }
        public DateTime startDate { get; set; }
        public DateTime endDate { get; set; }
        public int batchId { get; set; }
        public int sessionId { get; set; }
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public int skillId { get; set; }
        public string skillName { get; set; }
        public int programId { get; set; }
        public string programName { get; set; }
        public bool isSession { get; set; }
        public bool isAlreadySync { get; set; }
        public bool isVirtualSession { get; set; }
        public bool isMSTeamsD { get; set; }
        public bool isMSDSyncAvailable { get; set; }

    }

    public class AttendanceSyncInfo
    {
        public int totalSessionCount { get; set; }
        public List<BatchSessionAttendance> completedSessions { get; set; }
        public List<BatchSessionAttendance> failedSession { get; set; }
    }
    
    public class BatchUpdateNotificationsCommonData
    {
        public List<ILTBatchSessionRecord> batchSessions { get; set; }
        public List<ILTLiveSessionUserDetail> sessionJoinDetails { get; set; }
        public bool optimizeEmailsForOutlook { get; set; }
        public List<string> attachmentFileStrings { get; set; }
        public string organizerEmail { get; set; }
        public string clientUrl { get; set; }
        public string imageUrl { get; set; }
        public string moduleUrl { get; set; }
        public bool isSessionLevelInvite { get; set; }
        public List<ActivityEntityDTO> trainingMaterials { get; set; }
    }

    /// <summary>
    /// Module batch result
    /// </summary>
    public class ModuleBatchResultDTO
    {
        /// <summary>
        /// Batch Id
        /// </summary>
        public int batchId { get; set; }
        /// <summary>
        /// Batch Name
        /// </summary>
        public string batchName { get; set; }
        /// <summary>
        /// Batch start date
        /// </summary>
        public DateTime? batchStartDate { get; set; }
        /// <summary>
        /// Batch author Id
        /// </summary>
        public int batchAuthorId { get; set; }
        /// <summary>
        /// Batch end date
        /// </summary>
        public DateTime? batchEndDate { get; set; }
        /// <summary>
        /// Batch meta data
        /// </summary>
        public string batchMetaData { get; set; }
        /// <summary>
        /// Batch status
        /// </summary>
        public int batchStatus { get; set; }
        /// <summary>
        /// Module Id
        /// </summary>
        public int moduleId { get; set; }
        /// <summary>
        /// Batch instructors
        /// </summary>
        public string batchInstructors { get; set; }
        /// <summary>
        /// ILT batch sessions
        /// </summary>
        public string iltBatchSessions { get; set; }
        /// <summary>
        /// Batch attachments
        /// </summary>
        public string attachments { get; set; }
    }
}