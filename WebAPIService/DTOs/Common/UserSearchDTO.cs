using Newtonsoft.Json;
using System;
using System.Collections.Generic;

namespace WebApiService.DTOs.Common
{
    /// <summary>
    /// Model for user search request
    /// </summary>
    public class UserSearchRequest
    {
        public int totalUserCount { get;set; }
        public string searchString { get; set; } = string.Empty;
        public bool fetchOnlyActiveUsers { get; set; }
        public bool excludeLockedUsers { get; set; } = false;
        public bool fetchUserWithValidEmailIds { get; set; }
        public bool fetchAllUsers { get; set; }
        public bool fetchAllLearners { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string userId { get; set; }
        public string email { get; set; }
        public string mobileNumber { get; set; }
        public PagingInfo pagingInfo { get; set; }
        public bool excludeSelectedUsers { get; set; } = true;
        public List<int> userIdsToExclude { get; set; } = new List<int>();
        public List<UserFieldFilter> userFieldFilters { get; set; } = new List<UserFieldFilter>();
        public string sortByField { get; set; }
        public string sortOrder { get; set; }
        public List<int> userContexts { get; set; }
        public int userStatus { get; set; }
        public List<UserFieldFilter> baseUDFFilters { get; set; } = new List<UserFieldFilter>();

        public SkillPermissionInfo skillFilterInfo { get; set; }

        public ProgramLevelFilterInfo programLevelFilterInfo { get; set; }
        public BatchLevelFilterInfo batchFilterInfo { get; set; }

        public int moduleId { get; set; }

        public bool restrictToMyUsers { get; set; }
        public bool includeGuestUsers { get; set; }
        public bool includeSkillScore { get; set; } = false;
        public int journeyId { get; set; } = 0;
        public int ojtId { get; set; } = 0;

        // For learning context mapping
        public int contextId { get; set; }
        public int contextType { get; set; }
        public int inclusiveContextId { get; set; }
        public bool fromUserRestrictedDevices { get; set; }
        // Interpreting fromTimePeriod and toTimePeriod as Created Date
        [JsonProperty("fromTimePeriod")]
        public DateTime? createdFromDate { get; set; }
        [JsonProperty("toTimePeriod")]
        public DateTime? createdToDate { get; set; }
        public NumericFilter skillScore { get; set; }
        public List<string> userPreferredLanguage { get; set; }

        public List<int> teamFilters { get; set; }
        public int teamId { get; set; }
        public bool excludeTeamMembers { get; set; } = false;
        public List<int> sortSelectedUsers { get; set; }
        /// <summary>
        /// Fetch reportee for manager
        /// </summary>
        public bool FetchReportees { get; set; } = false;
        /// <summary>
        /// Manager type id
        /// </summary>
        public int ManagerTypeId { get; set; } = 0;

        /// <summary>
        /// Meeting start time
        /// </summary>
        public DateTime? MeetingStartTime { get; set; } = null;
        /// <summary>
        /// Meeting end time
        /// </summary>
        public DateTime? MeetingEndTime { get; set; } = null;
        /// <summary>
        /// Meeting entity type
        /// </summary>
        public string MeetingEntityType { get; set; } = null;
        /// <summary>
        /// Meeting EntityId
        /// </summary>
        public int? MeetingEntityId { get; set; } = null;

        public bool doSearchByGlobalString()
        {
            return (String.IsNullOrEmpty(firstName) && String.IsNullOrEmpty(lastName) && String.IsNullOrEmpty(userId) && String.IsNullOrEmpty(email));
        }
        /// <summary>
        /// Flag indicating whether to include sensitive UDFs or not
        /// </summary>
        public bool toIncludeSensitiveFields { get; set; } = false;
    }

    public class NumericFilter
    {
        public string conditionalOperator { get; set; }
        public decimal? value { get; set; }
    }

    public class UsersInfo
    {
        public int userId { get; set; }
        public string userFirstName { get; set; }
        public string userLastName { get; set; }
        public string userEmail { get; set; }
        public string userName { get; set; }
        public string ProfilePic { get; set; }
        public string userProfileLink { get; set; }
        public string roleName { get; set; }
        public List<OrganizationMetaField> userDefinedFields { get; set; }
    }

