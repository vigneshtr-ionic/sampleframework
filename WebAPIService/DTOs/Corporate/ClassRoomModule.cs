using System;
using System.Collections.Generic;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Corporate
{
    /// <summary>
    /// Model for session
    /// </summary>
    public class ILTBatchSession
    {
        public int moduleId { get; set; }
        public int moduleSessionRecordId { get; set; }
        public string sessionName { get; set; }
        public DateTime sessionStartDate { get; set; }
        public DateTime sessionEndDate { get; set; }
        public int batchId { get; set; }
        public int sessionId { get; set; }
        public string iltBatchSessionMeta { get; set; }
        public string joinUrl { get; set; }
        public int syncStatus { get; set; }
        public int syncType { get; set; }
        public DateTime syncInitiatedTime { get; set; }
        public DateTime syncCompletedTime { get; set; }
        public DateTime attendanceMarkedOn { get; set; }
        public string attendanceMarkedBy { get; set; }
        public LiveProviderDetail liveProviderDetail { get; set; }

        /// <summary>
        /// Creator of the session
        /// </summary>
        public SessionCreator creator { get; set; }
        /// <summary>
        /// All Presenters
        /// </summary>
        public List<SessionInstructor> presenters { get; set; }
    }    

    public class LiveProviderDetail
    {
        public int providerType { get; set; }        
        public string providerMeetingId { get; set; }
        public string mappingMetaData { get; set; }
        public string guestUrl { get; set; }
        public string registrationUrl { get; set; }
        public string presentUrl { get; set; }
        public bool toAddGameinarLinkToSession { get; set; }
        /// <summary>
        /// Primary Presenter Id
        /// </summary>
        public int presenterId { get; set; }
        /// <summary>
        /// Presenter User Name
        /// </summary>
        public string presenterName { get; set; }
        public string persenterImage { get; set; }
        /// <summary>
        /// Presenter Full Name
        /// </summary>
        public string presenterFullName { get; set; }
        public string teamsGroupId { get; set; }
        public LiveSessionToEntityMappingsRequest liveSessionToEntityMappingsRequest { get; set; }
    }

    public class ILTBatchSessionMeta
    {
        public string additionalNote { get; set; }
        public int status { get; set; } = (int)SessionStatus.DRAFT;
        public int parentSessionId { get; set; }
        public bool isRecurring { get; set; }
        public string jobId { get; set; }
        public bool autoRecord { get; set; } = true;
        public bool isCreatedByBulkUpload { get; set; } = false;
    }

    public class BatchSessionRequest
    {
        public int moduleId { get; set; }
        public int batchId { get; set; }
        public string batchName { get; set; }
        public List<ILTBatchSession> iltBatchSessions { get; set; } = new List<ILTBatchSession>();
    }

    public class NominationInvites : UserInfo
    {
        public int inviteStatus { get; set; }
    }

    public class BatchStatusUpdateRequest
    {
        public int moduleId { get; set; }
        public List<int> batchIds { get; set; }
        public int state { get; set; }
        public string cancellationReason { get; set; }
    }
    /// <summary>
    /// Meta info for session leavel used in Batch_Session Tabe Session_Meta colum
    /// </summary>
    public class SessionMetaBasics
    {
        public string additionalNote { get; set; } 
        public int parentSessionId { get; set; }
        public int status { get; set; }
        public bool isCreatedByBulkUpload { get; set; }
    }

    public class AttendanceMarkingEventUserObject : MinimalisticUser
    {
        public bool isAbsent { get; set; }
    }

    public class BatchListQueryParams
    {
        public int moduleId { get; set; }
        public List<string> batchIds { get; set; }
        public bool excludeDraft { get; set; }
        public int fetchCount { get; set; }
        public int offset { get; set; }
        public int filter { get; set; }
        public string sortOrder { get; set; }
        public string sortColumn{ get; set; }
        public bool includeCompletedBatch { get; set; } = true;
        public string searchText { get; set; }
    }

    /// <summary>
    /// Enum for Session states
    /// </summary>
    public enum SessionStatus
    {
        /// <summary>
        /// Draft state
        /// </summary>
        DRAFT = 1,
        /// <summary>
        /// Delivered State
        /// </summary>
        DELIVERED = 2,
        /// <summary>
        /// Completed State
        /// </summary>
        COMPLETED = 3,
    }

    public class InstructorRole : AppLevelRole
    {
        public int instructorId { get; set; }
    }
    public class ModuleBatchStatus
    {
        public int moduleId { get; set; }
        public int userId { get; set; }
        public int batchId { get; set; }
        public int batchUserStatus { get; set; }
    }

    public class ModuleBatches
    {
        public DateTime? batchEndDate { get; set; }
        public DateTime? batchStartDate { get; set; }
        public int batchId { get; set; }
        public int batchStatus { get; set; }
        public int moduleId { get; set; }
        public string batchMetaData { get; set; }
        public string batchName { get; set; }
        public int createdBy { get; set; }

    }

    public class ILTLiveSessionUserDetail
    {
        public int userId { get; set; }
        public string joinUrl { get; set; }
        public int sessionId { get; set; }
        public int providerType { get; set; }
    }

    public class ILTModuleAndAudienceDetail
    {
        public Module_Audiences audienceRecord { get; set; }
        public int user_id { get;set; }
        public string email { get;set; }
        public string module_name { get; set; }
        public string first_name { get; set; }
        public string last_name { get;set; }
        public string Module_Description { get; set; }
        public string Skill_name { get; set; }
    }

    /// <summary>
    /// Session Instructor Type
    /// </summary>
    public enum SessionInstructorType
    {
        /// <summary>
        /// Primary instructor of the session
        /// </summary>
        Primary,
        /// <summary>
        /// Secondary Instructor of the session
        /// </summary>
        Secondary
    }

    /// <summary>
    /// Model for Session Instructor
    /// </summary>
    public class SessionCreator : UserBaseClass
    {
        /// <summary>
        /// Profile Pic of the instructor
        /// </summary>
        public string ProfilePic { get; set; }
    }

    /// <summary>
    /// Model for Session Instructor
    /// </summary>
    public class SessionInstructor : UserBaseClass
    {
        /// <summary>
        /// Instructor Type
        /// </summary>
        public string Type { get; set; }
        /// <summary>
        /// Profile Pic of the instructor
        /// </summary>
        public string ProfilePic {  get; set; }
        /// <summary>
        /// instructor utilization percentage
        /// </summary>
        public float Attendance_Percentage { get; set; }
        /// <summary>
        /// First name of the person who updated the attendance
        /// only used for encrypted db. Bcz concat is not supported in encrypted column
        /// </summary>
        public int Updated_By_UserId { get; set; }
        /// <summary>
        /// attendance updated by
        /// </summary>
        public string Updated_By { get; set; }
        /// <summary>
        /// Attendance updated on
        /// </summary>
        public DateTime Updated_On { get; set; }

    }

    /// <summary>
    /// Model for Session Instructor Detail
    /// </summary>
    public class SessionInstructorDetail : SessionInstructor
    {
        /// <summary>
        /// Session Id
        /// </summary>
        public int Session_Id { get; set; }
    }

    /// <summary>
    /// Model for session instructor utilization
    /// </summary>
    public class SessionInstructorAttendance
    {
        /// <summary>
        /// instructor user id
        /// </summary>
        public int UserId { get; set; }
        /// <summary>
        /// instructor utilization percentage
        /// </summary>
        public float Attendance_Percentage { get; set; }
    }
}