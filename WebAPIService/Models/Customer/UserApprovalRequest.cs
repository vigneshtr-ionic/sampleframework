using System.Collections.Generic;
using WebApiService.DTOs.Common;

namespace WebApiService.Models.Customer
{
    /// <summary>
    /// Model for apporval
    /// </summary>
    public class UserApprovalRequest
    {
        /// <summary>
        /// list of users to approved/rejected
        /// </summary>
        public List<int> UserIds { get; set; }
        /// <summary>
        /// approval action
        /// </summary>
        public bool IsApproved { get; set; }
        /// <summary>
        /// Reason for rejection
        /// </summary>
        public string Reason { get; set; }
    }

    public class  GetApprovalRequest
    {
        /// <summary>
        /// offset
        /// </summary>
        public int Offset { get; set; }
        /// <summary>
        /// fetch count
        /// </summary>
        public int FetchCount { get; set; }
        /// <summary>
        /// time zone offset
        /// </summary>
        public int TimeZoneOffsetInMins { get; set; }
        /// <summary>
        /// Approver conditions
        /// </summary>
        public List<ApprovalUserCondition> UserConditions { get; set; }
    }
}