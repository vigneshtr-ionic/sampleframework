using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;
using System.Web.Helpers;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Models;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.Models.UserSession;

namespace WebApiService.DTOs.Common
{
    public class UserWithRole
    {
        public int UserId { get; set; }

        public string RoleName { get; set; }
    }

    public class Reportee : UserWithRole
    {
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string profilePic { get; set; }
        public int managerTypeId { get; set; }
        /// <summary>
        /// User Name of the Reportee
        /// </summary>
        public string UserName { get; set; }

        /// <summary>
        /// UserStatus of the reportees
        /// </summary>
        public int UserStatus { get; set; }
    }

    [Serializable]
    public class User : UserWithRole
    {
        [FormulaInjectionValidtor]
        public string UserName { get; set; }
        [FormulaInjectionValidtor]
        public string FirstName { get; set; }
        [FormulaInjectionValidtor]
        public string LastName { get; set; }
        [FormulaInjectionValidtor]
        public string Email { get; set; }
        public string mobileNumber { get; set; } = "";
        public string userFullName { get; set; }
        public int userStatus { get; set; }
        public string contexts { get; set; }
        public string ProfilePic { get; set; }
        public string userProfileLinks { get; set; }
        public string consumableProfileLink { get; set; }
        public string profileUrl { get; set; }
        public string impersonatingUserName { get; set; } // this will be user when unimpersonate is called
        public int impersonatingUserId { get; set; } // this will be user when unimpersonate is called
        public DateTime createdOn { get; set; }
        public string userPreferredLanguage { get; set; }
        /*public List<string> privateDocumentLinks { get; set; }
        public List<UserPrivateDocuments> privateDocumentList { get; set; }*/
        public UserProfileUrlInfo userProfileUrlInfo { get; set; } = new UserProfileUrlInfo();
        public User()
        {
            /* privateDocumentLinks = new List<string>();
             privateDocumentList = new List<UserPrivateDocuments>();*/
        }
        public bool hasLearnerContext()
        {
            return this.contexts.Contains(Convert.ToString((int)UserContexts.LEARNER));
        }
    }

    public class UserWithMetaData : User
    {
        public List<User_Meta_Data> userMetaDataItems { get; set; } = new List<User_Meta_Data>();
        public DateTime? userCourseEndDate { set; get; }
        public int ReasonCode {get; set;}
        public virtual void addProps(Dictionary<string, string> obj)
        {

        }

    }
    public class UserImportResponse
    {
        public DisprzError Error { get; set;}
        public List<UserWithMetaData> Users { get; set; }
    }

    public class UserDetailsForImportRequest
    {
        public List<int> UserIds { get; set; }
        public int AdminUserId { get; set; }
        public int ModuleId { get; set; }
        public bool FilterModuleUsers { get; set; }
        public bool ForAllUsers { get; set; }
        public int BatchId { get; set; }
    }

    public class UserWithMetaDataDetails : UserWithMetaData
    {
        public string userMetaDataItemsJson { get; set; }
    }
    public class UserInfoForRole : UserWithMetaData
    {
        public decimal userRating { set; get; } = 0;

        public override void addProps(Dictionary<string, string> obj)
        {
            base.addProps(obj);
            obj["userRating"] = this.userRating.ToString();
        }
    }

    public class UserAdministrationData
    {
        public List<OrganizationMetaFieldWithValuesSummary> organizationMetaFields { get; set; }
        public List<UserContextPermissions> contextPermissionsList { get; set; }
        public List<ManagerType> ManagerTypes { get; set; } = new List<ManagerType>();

        public UserAdministrationData()
        {
            this.organizationMetaFields = new List<OrganizationMetaFieldWithValuesSummary>();
            this.contextPermissionsList = new List<UserContextPermissions>();
        }
    }

    public class ManagerType
    {
        public int Id { get; set; }
        public string Name { get; set; }
    }

