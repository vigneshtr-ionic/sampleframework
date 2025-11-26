using System.Collections.Generic;
using WebApiService.DTOs.Corporate;

namespace WebApiService.DTOs.LiveAPI
{
    /// <summary>
    /// Represents a data structure containing information related to a user's live session mapping.
    /// </summary>
    public class UserLiveSessionMapping
    {
        /// <summary>
        /// Gets or sets the list of live session to entity module audience requests.
        /// </summary>
        public List<LiveSessionToEntityModAudiReq> LiveSessionToEntityModAudiReqs { get; set; } = new List<LiveSessionToEntityModAudiReq>();

        /// <summary>
        /// Gets or sets the list of live session participants.
        /// </summary>
        public List<LiveSessionParticipant> LiveSessionParticipant { get; set; } = new List<LiveSessionParticipant>();

        /// <summary>
        /// Gets or sets the list of users allowed to skip live session addition.
        /// </summary>
        public List<LiveSessionToEntityModAudiReq> UsersCanSkipLiveSessionAddition { get; set; } = new List<LiveSessionToEntityModAudiReq>();

        /// <summary>
        /// Gets or sets the database pointer.
        /// </summary>
        public string DbPointer { get; set; }

        /// <summary>
        /// Gets or sets the access token for a graph.
        /// </summary>
        public string GraphAccessToken { get; set; }

        /// <summary>
        /// Gets or sets the current user's ID.
        /// </summary>
        public int CurrentUserId { get; set; }

        /// <summary>
        /// Gets or sets a value indicating whether the user can self-enroll in the live session.
        /// </summary>
        public bool IsSelfEnroll { get; set; }

        /// <summary>
        /// Gets or sets a value indicating whether the live session is recurring.
        /// </summary>
        public bool IsRecurring { get; set; }

        ///<summary>
        /// Gets or sets a value indicating whether the batch has multiple parent sessions
        /// </summary>
        public bool hasSeveralParentSessions { get; set; }

        ///<summary>
        ///Gets or sets list of ILT batch session IDs
        ///</summary>
        public List<int>sessionIds { get; set; }    
    }

}