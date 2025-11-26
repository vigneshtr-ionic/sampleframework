using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.Models.UserSession;

namespace WebApiService.DTOs.Common
{
    /// <summary>
    /// User creation event dto
    /// </summary>
    public class UserCreationSupplementalActions : UserInfoCommon
    {
        /// <summary>
        /// User's list who created or updated in the action
        /// </summary>
        public List<UserInfo> userInfoList { get; set; }
    }
    /// <summary>
    /// User creation event action dto
    /// </summary>
    public class UserCreationEventActions : UserInfoCommon
    {
        /// <summary>
        /// Created user list 
        /// </summary>
        public List<CreationEventUserList> newUsers { get; set; }
        /// <summary>
        /// Updated user list
        /// </summary>
        public List<CreationEventUserList> updatedUsers { get; set; } 
    }
    /// <summary>
    /// Common properties for action and event dto
    /// </summary>
    public class UserInfoCommon
    {
        /// <summary>
        /// Database pointer value
        /// </summary>
        public string dbPointer { get; set; } = string.Empty;
        /// <summary>
        /// Denotes the hash value
        /// </summary>
        public bool shouldHash { get; set; }
        /// <summary>
        /// Indicates to trigger skill user mapping on user creation/updation
        /// </summary>
        public bool toTriggerSkillMapping { get; set; } = false;
        /// <summary>
        /// Check the default skill assignment to be happen
        /// </summary>
        public bool checkDefaultSkillAssignment { get; set; } = false;
        /// <summary>
        /// access token string value
        /// </summary>
        public string accessTokenString { get; set; }
    }

    /// <summary>
    /// Creation event dto user list
    /// </summary>
    public class CreationEventUserList : MinimalisticUser
    {
        /// <summary>
        /// User atttribute changes value
        /// </summary>
        public List<UserAttributeChange> userAttributeChanges { get; set; } = new List<UserAttributeChange>();
        /// <summary>
        /// User attribute changes value for cache update
        /// </summary>
        public List<UserAttributeChange> userAttributeChangesForCache { get; set; } = new List<UserAttributeChange>();

        /// <summary>
        /// Indicates user status
        /// </summary>
        public int userStatus { get; set; }
        /// <summary>
        /// Denotes notification send to the user
        /// </summary>
        public bool notifyUser { get; set;} = false;
        /// <summary>
        /// Denotes trigger skill mapping assignment
        /// </summary>
        public bool triggerDefaultSkillAssignment { get; set; } = true;
        /// <summary>
        /// Indicates to trigger welcome email
        /// </summary>
        public bool triggerWelcomeEmail { get; set; }
        /// <summary>
        /// Password for the user
        /// </summary>
        public string password { get; set; }
        /// <summary>
        /// MobileNumber for the user
        /// </summary>
        public string mobileNumber { get; set; }
        /// <summary>
        ///  Indicates whether an user's status changed
        /// </summary>
        public bool isUserStatusChanged { get; set; }
        /// <summary>
        /// Method to check learner context
        /// </summary>
        /// <returns></returns>
        public bool hasLearnerContext()
        {
            return this.contexts.Contains(Convert.ToString((int)UserContexts.LEARNER));
        }
    }
}