    public class guestUserRequest : UserInfo
    {
        public int sessionId { get; set; }
        public int guestUrl { get; set; }
        public int moduleId { get; set; }
        public string gameinarSessionId { get; set; }
        public int batchId { get; set; }
        public string dbPointer { get; set; }
        public bool isMobileDevice { get; set; }
        public bool isIOS { get; set; }
    }
    public class guestUserResponse
    {
        public int userStatus { get; set; }
        public string guestUrl { get; set; }
        public int failureCode { get; set; }
        public string appStoreUrl { get; set; }
        public string playStoreUrl { get; set; }
        public string androidPackageName { get; set; }

    }

    public class UserBaseClass
    {
        public int UserId { get; set; }
        public string UserName { get; set; }
        public string FirstName { get; set; }
        public string LastName { get; set; }
        public string Email { get; set; }
        public int Status { get; set; }
        public List<OrganizationMetaField> organizationalMetaDataFields { get; set; } = new List<OrganizationMetaField>();
        public string DisplayName { get; set; }
        /// <summary>
        /// Language preference by the user
        /// </summary>
        public string userPreferredLanguage { get; set; }
    }

    public class OrgUser : UserBaseClass
    {
        public int managerType { get; set; }
        public string userImage { get; set; }
    }
    public class MinimalisticUser : UserBaseClass
    {
        public string dbPointer { get; set; }
        public string UserImage { get; set; }
        public string contexts { get; set; }

        public bool isSkillMaster()
        {
            return contexts.Contains(Convert.ToString((int)UserContexts.SKILLMASTER));
        }
        public bool isLearner()
        {
            return contexts.Contains(Convert.ToString((int)UserContexts.LEARNER));
        }
        public bool doesUserhasAdminRights()
        {
            return contexts.Contains(Convert.ToString((int)UserContexts.ADMIN)) ||
                   contexts.Contains(Convert.ToString((int)UserContexts.K12ADMIN));
        }

        public string getEncryptedUserRefString()
        {
            var userRef = new UserRefRequest
            {
                dbPointer = dbPointer,
                userId = UserId,
                generatedOn = DateTime.UtcNow.AddMilliseconds(new Random().Next(0, 60000))
            };
            return userRef.getEncryptedForm();
        }

        public List<UserPermission> getProductPermissions(Skilltron_ClientConnection db)
        {
            return (from dbPermissions in db.User_Product_Permissions
                    where dbPermissions.User_Id == UserId
                    select new UserPermission
                    {
                        permissionId = dbPermissions.User_Role_Permission_Id,
                        level = dbPermissions.Constants_Role_Permissions.User_Role_Permission_Level,
                        clientSegment = dbPermissions.Constants_Role_Permissions.User_Role_Permission_Segment,
                        context = dbPermissions.Constants_Role_Permissions.User_Role_Permission_Context_Id
                    }).ToList();
        }
        public bool isTeacher() // This will not be used as this code is not going to be served to Education anymore
        {
            return true;
        }

    }

