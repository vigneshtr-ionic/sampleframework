using System;
using System.Collections.Generic;

namespace WebApiService.DTOs.Common
{
    /// <summary>
    /// Meeting Entity type
    /// </summary>
    public enum MeetingEntityType
    {
        /// <summary>
        /// Session
        /// </summary>
        Session,
    }

    /// <summary>
    /// Base model for a meeting, used by both request and DTO objects.
    /// </summary>
    public class MeetingBase
    {
        /// <summary>
        /// ID of the associated entity (e.g., session or activity).
        /// </summary>
        public int EntityId { get; set; }

        /// <summary>
        /// Type of the associated entity (e.g., Session or Activity).
        /// </summary>
        public string EntityType { get; set; }
    }

    /// <summary>
    /// Meeting with users
    /// </summary>
    public class MeetingUsersRequest : MeetingBase
    {

        /// <summary>
        /// Start time of the meeting.
        /// </summary>
        public DateTime StartTime { get; set; }

        /// <summary>
        /// End time of the meeting.
        /// </summary>
        public DateTime EndTime { get; set; }

        /// <summary>
        /// ID of the user associated with the meeting.
        /// </summary>
        public List<int> UserIds { get; set; }
    }

    /// <summary>
    /// Model for meeting user deletion
    /// </summary>
    public class MeetingUserBase : MeetingBase
    {
        /// <summary>
        /// ID of the user associated with the meeting.
        /// </summary>
        public int? UserId { get; set; }
    }

    /// <summary>
    /// Model to bulk meeting update and delete
    /// </summary>
    public class MeetingUpsertRequest : MeetingUsersRequest
    {
        /// <summary>
        /// used to indicate the record is delete or not
        /// </summary>
        public bool IsDelete { get; set; } = false;
    }

}