    public class ProgramLevelFilterInfo
    {
        public int programId { get; set; }
        public List<int> userIdsToExclude { get; set; }
        public List<int> skillIds { get; set; } = new List<int>();
        public List<string> specificRoles { get; set; } = new List<string>();
    }

    public class BatchLevelFilterInfo {
        public int batchId { get; set; }
    }

    public class SkillPermissionInfo
    {
        public int skillId { get; set; }
        public List<int> permissionIds { get; set; } = new List<int>();
        public string skillRoleName { get; set; }
        public List<int> allowedContextIds { get; set; } = new List<int>();
    }

    public class PagingInfo
    {
        public int pageNumber { get; set; }
        public int pageSize { get; set; }
    }

    public class UserFieldFilter {
        public int fieldId { get; set; }
        public string fieldType { get; set; }
        public string fieldValueSearchString { get; set; }
        public List<string> listItemIds { get; set; }

        /// <summary>
        /// Prop to get/set listItem values
        /// </summary>
        public List<string> listItemValues { get; set; } = new List<string>();

        public bool isListType()
        {
            return this.fieldType == "List";
        }
    }

    public class UserSearchResult
    {
        public int totalUserCount { get; set; }
        public int inactiveUserCount { get; set; }
        public int unlicensedUserCount { get; set; }
        public List<UserDetails> userDetails { get; set; }
    }

    public class UserDetails
    {

        public int userId { get; set; }
        public string userName { get; set; }
        public string userFirstName { get; set; }
        public string userLastName { get; set; }
        public string email { get; set; }
        public string mobileNumber { get; set; }
        public string profilePic { get; set; }
        public string userContexts { get; set; }
        public int status { get; set; }
        public List<OrganizationMetaFieldBase> userFields { get; set; }
        public DateTime? createdOn { set; get; }
        public decimal? skillScore { get; set; }
        public string userPreferredLanguage { get; set; }
    }

    public class SortableUserDetails
    {
        public UserDetails userDetails { get; set; }
        public string sortByField { get; set; }
        public decimal? sortByDecimalField { get; set; }
    }

    public class UnUsedAccounts
    {
        public int? sessionUserId { get; set; }
        public int userId { get; set; }
    }

    /// <summary>
    /// class for user with enrollment detail
    /// </summary>
    public class UserWithEnrollmentDetail : UserDetails
    {
        /// <summary>
        /// enrollment detail
        /// </summary>
        public EnrollmentDetail EnrollmentDetail { get; set; }

        /// <summary>
        /// Constructor
        /// </summary>
        /// <param name="userDetails"></param>
        /// <param name="enrollmentDetail"></param>
        public UserWithEnrollmentDetail(UserDetails userDetails, EnrollmentDetail enrollmentDetail)
        {
            this.userId = userDetails.userId;
            this.userName = userDetails.userName;
            this.userFirstName = userDetails.userFirstName;
            this.userLastName = userDetails.userLastName;
            this.email = userDetails.email;
            this.mobileNumber = userDetails.mobileNumber;
            this.profilePic = userDetails.profilePic;
            this.userContexts = userDetails.userContexts;
            this.status = userDetails.status;
            this.userFields = userDetails.userFields;
            this.createdOn = userDetails.createdOn;
            this.skillScore = userDetails.skillScore;
            this.userPreferredLanguage = userDetails.userPreferredLanguage;
            this.EnrollmentDetail = enrollmentDetail;
        }
    }

    /// <summary>
    /// Class for reportees search result
    /// </summary>
    public class ReporteesSearchResult
    {
        /// <summary>
        /// Total user count
        /// </summary>
        public int TotalUserCount { get; set; }
        /// <summary>
        /// inactive users count
        /// </summary>
        public int InactiveUserCount { get; set; }
        /// <summary>
        /// user details
        /// </summary>
        public List<UserWithEnrollmentDetail> UserDetails { get; set; }
    }

    /// <summary>
    /// model for user search result with meeting details
    /// </summary>
    public class UserSearchResulForMeeting
    {
        /// <summary>
        /// user search result
        /// </summary>
        public UserSearchResult UserSearchResult { get; set; }
        /// <summary>
        /// Un available user ids
        /// </summary>
        public List<int> UnAvailableUserIds { get; set; }
    }
}