    public class ResetPasswordRequest
    {
        public string userInfo { get; set; }
        public string password { get; set; }
    }
    public class UserInfo : AuthenticatedUser
    {
        public List<OrganizationMetaField> organizationalMetaDataFields { get; set; } = new List<OrganizationMetaField>();
        public int userStatus { get; set; } = 1;
        public int? Created_By { get; set; }
        public int? Creation_Source { get; set; } = (int)UserCreationSourceTypes.Manual;
        public string userFullName { get; set; }
        public int authType { get; set; } = 1; // Setting product login as default for (new) users
        public bool notifyUser { get; set; } = false;
        public List<OrgUser> Reportees { get; set; } = new List<OrgUser>();
        public List<OrgUser> Managers { get; set; } = new List<OrgUser>();
        public List<AdminUserDataAccessRestrictions> adminRestrictionsData { get; set; } = new List<AdminUserDataAccessRestrictions>();
        public bool triggerDefaultSkillAssignment { get; set; } = true;
        public bool isUserCreationRequest { get; set; }
        public bool isUserAttributeChanged { get; set; }
        public bool isUserStatusChanged { get; set; }
        public List<UserAttributeChange> userAttributeChanges { get; set; } = new List<UserAttributeChange>();
        public List<UserAttributeChange> userAttributeChangesForCache { get; set; } = new List<UserAttributeChange>();
        /// <summary>
        /// Headline about the user profile
        /// </summary>
        public string ProfileHeadline { get; set; }
        /// <summary>
        /// A brief description about the user profile
        /// </summary>
        public string ProfileDescription { get; set; }
        public static bool isPasswordDifferentFromUsername(string userName, string password)
        {
            //Create a collection of all of the 3-character substrings
            List<string> substrings = new List<string>();
            for (int i = 0; i < userName.Length - 2; i++)
            {
                substrings.Add(userName.Substring(i, 3));
            }
            //Checks if the new password contains any of the 3-character subsets
            return !substrings.Any(s => password.ToLower().Contains(s.ToLower()));
        }
        public bool triggerWelcomeEmail { get; set; }
        public string userLicenseValue { get; set; }
        public DateTime? updatedOn { get; set; }
    }
    public class UserInfoWithRestrictedUdfs : UserInfo
    {
        public List<string> restrictedUdfs { get; set; }
        /// <summary>
        /// List of system defined fiels which changed
        /// </summary>
        public List<string> systemDefinedFieldChanged { get; set; }
    }

    public class BulkUserOperationRequest
    {
        public List<UserInfo> users { get; set; }
        public string reportEmail { get; set; }
    }

    public class ChangePasswordInfo : UserInfo
    {
        public string oldPassword { get; set; }
    };

    public class UserNameChangeDTO : UserInfo
    {
        public string oldUserName { get; set; }
        public string newUserName { get; set; }
    };

    public class ParentUserInfo : UserInfo
    {
        public string studentUserName { get; set; }
    }
    public class UserDeleteResponse
    {
        public bool executed { get; set; }
        public List<int> deletedUsers { get; set; }
        public List<MinimalisticUser> presenterInLiveModuleUsers { get; set; }
        public List<int> evaluatorIn360FeedbackUsers { get; set; }
        public List<MinimalisticUser> assignmentGradedUsers { get; set; }
        public string AdminUserNameIfExists { get; set; }
    }

    public class UserContextPermissions
    {
        public int contextTypeId { get; set; }
        public string contextName { get; set; }
        public List<UserPermission> permissions { get; set; } = new List<UserPermission>();
    }

    public class ImportUserResult
    {
        public List<UserInfo> ImportedUsers { get; set; }
        public List<UserInfo> DuplicateUsers { get; set; }
    }

    public class AdminUserDataAccessRestrictions
    {
        public int userId { get; set; }
        public int fieldId { get; set; }
        public int listItemId { get; set; }
    }

    public class UserProfileUrlInfo
    {
        public ProfileLink profileDocumentLink { get; set; }
        public List<ProfileLink> privateDocumentLinks { get; set; }

        public UserProfileUrlInfo()
        {
            privateDocumentLinks = new List<ProfileLink>();
        }

        public UserProfileUrlInfo(string jsonData)
        {
            privateDocumentLinks = new List<ProfileLink>();
            var profileInfo = Json.Decode(jsonData);
            this.profileDocumentLink = new ProfileLink(profileInfo.profileDocumentLink);

            var privateLinks = profileInfo.privateDocumentLinks;
            // construct this.privateDocumentLinks using data inside profileInfo.privateDocumentLinks
            if (privateLinks != null)
            {
                foreach (var privateLink in privateLinks)
                {
                    var profileLink = new ProfileLink(privateLink);
                    this.privateDocumentLinks.Add(profileLink);
                }
            }
        }

        public string toJSONData()
        {
            List<string> privateLinks = new List<string>();
            foreach (var privateDocumentLink in privateDocumentLinks)
            {
                privateLinks.Add(privateDocumentLink.url);
            }
            Object userProfileObject = new
            {
                profileDocumentLink = (profileDocumentLink != null) ? profileDocumentLink.url : "",
                privateDocumentLinks = privateLinks
            };
            string userProfileLinkString = Json.Encode(userProfileObject);
            return userProfileLinkString;
        }
    }

    public class ProfileLink
    {
        public string url { get; set; }
        public string consumableUrl { get; set; }
        public string getConsumableUrl()
        {
            var url = !String.IsNullOrEmpty(this.url) && !this.url.StartsWith("http")
                ? AppHelpers.getIoHelper().getSharedAccessUrl(this.url) : this.url;
            return url;
        }

        public ProfileLink()
        {
        }

        public ProfileLink(string url)
        {
            this.url = url;
            this.consumableUrl = this.getConsumableUrl();
        }

    }

    public class UserRefRequest
    {
        public int userId { get; set; }
        public string dbPointer { get; set; }
        public DateTime generatedOn { get; set; } = DateTime.UtcNow;
        public int impersonatedBy { get; set; } = 0;

        public string getEncryptedForm()
        {
            var stringToEncrypt = $"{this.userId}+{this.dbPointer}+{generatedOn}+{impersonatedBy}";
            string userRefData = CryptoHelper.Encrypt(stringToEncrypt, "");
            //Saving the Key to redis so that it expires in 5 minutes
            RedisHelper.saveItem(userRefData, DateTime.UtcNow.ToString(), new TimeSpan(0, 5, 0));
            return userRefData;
        }

        public static UserRefRequest getUserRefObject(string encryptedRefString)
        {
            if (String.IsNullOrEmpty(encryptedRefString))
            {
                throw new Exception("UserRefRequest cannot be constructed from an Empty String input.");
            }
            var decryptedString = CryptoHelper.Decrpt(encryptedRefString);
            var parts = decryptedString.Split('+');
            if (parts.Length != 3 && parts.Length != 4)
            {
                throw new Exception(encryptedRefString + " is not a valid input for UserRefRequest object.");
            }
            return new UserRefRequest
            {
                userId = Convert.ToInt32(parts[0]),
                dbPointer = parts[1],
                generatedOn = Convert.ToDateTime(parts[2]),
                impersonatedBy = parts.Length == 4 ? Convert.ToInt32(parts[3]) : 0
            };
        }
    }

    public class UserRefResponse : UserRefRequest
    {
        public int authType { get; set; }
        public string oAuthUrl { get; set; }
        public List<string> permittedReferrers { get; set; }
        public AuthResponse authResponse { get; set; } = new AuthResponse();

        public UserRefResponse()
        {
            this.permittedReferrers = new List<string>();
        }
    }

    public class WelcomeEmailData
    {
        public int userId { get; set; }
        public string dbPointer { get; set; }
        public string identifier { get; set; }
        public DateTime generatedOn { get; set; } = DateTime.UtcNow;
        public int expiry { get; set; } = 1440; // link will be valid for 24 hours. Can be read from db later on
    }

    public class WelcomeUserEmailDTO : UserInfo
    {
        public string clientName { get; set; }
        public string clientWebUrl { get; set; }
        public string clientAndroidAppUrl { get; set; } = String.Empty;

        public string firstTimePasswordResetLink { get; set; }

        public WelcomeUserEmailDTO(string password)
        {
            this.Password = password;
        }
    }

    public class WelcomeUserSmsDTO : UserInfo
    {
        public string MobileNumber { get; set; }

    }
    public class UnusedUserDTO
    {
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string userName { get; set; }
        public int userId { get; set; }
        public string email { get; set; }
        public int activeUserCount { get; set; }
        public string firstTimePasswordResetLink { get; set; }
        public string clientAndroidAppUrl { get; set; }
        public string userPreferredLanguage { get; set; }
    }


    public class SkillUserSearchRequest
    {
        public List<int> userIdsToExclude { get; set; }
        public List<int> skillIds { get; set; }
    }

    public class SpecificUserSearchRequest
    {
        public List<int> userIdsToExclude { get; set; }
        public List<string> specificRoles { get; set; }

        public List<int> skillIds { get; set; }
    }

    public class UserStatusUpdateRequest
    {
        public List<int> userIds { get; set; }
        public int userStatus { get; set; }
    }

    public class SkillUser : User
    {
        public float searchScore { get; set; }
        public List<string> RoleNames { get; set; }

    }

    public class SkillUserInfo : User
    {
        public List<OrganizationMetaField> organizationalMetaDataFields { get; set; } = new List<OrganizationMetaField>();
        public string userFullName { get; set; }
        public string userImage { get; set; }
        public List<SkillUserInfo> managers { get; set; } = new List<SkillUserInfo>();

    }

    public class UserBasicDetailUpdateDTO
    {
        [Required]
        public int UserId { get; set; }
        [Required]
        public string FirstName { get; set; }
        public string LastName { get; set; }
        [EmailFieldValidator]
        public string Email { get; set; }
        public string mobileNumber { get; set; }
    }
    public class UserProfilePicUpdateDTO
    {
        [Required]
        public string userImage { get; set; }
    }
    public class TriggerEmailForUnusedAccountsDTO
    {
        public UserSearchRequest userSearchRequest { get; set; } = null;
        public List<int> selectedUsers { get; set; } = null;
    }

    public class UserSearchFilter
    {
        public int?[] fieldId { get; set; }
        public string[] fieldValue { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string userName { get; set; }
        public string email { get; set; }
        public string searchText { get; set; }
    }
    /// <summary>
    /// Modal User to map excel row with the auto generated username
    /// </summary>
    public class ExcelUserNameMapper
    {
        /// <summary>
        /// Excel RowId
        /// </summary>
        public int RowId { get; set; }
        /// <summary>
        /// Generated UserName
        /// </summary>
        public string UserName { get; set; }
    }

    /// <summary>
    /// Enum for user enrollment status
    /// </summary>
    public enum EnrollmentStatusCode
    {
        /// <summary>
        /// User can enroll
        /// </summary>
        CAN_ENROLL = 0,
        /// <summary>
        /// User already enrolled to this module/batch
        /// </summary>
        ENROLLED = 1,
        /// <summary>
        /// User is a batch instructor
        /// </summary>
        BATCH_INSTRUCTOR,
        /// <summary>
        /// User is active in single batch
        /// </summary>
        ACTIVE_IN_SINGLE_BATCH,
        /// <summary>
        /// User is active in multiple batch
        /// </summary>
        ACTIVE_IN_MULTI_BATCH,
        /// <summary>
        /// Evaluator of this module
        /// </summary>
        EVALUATOR,
    }

    /// <summary>
    /// Class for enrollemnt detail
    /// </summary>
    public class EnrollmentDetail
    {
        /// <summary>
        /// Enrollment status code
        /// </summary>
        public EnrollmentStatusCode EnrollmentStatusCode { get; set; }
        /// <summary>
        /// Enrolled status message
        /// </summary>
        public string EnrolledStatusMessage { get; set; }
    }

    /// <summary>
    /// Class for users with enrollment details
    /// </summary>
    public class UsersEnrollmentDetail
    {
        /// <summary>
        /// User id
        /// </summary>
        public int UserId { get; set; }
        /// <summary>
        /// User's enrollment details
        /// </summary>
        public EnrollmentDetail EnrollmentDetail { get; set; }
    }
    public class UserInfoSensitive : UserInfo
    {
        public string SaltString { get; set; }
        public bool IsPasswordUpdated { get; set; }
    }
}