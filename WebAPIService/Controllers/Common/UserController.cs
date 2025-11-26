using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Dapper.TypeHandlers;
using DisprzCommonLibrary.DbHelper.Interfaces;
using DisprzCommonLibrary.Extensions;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using DisprzLibrary.NetFramework.Filters;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.Entity;
using System.Data.SqlClient;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Runtime.Remoting.Messaging;
using System.Text;
using System.Text.Json.Serialization;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authentication.AuthManagers;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Authorization.Admin;
using WebApiService.AppClasses.Authorization.User;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification;
using WebApiService.AppClasses.SMS;
using WebApiService.AppClasses.WhatsApp;
using WebApiService.DbModels;
using WebApiService.DTOs.Admin;
using WebApiService.DTOs.Admin.UserDeviceNotification;
using WebApiService.DTOs.Chats;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.K12;
using WebApiService.DTOs.Leaderboard;
using WebApiService.DTOs.LearnerWallet;
using WebApiService.DTOs.Notification;
using WebApiService.DTOs.quiz;
using WebApiService.DTOs.SMS;
using WebApiService.DTOs.SSO;
using WebApiService.Errors;
using WebApiService.Models;
using WebApiService.Models.Customer;
using WebApiService.Models.TodoFilters;
using WebApiService.Models.UserSession;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using CommonModels = DisprzCommonLibrary.Models.Common;
using JsonConverter = System.Text.Json.Serialization.JsonConverter;
using NativeApps = DisprzCommonLibrary.Models.NativeApps;
using WebApiServiceExtensions = DisprzCommonLibrary.Extensions.EncodingExtensions;

namespace WebApiService.Controllers.Common
{
    [SkilltronAuthFilter]
    public class UserController : AppApiController
    {
        readonly IDapperHelper _dapperHelper;
        readonly ISqlFileHelper _sqlFileHelper;
        public UserController(IDapperHelper dapperHelper, ISqlFileHelper sqlFileHelper)
        {
            _dapperHelper = dapperHelper;
            _sqlFileHelper = sqlFileHelper;
        }
        [HttpPost, Route("api/user/getAllUsers")]
        public List<Dictionary<string, string>> getAllUsers(List<int> userIdsToExclude)
        {
            int totalCount = 0;
            return DBEntityHelper.getAllUsers(Db, dbPointer, userIdsToExclude, out totalCount);
        }

        [HttpGet, Route("api/user/getAllUsersMinimalInfo")]
        public List<Dictionary<string, string>> getAllUsersMinimalInfo()
        {
            var allLearners = (from user in Db.Users
                               select new UserWithMetaData
                               {
                                   RoleName = user.Role_Name,
                                   contexts = user.User_Contexts,
                                   UserId = user.User_Id,
                                   // userMetaDataItems = user.User_Meta_Data.ToList(),
                                   UserName = user.User_Name,
                                   FirstName = user.First_Name,
                                   LastName = user.Last_Name,
                                   Email = user.Email,
                                   ProfilePic = user.Profile_Pic
                               }).ToList();
            var ioHelper = AppHelpers.getIoHelper();

            List<Dictionary<string, string>> usersList = new List<Dictionary<string, string>>();
            allLearners.ForEach(user =>
            {

                user.ProfilePic = ioHelper.getAbsoluteUrl(user.ProfilePic, false);

                var userInfo = new Dictionary<string, string>
                {
                    {"userId", user.UserId.ToString()},
                    {"userName", user.UserName},
                    {"userFullName", user.FirstName + " " + user.LastName},
                    {"contexts", user.contexts },
                    {"userEmail", user.Email},
                    {"roleName", user.RoleName },
                    {"userImage",user.ProfilePic }, // Client expects like this. can be unified.
                    {"profilePic", user.ProfilePic }, // Client expects like this. can be unified.
                };
                usersList.Add(userInfo);

            });

            return usersList;
        }

        [HttpGet, Route("api/user/getManagerTypeDefinitions")]
        public List<ManagerTypeDefinition> getManagerTypeDefinitions()
        {
            return DBEntityHelper.getManagerTypeDefinitions(Db);
        }

        [HttpPost, Route("api/user/getUsersUnderProgram/{programId}")]
        public List<Dictionary<string, string>> getUsersUnderProgram(int programId, List<int> userIdsToExclude)
        {
            List<UserWithMetaData> usersToShow;
            usersToShow = (from user in Db.Users
                           join skillUserMapping in Db.Skill_Users_Mapping on user.User_Id equals skillUserMapping.User_Id into
                               skillUserMappings
                           from skUserMapping in skillUserMappings.DefaultIfEmpty()
                           join skill in Db.Skills on skUserMapping.Skill_ID equals skill.Skill_ID
                           where skill.Program_Id == programId
                           where !userIdsToExclude.Contains(user.User_Id)
                           select new UserWithMetaData
                           {

                               UserId = user.User_Id,
                               userMetaDataItems = user.User_Meta_Data.ToList(),
                               UserName = user.User_Name,
                               FirstName = user.First_Name,
                               LastName = user.Last_Name,
                               Email = user.Email
                           }).ToList().DistinctBy(a => a.UserId).ToList();
            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, usersToShow, Db);
            return usersList;
        }
        [HttpGet, Route("api/user/getPendingSurveys")]
        public List<SurveyTemplate> getPendingSurveys()
        {
            return DBEntityHelper.getPendingSurveys(userId, dbPointer);
        }
        [HttpGet, Route("api/user/saveOfflineLog/{contextId}/{contextType}")]
        public bool saveOfflineDownloadLog(int contextId, int contextType)
        {
            DBEntityHelper.saveDownloadLog(Db, new UserResourceDownloadLogEntity
            {
                userId = userId,
                downloadContextId = contextId,
                downloadContextType = contextType
            });
            return true;
        }
        [HttpPost, Route("api/user/getUsersUnderSkills/{programId}")]
        public List<Dictionary<string, string>> getUsersUnderSkills(int programId, SkillUserSearchRequest searchRequest)
        {
            var users = (from user in Db.Users
                         join skillUserMapping in Db.Skill_Users_Mapping on user.User_Id equals skillUserMapping.User_Id into
                             skillUserMappings
                         from skUserMapping in skillUserMappings.DefaultIfEmpty()
                         join skill in Db.Skills on skUserMapping.Skill_ID equals skill.Skill_ID
                         where skill.Program_Id == programId && searchRequest.skillIds.Contains(skill.Skill_ID)
                         where !searchRequest.userIdsToExclude.Contains(user.User_Id)
                         select new UserWithMetaData
                         {
                             UserId = user.User_Id,
                             userMetaDataItems = user.User_Meta_Data.ToList(),
                             UserName = user.User_Name,
                             FirstName = user.First_Name,
                             LastName = user.Last_Name,
                             Email = user.Email
                         }).ToList().DistinctBy(a => a.UserId).ToList();

            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, users, Db);
            return usersList;
        }

        [HttpPost, Route("api/user/getUsersUnderRoles/{programId}")]
        public List<Dictionary<string, string>> getUsersUnderRoles(int programId, SpecificUserSearchRequest searchRequest)
        {
            List<UserWithMetaData> users;
            users = (from batchUserMapping in Db.Batches_User_Mapping
                     where batchUserMapping.Batches.Courses.Program_Id == programId &&
                         searchRequest.specificRoles.Contains(batchUserMapping.User_Role_Name) &&
                         searchRequest.skillIds.Contains(batchUserMapping.Batches.Courses.Course_Id) &&
                         !searchRequest.userIdsToExclude.Contains(batchUserMapping.User_Id)
                     select new UserWithMetaData
                     {
                         UserId = batchUserMapping.Users.User_Id,
                         userMetaDataItems = batchUserMapping.Users.User_Meta_Data.ToList(),
                         UserName = batchUserMapping.Users.User_Name,
                         FirstName = batchUserMapping.Users.First_Name,
                         LastName = batchUserMapping.Users.Last_Name,
                         Email = batchUserMapping.Users.Email,
                         RoleName = batchUserMapping.User_Role_Name
                     }).ToList().DistinctBy(a => a.UserId).ToList();

            var courseUsers = (from courseUserMapping in Db.Course_User_Mapping
                               where courseUserMapping.Courses.Program_Id == programId &&
                                   searchRequest.specificRoles.Contains(courseUserMapping.User_Role_Name) &&
                                   searchRequest.skillIds.Contains(courseUserMapping.Courses.Course_Id) &&
                                   !searchRequest.userIdsToExclude.Contains(courseUserMapping.User_Id)
                               select new UserWithMetaData
                               {
                                   UserId = courseUserMapping.Users.User_Id,
                                   userMetaDataItems = courseUserMapping.Users.User_Meta_Data.ToList(),
                                   UserName = courseUserMapping.Users.User_Name,
                                   FirstName = courseUserMapping.Users.First_Name,
                                   LastName = courseUserMapping.Users.Last_Name,
                                   Email = courseUserMapping.Users.Email,
                                   RoleName = courseUserMapping.User_Role_Name
                               }).ToList().DistinctBy(a => a.UserId).ToList();
            users.AddRange(courseUsers);
            users = users.DistinctBy(a => a.UserId).ToList();

            users = (from skillUserMapping in Db.Skill_Users_Mapping
                     where skillUserMapping.Skills.Program_Id == programId &&
                         searchRequest.specificRoles.Contains(skillUserMapping.Skill_User_Role_Name) &&
                         searchRequest.skillIds.Contains(skillUserMapping.Skill_ID) &&
                         !searchRequest.userIdsToExclude.Contains(skillUserMapping.User_Id)
                     select new UserWithMetaData
                     {
                         UserId = skillUserMapping.Users.User_Id,
                         userMetaDataItems = skillUserMapping.Users.User_Meta_Data.ToList(),
                         UserName = skillUserMapping.Users.User_Name,
                         FirstName = skillUserMapping.Users.First_Name,
                         LastName = skillUserMapping.Users.Last_Name,
                         Email = skillUserMapping.Users.Email,
                         RoleName = skillUserMapping.Skill_User_Role_Name
                     }).ToList().DistinctBy(a => a.UserId).ToList();

            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, users, Db);
            return usersList;
        }

        [HttpGet, Route("api/user/getUsersUnderRole/{roleName}")]
        public List<Dictionary<string, string>> getUsersUnderRole(string roleName)
        {
            return DBEntityHelper.getUsersUnderRole(Db, dbPointer, roleName);
        }

        [HttpGet, Route("api/user/getAllLearnersUnderModule/{moduleId}")]
        public List<Dictionary<string, string>> getAllLearnersUnderModule(int moduleId)
        {
            var allLearnersUnderModule = (from user in Db.Users
                                          from moduleAudience in Db.Module_Audiences
                                          join userrole in Db.User_Roles
                                              on user.Role_Name equals userrole.User_Role_Name
                                          where userrole.User_Role_Permission_Id == 3 &&
                                                moduleAudience.Module_ID.Equals(moduleId) &&
                                                moduleAudience.User_Id.Equals(user.User_Id)
                                          select new UserWithMetaData
                                          {
                                              UserId = user.User_Id,
                                              userMetaDataItems = user.User_Meta_Data.ToList(),
                                              UserName = user.User_Name,
                                              FirstName = user.First_Name,
                                              LastName = user.Last_Name,
                                              Email = user.Email
                                          }).ToList();

            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, allLearnersUnderModule, Db);
            return usersList;
        }

        [HttpPost, Route("api/user/updateUserProfile")]
        public string updateUserProfile(AuthenticatedUser userProfileInfo)
        {
            userProfileInfo.UserId = userId;
            var userObject = Db.Users.Find(userId);

            userObject.First_Name = userProfileInfo.FirstName;
            userObject.Last_Name = userProfileInfo.LastName;
            userObject.Email = userProfileInfo.Email;
            userObject.Password = CryptoHelper.Encrypt(userProfileInfo.Password, "");
            if (!String.IsNullOrEmpty(userProfileInfo.UserImage))
            {
                string fileName = Guid.NewGuid().ToString();
                AppHelpers.saveDataUriToFile(userProfileInfo.UserImage, "UserProfileImages", new Size(100, 100),
                    $"{fileName}_th.jpg");
                userObject.Profile_Pic = AppHelpers.saveDataUriToFile(userProfileInfo.UserImage, "UserProfileImages",
                    new Size(0, 0), $"{fileName}.jpg");
            }

            using (var masterDb = new SkilltronMasterEntities())
            {
                var masterUser = (from masterusers in masterDb.User_Collection
                                  where masterusers.User_Id == userProfileInfo.UserId
                                        && masterusers.DB_Pointer == userObject.Organization_Identifier
                                  select masterusers).FirstOrDefault();
                if (masterUser == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No user found with userId: {userProfileInfo.UserId}");
                }
                masterUser.Email = userProfileInfo.Email;
                masterUser.First_Name = userProfileInfo.FirstName;
                masterUser.Last_Name = userProfileInfo.LastName;
                masterUser.Password = CryptoHelper.Encrypt(userProfileInfo.Password, "");
                masterDb.SaveChanges();
            }
            Db.SaveChanges();

            var authRepo = new AuthRepository();
            var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
            var userIdentity = authRepo.getUserIdentity(currentSessionIdentifier);
            userIdentity.User.FirstName = userObject.First_Name;
            userIdentity.User.LastName = userObject.Last_Name;
            userIdentity.User.Email = userObject.Email;
            // userIdentity.User.Password = userObject.Password;
            userIdentity.User.UserImage = userObject.Profile_Pic;
            authRepo.updateUserProfileFromUserSessionIdentity(userIdentity, currentSessionIdentifier);
            return AppHelpers.getIoHelper().getAbsoluteUrl(userObject.Profile_Pic, false);
        }

        [HttpPost, Route("api/user/profile-image")]
        public string updateUserProfileImage(UserProfilePicUpdateDTO request)
        {
            var authRepo = new AuthRepository();
            var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
            var userIdentity = authRepo.getUserIdentity(currentSessionIdentifier);

            var userObject = Db.Users.Find(userIdentity.User.UserId);

            if (!String.IsNullOrEmpty(request.userImage))
            {
                string fileName = Guid.NewGuid().ToString();
                AppHelpers.saveDataUriToFile(request.userImage, "UserProfileImages", new Size(100, 100),
                    $"{fileName}_th.jpg");
                userObject.Profile_Pic = AppHelpers.saveDataUriToFile(request.userImage, "UserProfileImages",
                    new Size(0, 0), $"{fileName}.jpg");
            }

            Db.SaveChanges();

            userIdentity.User.UserImage = userObject.Profile_Pic;
            authRepo.updateUserProfileFromUserSessionIdentity(userIdentity, currentSessionIdentifier);
            return AppHelpers.getIoHelper().getAbsoluteUrl(userObject.Profile_Pic, false);
        }

        //[DoesUserHasAdminContext]
        ///TODO: we should accept a true for false for Admin screen and my profile based on that we should validate the admin access
        [HttpGet, Route("api/user/getConfigurationDataForUserAdministration")]
        public UserAdministrationData getConfigurationDataForUserAdministration([FromUri] bool toIncludeSensitiveFields = false)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            UserAdministrationData response = new UserAdministrationData
            {
                organizationMetaFields = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, false, toIncludeSensitiveFields)
            };

            //Fill the users
            var allRolesandPermissions = (from userContext in Db.Constants_User_Contexts
                                          join tempProductLevelRole in Db.Constants_Role_Permissions
                                              on userContext.User_Context_Id equals tempProductLevelRole.User_Role_Permission_Context_Id
                                              into productLevelRolesTempSet
                                          from productLevelRole in productLevelRolesTempSet
                                              .Where(p => p.User_Role_Permission_Segment.Equals("Corporate")
                                                          && p.User_Role_Permission_Level.Equals("Product")).DefaultIfEmpty()
                                          where userContext.User_Context_Segment == "Corporate"
                                          select new
                                          {
                                              userContext.User_Context_Id,
                                              userContext.User_Context_Name,
                                              permissionId = productLevelRole != null ? productLevelRole.User_Role_Permission_Id : 0,
                                              permissionName = productLevelRole != null ? productLevelRole.User_Role_Permission_Name : "",
                                          }).ToList();
            foreach (var roleandPermission in allRolesandPermissions)
            {
                UserContextPermissions detail =
                    response.contextPermissionsList.Find(r => r.contextName == roleandPermission.User_Context_Name);
                if (detail == null)
                {
                    detail = new UserContextPermissions
                    {
                        contextTypeId = roleandPermission.User_Context_Id,
                        contextName = roleandPermission.User_Context_Name,
                        permissions = new List<UserPermission>()
                    };
                    response.contextPermissionsList.Add(detail);
                }
                detail.permissions.Add(new UserPermission
                {
                    permissionId = roleandPermission.permissionId,
                    permissionName = roleandPermission.permissionName
                });
            }

            response.ManagerTypes = (from type in Db.Manager_Type_Definitions
                                     select new ManagerType
                                     {
                                         Id = type.Manager_Type_Id,
                                         Name = type.Manager_Type_Name
                                     }).ToList();
            return response;
        }

        [HttpGet, Route("api/user/getUserInfo/{inputUserId}")]
        public UserInfo getUserInfo(int inputUserId, [FromUri] bool toIncludeSensitiveFields = false)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            toIncludeSensitiveFields = AccessHelper.DoesUserHasSensitiveFieldAccess() && toIncludeSensitiveFields;
            if (inputUserId != userId && !currUser.doesUserhasAdminRights())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }
            var response = DBEntityHelper.getUserInfo(inputUserId, Db, dbPointer, toIncludeSensitiveFields);
            this.checkAndPopulateMetaFieldAllowedValues(response.organizationalMetaDataFields);
            // Getting parents information addtionally only for K12
            if (DBEntityHelper.isUserNameEncoded(dbPointer) || DBEntityHelper.isColumnEncryptionEnabled(new Skilltron_ClientConnection(dbPointer)))
            {
                response.FirstName = AppHelpers.toTitleCase(response.FirstName);
                response.LastName = AppHelpers.toTitleCase(response.LastName);
            }
            return response;
        }

        [HttpGet, Route("api/user/getUserDetail/{userId}")]
        public UserInfo getUserDetail(int userId)
        {
            var dbUser = Db.Users.Find(userId);
            if (dbUser == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No User exists with User Id: {userId}");
            }

            UserInfo response = new UserInfo
            {
                UserId = userId,
                Email = dbUser.Email,
                DBPointer = dbUser.Organization_Identifier,
                LastName = dbUser.Last_Name,
                FirstName = dbUser.First_Name,
                UserImage = AppHelpers.getIoHelper().getAbsoluteUrl(dbUser.Profile_Pic, false),
                UserName = dbUser.User_Name
            };
            return response;
        }

        private void checkUserUpdateAccess(UserInfo userInfo)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            if (userInfo != null && userInfo.UserId != userId) // This means they are updating other user. Should have admin rights
            {
                if (!currUser.doesUserhasAdminRights())
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", $"User doesn't have access to Admin Screens.");
                }
                else
                {
                    var isRestrictedAdmin = currUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
                    if (isRestrictedAdmin)
                    {
                        if (userInfo.UserId > 0 && !Db.getAdminRestrictedUsers(userId).Any(a => a.User_Id == userInfo.UserId))
                        {
                            throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", $"User doesn't have access to Admin Screens.");
                        }
                        ///need to check allowed values in the udfs. for that restricted user
                        if (!isValidRestrictedUserUpdate(userInfo))
                        {
                            throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", $"User doesn't have access to Admin Screens.");
                        }
                    }

                }
            }
        }

        /// <summary>
        /// This method can only update the user basic details such as (Firstname,Lastname,Email and Mobile Number), we created to avoid the updates of unwanted fields and udf cache invalidation on Mobile number update from Disprz App
        /// </summary>
        /// <param name="userInfo"></param>
        /// <returns></returns>
        [HttpPost, Route("api/user/saveBasicUserDetails")]
        public UserBasicDetailUpdateDTO saveBasicUserDetails(UserBasicDetailUpdateDTO userInfo)
        {
            if (!ModelState.IsValid)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Validation failed for some fields. Please check your inputs.");
            }
            checkUserUpdateAccess(new UserInfo { UserId = userInfo.UserId });
            AppHelpers.ValidateRequestforFormulaInjection(userInfo);
            var dbUser = Db.Users.Find(userInfo.UserId);
            if (dbUser == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "User doesn't exist.");
            }
            dbUser.Updated_On = DateTime.UtcNow;
            // Set the properties on the dbUser object
            dbUser.First_Name = userInfo.FirstName;
            dbUser.Last_Name = userInfo.LastName;
            dbUser.Email = userInfo.Email;
            if (userInfo.mobileNumber != null)
            {
                dbUser.Mobile_Number = userInfo.mobileNumber;
            }
            Db.SaveChanges();
            // Begin necessary update on Master DB
            using (var masterDb = new SkilltronMasterEntities(dbPointer))
            {
                var masterDbUser = (from masterUsers in masterDb.User_Collection
                                    where masterUsers.User_Id == userInfo.UserId
                                          && masterUsers.DB_Pointer == dbPointer
                                    select masterUsers).FirstOrDefault();
                if (masterDbUser != null)
                {
                    masterDbUser.First_Name = userInfo.FirstName;
                    masterDbUser.Last_Name = userInfo.LastName;
                    if (userInfo.Email == string.Empty || AppHelpers.IsValidEmail(userInfo.Email))
                    {
                        masterDbUser.Email = userInfo.Email;
                    }
                    masterDb.SaveChanges();
                }
            }
            return userInfo;
        }

        private DisprzError ValidateBasicUserDetails(UserBasicDetailUpdateDTO userInfo)
        {
            if (!string.IsNullOrWhiteSpace(userInfo.FirstName) && !AppHelpers.IsValidName(userInfo.FirstName))
            {
                return APIResponseErrors.DIS_User_003;
            }
            if (!string.IsNullOrWhiteSpace(userInfo.LastName) && !AppHelpers.IsValidName(userInfo.LastName))
            {
                return APIResponseErrors.DIS_User_004;
            }
            if (!string.IsNullOrWhiteSpace(userInfo.Email) && !AppHelpers.IsValidEmail(userInfo.Email))
            {
                return APIResponseErrors.DIS_User_001;
            }
            if (!string.IsNullOrWhiteSpace(userInfo.mobileNumber) && !AppHelpers.IsValidPhoneNumber(userInfo.mobileNumber))
            {
                return APIResponseErrors.DIS_User_002;
            }
            return null;
        }

        [HttpPost, Route("api/user/saveUser")]
        public async Task<UserInfo> saveUser(UserInfo userInfo)
        {
            bool addAdminToAllSkills = false;
            bool.TryParse(Request.GetQueryString("addAdminToAllSkills"), out addAdminToAllSkills);
            bool canUpdateSkillMapping = bool.TryParse(Request.GetQueryString("canUpdateSkillMapping"), out canUpdateSkillMapping) ? canUpdateSkillMapping : false;
            bool toIncludeSensitiveFields = false;
            bool.TryParse(Request.GetQueryString("toIncludeSensitiveFields"), out toIncludeSensitiveFields);
            var isCreation = userInfo.UserId == 0;
            userInfo.UserName = userInfo.UserName.Trim();
            userInfo.FirstName = userInfo.FirstName.Trim();
            userInfo.LastName = userInfo.LastName.Trim();
            userInfo.Email = userInfo.Email.Trim();
            userInfo.mobileNumber = userInfo.mobileNumber.Trim();

            var userbasicInfo = new UserBasicDetailUpdateDTO
            {
                UserId = userInfo.UserId,
                FirstName = userInfo.FirstName,
                LastName = userInfo.LastName,
                Email = userInfo.Email,
                mobileNumber = userInfo.mobileNumber
            };

            var error = ValidateBasicUserDetails(userbasicInfo);
            if (error != null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, error.ErrorCode, error.Message);
            }
            if (userInfo.UserImage.IsValidUrl())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
            }
            checkUserUpdateAccess(userInfo);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

            if (isCreation)
                userInfo.Created_By = userId;
            if (!isCreation)
            {
                if (userInfo.userStatus == (int)UserStatus.INACTIVE)
                {
                    List<ManagerToUsersMapping> userWithReportees = DBEntityHelper.GetUsersWithReportees(Db, new List<int> { userInfo.UserId });
                    if (userWithReportees.Count != 0)
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "USER_HAS_REPORTEES", "User has reportees!");
                }
            }
            bool isSelfUpdateByNonAdmin = false;
            if (userInfo.UserId == userId)
            {
                //Validating whether the user is elevating himself
                bool isAllowed = true;
                string currentContexts = currUser.contexts;
                string updatedContexts = userInfo.contexts;
                if (!currUser.doesUserhasAdminRights())
                {
                    isSelfUpdateByNonAdmin = true;
                }
                if (currentContexts != updatedContexts && !currUser.doesUserhasAdminRights())
                {
                    isAllowed = false;
                }
                if (isAllowed && !AppHelpers.checkProductPermissionChange(currUser.getProductPermissions(Db), userInfo.productPermissions) &&
                    !currUser.doesUserhasAdminRights())
                {
                    isAllowed = false;
                }
                if (!isAllowed)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to Admin Screens.");
                }
                if (!currUser.doesUserhasAdminRights() && DBEntityHelper.checkIfReportingHierarchyChanged(userInfo, Db, userId))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, APIResponseErrors.DIS_Common_009.ErrorCode, APIResponseErrors.DIS_Common_009.Message);
                }

                //Validating whether the user has permission to update their profile
                if (!isCreation && !currUser.doesUserhasAdminRights() && DBEntityHelper.isProfileUpdateRestricted(dbPointer))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to update the profile");
                }
            }
            var beforeUpdateUserInfo = !isCreation ? DBEntityHelper.getUserInfo(userInfo.UserId, Db, dbPointer) : new UserInfo();
            // Check whether user has permissions to provide access
            DBEntityHelper.checkWhetherUserHasProvidingAccessPermission(userInfo.productPermissions, userInfo.contexts, beforeUpdateUserInfo);
            var securitySettingObject =
                DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, Db);
            var securitySetting = AppHelpers.getSecuritySetting(securitySettingObject);
            bool shouldHash = securitySetting != null && securitySetting.isPasswordSalted;
            if (userInfo.UserId != 0 && !string.IsNullOrEmpty(userInfo.Password) && shouldHash)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Malformed request");
            }
            AppHelpers.ValidateRequestforFormulaInjection(userInfo);
            toIncludeSensitiveFields = toIncludeSensitiveFields && AccessHelper.DoesUserHasSensitiveFieldAccess();
            var updatedUserInfo = DBEntityHelper.saveUserInfo(userInfo, dbPointer, shouldHash, false, addAdminToAllSkills, canUpdateSkillMapping, false, isSelfUpdateByNonAdmin, toIncludeSensitiveFields: toIncludeSensitiveFields);

            if (updatedUserInfo == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User with user name {userInfo.UserName} already exists");
            }
            //setting it to true for triggering welcome email to newly created users
            updatedUserInfo.notifyUser = true;
            var userInfoList = new List<UserInfo> { updatedUserInfo };

            await DBEntityHelper.triggerMethodsOnUserCreation(new UserCreationSupplementalActions
            {
                userInfoList = userInfoList,
                dbPointer = dbPointer,
                shouldHash = shouldHash,
                toTriggerSkillMapping = true,
                checkDefaultSkillAssignment = false,
                accessTokenString = accessTokenString
            });
            if (userId == userInfo.UserId)
            {
                var authRepo = new AuthRepository();
                var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
                var userIdentity = authRepo.getUserIdentity(currentSessionIdentifier);
                userIdentity.User.FirstName = updatedUserInfo.FirstName;
                userIdentity.User.LastName = updatedUserInfo.LastName;
                userIdentity.User.Email = updatedUserInfo.Email;
                //userIdentity.User.Password = shoudHash ? "" : AppHelpers.EncodeTo64(updatedUserInfo.Password);
                userIdentity.User.UserImage = updatedUserInfo.UserImage;
                authRepo.updateUserProfileFromUserSessionIdentity(userIdentity, currentSessionIdentifier);
            }
            updateAdminUserData(userInfo);
            if (addAdminToAllSkills && (userInfo.contexts.Contains(Convert.ToString((int)UserContexts.SKILLMASTER)) && userInfo.contexts.Contains(Convert.ToString((int)UserContexts.ADMIN))) && !userInfo.adminRestrictionsData.Any())
            {
                TaskWithContext.Run(() =>
                {
                    DBEntityHelper.addSuperAdminInAllSkills(dbPointer, new List<int> { userInfo.UserId }, currLanguage);
                });
            }

            // if user have only admin access remove the user from team members if exits
            if (!userInfo.contexts.Contains(Convert.ToString((int)UserContexts.SKILLMASTER)) && !userInfo.contexts.Contains(Convert.ToString((int)UserContexts.LEARNER)))
            {
                TaskWithContext.Run(() =>
                {
                    DBEntityHelper.removeUserFromTeams(userInfo.UserId, dbPointer);
                });
            }
            DBEntityHelper.invalidateDefaultUdfFilterForLeaderboardInCache(userInfo.UserId, dbPointer);
            updatedUserInfo.Password = shouldHash ? "" : updatedUserInfo.Password;
            if (DBEntityHelper.isUserNameEncoded(dbPointer) || DBEntityHelper.isColumnEncryptionEnabled(new Skilltron_ClientConnection(dbPointer)))
            {
                updatedUserInfo.FirstName = AppHelpers.toTitleCase(updatedUserInfo.FirstName);
                updatedUserInfo.LastName = AppHelpers.toTitleCase(updatedUserInfo.LastName);
            }
            //Auditlog for user creation/modification/deactivation
            var auditlogEvent = "";
            var performedByUserInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
            var performedByUserName = performedByUserInfo.FirstName + (!string.IsNullOrWhiteSpace(performedByUserInfo.LastName) ? $" {performedByUserInfo.LastName}" : "");
            var actionDetail = "";
            if (isCreation)
            {
                auditlogEvent = AuditLogEvents.USERCREATION.ToString();
                actionDetail = $"User - {userInfo.FirstName} {(!string.IsNullOrWhiteSpace(userInfo.LastName) ? userInfo.LastName : "")} created by {performedByUserName}";
            }
            else
            {
                auditlogEvent = (userInfo.userStatus == 2 ? AuditLogEvents.USERDEACTIVATION : AuditLogEvents.USERMODIFICATION).ToString();
                if (userInfo.userStatus == (int)UserStatus.INACTIVE)
                {
                    actionDetail = $"User - {userInfo.FirstName} {(!string.IsNullOrWhiteSpace(userInfo.LastName) ? userInfo.LastName : "")} deactivated by {performedByUserName}";
                }
                else
                {
                    var terminologyMaster = DBEntityHelper.initTerminology(Db);
                    var beforeUpdateUserContextsList = JsonConvert.DeserializeObject<List<int>>(beforeUpdateUserInfo.contexts);
                    var afterUpdateUserContextsList = JsonConvert.DeserializeObject<List<int>>(userInfo.contexts);

                    var addedUserContexts = afterUpdateUserContextsList.Where(auc => !beforeUpdateUserContextsList.Any(buc => buc == auc)).ToList();
                    var removedUserContexts = beforeUpdateUserContextsList.Where(buc => !afterUpdateUserContextsList.Any(auc => auc == buc)).ToList();

                    var afterUpdateUserPermissions = DBEntityHelper.GetUserPermissions(Db, userInfo.UserId);
                    var addedPermissions = afterUpdateUserPermissions.Where(up => !beforeUpdateUserInfo.productPermissions.Any(bp => bp.permissionId == up.permissionId)).ToList();
                    var removedPermissions = beforeUpdateUserInfo.productPermissions.Where(bp => !afterUpdateUserPermissions.Any(up => up.permissionId == bp.permissionId)).ToList();

                    var addedPermissionNames = addedPermissions.Select(p => terminologyMaster.curateText(p.permissionName, updatedUserInfo.userPreferredLanguage)).ToList();
                    addedPermissionNames.AddRange(addedUserContexts.Select(p => $"{AppHelpers.GetUserContextTypeText(p, terminologyMaster, updatedUserInfo.userPreferredLanguage)} Context").ToList());

                    var removedPermissionNames = removedPermissions.Select(p => terminologyMaster.curateText(p.permissionName, updatedUserInfo.userPreferredLanguage)).ToList();
                    removedPermissionNames.AddRange(removedUserContexts.Select(p => $"{AppHelpers.GetUserContextTypeText(p, terminologyMaster, updatedUserInfo.userPreferredLanguage)} Context").ToList());

                    actionDetail = $"User - {userInfo.FirstName} {(!string.IsNullOrWhiteSpace(userInfo.LastName) ? userInfo.LastName : "")} modified by {performedByUserName}; ";
                    if (addedPermissionNames.Any() || removedPermissionNames.Any())
                    {
                        actionDetail += $"Permissions added - {(addedPermissionNames.Any() ? string.Join(", ", addedPermissionNames) : "None")}; " +
                                        $"Permissions removed - {(removedPermissionNames.Any() ? string.Join(", ", removedPermissionNames) : "None")} ";
                    }
                }
            }
            var auditRequest = new
            {
                auditEvent = auditlogEvent.ToString(),
                auditLogInfo = new
                {
                    userId = userInfo.UserId,
                    actionDetail
                },
                performedBy = userId,
                performedByName = performedByUserName,
                performedOn = DateTime.UtcNow,
                dbPointer,
                uniqueIdentifier = null as string
            };
            AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
            return updatedUserInfo;
        }

        private bool isValidRestrictedUserUpdate(UserInfo userInfo)
        {
            int validFieldCount = 0;
            var restrictionsByFieldId = Db.Admin_User_Data_Access_Restrictions
               .Where(r => r.Admin_User_Id == userId)
               .GroupBy(r => r.Field_Id)
               .Select(entry => new AllowedFieldListItemIds
               {
                   fieldId = entry.Key,
                   listItemIds = entry.Select(value => value.List_Item_Id).ToList()
               })
               .ToList();
            restrictionsByFieldId.ForEach(field =>
            {
                var fieldValueToCheck = userInfo.organizationalMetaDataFields.FirstOrDefault(f => f.fieldId == field.fieldId);
                if (fieldValueToCheck != null)
                {
                    if (field.listItemIds.Contains(int.Parse(fieldValueToCheck.fieldValue)))
                    {
                        validFieldCount += 1;
                    }
                }
            });
            return validFieldCount == restrictionsByFieldId.Count;
        }

        private void updateAdminUserData(UserInfo user)
        {
            var existingAdminContextData = (from adminContextData in Db.Admin_User_Data_Access_Restrictions
                                            where adminContextData.Admin_User_Id == user.UserId
                                            select adminContextData).ToList();
            var newAdminUserContextRecords = user.adminRestrictionsData;
            var existingIds = existingAdminContextData.Select(a => a.List_Item_Id).ToList();
            var newrestrictionIds = newAdminUserContextRecords.Where(n => n.listItemId != 0).Select(a => a.listItemId).ToList();
            var restrictionIdsToBeRemoved = existingIds.Except(newrestrictionIds).ToList();
            var restrictionsToBeRemoved = existingAdminContextData.Where(a => restrictionIdsToBeRemoved.Contains(a.List_Item_Id)).ToList();
            Db.Admin_User_Data_Access_Restrictions.RemoveRange(restrictionsToBeRemoved);
            foreach (var adminUserData in newAdminUserContextRecords)
            {
                var existingData = existingAdminContextData.Where(a => a.Field_Id == adminUserData.fieldId && a.List_Item_Id == adminUserData.listItemId).FirstOrDefault();
                if (existingData != null)
                {
                    existingData.List_Item_Id = adminUserData.listItemId;
                    existingData.Updated_On = DateTime.UtcNow;
                }
                else if (adminUserData.listItemId != 0)
                {
                    var newRestriction = Db.Admin_User_Data_Access_Restrictions.Create();
                    newRestriction.List_Item_Id = adminUserData.listItemId;
                    newRestriction.Field_Id = adminUserData.fieldId;
                    newRestriction.Admin_User_Id = user.UserId;
                    newRestriction.Updated_On = DateTime.UtcNow;
                    Db.Admin_User_Data_Access_Restrictions.Add(newRestriction);
                }
            }
            Db.SaveChanges();
        }


        [DoesUserHasAdminContext]
        [HttpPost, Route("api/user/doesUserNameAlreadyExist")]
        public bool doesUserNameAlreadyExist(SafeHttpStringParameterWrapper request)
        {
            if (DBEntityHelper.isUserNameEncoded(Db))
            {
                request.stringParameter = request.stringParameter.ToLowerInvariant().Encode();
            }
            else
            {
                request.stringParameter = request.stringParameter.ToLowerInvariant();
            }
            var isUserNameExists = (from userRecord in Db.Users
                                    where userRecord.User_Name.Equals(request.stringParameter)
                                    select userRecord.User_Id).Any();
            return isUserNameExists;
        }

        [IsEditUserAccessEnabled]
        [HttpPost, Route("api/user/updateUserName")]
        public dynamic updateUserName(UserNameChangeDTO userInfo)
        {
            if (AppHelpers.canChangeUserName(Db))
            {
                try
                {
                    LogHelper.logInfo("Changing user name", new { userInfo.oldUserName, userInfo.newUserName, userInfo.UserId, userInfo.FirstName }, dbPointer);
                    if (DBEntityHelper.isUserNameEncoded(dbPointer))
                    {
                        userInfo.UserName = userInfo.UserName.Encode();
                    }
                    userInfo.organizationalMetaDataFields = (from dbMeta in Db.User_Meta_Data
                                                             where dbMeta.Organisation_Meta_Data_Definitions.Field_Type.Equals("list",
                                                                     StringComparison.InvariantCultureIgnoreCase)
                                                                 && dbMeta.User_Id == userInfo.UserId
                                                             select new OrganizationMetaField
                                                             {
                                                                 fieldId = dbMeta.Field_Id,
                                                                 fieldValue = dbMeta.Field_Value
                                                             }).ToList();

                    var isUserNameExists = (from userRecord in Db.Users
                                            where userRecord.User_Name.Equals(userInfo.UserName, StringComparison.InvariantCultureIgnoreCase)
                                            select userRecord.User_Id).Any();
                    if (isUserNameExists)
                    {
                        return Request.CreateResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(new
                        {
                            errorCode = "USER_NAME_EXISTS",
                            message = "User ID already exists"
                        }));
                    }

                    checkUserUpdateAccess(userInfo);
                    var user = Db.Users.Find(userInfo.UserId);
                    if (user != null)
                    {
                        user.User_Name = userInfo.UserName;
                        user.Updated_On = DateTime.UtcNow;
                        using (var masterDb = new SkilltronMasterEntities(dbPointer))
                        {
                            User_Collection masterDbUser;
                            var masterDbUserRecord = (from masterUsers in masterDb.User_Collection
                                                      where masterUsers.User_Id == userInfo.UserId
                                                              && masterUsers.DB_Pointer == dbPointer
                                                      select masterUsers).FirstOrDefault();

                            if (masterDbUserRecord != null && masterDbUserRecord.User_Name != userInfo.UserName)
                            {
                                masterDb.User_Collection.Remove(masterDbUserRecord);
                                masterDb.SaveChanges(); // Delete the Master Db entry and create new entry

                                masterDbUser = masterDb.User_Collection.Create();
                                masterDbUser.User_Name = userInfo.UserName;// Setting this only for new Users
                                masterDbUser.User_Id = user.User_Id;
                                masterDbUser.Created_On = DateTime.UtcNow;
                                masterDbUser.DB_Pointer = dbPointer; // Setting this only for new Users
                                masterDbUser.Auth_Type = userInfo.authType; // Default value would be 1
                                masterDbUser.First_Name = user.First_Name;
                                masterDbUser.Last_Name = user.Last_Name;
                                masterDbUser.Email = masterDbUserRecord.Email;
                                masterDbUser.Password = masterDbUserRecord.Password;
                                masterDbUser.Salt_String = masterDbUserRecord.Salt_String;
                                masterDb.User_Collection.Add(masterDbUser);
                                masterDb.SaveChanges();
                            }
                        }

                        DBEntityHelper.updateHistoryTable(user.User_Id, "UserName", Db);
                        Db.SaveChanges();

                        if (!string.IsNullOrEmpty(user.Email))
                        {
                            sendUserNameChangeEmailToUser(dbPointer, new UserNameChangeDTO
                            {
                                Email = user.Email,
                                FirstName = user.First_Name,
                                LastName = user.Last_Name,
                                oldUserName = userInfo.oldUserName,
                                newUserName = user.User_Name,
                                userPreferredLanguage = user.User_Preferred_Language
                            });
                        }

                        return true;
                    }
                    else
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User not available.");
                    }
                }
                catch (Exception ex)
                {
                    LogHelper.logError("Changing user name error", ex, new { userInfo.oldUserName, userInfo.newUserName, userInfo.UserId, userInfo.FirstName }, dbPointer, true);
                    throw;
                }
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "You're not authorized to do this operation.");
            }
        }
        public static bool sendUserNameChangeEmailToUser(string dbPointer, UserNameChangeDTO userNameUpdateEmailRequest)
        {
            var context = HttpContext.Current;
            TaskWithContext.Run(() =>
            {
                CallContext.HostContext = context;
                using (var Db = new Skilltron_ClientConnection(dbPointer))
                {
                    var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.USER_NAME_CHANGE_NOTIFICATION, Db, userNameUpdateEmailRequest.userPreferredLanguage);
                    if ((bool)emailTypePref.IsEnabled)
                    {
                        var orgInfo = Db.Organization_Information.FirstOrDefault();
                        var clientUrl = orgInfo.Client_Url;
                        var emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);

                        emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients
                                {
                                emailAddress = userNameUpdateEmailRequest.Email,
                                displayName = $"{userNameUpdateEmailRequest.FirstName} {userNameUpdateEmailRequest.LastName}"
                                }}, new UserNameChangeDTO()
                                {
                                    FirstName = userNameUpdateEmailRequest.FirstName,
                                    LastName = userNameUpdateEmailRequest.LastName,
                                    oldUserName = userNameUpdateEmailRequest.oldUserName,
                                    newUserName = userNameUpdateEmailRequest.newUserName,
                                    Email = userNameUpdateEmailRequest.Email
                                }, dbPointer);

                    }

                }
            });
            return true;
        }

        [HttpPost, Route("api/user/updatePassword")]
        public bool updatePassword(ChangePasswordInfo userInfo)
        {
            //Need to get the user's metadata as needed for subadmin
            userInfo.organizationalMetaDataFields = (from dbMeta in Db.User_Meta_Data
                                                     where dbMeta.Organisation_Meta_Data_Definitions.Field_Type.Equals("list",
                                                               StringComparison.InvariantCultureIgnoreCase)
                                                           && dbMeta.User_Id == userInfo.UserId
                                                     select new OrganizationMetaField
                                                     {
                                                         fieldId = dbMeta.Field_Id,
                                                         fieldValue = dbMeta.Field_Value
                                                     }).ToList();
            checkUserUpdateAccess(userInfo);
            var user = Db.Users.Find(userInfo.UserId);
            if (user != null)
            {
                /*
                 When auth type is set to LOGIN_WITH_ENCRYPTION
                 Need to decrypt the password
                */
                if (userInfo.authType == (int)AuthManagers.PASSWORDENCRYPTED)
                {
                    var passwordEncryptedAuthManager = new PasswordEncryptedAuthManager();

                    if (!string.IsNullOrEmpty(userInfo.Password))
                    {
                        userInfo.Password = passwordEncryptedAuthManager.GetDecryptText(userInfo.Password);
                    }

                    if (!string.IsNullOrEmpty(userInfo.oldPassword))
                    {
                        userInfo.oldPassword = passwordEncryptedAuthManager.GetDecryptText(userInfo.oldPassword);
                    }
                }

                var securitySettingObject =
                    DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, Db);
                var securitySetting = AppHelpers.getSecuritySetting(securitySettingObject);
                if (!string.IsNullOrEmpty(securitySetting.passwordComplexityRegex))
                {
                    if (!Regex.Match(userInfo.Password, securitySetting.passwordComplexityRegex).Success)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.ExpectationFailed, "", securitySetting.passwordComplexityDescription);
                    }
                }
                if (!securitySetting.allowPasswordSimilarityWithUserName)
                {
                    if (!UserInfo.isPasswordDifferentFromUsername(user.User_Name, userInfo.Password))
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.ExpectationFailed, "", securitySetting.userNamePasswordSimilarityDescription);
                    }
                }
                if (securitySetting.previousPasswordsToMatch > 0)
                {

                    string newEncryptedPassword = CryptoHelper.Encrypt(userInfo.Password, user.Salt_String);
                    if (newEncryptedPassword == user.Password)
                    {
                        var message =
                            $"Password cannot be same as the last {securitySetting.previousPasswordsToMatch} password(s)";
                        throw AppHelpers.getHttpException(HttpStatusCode.ExpectationFailed, "", message);
                    }

                    var oldPasswordLogs = (from dbPasswordLogs in Db.User_Password_Log
                                           where dbPasswordLogs.User_Id == userInfo.UserId
                                           select dbPasswordLogs).ToList();
                    oldPasswordLogs = oldPasswordLogs.OrderBy(l => l.Log_Id).ToList();
                    foreach (var log in oldPasswordLogs)
                    {
                        newEncryptedPassword = CryptoHelper.Encrypt(userInfo.Password, log.Salt_String);
                        if (newEncryptedPassword == log.Password)
                        {
                            var message =
                                $"Password cannot be same as the last {securitySetting.previousPasswordsToMatch} password(s)";
                            throw AppHelpers.getHttpException(HttpStatusCode.ExpectationFailed, "", message);
                        }
                    }

                    if (oldPasswordLogs.Count >= securitySetting.previousPasswordsToMatch - 1)
                    {
                        Db.User_Password_Log.Remove(oldPasswordLogs[0]);
                    }
                    var newLog = Db.User_Password_Log.Create();
                    newLog.Password = user.Password;
                    newLog.Salt_String = user.Salt_String;
                    newLog.User_Id = user.User_Id;
                    newLog.Updated_On = DateTime.UtcNow;
                    Db.User_Password_Log.Add(newLog);
                }
                if (user.User_Id == userId)
                {
                    var oldPasswordHash = CryptoHelper.Encrypt(userInfo.oldPassword, user.Salt_String);
                    if (!oldPasswordHash.Equals(user.Password))
                    {
                        return false;
                    }
                }

                string newSalt = "";
                if (!string.IsNullOrEmpty(user.Salt_String))
                {
                    newSalt = Guid.NewGuid().ToString();
                }
                user.Password = CryptoHelper.Encrypt(userInfo.Password, newSalt);
                user.Salt_String = newSalt;
                user.Updated_On = DateTime.UtcNow;
                using (var masterDb = new SkilltronMasterEntities(dbPointer))
                {
                    User_Collection masterDbUser;
                    masterDbUser = (from masterUsers in masterDb.User_Collection
                                    where masterUsers.User_Id == userInfo.UserId
                                          && masterUsers.DB_Pointer.Equals(dbPointer, StringComparison.InvariantCultureIgnoreCase)
                                    select masterUsers).FirstOrDefault();
                    if (masterDbUser == null)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No User exists with User Id: {userInfo.UserId}");
                    }
                    masterDbUser.Password = user.Password;
                    masterDbUser.Salt_String = user.Salt_String;
                    masterDb.SaveChanges();
                }

                DBEntityHelper.updateHistoryTable(userInfo.UserId, "Password", Db);
                Db.SaveChanges();
                /*var authRepo = new AuthRepository();
                var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
                var userIdentity = authRepo.getUserIdentity(currentSessionIdentifier);
                // userIdentity.User.Password = user.Salt_String == "" ? AppHelpers.EncodeTo64(CryptoHelper.Encrypt(user.Password, "")) : "";
                authRepo.updateUserProfileFromUserSessionIdentity(userIdentity, currentSessionIdentifier);*/
                string logMessage = $"{user.User_Name} from {dbPointer} has changed password at {DateTime.UtcNow}";
                LogHelper.logInfo(logMessage, null);
                return true;
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No User exists with User Id: {userInfo.UserId}");
            }
        }

        [IsEditUserAccessEnabled]
        [HttpPost, Route("api/user/updateUserStatusForUsers")]
        public bool updateUserStatusForUsers(UserStatusUpdateRequest request)
        {
            if (request.userStatus == (int)UserStatus.INACTIVE)
            {
                List<ManagerToUsersMapping> usersWithReportees = DBEntityHelper.GetUsersWithReportees(Db, request.userIds);
                if (usersWithReportees.Count > 0)
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "USERS_HAVE_REPORTEES", JsonConvert.SerializeObject(new { message = "Some users have reportees", usersWithReportees = usersWithReportees.Select(u => u.ManagerId).ToList() }));
            }
            DBEntityHelper.updateUserStatusForUsers(dbPointer, request, userId);
            return true;
        }

        [IsEditUserAccessEnabled]
        [HttpPost, Route("api/user/updateUserStatusForUsersInThread")]
        public bool updateUserStatusForUsersInThread(UserStatusUpdateRequest request)
        {
            TaskWithContext.Run(() =>
            {
                DBEntityHelper.updateUserStatusForUsers(dbPointer, request, userId);
            });
            return true;
        }

        [HttpPost, Route("api/user/triggerWelcomeEmailForUsers")]
        public async Task<bool> triggerWelcomeEmailForUsers(List<int> userIds, [FromUri] bool ccToManager = false)
        {
            var allowedStatus = new int[] { (int)UserStatus.ACTIVE, (int)UserStatus.LOCKED };
            var usersToNotify = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUsersFromAllowedStatus), queries =>
            {
                return _dapperHelper.QueryList<Users>(queries, new { userIds = string.Join(",", userIds), emptyEmail = "", allowedStatus = string.Join(",", allowedStatus) }, dbPointer);
            });
            if (!usersToNotify.Any())
            {
                return true;
            }

            await DBEntityHelper.sendWelcomeEmailInSeparateThread(userIds, ccToManager, dbPointer, userId);
            return true;
        }

        [HttpPost, Route("api/user/triggerWelcomeSmsForUsers")]
        public bool triggerWelcomeSmsForUsers(List<int> userIds)
        {
            ProcessWelcomeMessageAsync(userIds, true);
            return true;
        }

        [HttpPost, Route("api/user/triggerWelcomeWhatsAppMessageForUsers")]
        public bool triggerWelcomeWhatsAppMessageForUsers(List<int> userIds)
        {
            ProcessWelcomeMessageAsync(userIds, false);
            return true;
        }
        [HttpPost, Route("api/user/triggerUnusedEmailForUsers")]
        public async Task<bool> triggerUnusedEmailForUsers(TriggerEmailForUnusedAccountsDTO userSearchDetails)
        {
            try
            {
                var userIds = new List<int>();
                if (userSearchDetails == null)
                {
                    userIds = Db.getAdminRestrictedUserIds(userId);
                    await ProcessUnusedEmailForUsersAsync(userIds);
                }
                else
                {
                    if (userSearchDetails.selectedUsers != null)
                    {
                        userIds = userSearchDetails.selectedUsers;
                    }
                    else if (userSearchDetails.userSearchRequest != null)
                    {
                        var userDetails = performSearchOperation(userSearchDetails.userSearchRequest);
                        userIds = userDetails.Select(userDetail => userDetail.userId).ToList();
                    }
                    if (userIds.Any())
                    {
                        await ProcessUnusedEmailForUsersAsync(userIds);
                    }
                }
                return true;
            }
            catch (Exception)
            {
                return false;
            }
        }
        private async Task ProcessUnusedEmailForUsersAsync(List<int> userIds = null)
        {
            if (userIds == null || userIds.Count == 0)
            {
                var completeData = new { userIds = userIds, task = "send-welcome-email-for-unused-acc", dbPointer = dbPointer };
                await PublishSendEmailToUnusedAccountsEvent(completeData);
            }
            else
            {
                List<List<int>> partitionedUserIds = AppHelpers.ListPartitionToChunks<int>(userIds, 10000);
                for (var i = 0; i < partitionedUserIds.Count; i++)
                {
                    var completeData = new { userIds = partitionedUserIds[i], task = "send-welcome-email-for-unused-acc", dbPointer = dbPointer };
                    await PublishSendEmailToUnusedAccountsEvent(completeData);
                }
            }
        }
        private async Task PublishSendEmailToUnusedAccountsEvent(object data)
        {
            try
            {
                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.sendemail.unusedaccounts", null, data, new MessageContext(
                        dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI
                    )
                );
                var eventConfig = AppHelpers.getEventConfig();
                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming user creation actions ", e);
            }
        }
        private async Task ProcessWelcomeMessageAsync(List<int> userIds, bool isSms)
        {
            string appUrl = string.Empty;
            Organization_Information userOrgInfo = null;
            NativeApps mobileAppInfo = new NativeApps();
            var dynamicLinkHelper = AppHelpers.GetDynamicLinkHelper();
            using (var clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                userOrgInfo = (from orgInfo in clientDb.Organization_Information
                               select orgInfo).First();
                mobileAppInfo = JsonConvert.DeserializeObject<NativeApps>(userOrgInfo.Native_Apps);
                appUrl = dynamicLinkHelper.GetDeviceNeutralUrl(userOrgInfo.Client_Url, "", dbPointer);
            }

            var usersToNotify = (from user in Db.Users
                                 where userIds.Contains(user.User_Id) && !string.IsNullOrEmpty(user.Mobile_Number)
                                 select new UserToNotify
                                 {
                                     UserId = user.User_Id,
                                     FirstName = user.First_Name,
                                     LastName = user.Last_Name,
                                     UserName = user.User_Name,
                                     Password = user.Password,
                                     MobileNumber = user.Mobile_Number
                                 }).ToList();
            if (usersToNotify != null && usersToNotify.Count > 0 && DBEntityHelper.isUserNameEncoded(dbPointer))
            {
                WebApiServiceExtensions.Decode(usersToNotify, obj => obj.UserName);
            }
            if (usersToNotify.Any())
            {
                var isPasswordSalted = AppHelpers.shouldHashPassword(Db);

                if (isPasswordSalted)
                {
                    TaskWithContext.Run(async () =>
                    {
                        List<UserWelcomeSmsWithResetPasswordUrl> userWelcomeSmsWithResetPasswordList = new List<UserWelcomeSmsWithResetPasswordUrl>();
                        usersToNotify.ForEach(user =>
                        {
                            var firstTimeResetPasswordLink = DBEntityHelper.generateFirstTimePasswordResetLink(user.UserId, userOrgInfo, dynamicLinkHelper);
                            Thread.Sleep(250);
                            var userWelcomeSmsWithResetPasswordInfo = new UserWelcomeSmsWithResetPasswordUrl
                            {
                                userId = user.UserId,
                                mobileNumber = user.MobileNumber,
                                firstName = user.FirstName,
                                lastName = user.LastName,
                                appName = mobileAppInfo.AppName,
                                userName = user.UserName,
                                resetPasswordUrl = firstTimeResetPasswordLink,
                            };
                            userWelcomeSmsWithResetPasswordList.Add(userWelcomeSmsWithResetPasswordInfo);
                        });
                        if (isSms)
                        {
                            await SmsHelper.sendSmsAsync(dbPointer, userWelcomeSmsWithResetPasswordList.Cast<dynamic>().ToList(), SMSType.WELCOME_WITH_RESET_PASSWORD, true);
                        }
                        else
                        {
                            await WhatsAppHelper.SendWhatsApp(userWelcomeSmsWithResetPasswordList, WhatsAppType.WA_WELCOME_WITH_RESET_PASSWORD, dbPointer);
                        }
                    });
                }
                else
                {
                    List<UserWelcomeSmsInfo> userWelcomeSmsList = new List<UserWelcomeSmsInfo>();
                    usersToNotify.ForEach(user =>
                    {
                        var smsInfo = new UserWelcomeSmsInfo
                        {
                            userId = user.UserId,
                            mobileNumber = user.MobileNumber,
                            firstName = user.FirstName,
                            lastName = user.LastName,
                            appName = mobileAppInfo.AppName,
                            userName = user.UserName,
                            password = CryptoHelper.Decrpt(user.Password),
                            appUrl = appUrl
                        };
                        userWelcomeSmsList.Add(smsInfo);
                    });
                    if (isSms)
                    {
                        await SmsHelper.sendSmsAsync(dbPointer, userWelcomeSmsList.Cast<dynamic>().ToList(), SMSType.USER_WELCOME, true);
                    }
                    else
                    {
                        await WhatsAppHelper.SendWhatsApp(userWelcomeSmsList, WhatsAppType.WA_USER_WELCOME, dbPointer);
                    }
                }
                LogHelper.logInfo($"Triggering {usersToNotify.Count} Welcome {(isSms ? "SMS" : "WhatsApp")} for {mobileAppInfo.AppName} app", new { userIds = usersToNotify.Select(a => a.UserId).ToList() }, dbPointer);
            }
        }

        [HttpPost, Route("api/user/uploadUserProfileDocument")]
        public async Task<HttpResponseMessage> uploadUserProfileDocument()
        {

            var savedFilePath = (await AppHelpers.uploadFileStreamAndGetContentPath(Request, dbPointer, FileUploadTypes.UserProfile)).First();
            var profileLinkPaths = new ProfileLink(savedFilePath);
            return Request.CreateResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(profileLinkPaths));
        }

        [HttpPost, Route("api/user/parseUserImportForBatch/{batchId}/{roleName}")]
        public async Task<HttpResponseMessage> parseUserImportForBatch(int batchId, string roleName)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var response = new List<UserInfo>();
            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            var metafields = (from orgMetas in Db.Organisation_Meta_Data_Definitions
                              select orgMetas).ToList();
            int courseId = Db.Batches.Find(batchId).Course_Id;

            var userMappingDetails = new Dictionary<int, string>();

            try
            {
                var userRoleContextIds = (from userRoles in Db.User_Roles
                                          where userRoles.User_Role_Name == roleName
                                          select userRoles.User_Role_Context_Id).Distinct();

                //Assuming there is only one user role context id per course role name
                int roleContextId = userRoleContextIds.First();
                string userRoleContextIdString = roleContextId.ToString();

                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    var userName = dr["User Name"].ToString().Trim();
                    var userInfo = new UserInfo
                    {
                        FirstName = dr["First Name"].ToString().Trim(),
                        LastName = dr["Last Name"].ToString().Trim(),
                        UserName = dr["User Name"].ToString().Trim(),
                        Password = dr["Password"].ToString().Trim(),
                        // RoleName = dr["User Role"].ToString(), RoleName on User to be phased out
                        Email = dr["Email"].ToString().Trim(),
                        userStatus = 1,
                        Created_By = userId,
                        Creation_Source = (int)UserCreationSourceTypes.ExcelImport,
                        organizationalMetaDataFields = new List<OrganizationMetaField>()
                    };
                    foreach (var meta in metafields)
                    {
                        OrganizationMetaField metaField = new OrganizationMetaField
                        {
                            fieldId = meta.Field_ID,
                            fieldName = meta.Field_Name,
                            fieldType = meta.Field_Type,
                            fieldValue = ""
                        };
                        if (dr.Table.Columns.Contains(meta.Field_Name))
                        {
                            metaField.fieldValue = dr[meta.Field_Name].ToString().Trim();
                        }
                        userInfo.organizationalMetaDataFields.Add(metaField);
                    }
                    var dbUser = (from user in Db.Users.Include("Course_User_Mapping").Include("Batches_User_Mapping")
                                  where user.User_Name.Equals(userName, StringComparison.InvariantCultureIgnoreCase)
                                  select user).FirstOrDefault();

                    if (dbUser != null)
                    {
                        userInfo.UserId = dbUser.User_Id;

                        if (dbUser.Batches_User_Mapping.Count(s => s.Course_ID == courseId) > 0 || dbUser.Course_User_Mapping.Count(s => s.Course_ID == courseId) > 0)
                        {
                            var batchDetails = dbUser.Batches_User_Mapping.Where(s => s.Course_ID == courseId).FirstOrDefault();
                            if (batchDetails != null)
                            {
                                userMappingDetails.Add(dbUser.User_Id, batchDetails.Batches.Batch_Name);
                            }
                            else
                            {
                                var courseDetails = dbUser.Course_User_Mapping.Where(s => s.Course_ID == courseId).FirstOrDefault();
                                if (courseDetails != null)
                                {
                                    userMappingDetails.Add(dbUser.User_Id, courseDetails.Courses.Course_Name);
                                }

                            }

                            userInfo.userStatus = 3; // Duplicate user
                        }
                        else if (!dbUser.User_Contexts.Contains(userRoleContextIdString))
                        {
                            userInfo.userStatus = 4; // user not having specified role context.
                        }

                    }
                    else if (response.Count(u => u.UserName == userInfo.UserName) > 0)
                    {
                        userInfo.userStatus = 2;
                    }
                    response.Add(userInfo);

                }
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }

            var result = new
            {
                users = response,
                userMappingDetails
            };
            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(result, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }

        [HttpPost, Route("api/user/parseParentImport")]
        public async Task<HttpResponseMessage> parseParentImport()
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var response = new List<ParentUserInfo>();
            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, "Input file with user data was not available.");
                // The file might be corrupt or empty so return empty users list
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, "Input file did not contain any data to import from.");
                // The file might be corrupt or empty so return empty users list
            }
            var metafields = (from orgMetas in Db.Organisation_Meta_Data_Definitions
                              select orgMetas).ToList();
            try
            {
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    var studentUserName = dr["studentUserName"].ToString().Trim();

                    var parent1 = new ParentUserInfo
                    {
                        FirstName = dr["Parent1 First Name"].ToString().Trim(),
                        LastName = dr["Parent1 Last Name"].ToString().Trim(),
                        UserName = dr["Parent1 UserName"].ToString().Trim(),
                        Password = dr["Parent1 Password"].ToString().Trim(),
                        Email = dr["Parent1 Email"].ToString().Trim(),
                        userStatus = 1,
                        Created_By = userId,
                        Creation_Source = (int)UserCreationSourceTypes.ExcelImport,
                        organizationalMetaDataFields = new List<OrganizationMetaField>(),
                        studentUserName = studentUserName
                    };
                    ParentUserInfo parent2 = null;
                    var parent2UserName = dr["Parent2 UserName"].ToString().Trim();
                    if (!string.IsNullOrEmpty(parent2UserName))
                    {
                        parent2 = new ParentUserInfo
                        {
                            FirstName = dr["Parent2 First Name"].ToString().Trim(),
                            LastName = dr["Parent2 Last Name"].ToString().Trim(),
                            UserName = dr["Parent2 UserName"].ToString().Trim(),
                            Password = dr["Parent2 Password"].ToString().Trim(),
                            Email = dr["Parent2 Email"].ToString().Trim(),
                            userStatus = 1,
                            organizationalMetaDataFields = new List<OrganizationMetaField>(),
                            studentUserName = studentUserName
                        };
                    }
                    foreach (var meta in metafields)
                    {
                        OrganizationMetaField metaField = new OrganizationMetaField
                        {
                            fieldId = meta.Field_ID,
                            fieldName = meta.Field_Name,
                            fieldType = meta.Field_Type,
                            fieldValue = ""
                        };
                        parent1.organizationalMetaDataFields.Add(metaField);
                        if (parent2 != null)
                        {
                            parent2.organizationalMetaDataFields.Add(metaField);
                        }
                    }
                    var studentUser = (from user in Db.Users
                                       where user.User_Name.Equals(studentUserName, StringComparison.InvariantCultureIgnoreCase)
                                       select user).FirstOrDefault();

                    if (studentUser == null)
                    {
                        parent1.userStatus = 2; // student doesnt exist user
                        if (parent2 != null)
                        {
                            parent2.userStatus = 2;
                        }
                    }

                    response.Add(parent1);
                    if (parent2 != null)
                    {
                        response.Add(parent2);
                    }
                }
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }

            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }
        [IsCreateOrEditUserAccessEnabled]
        [HttpPost, Route("api/user/parseUserImport")]
        public async Task<HttpResponseMessage> parseUserImport(bool isUpdateSpecificFields = false)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            bool isSubAdmin = false;
            if (!currUser.doesUserhasAdminRights())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to Admin Screens.");
            }
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();

            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, "Input file with user data was not available.");
                // The file might be corrupt or empty so return empty users list
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, JsonConvert.SerializeObject(new
                {
                    errorCode = "NO_DATA_TO_IMPORT",
                    errorMessage = "Input file did not contain any data to import from."
                }));
                // The file might be corrupt or empty so return empty users list
            }
            if (isUpdateSpecificFields)
            {
                var excelColumns = dataset.Tables[0].Columns;
                if (!excelColumns.Contains("User ID"))
                {
                    return Request.CreateErrorResponse(HttpStatusCode.BadRequest, JsonConvert.SerializeObject(new
                    {
                        errorCode = "USER_ID_COLUMN_NOT_FOUND",
                        errorMessage = "A column named as 'User ID' is mandatory in input excel file"
                    }));
                }
                else if (excelColumns.Count < 2)
                {
                    return Request.CreateErrorResponse(HttpStatusCode.BadRequest, JsonConvert.SerializeObject(new
                    {
                        errorCode = "NO_VALID_COLUMNS_BESIDES_USER_ID",
                        errorMessage = "The number of columns specified in the input excel is insufficient for processing this request"
                    }));
                }
            }

            isSubAdmin = DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var allowUdfValues = new Dictionary<string, List<string>>();
            if (isSubAdmin)
            {
                allowUdfValues = DBEntityHelper.getAllowedUdfValues(userId, dbPointer);
            }

            var response = new List<UserInfoWithRestrictedUdfs>();
            var metafields = (from orgMetas in Db.Organisation_Meta_Data_Definitions
                              select orgMetas).ToList();
            var systemDefinedFields = metafields.Where(m => m.Is_System_Defined).ToList();
            try
            {
                var excelUserNames = new List<ExcelUserNameMapper>();
                var userObjectsInExcel = new List<UserInfoWithRestrictedUdfs>();
                bool isCreatorEconomyEnabled = AppHelpers.IsCreatorEconomyEnabled(dbPointer);
                bool isEncryptedDB = DBEntityHelper.isUserNameEncoded(dbPointer);
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    var userName = dr["User ID"].ToString().Trim();
                    var existingRecord = userObjectsInExcel.Any(a => a.UserName.ToLower() == userName);
                    var columns = dataset.Tables[0].Columns;
                    var userInfo = new UserInfoWithRestrictedUdfs();
                    if (isUpdateSpecificFields)
                    {
                        if (existingRecord)
                        {
                            continue;
                        }
                        bool colummsContainMetaFields = metafields.Any(m => columns.Contains(m.Field_Name));
                        if (!colummsContainMetaFields && (!columns.Contains("First Name") && !columns.Contains("Last Name") && !columns.Contains("Password") && !columns.Contains("Email") && !columns.Contains("Mobile Number")))
                        {
                            return Request.CreateErrorResponse(HttpStatusCode.BadRequest, JsonConvert.SerializeObject(new
                            {
                                errorCode = "NO_VALID_COLUMNS_BESIDES_USER_ID",
                                errorMessage = "The number of columns specified in the input excel is insufficient for processing this request"
                            }));
                        }
                        userInfo = new UserInfoWithRestrictedUdfs
                        {
                            FirstName = columns.Contains("First Name") ? dr["First Name"].ToString().Trim() : null,
                            LastName = columns.Contains("Last Name") ? dr["Last Name"].ToString().Trim() : null,
                            UserName = dr["User ID"].ToString().Trim(),
                            Password = columns.Contains("Password") ? dr["Password"].ToString().Trim() : null,
                            Email = columns.Contains("Email") ? dr["Email"].ToString().Trim() : null,
                            mobileNumber = columns.Contains("Mobile Number") ? dr["Mobile Number"].ToString().Trim() : null,
                            userStatus = (int)UserStatus.ACTIVE,
                            Created_By = userId,
                            Creation_Source = (int)UserCreationSourceTypes.ExcelImport,
                            ProfileHeadline = columns.Contains("Headline") && isCreatorEconomyEnabled ? dr["Headline"].ToString().Trim() : null,
                            ProfileDescription = columns.Contains("Profile Description") && isCreatorEconomyEnabled ? dr["Profile Description"].ToString().Trim() : null,
                            organizationalMetaDataFields = new List<OrganizationMetaField>()
                        };
                    }
                    else
                    {
                        if (existingRecord && !string.IsNullOrEmpty(userInfo.UserName))
                        {
                            continue;
                        }
                        userInfo = new UserInfoWithRestrictedUdfs
                        {
                            FirstName = dr["First Name"].ToString().Trim(),
                            LastName = dr["Last Name"].ToString().Trim(),
                            UserName = dr["User ID"].ToString().Trim(),
                            Password = dr["Password"].ToString().Trim(),
                            // RoleName = dr["User Role"].ToString(), RoleName on User to be phased out
                            Email = dr["Email"].ToString().Trim(),
                            mobileNumber = columns.Contains("Mobile Number") ? dr["Mobile Number"].ToString().Trim() : null, // since old xl template may not have this col
                            userStatus = (int)UserStatus.ACTIVE,
                            Created_By = userId,
                            Creation_Source = (int)UserCreationSourceTypes.ExcelImport,
                            ProfileHeadline = columns.Contains("Headline") && isCreatorEconomyEnabled ? dr["Headline"].ToString().Trim() : null,
                            ProfileDescription = columns.Contains("Profile Description") && isCreatorEconomyEnabled ? dr["Profile Description"].ToString().Trim() : null,
                            organizationalMetaDataFields = new List<OrganizationMetaField>()
                        };

                        if (string.IsNullOrEmpty(userInfo.UserName))
                        {
                            if (isEncryptedDB || string.IsNullOrEmpty(userInfo.FirstName) || string.IsNullOrEmpty(userInfo.LastName))
                            {
                                continue;
                            }
                        }
                    }

                    var userValidate = new UserBasicDetailUpdateDTO
                    {
                        FirstName = userInfo.FirstName,
                        LastName = userInfo.LastName
                    };

                    var error = ValidateBasicUserDetails(userValidate);
                    if (error != null)
                    {
                        var errorContent = new
                        {
                            errorCode = error.ErrorCode,
                            errorMessage = error.Message
                        };
                        return Request.CreateErrorResponse(HttpStatusCode.BadRequest, JsonConvert.SerializeObject(errorContent));
                    }

                    var changedSystemDefinedFields = new List<string>();
                    foreach (var systemDefinedField in systemDefinedFields)
                    {
                        var fieldName = systemDefinedField.Field_Name;

                        if (isUpdateSpecificFields && !dataset.Tables[0].Columns.Contains(fieldName))
                            continue;

                        var fieldValue = dr[fieldName].ToString().Trim();

                        if (string.IsNullOrEmpty(fieldValue))
                            continue;

                        var existingFieldValue = (from fieldValueAssociations in Db.User_Defined_Fields_List_Master
                                                  where fieldValueAssociations.Field_Id == systemDefinedField.Field_ID && fieldValueAssociations.List_Item_Value == fieldValue
                                                  select fieldValueAssociations).FirstOrDefault();
                        if (dr.Table.Columns.Contains(systemDefinedField.Field_Name) && existingFieldValue == null)
                        {
                            changedSystemDefinedFields.Add(fieldName);
                        }
                    }
                    if (changedSystemDefinedFields.Count > 0)
                    {
                        userInfo.systemDefinedFieldChanged = changedSystemDefinedFields;
                    }

                    foreach (var meta in metafields)
                    {
                        OrganizationMetaField metaField = new OrganizationMetaField
                        {
                            fieldId = meta.Field_ID,
                            fieldName = meta.Field_Name,
                            isMandatory = meta.Is_Mandatory,
                            fieldType = meta.Field_Type,
                            fieldValue = ""
                        };
                        if (dr.Table.Columns.Contains(meta.Field_Name))
                        {
                            metaField.fieldValue = dr[meta.Field_Name].ToString().Trim();
                            if (isUpdateSpecificFields)
                            {
                                userInfo.organizationalMetaDataFields.Add(metaField);
                            }
                        }
                        if (!isUpdateSpecificFields)
                        {
                            userInfo.organizationalMetaDataFields.Add(metaField);
                        }
                    }

                    userInfo.UserId = 0;
                    userObjectsInExcel.Add(userInfo);
                }

                Db.Database.CommandTimeout = 5 * 60; // 5 mins - below Users query can take time
                var allUserNames = userObjectsInExcel.Select(u => u.UserName.ToLower()).ToList();
                var existingUsers = DBEntityHelper.getUserInfoFromDetails(dbPointer, allUserNames);

                var userLicenseUdfId = DBEntityHelper.getSystemConfiguration(Db)?.ClientDefaults?.UserLicenseConfig?.UserLicenceUdfId;
                var userLicenseUdfAllowedListItemValues = new List<OrganizationMetaFieldListTypeItem>();
                var userIdToUserLicenseValueMap = new Dictionary<int, string>();
                if (userLicenseUdfId > 0)
                {
                    userLicenseUdfAllowedListItemValues =
                        (from listItem in Db.User_Defined_Fields_List_Master
                         where listItem.Field_Id == userLicenseUdfId
                         select new OrganizationMetaFieldListTypeItem
                         {
                             listItemId = listItem.List_Item_Id,
                             listItemValue = listItem.List_Item_Value
                         }
                        ).ToList();

                    var userIds = existingUsers.Select(user => user.userId).ToList();
                    userIdToUserLicenseValueMap =
                        (from userDefinedFieldsListMaster in Db.User_Defined_Fields_List_Master
                         join userMetaData in Db.User_Meta_Data on userDefinedFieldsListMaster.Field_Id equals userMetaData.Field_Id
                         where userMetaData.Field_Id == userLicenseUdfId && userIds.Contains(userMetaData.User_Id) && userMetaData.Field_Value.Equals(userDefinedFieldsListMaster.List_Item_Id.ToString())
                         select new
                         {
                             userId = userMetaData.User_Id,
                             userLicenseValue = userDefinedFieldsListMaster.List_Item_Value
                         }).ToDictionary(x => x.userId, y => y.userLicenseValue);
                }

                foreach (var userInfo in userObjectsInExcel)
                {
                    if (!string.IsNullOrEmpty(userInfo.UserName) || !isUpdateSpecificFields)
                    {
                        var dbUser = (from user in existingUsers
                                      where user.userName.Equals(userInfo.UserName, StringComparison.InvariantCultureIgnoreCase)
                                      select user).FirstOrDefault();

                        if (dbUser != null)
                        {
                            userInfo.UserId = dbUser.userId;
                            userInfo.userStatus = 2; // Duplicate user
                        }
                        else if (!string.IsNullOrEmpty(userInfo.UserName) && response.Count(u => u.UserName == userInfo.UserName) > 0)
                        {
                            userInfo.userStatus = 2;
                        }

                        if (userLicenseUdfId > 0)
                        {
                            var isUserLicenseValueAvailable = userIdToUserLicenseValueMap.TryGetValue(userInfo.UserId, out string userLicenseValue);
                            userInfo.userLicenseValue = userLicenseValue;

                            var userLicenseUdfObj = userInfo.organizationalMetaDataFields.FirstOrDefault(udf => udf.fieldId == userLicenseUdfId);
                            if (userLicenseUdfObj != null)
                            {
                                userLicenseUdfObj.allowedValues = userLicenseUdfAllowedListItemValues;
                            }
                        }

                        if (isSubAdmin)
                        {
                            List<string> restrictedUdfs = new List<string>();

                            foreach (var udfField in userInfo.organizationalMetaDataFields)
                            {
                                foreach (var allowedUdf in allowUdfValues)
                                {
                                    if (udfField.fieldName == allowedUdf.Key)
                                    {
                                        if ((udfField.fieldValue.Length > 0 && allowedUdf.Value.IndexOf(udfField.fieldValue) == -1) || string.IsNullOrEmpty(udfField.fieldValue))
                                        {
                                            restrictedUdfs.Add(udfField.fieldName);
                                        }
                                        break;
                                    }
                                }
                                userInfo.restrictedUdfs = restrictedUdfs;
                            }
                        }
                        if (string.IsNullOrEmpty(userInfo.UserName))
                        {
                            string lastName = userInfo.LastName.Replace(" ", "");
                            string userNamePrefix = userInfo.FirstName[0] + lastName.Substring(0, Math.Min(lastName.Length, 9));
                            excelUserNames.Add(new ExcelUserNameMapper() { RowId = response.Count, UserName = userNamePrefix });
                        }
                        response.Add(userInfo);
                    }
                }
                List<ExcelUserNameMapper> usernameMapperList;
                if (!isUpdateSpecificFields && excelUserNames.Count > 0)
                {
                    usernameMapperList = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserNamesMapperList), queries =>
                    {
                        return _dapperHelper.QueryList<ExcelUserNameMapper>(queries, new { excelUserNamesJson = JsonConvert.SerializeObject(excelUserNames) }, dbPointer);
                    });
                    foreach (var usernameMap in usernameMapperList)
                    {
                        response[usernameMap.RowId].UserName = usernameMap.UserName;
                    }
                }
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }

            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }
        [HttpPost, Route("api/user/parseUserId")]
        public async Task<HttpResponseMessage> parseUserId(int userIdslimit = 0)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            if (!currUser.doesUserhasAdminRights())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to Admin Screens.");
            }
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();

            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, "Input file with user data was not available.");
                // The file might be corrupt or empty so return empty users list
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, "Input file did not contain any data to import from.");
                // The file might be corrupt or empty so return empty users list
            }

            var response = new List<int>();
            try
            {
                var uploadedUserDetails = new List<UserBaseClass>();
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string userID = dr["User ID"].ToString().TrimStart().TrimEnd().ToLower();
                    string emailId = dr["User Email"].ToString().TrimStart().TrimEnd().ToLower();
                    if (userID.Length > 0 || emailId.Length > 0)
                    {
                        string userEmail = emailId;
                        //If UserName is available, then emailId will be ignored and the users matching the UserName will be retrived.
                        //If UserName is not available, then the users matching the emailId will be retrived.
                        if (userID.Length > 0)
                            userEmail = "";
                        uploadedUserDetails.Add(
                            new UserBaseClass
                            {
                                UserName = userID,
                                Email = userEmail
                            }
                        );
                    }
                }
                userIdslimit = (0 == userIdslimit) ? 500 : userIdslimit;
                if (uploadedUserDetails.Count() > userIdslimit)
                {
                    return Request.CreateResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(new
                    {
                        errorCode = "USER_LIMIT_EXCEEDS",
                        message = "The UserIds for filter cannot exceed " + userIdslimit
                    }));
                }
                Db.Database.CommandTimeout = 5 * 60;
                if (null != uploadedUserDetails && uploadedUserDetails.Count > 0)
                {
                    var userDatas = DBEntityHelper.getUserInfoFromDetails(dbPointer, uploadedUserDetails.Select(a => a.UserName).ToList(), uploadedUserDetails.Select(a => a.Email).ToList());
                    response = userDatas.Select(u => u.userId).ToList();
                }
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }
            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }
        [IsEditUserAccessEnabled]
        [HttpPost, Route("api/user/parseManagerMapping")]
        public async Task<HttpResponseMessage> parseManagerMapping()
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            if (!currUser.doesUserhasAdminRights())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to Admin Screens.");
            }
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();

            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, JsonConvert.SerializeObject(new
                {
                    errorCode = "INVALID_INPUT_FILE",
                    errorMessage = "Input file with Manager mapping data was not available."
                }));
                // The file might be corrupt or empty so return empty users list
            }
            var dataset = AppHelpers.readExcel(buffer, excludeEmptyHeader: true);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, JsonConvert.SerializeObject(new
                {
                    errorCode = "NO_DATA_TO_IMPORT",
                    errorMessage = "Input file did not contain any user map to manager."
                }));
                // The file might be corrupt or empty so return empty users list
            }

            var excelHeaderRow = dataset.Tables[0].Columns;
            if (!excelHeaderRow.Contains("User ID"))
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, JsonConvert.SerializeObject(new
                {
                    errorCode = "USER_ID_COLUMN_NOT_FOUND",
                    errorMessage = "A column named as 'User ID' is mandatory in input excel file"
                }));
            }
            if (!excelHeaderRow.Contains("User Email"))
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, JsonConvert.SerializeObject(new
                {
                    errorCode = "USER_EMAIL_COLUMN_NOT_FOUND",
                    errorMessage = "A column named as 'User Email' is mandatory in input excel file"
                }));
            }
            else if (excelHeaderRow.Count < 2)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, JsonConvert.SerializeObject(new
                {
                    errorCode = "NO_VALID_COLUMNS_BESIDES_USER_ID",
                    errorMessage = "The number of columns specified in the input excel is insufficient for processing this request"
                }));
            }
            var managersToUpdate = new List<Manager_Type_Definitions>();
            var excludedManagers = new List<int>();
            var response = new List<MapReporteeToManager>();

            var managerTypes = (from managerType in Db.Manager_Type_Definitions
                                select managerType).ToList();

            foreach (var managerType in managerTypes)
            {
                if (excelHeaderRow.Contains(managerType.Manager_Type_Name))
                {
                    managersToUpdate.Add(managerType);
                }
                else
                {
                    excludedManagers.Add(managerType.Manager_Type_Id);
                }
            }

            var usersList = new List<string>();
            var emailIdList = new List<string>();
            var managersList = new List<string>();
            try
            {
                var userObjectsInExcel = new List<MapReporteeToManager>();

                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string userName = dr["User ID"].ToString().Trim();
                    string emailId = dr["User Email"].ToString().Trim();
                    //If UserName is available, then emailId will be ignored and the users matching the UserName will be retrived.
                    //If UserName is not available, then the users matching the emailId will be retrived.
                    bool userNameExists = false;
                    if (userName == "" && emailId == "")
                    {
                        continue;
                    }
                    if (userName != "" && !usersList.Any(user => user == userName))
                    {
                        userNameExists = true;
                        usersList.Add(userName.ToLower());
                    }
                    if (emailId != "" && !emailIdList.Any(email => email == emailId))
                    {
                        if (false == userNameExists)
                        {
                            emailIdList.Add(emailId.ToLower());
                        }
                    }

                    var managerMappingInfo = new MapReporteeToManager
                    {
                        userName = userName,
                        emailId = emailId,
                        managers = new List<ManagerForUser>()
                    };

                    foreach (var managerType in managersToUpdate)
                    {
                        ManagerForUser manager = new ManagerForUser()
                        {
                            managerTypeId = managerType.Manager_Type_Id,
                            managerTypeName = managerType.Manager_Type_Name,
                            managerUserName = "",
                            managerStatus = (int)BulkManagerImportManagerStatus.VALID_MANAGER
                        };

                        if (dr.Table.Columns.Contains(managerType.Manager_Type_Name))
                        {
                            var managerName = dr[managerType.Manager_Type_Name].ToString().Trim();
                            if (!string.IsNullOrEmpty(managerName))
                            {
                                if (!managersList.Any(user => user == managerName))
                                {
                                    managersList.Add(managerName.ToLower());
                                }
                                manager.managerUserName = managerName;
                            }
                        }
                        managerMappingInfo.managers.Add(manager);
                    }
                    userObjectsInExcel.Add(managerMappingInfo);

                }

                var userDetailsList = DBEntityHelper.getUserInfoFromDetails(dbPointer, usersList, emailIdList);

                var managerIdList = DBEntityHelper.getUserInfoFromDetails(dbPointer, @managersList);

                var usersManagersList = DBEntityHelper.getManagerInfoFromUserId(userDetailsList.Select(u => u.userId).ToList(), dbPointer);

                userDetailsList = userDetailsList.Concat(managerIdList).ToList();

                foreach (var userMappingItem in userObjectsInExcel)
                {
                    var userDetail = (from user in userDetailsList
                                      where user.userName.Equals(userMappingItem.userName, StringComparison.InvariantCultureIgnoreCase)
                                      || (userMappingItem.emailId != "" && user.emailId.Equals(userMappingItem.emailId, StringComparison.InvariantCultureIgnoreCase))
                                      select new
                                      {
                                          user.userId,
                                          user.userName
                                      }).FirstOrDefault();

                    if (userDetail != null && userDetail.userName != "")
                    {
                        userMappingItem.userName = userDetail.userName;
                    }

                    var existingRecord = response.Any(a => a.userName.ToLower() == userMappingItem.userName);

                    var managerOfExcludedType = (from userManager in usersManagersList
                                                 where userDetail != null
                                                 && userManager.User_Id == userDetail.userId
                                                 && excludedManagers.Contains(userManager.Manager_Type_Id)
                                                 select userManager.Manager_Id).ToList();

                    if (userDetail == null || userDetail.userId == null || userDetail.userId == 0)
                    {
                        userMappingItem.userStatus = (int)BulkManagerImportUserStatus.INVALID_USER;
                    }

                    else if (existingRecord)
                    {
                        userMappingItem.userStatus = (int)BulkManagerImportUserStatus.DUPLICATE_USER;
                    }

                    else
                    {
                        userMappingItem.userId = userDetail.userId;
                        userMappingItem.userStatus = (int)BulkManagerImportUserStatus.VAILD_USER;
                    }
                    foreach (var manager in userMappingItem.managers)
                    {
                        var managerDetail = (from user in userDetailsList
                                             where user.userName.Equals(manager.managerUserName, StringComparison.InvariantCultureIgnoreCase)
                                             select new
                                             {
                                                 user.userId,
                                                 user.userStatus
                                             }).FirstOrDefault();

                        var duplicateManager = userMappingItem.managers.Count(obj => obj.managerUserName.Equals(manager.managerUserName, StringComparison.InvariantCultureIgnoreCase));

                        var existingManager = usersManagersList.Any(obj => userDetail != null && obj.User_Id == userDetail.userId && obj.Manager_Type_Id == manager.managerTypeId);

                        if (managerDetail != null && managerDetail.userId > 0)
                        {
                            manager.managerUserId = managerDetail.userId;
                            if (managerDetail.userStatus == (int)UserStatus.INACTIVE)
                            {
                                manager.managerStatus = (int)BulkManagerImportManagerStatus.IN_ACTIVE_MANAGER;
                            }
                            else if (manager.managerUserName.ToLower() == userMappingItem.userName.ToLower())
                            {
                                manager.managerStatus = (int)BulkManagerImportManagerStatus.SELF_MAP_TO_MANAGER;
                            }
                            else if (duplicateManager > 1)
                            {
                                manager.managerStatus = (int)BulkManagerImportManagerStatus.DUPLICATE_MANAGER;
                            }
                            else if (managerOfExcludedType.Contains(managerDetail.userId))
                            {
                                manager.managerStatus = (int)BulkManagerImportManagerStatus.MAPPING_TO_MANAGER_OF_OTHER_TYPE;
                            }
                            else if (existingManager)
                            {
                                manager.managerStatus = (int)BulkManagerImportManagerStatus.USER_ALREADY_MAP_TO_MANAGER;
                            }
                        }
                        else if (manager.managerUserName != "")
                        {
                            manager.managerStatus = (int)BulkManagerImportManagerStatus.INVAILD_MANAGER;
                        }
                    }

                    response.Add(userMappingItem);
                }
            }

            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }

            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }

        [IsEditUserAccessEnabled]
        [HttpPost, Route("api/user/fetchExistingUsersByImport")]
        public async Task<HttpResponseMessage> fetchExistingUsersByImport(int excludeUserStatus = 2)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            if (!currUser.doesUserhasAdminRights())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to Admin Screens.");
            }
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();

            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.BadRequest, "Input file with user data was not available.");
                // The file might be corrupt or empty so return empty users list
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "EMPTY_EXCEL", "Input file did not contain any data to import from.");
                // The file might be corrupt or empty so return empty users list
            }

            var userResponse = new List<UserInfo>();
            var metafields = (from orgMetas in Db.Organisation_Meta_Data_Definitions
                              select orgMetas).ToList();
            Db.Database.CommandTimeout = 5 * 60; // 5 mins - below Users query can take time
            try
            {
                var userObjectsInExcel = new List<UserInfo>();
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    var userName = dr["User ID"].ToString().Trim().ToLower();
                    var email = dr["User Email"].ToString().Trim().ToLower();
                    var existingRecord = userObjectsInExcel.Any(a => a.UserName.ToLower() == userName && a.UserName.ToLower() != "");
                    if (existingRecord)
                    {
                        continue;
                    }
                    var columns = dataset.Tables[0].Columns;
                    var userInfo = new UserInfo
                    {
                        //If UserName is available, then emailId will be ignored and the users matching the UserName will be retrived.
                        //If UserName is not available, then the users matching the emailId will be retrived.
                        UserName = userName,
                        Email = (string.IsNullOrEmpty(userName)) ? email : ""
                    };
                    userObjectsInExcel.Add(userInfo);
                }
                if (userObjectsInExcel.Count > 1000)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "USER_COUNT_LIMIT_EXCEEDED", "User count limit exceeded");
                }
                var allUserNames = userObjectsInExcel.Select(u => u.UserName.ToLower()).ToList();
                var allUserEmails = userObjectsInExcel.Select(u => u.Email.ToLower()).ToList();

                List<UserInformation> userdetails = DBEntityHelper.getUserInfoFromDetails(dbPointer, userObjectsInExcel.Select(u => u.UserName).ToList(), userObjectsInExcel.Select(u => u.Email).ToList());
                var existingUserIds = userdetails.Select(a => a.userId).ToList();

                if (excludeUserStatus == (int)UserStatus.INACTIVE)
                {
                    List<ManagerToUsersMapping> usersWithReportees = DBEntityHelper.GetUsersWithReportees(Db, existingUserIds);
                    if (usersWithReportees.Count > 0)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "USERS_HAVE_REPORTEES", JsonConvert.SerializeObject(new { message = "Users have reportees!", usersWithReportees = usersWithReportees.Select(u => u.ManagerId).ToList(), totalUsersCount = existingUserIds.Count }));
                    }
                }

                var existingUsers = new List<Dictionary<string, string>>();
                var userDetailsJson = JsonConvert.SerializeObject(userObjectsInExcel.Select(a => new { userName = a.UserName, userEmail = a.Email }).ToList());
                List<int> excludedUserStatuses = new List<int> { excludeUserStatus };
                var parameters = new { userIds = string.Join(",", existingUserIds), adminUserId = userId, excludedUserStatus = JsonConvert.SerializeObject(excludedUserStatuses) };
                var queries = new SqlQueries
                {
                    SqlQueryString = "EXEC GetUserDetailsForInput @userIds,@adminUserId, @excludedUserStatus",
                    PostgreSqlQueryString = @"DROP TABLE IF EXISTS temp_user_details;
                                              CREATE TEMP TABLE temp_user_details AS
                                                    SELECT public.get_userdetails_for_input(@userIds,@adminUserId, @excludedUserStatus);
                                              FETCH ALL FROM mycursor;"
                };
                existingUsers = UnityConfig.GetService<IDapperHelper>().QueryList<dynamic>(queries, parameters, dbPointer).Select(x => (Dictionary<string, string>)AppHelpers.ToDictionaryObject(x)).ToList();
                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                {
                    AppHelpers.DecodeEncryptedColumns<string>(existingUsers, new List<string> { "userName" });
                }
                return Request.CreateResponse(HttpStatusCode.OK,
                  JsonConvert.SerializeObject(existingUsers, new JsonSerializerSettings
                  {
                      ContractResolver = new CamelCasePropertyNamesContractResolver()
                  }));
            }
            catch (HttpResponseException e)
            {
                throw;
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }
        }

        // This api belongs to education flow and will be removed later
        [HttpPost, Route("api/user/importNewUsersIntoBatch")]
        public object importNewUsersIntoBatch(ImportUsersToBatchRequest importData)
        {
            List<int> savedUsers = new List<int>();
            bool shouldHash = AppHelpers.shouldHashPassword(Db);
            foreach (var user in importData.users.ToList())
            {
                var isCreation = (user.UserId == 0);
                if (isCreation || importData.isOverride)
                {
                    var savedData = DBEntityHelper.saveUserInfo(user, dbPointer, shouldHash);
                    savedUsers.Add(savedData.UserId);
                }
                else
                {
                    savedUsers.Add(user.UserId);
                }
            }

            AddUsersToBatchRoleRequest request = new AddUsersToBatchRoleRequest()
            {
                batchId = importData.batchId,
                courseId = importData.courseId,
                userRoleName = importData.userRoleName,
                userContext = importData.userContext,
                userIds = savedUsers.ToList()
            };

            return DBEntityHelper.mapUserstoBatch(request, Db, dbPointer, accessTokenString);
        }

        [IsDeleteUserAccessEnabled]
        [HttpPost, Route("api/user/deleteUser")]
        public async Task<UserDeleteResponse> deleteUser(int[] userIds)
        {
            UserDeleteResponse response = new UserDeleteResponse();
            var toDeleteUsers = userIds.ToList();

            List<ManagerToUsersMapping> usersWithReportees = DBEntityHelper.GetUsersWithReportees(Db, new List<int>(userIds));
            if (usersWithReportees.Count > 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "USERS_HAVE_REPORTEES", JsonConvert.SerializeObject(new { message = "Unable to delete some users", usersWithReportees = usersWithReportees.Select(u => u.ManagerId).ToList() }));
            }
            var presenterUsers = DBEntityHelper.isUserPresenterInLiveModule(new List<int> { }, userIds.ToList(), Db);
            if (presenterUsers.Count > 0)
            {
                toDeleteUsers = toDeleteUsers.Except(presenterUsers).ToList();
            }

            Dictionary<string, string> headers = new Dictionary<string, string>();
            headers.Add("Access-Token", accessTokenString);
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer)}/api/evaluation/isUserEvaluatorOnA360DegreeFeedback";
            var partOf360Evaluators = ApiHelper.makeAPIPostCall<List<int>, List<int>>(apiUrl, headers, toDeleteUsers);
            var adminUserId = 0;

            if (partOf360Evaluators.Count > 0)
            {
                toDeleteUsers = toDeleteUsers.Except(partOf360Evaluators).ToList();
            }

            var assignmentGradedUsers = DBEntityHelper.getAssignmentGradedUsers(userIds.ToList(), dbPointer);

            if (assignmentGradedUsers.Any())
            {
                var assignmentGradedUserIds = assignmentGradedUsers.Select(a => a.UserId).ToList();
                toDeleteUsers = toDeleteUsers.Except(assignmentGradedUserIds).ToList();
            }
            bool doesAnyUserCreatedJourneyOrModule = Db.Learner_Journeys.Any(journey => toDeleteUsers.Contains(journey.Created_By)) ||
                                                     Db.Modules.Any(module => toDeleteUsers.Contains(module.Module_Author));
            if (toDeleteUsers.Count > 0)
            {
                adminUserId = await DBEntityHelper.deleteUser(toDeleteUsers.ToArray(), Db, dbPointer, accessTokenString);
            }

            //Auditlog for user deletion
            var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
            var performedByName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : "");
            var uniqueIdentifier = Guid.NewGuid();
            var auditlogData = new
            {
                auditEvent = AuditLogEvents.USERDELETION.ToString(),
                auditLogInfo = new
                {
                    actionDetail = $"{userIds.ToList().Count} {(userIds.ToList().Count > 1 ? "users were" : "user was")} deleted by {performedByName}"
                },
                performedBy = userId,
                performedByName,
                performedOn = DateTime.UtcNow,
                dbPointer,
                uniqueIdentifier
            };
            AppHelpers.pushtoAuditLogAsync(auditlogData, dbPointer);
            List<List<int>> userIdChunks = AppHelpers.ListPartitionToChunks<int>(userIds.ToList(), 1000);
            foreach (var userIdsToLog in userIdChunks)
            {
                var auditDetailedlogData = new
                {
                    auditEvent = AuditLogEvents.USERDELETION.ToString() + "_DETAILED",
                    auditLogInfo = new { userId = userIdsToLog.ToArray() },
                    dbPointer,
                    uniqueIdentifier
                };
                AppHelpers.pushtoAuditLogAsync(auditDetailedlogData, dbPointer);
            }

            if (doesAnyUserCreatedJourneyOrModule && adminUserId != 0)
            {
                var adminDetails = DBEntityHelper.getUserInfo(adminUserId, Db, dbPointer);
                if (adminDetails != null)
                {
                    response.AdminUserNameIfExists = adminDetails.UserName;

                }
            }
            response.executed = true;
            response.deletedUsers = toDeleteUsers;
            response.presenterInLiveModuleUsers = (from user in Db.Users
                                                   where presenterUsers.Contains(user.User_Id)
                                                   select new MinimalisticUser
                                                   {
                                                       UserId = user.User_Id,
                                                       FirstName = user.First_Name,
                                                       LastName = user.Last_Name
                                                   }).ToList();
            response.evaluatorIn360FeedbackUsers = partOf360Evaluators;
            response.assignmentGradedUsers = assignmentGradedUsers;
            //Remove cache for UserDefinedFieldsSummary since udf assigned to users may get changed.
            DBEntityHelper.invalidateUDFSummaryInCache(dbPointer);
            DBEntityHelper.invalidateGranularUDFSummaryInCache(dbPointer);
            return response;
        }

        [HttpGet, Route("api/user/getSearchFilterConfiguration")]
        public object getSearchFilterConfiguration()
        {
            var orgInfo = Db.Organization_Information.FirstOrDefault();
            var orgMetaDefinitions = Db.Organisation_Meta_Data_Definitions.Select(s => new
            {
                fieldName = s.Field_Name,
                fieldType = s.Field_Type
            });
            var searchConfig = orgInfo != null ? orgInfo.User_Search_Widget_Configuration : "";
            return new
            {
                searchConfigMetadata = searchConfig,
                orgMetaDefinitions
            };
        }

        [HttpGet, Route("api/user/getNotificationsCount")]
        public int getNotificationsCount()
        {
            //This will be removed when the app implements the system controller calls

            Dictionary<string, string> headers = new Dictionary<string, string>();
            headers.Add("Access-Token", accessTokenString);
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.NOTIFICATIONSERVICEURL, dbPointer)}{NotificationConstants.NOTIFICATIONS_COUNT_FOR_USER_API_URL}";
            int notificationCount = ApiHelper.makeAPIGetCall<int>(apiUrl, headers, NotificationHttpClient.NotificationClient);
            return notificationCount;
        }

        [HttpGet, Route("api/user/getNotifications/{skipCount}/{takeCount}")]
        public List<object> getNotifications(int skipCount, int takeCount)
        {
            string continuationToken = "";

            NotificationsResponse<NotificationServiceModel> notificationResponse = NotificationService.GetNotificationsForUser(dbPointer, accessTokenString, userId, 10, continuationToken);
            var notifications = notificationResponse.Notifications;

            return curateNotifications(notifications);
        }

        [HttpGet, Route("api/user/getNotifications")]
        public dynamic getNotifications(int takeCount)
        {
            string continuationToken = HttpContext.Current.Request.Headers["continuationToken"];

            NotificationsResponse<NotificationServiceModel> notificationResponse = NotificationService.GetNotificationsForUser(dbPointer, accessTokenString, userId, takeCount, continuationToken);
            var notifications = notificationResponse.Notifications;

            var response = new
            {
                data = curateNotifications(notifications),
                continuationToken = notificationResponse.token
            };
            return response;
        }

        [HttpGet, Route("api/user/deleteNotifications")]
        public string dismissAllNotification()
        {
            DismissNotficationRequest dismissAllNotficationRequest = new DismissNotficationRequest { dbPointer = dbPointer, userIds = new List<int> { userId } };
            string invocationId = NotificationService.DismissAllNotfication(dismissAllNotficationRequest);
            return invocationId;
        }

        [HttpGet, Route("api/user/getNotificationsDeletionProgress")]
        public float notificationDeletionProgress(string invocationId)
        {
            float deletionProgress = NotificationService.getDeleteNotificationProgress(dbPointer, invocationId);
            return deletionProgress;
        }

        private dynamic curateNotifications(List<NotificationServiceModel> notificationCosmosModels)
        {
            var notificationData = new List<object>();
            var assignmentModulesDetail = new List<BasicModuleInfo>();
            var assignmentSubmissionNotifications = notificationCosmosModels.Where(a => a.eventType == (int)NotificationEventTypes.ASSIGNMENT_SUBMITTED).ToList();
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var moocPublishEventNotifications = notificationCosmosModels.Where(a => a.eventType == (int)NotificationEventTypes.MOOC_MODULE_PUBLISHED).ToList();

            if (assignmentSubmissionNotifications.Any())
            {
                var activityIds = assignmentSubmissionNotifications.Select(a => a.entityId).ToList();
                assignmentModulesDetail = (from moduleActivityMap in Db.Module_Activities_Mapping
                                           join program in Db.Programs on moduleActivityMap.Modules.Skills.Program_Id equals program.Program_Id
                                           where activityIds.Contains(moduleActivityMap.Activity_ID)
                                           select new BasicModuleInfo
                                           {
                                               moduleId = moduleActivityMap.Module_ID,
                                               programId = program.Program_Id,
                                               programName = program.Program_Name,
                                               skillName = moduleActivityMap.Modules.Skills.Skill_Name,
                                               moduleType = moduleActivityMap.Modules.Module_Type
                                           }).ToList();
            }

            if (moocPublishEventNotifications.Any())
            {
                var moocPartnerIds = new List<int>();
                moocPublishEventNotifications.ForEach(notification =>
                {
                    var eventDataObject = JsonConvert.DeserializeObject<MoocModulePublishedEventData>(notification.eventData);
                    moocPartnerIds.Add(eventDataObject.moocPartnerId);
                });
                var clientUrl = (from dbOrgInfo in Db.Organization_Information
                                 select dbOrgInfo.Client_Url).FirstOrDefault();
                var moocModules = (from dbMoocModule in Db.MOOC_Course_Catalog
                                   where moocPartnerIds.Contains(dbMoocModule.MOOC_Course_ID)
                                   select new
                                   {
                                       moocPartnerId = dbMoocModule.MOOC_Course_ID,
                                       moduleUrl = dbMoocModule.Course_Url,
                                       partnerCourseId = dbMoocModule.Partner_Course_ID,
                                       metadata = dbMoocModule.MOOC_Partners.Meta_Data,
                                       courseMeta = dbMoocModule.Course_Meta_Data
                                   }).ToList();
                foreach (var moocNotification in moocPublishEventNotifications)
                {
                    var eventDataObject = JsonConvert.DeserializeObject<MoocModulePublishedEventData>(moocNotification.eventData);
                    var moocCatalog = moocModules.Where(a => a.moocPartnerId == eventDataObject.moocPartnerId).FirstOrDefault();
                    var moocUrls = SkillModule.getMoocModuleUrlForUser(clientUrl, currUser, moocCatalog.moduleUrl, (MoocPartners)moocCatalog.moocPartnerId, moocCatalog.courseMeta, moocCatalog.metadata, moocCatalog.partnerCourseId);
                    moocNotification.actionUrl = moocUrls.redirectUrl;
                }
            }

            foreach (var notification in notificationCosmosModels)
            {
                if (notification.eventData != null && !string.IsNullOrEmpty(notification.eventData))
                {
                    dynamic eventData = JsonConvert.DeserializeObject<dynamic>(notification.eventData);
                    if (notification.eventType == (int)NotificationEventTypes.ASSIGNMENT_SUBMITTED)
                    {
                        eventData = JsonConvert.DeserializeObject<AssignmentSubmissionData>(notification.eventData);
                        var moduleDetail = assignmentModulesDetail.Where(a => a.moduleId == eventData.lessonId).FirstOrDefault();
                        if (moduleDetail != null)
                        {
                            eventData.programName = moduleDetail.programName;
                            eventData.moduleType = moduleDetail.moduleType;
                            eventData.skillName = moduleDetail.skillName;
                        }
                        notification.eventData = JsonConvert.SerializeObject(eventData);
                    }
                    string skillImageUrl = eventData.skillImageUrl != null ? eventData.skillImageUrl : string.Empty;
                    notificationData.Add(new NotificationDTO
                    {
                        notificationId = notification.id,
                        eventType = notification.eventType,
                        eventData = notification.eventData,
                        skillImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(skillImageUrl, false),
                        entityId = notification.entityId,
                        UpdatedOn = notification.updatedOn,
                        notificationText = notification.notificationText,
                        actionUrl = notification.actionUrl,
                        expectedUsercontext = notification.expectedUsercontext
                    });
                }
            }
            return notificationData;
        }

        [HttpPost, Route("api/user/getStartedLiveModuleClassesNotifications")]
        public List<object> getStartedLiveModuleClassesNotifications(List<int> liveModuleClassIds)
        {
            var liveClassNotifications = new List<object>();
            if (liveModuleClassIds.Count > 0)
            {
                var moduleIds = (from module in Db.Modules
                                 where module.Module_Type == (int)ModuleTypes.LIVE &&
                                       liveModuleClassIds.Contains(module.Module_LessonId ?? 0)
                                 select module.Module_ID).ToList();
                liveClassNotifications.AddRange(DBEntityHelper.getLiveModuleStartedNotifications(Db, moduleIds));
            }
            return liveClassNotifications;
        }

        [HttpPost, Route("api/user/getStartedLiveModuleClassesNotificationsByModuleId")]
        public List<object> getStartedLiveModuleClassesNotificationsByModuleId(List<int> moduleIds)
        {
            var liveClassNotifications = new List<object>();
            if (moduleIds.Count > 0)
            {
                liveClassNotifications.AddRange(DBEntityHelper.getLiveModuleStartedNotifications(Db, moduleIds));
            }
            return liveClassNotifications;
        }

        [HttpPost, Route("api/user/deleteNotification/{notificationId}")]
        public async Task<bool> deleteNotification(string notificationId)
        {
            await NotificationService.RemoveNotificationByIds(dbPointer, new List<string> { notificationId }, accessTokenString, userId);
            return true;
        }

        [HttpGet, Route("api/user/getLiveSessionConfigForTeacher")]
        public object getLiveSessionConfigForTeacher()
        {
            var socketServerSetting = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
            var myBatches = (from userMapping in Db.Batches_User_Mapping
                             where userMapping.User_Id == userId
                             select userMapping.Batch_Id).ToList();
            return new
            {
                apiSocketServerUrl = socketServerSetting.communicationServerUrl,
                myBatches
            };
        }
        /*[DoesUserHasAdminContext]*/ //TODO : Create a new Filter for user has moderation permission and validate for this method
        [HttpGet, Route("api/user/getLiveSessionConfigForAdministrator")]
        public object getLiveSessionConfigForAdministrator()
        {
            return this.getLiveSessionConfigForTeacher();
        }

        [HttpGet, Route("api/user/getLiveSessionConfigForStudent")]
        public object getLiveSessionConfigForStudent()
        {
            var liveSessionIds = (from lessonExecution in Db.Lesson_Execution
                                  join userBatch in Db.Batches_User_Mapping
                                    on lessonExecution.Batch_Id equals userBatch.Batch_Id
                                  where userBatch.User_Id.Equals(userId) &&
                                    lessonExecution.Lesson_Plans.Item_Type == (int)LessonTopicItemTypes.CLASS
                                  select new
                                  {
                                      batchId = lessonExecution.Batch_Id,
                                      lessonId = lessonExecution.Lesson_Plans.Lesson_Id,
                                      courseId = lessonExecution.Lesson_Plans.Lessons.Course_Id,
                                      liveSessionId = lessonExecution.Live_Session_Id
                                  }).ToList();
            var myBatches = (from userMapping in Db.Batches_User_Mapping
                             where userMapping.User_Id == userId
                             select userMapping.Batch_Id).ToList();

            var socketServerSetting = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);

            return new
            {
                liveBatches = liveSessionIds,
                myBatches,
                apiSocketServerUrl = socketServerSetting.communicationServerUrl
            };
        }

        [HttpGet, Route("api/user/impersonateUser/{userId}")]
        public AuthResponse impersonateUser(int userId)
        {

            /// this method shouldn't be used in Corporate
            var user = Db.Users.Find(userId);
            if (user == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No User found with id {userId}");
            }
            var authRepo = new AuthRepository();
            var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
            var userIdentity = authRepo.getUserIdentity(currentSessionIdentifier);
            /*userIdentity.User.impersonatingUserId = userIdentity.User.UserId; // Caching the value so that it can be used while unimpersonating
            userIdentity.User.impersonatingUserName = userIdentity.User.UserName; // Caching the value so that it can be used while unimpersonating*/
            userIdentity.User.UserId = userId;
            userIdentity.User.UserName = user.User_Name;
            authRepo.updateUserProfileFromUserSessionIdentity(userIdentity, currentSessionIdentifier);

            var authResponse = new AuthResponse();

            //changing learner user id to access token
            var accessToken = getAccessToken();
            accessToken.userId = userId;
            authResponse.accessToken = CryptoHelper.Encrypt(accessToken);

            return authResponse;
        }

        [HttpPost, Route("api/user/getAnalyticsForStudent")]
        public object getAnalyticsForStudent(StudentAnalyticsRequest request)
        {
            var userBatchMappingList = (from batchusermapping in Db.Batches_User_Mapping
                                        where batchusermapping.User_Id == request.userId
                                        select new LearnerParentAnalytics
                                        {
                                            programId = batchusermapping.Courses.Programs.Program_Id,
                                            programName = batchusermapping.Courses.Programs.Program_Name,
                                            courseName = batchusermapping.Courses.Course_Name,
                                            courseId = batchusermapping.Courses.Course_Id,
                                            batchId = batchusermapping.Batches.Batch_ID
                                        }).OrderBy(name => name.programName).ToList();
            foreach (var batch in userBatchMappingList)
            {
                var totalActivities = (from batchusermapping in Db.Batches_User_Mapping
                                       join lessonExecution in Db.Lesson_Execution
                                       on batchusermapping.Batch_Id equals lessonExecution.Batch_Id
                                       join lessonPlans in Db.Lesson_Plans on
                                       lessonExecution.Plan_Item_Key equals lessonPlans.Plan_Item_Key
                                       where batchusermapping.User_Id == request.userId && lessonExecution.Batch_Id == batch.batchId
                                       && lessonExecution.Launch_Date >= request.startDate && lessonExecution.Launch_Date <= request.endDate
                                       select new
                                       {
                                           lessonPlans.Item_Type
                                       }).ToList();

                var totalLiveClasses = totalActivities.Where(activity => activity.Item_Type == 2);
                var totalHomeActivities = totalActivities.Where(activity => activity.Item_Type == 1);

                if (totalLiveClasses.Count() > 0)
                {
                    var attendedLiveClasses = (from batchusermapping in Db.Batches_User_Mapping
                                               join lessonExecution in Db.Lesson_Execution
                                               on batchusermapping.Batch_Id equals lessonExecution.Batch_Id
                                               join lessonPlans in Db.Lesson_Plans on
                                               lessonExecution.Plan_Item_Key equals lessonPlans.Plan_Item_Key
                                               join participantAttended in Db.Learner_Class_Participation
                                               on lessonExecution.Live_Session_Id equals participantAttended.Live_Session_Id
                                               where batchusermapping.User_Id == request.userId && lessonExecution.Batch_Id == batch.batchId && lessonPlans.Item_Type == 2 && participantAttended.Participant_Id == request.userId
                                                  && lessonExecution.Launch_Date >= request.startDate && lessonExecution.Launch_Date <= request.endDate
                                               && participantAttended.Participation_Date >= request.startDate && participantAttended.Participation_Date <= request.endDate
                                               select new
                                               {
                                                   participantAttended
                                               }).DistinctBy(p => p.participantAttended.Live_Session_Id).ToList();
                    batch.attendedLiveClasses = attendedLiveClasses.Count();
                }
                if (totalHomeActivities.Count() > 0)
                {
                    var completedHomeActivities = (from batchusermapping in Db.Batches_User_Mapping
                                                   join lessonExecution in Db.Lesson_Execution
                                                   on batchusermapping.Batch_Id equals lessonExecution.Batch_Id
                                                   join lessonPlans in Db.Lesson_Plans on
                                                   lessonExecution.Plan_Item_Key equals lessonPlans.Plan_Item_Key
                                                   join activityCompletion in Db.Learner_Activity_Completion
                                                   on lessonPlans.Item_Id equals activityCompletion.Activity_Id
                                                   where batchusermapping.User_Id == request.userId && activityCompletion.User_Id == request.userId && lessonExecution.Batch_Id == batch.batchId && lessonPlans.Item_Type == 1 && activityCompletion.Is_Complete == true
                                                      && lessonExecution.Launch_Date >= request.startDate && lessonExecution.Launch_Date <= request.endDate
                                                   && activityCompletion.Completed_On >= request.startDate && activityCompletion.Completed_On <= request.endDate
                                                   select new
                                                   {
                                                       activityCompletion
                                                   }).ToList();
                    batch.completedHomeActivities = completedHomeActivities.Count();
                }
                batch.totalHomeActivities = totalHomeActivities.Count();
                batch.totalLiveClasses = totalLiveClasses.Count();

            }
            return userBatchMappingList;
        }

        [HttpGet, Route("api/user/unImpersonateUser")]
        public AuthResponse unImpersonateUser()
        {
            ///This method shouldn't be used in corporate
            var authRepo = new AuthRepository();
            var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
            var userIdentity = authRepo.getUserIdentity(currentSessionIdentifier);
            /*userIdentity.User.UserId = userIdentity.User.impersonatingUserId; // restoring from cache;
            userIdentity.User.UserName = userIdentity.User.impersonatingUserName; // restoring from cache;
            userIdentity.User.impersonatingUserId = 0;
            userIdentity.User.impersonatingUserName = "";*/
            authRepo.updateUserProfileFromUserSessionIdentity(userIdentity, currentSessionIdentifier);

            var authResponse = new AuthResponse();

            //changing parent user id to access token
            var accessToken = getAccessToken();
            accessToken.userId = userIdentity.User.UserId;
            authResponse.accessToken = CryptoHelper.Encrypt(accessToken);

            return authResponse;
        }

        [HttpGet, Route("api/user/getStudentsForParent")]
        public List<UserInfo> getStudentsForParent()
        {
            var studentUserIds = (from studentParentMapping in Db.Student_Parent_Mapping
                                  where studentParentMapping.Parent_User_Id == userId
                                  select studentParentMapping.Student_User_Id);

            var studentUsers = (from user in Db.Users
                                where studentUserIds.Contains(user.User_Id)
                                select new UserInfo
                                {
                                    UserId = user.User_Id,
                                    UserName = user.User_Name,
                                    FirstName = user.First_Name,
                                    LastName = user.Last_Name,
                                    ProfilePic = user.Profile_Pic
                                }).ToList();

            studentUsers.ForEach(u => u.UserImage = AppHelpers.getIoHelper().getAbsoluteUrl(u.ProfilePic, false));

            return studentUsers;
        }
        [BypassFilter]
        [HtmlSanitizerFilter(bypassFilter: true, new string[] { "img" })]
        [HttpPost, Route("api/user/exportDataToExcel")]
        public HttpResponseMessage exportDataToExcel(ExportToExcelRequest exportRequest)
        {
            bool exportAsFile;
            bool.TryParse(Request.GetQueryString("exportAsFile"), out exportAsFile);
            string ipAddress = AppHelpers.GetClientIp(HttpContext.Current.Request);
            if (!AppHelpers.canDownloaadFromIPAddress(Db, ipAddress))
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.Unauthorized)
                {
                    Content = new StringContent(JsonConvert.SerializeObject(new { message = $"Download is not allowed from IP {ipAddress}", prohibitedIpAccess = true }), Encoding.UTF8, "application/json")
                });
            }

            return AppHelpers.exportDataToExcel(exportRequest, exportAsFile, dbPointer);
        }

        //TODO :  We need to remove this method as web is the only place we are using this. Mobile app uses analytics microservices.
        [HttpPost, Route("api/leaderboard/getLeaderboardData")]
        public LeaderboardEntity getLeaderboardData(LeaderboardDataRequest requestData)
        {
            if (requestData.userId > 0 && requestData.userId != userId)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }
            //resetting the userId with the loggedin user id.

            requestData.userId = userId;
            LeaderboardEntity leaderboardEntity = DBEntityHelper.getLeaderboardDetails(dbPointer, getDBConnectionToUseForHomePageData(), requestData);
            return leaderboardEntity;
        }

        [HttpGet, Route("api/user/getLeaderboardLogs")]
        public dynamic getLeaderboardLogs()
        {
            int limit = Int32.Parse(Request.GetQueryString("limit", "0"));
            int offset = Int32.Parse(Request.GetQueryString("offset", "0"));
            int totalLogsCount = 0;
            List<LeaderboardLog> leaderboardLogs = new List<LeaderboardLog>();
            var recentLeaderboardLogsQuery = (from log in Db.Leaderboard_Log
                                              where log.User_Id == userId
                                              && log.Points_Earned > 0
                                              orderby log.Event_Date descending
                                              select new LeaderboardLog
                                              {
                                                  userId = log.User_Id,
                                                  eventIdentifier = log.Event_Identifier,
                                                  eventDate = log.Event_Date,
                                                  eventEntityId = log.Event_Entity_Id,
                                                  pointsEarned = log.Points_Earned,
                                                  pointsMetaData = log.Points_MetaData,
                                                  updatedOn = log.Updated_On
                                              });

            totalLogsCount = recentLeaderboardLogsQuery.Count();
            if (totalLogsCount == 0)
            {
                return new
                {
                    totalLogsCount = 0,
                    logs = leaderboardLogs
                };
            }
            if (offset > 0)
            {
                recentLeaderboardLogsQuery = recentLeaderboardLogsQuery.Skip(() => offset);
            }
            if (limit > 0)
            {
                recentLeaderboardLogsQuery = recentLeaderboardLogsQuery.Take(() => limit);
            }
            var logs = recentLeaderboardLogsQuery.ToList();
            var activityBasedLogs = new List<LeaderboardLog>();
            var moduleBasedLogs = new List<LeaderboardLog>();
            var otherLogs = new List<LeaderboardLog>();
            var artifactLogs = new List<LeaderboardLog>();
            var ioHelper = AppHelpers.getIoHelper();
            foreach (LeaderboardLog log in logs)
            {
                LeaderboardEventCategories entityType = log.getEntityType();
                log.entityType = entityType;
                if (entityType == LeaderboardEventCategories.ACTIVITY)
                {
                    activityBasedLogs.Add(log);
                }
                else if (entityType == LeaderboardEventCategories.MODULE)
                {
                    moduleBasedLogs.Add(log);
                }
                else if (entityType == LeaderboardEventCategories.ARTIFACT)
                {
                    artifactLogs.Add(log);
                }
                else
                {
                    otherLogs.Add(log);
                }
                log.eventDate = (DateTime)AppHelpers.getDateInUTCFormatForClient(log.eventDate);
                log.updatedOn = (DateTime)AppHelpers.getDateInUTCFormatForClient(log.updatedOn);
            }
            updateModuleDetailsOnModuleLogs(moduleBasedLogs, ioHelper);
            updateActivityAndModuleDetailsOnActivityLogs(activityBasedLogs, ioHelper);
            updateArtifactDetailsOnArtifactLogs(artifactLogs);
            List<LeaderboardLog> logsToSend = moduleBasedLogs
                .Concat(activityBasedLogs)
                .Concat(artifactLogs)
                .Concat(otherLogs)
                .OrderByDescending(log => log.eventDate)
                .ToList(); //Note that order by should be same as the initial query.

            return new
            {
                totalLogsCount,
                logs = logsToSend
            };

        }

        private void updateArtifactDetailsOnArtifactLogs(List<LeaderboardLog> artifactLogs)
        {
            if (!artifactLogs.Any()) return;
            List<int> artifactLogIds = artifactLogs.Select(l => l.eventEntityId).ToList();
            var actualArtifactIdMapping = (from artifact in Db.Artifacts
                                           where artifactLogIds.Contains(artifact.Id)
                                           select new { artifactId = artifact.Artifact_Id, id = artifact.Id }).ToList();
            var actualArtifactIds = actualArtifactIdMapping.Select(a => a.artifactId).ToList();
            var artifacts = ArtifactEntityHelper.getArtifactsByIds(Db, actualArtifactIds, false);
            foreach (LeaderboardLog log in artifactLogs)
            {
                string actualArtifactId = actualArtifactIdMapping.Where(am => am.id == log.eventEntityId).Select(a => a.artifactId).FirstOrDefault();
                var artifactInfo = artifacts.FirstOrDefault(a => a.id == actualArtifactId);
                log.moduleName = artifactInfo.title;
            }
        }

        private void updateModuleDetailsOnModuleLogs(List<LeaderboardLog> moduleLogs, IIoHelper ioHelper)
        {
            if (!moduleLogs.Any()) return;
            List<int> moduleIds = moduleLogs.Select(m => m.eventEntityId).ToList();
            var moduleInfos = (from module in Db.Modules
                               where moduleIds.Contains(module.Module_ID)
                               select new
                               {
                                   moduleId = module.Module_ID,
                                   moduleName = module.Module_Name,
                                   moduleImageUrl = module.Module_Image_URL
                               }).ToList();
            foreach (LeaderboardLog log in moduleLogs)
            {
                var moduleInfo = moduleInfos.FirstOrDefault(m => m.moduleId == log.eventEntityId);
                if (moduleInfo != null)
                {
                    log.moduleName = moduleInfo.moduleName;
                    log.moduleImageUrl = ioHelper.getAbsoluteUrl(moduleInfo.moduleImageUrl, false);
                }
            }

        }

        private void updateActivityAndModuleDetailsOnActivityLogs(List<LeaderboardLog> activityLogs, IIoHelper ioHelper)
        {
            if (!activityLogs.Any()) return;
            List<int> activityIds = activityLogs.Select(m => m.eventEntityId).ToList();
            var activityAndModuleInfos = (from activity in Db.Activities
                                          where activityIds.Contains(activity.Activity_ID)
                                          select new
                                          {
                                              activityId = activity.Activity_ID,
                                              activityName = activity.Activity_Name,
                                              moduleName = activity.Module_Activities_Mapping.FirstOrDefault().Modules.Module_Name,
                                              mappingMetaData = activity.Module_Activities_Mapping.FirstOrDefault().Mapping_Meta_Data,
                                              moduleImageUrl = activity.Module_Activities_Mapping.FirstOrDefault().Modules.Module_Image_URL
                                          }).ToList();
            var languageMap = new Dictionary<string, string>();
            var isMultiLanguageContentEnabled = DBEntityHelper.isMultiLanguageContentEnabled(Db);
            if (isMultiLanguageContentEnabled)
            {
                languageMap = (from lang in Db.Constants_Language
                               select lang).ToDictionary(l => l.Disprz_Language_Code, l => l.Language_Name);
            }

            foreach (LeaderboardLog log in activityLogs)
            {
                var moduleActivityInfo = activityAndModuleInfos.FirstOrDefault(a => a.activityId == log.eventEntityId);
                if (moduleActivityInfo != null)
                {
                    log.moduleName = moduleActivityInfo.moduleName;
                    log.moduleImageUrl = ioHelper.getAbsoluteUrl(moduleActivityInfo.moduleImageUrl, false);
                    log.activityName = moduleActivityInfo.activityName;
                    var mappingMetaObject = new ModuleActivityMappingMeta();
                    string contentLanguage = string.Empty;
                    if (!string.IsNullOrEmpty(moduleActivityInfo.mappingMetaData) && isMultiLanguageContentEnabled)
                    {
                        mappingMetaObject = JsonConvert.DeserializeObject<ModuleActivityMappingMeta>(moduleActivityInfo.mappingMetaData);
                        var languageName = languageMap.ContainsKey(mappingMetaObject.contentLanguage) ? languageMap[mappingMetaObject.contentLanguage] : "";
                        if (!string.IsNullOrEmpty(languageName))
                        {
                            log.activityName = $"{moduleActivityInfo.activityName} ({languageName})";
                        }
                    }

                }
            }

        }

        [HttpPost, Route("api/user/sendPushNotification")]
        public bool sendPushNotification(ChatNotificationData data)
        {
            List<string> pushNotificationTokens = new List<string>();
            var ioHelper = AppHelpers.getIoHelper();
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var pushData = new ChatNotificationPushData()
            {
                eventType = data.eventType,

            };

            var notificaitonData = new UserDeviceChatNotificationDisplay();
            if (data.isTeam)
            {
                pushNotificationTokens = (from teamMember in Db.Team_Members
                                          join userDevice in Db.User_Device_Notification_Register
                                          on teamMember.Member_Id equals userDevice.User_Id
                                          where teamMember.Team_Id == data.contextIdentifier && teamMember.Member_Id != data.senderId && data.userIds.Contains(teamMember.Member_Id)
                                          select userDevice.Device_Notification_Identifier).ToList();

                var team = Db.Teams.Include("Team_Members").Include("Team_Members.Users").FirstOrDefault(s => s.Team_Id == data.contextIdentifier);

                notificaitonData.title = team.Team_Name;
                notificaitonData.message = $"{currUser.FirstName} {currUser.LastName} : {data.messageText}";

                pushData.chatItemData = new ChatItems()
                {
                    isTeam = true,
                    name = team.Team_Name,
                    members = team.Team_Members.Select(member => new ChatContactItem()
                    {
                        itemId = member.Users.User_Id,
                        name = $"{member.Users.First_Name} {member.Users.Last_Name}",
                        userName = member.Users.User_Name,
                        profilePic = string.IsNullOrEmpty(member.Users.Profile_Pic) ? "" : ioHelper.getAbsoluteUrl(member.Users.Profile_Pic, false)
                    }).ToList(),
                    itemId = team.Team_Id
                };

            }
            else
            {
                pushNotificationTokens = (from userDevice in Db.User_Device_Notification_Register
                                          where data.userIds.Contains(userDevice.User_Id)
                                          select userDevice.Device_Notification_Identifier).ToList();

                //  var toUser = Db.Users.Find(data.contextIdentifier);

                notificaitonData.title = $"{currUser.FirstName} {currUser.LastName}";
                notificaitonData.message = data.messageText;
                pushData.chatItemData = new ChatItems()
                {
                    isTeam = false,
                    name = $"{currUser.FirstName} {currUser.LastName}",
                    userName = currUser.UserName,
                    profilePic = currUser.UserImage,
                    members = new List<ChatContactItem>(),
                    itemId = currUser.UserId
                };
            }

            //var firebaseConfig = DBEntityHelper.getSystemConfiguration(Db).firebase;
            //var notificationService = new NotificationService();
            notificaitonData.notificationDTO = pushData;
            //notificationService.sendPushNotification(pushNotificationTokens, notificaitonData, dbPointer, firebaseConfig);
            NotificationService.sendPushNotification(pushNotificationTokens, notificaitonData, accessTokenString, dbPointer);

            return true;
        }

        [HttpGet, Route("api/user/renewToken")]
        public string renewToken()
        {
            var headerValues = Request.Headers.GetValues("Access-Token");
            var headerValueList = headerValues as IList<string> ?? headerValues.ToList();
            var accessTokenString = headerValueList.First();
            var accessToken = CryptoHelper.Decrpt<AccessToken>(accessTokenString);
            var expiryTime = accessToken.generatedOn.AddMinutes(accessToken.expiry);
            if (expiryTime < DateTime.UtcNow)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User's Session Expired.");
            }
            accessToken.generatedOn = DateTime.UtcNow;
            return CryptoHelper.Encrypt(accessToken);
        }

        [HttpGet, Route("api/user/getMyReportees")]
        public List<Reportee> getMyReportees()
        {
            var reportees = (from userMapping in Db.User_Managers
                             join user in Db.Users on userMapping.User_Id equals user.User_Id
                             where userMapping.Manager_Id == userId
                             select new Reportee
                             {
                                 UserId = userMapping.User_Id,
                                 firstName = user.First_Name,
                                 lastName = user.Last_Name,
                                 profilePic = user.Profile_Pic,
                                 managerTypeId = user.Managers.
                                                      Where(m => m.Manager_Id == userId).Select(m => m.Manager_Type_Id).FirstOrDefault(),
                                 UserName = user.User_Name,
                                 UserStatus = user.User_Status
                             }).ToList();

            var ioHelper = AppHelpers.getIoHelper();
            reportees.ForEach(reportee => reportee.profilePic = ioHelper.getAbsoluteUrl(reportee.profilePic, false));
            return reportees;
        }

        [HttpPost, Route("api/user/getUDFOfUsers")]
        public List<UserUdfForReport> getUDFOfUsers(List<int> userIds)
        {
            var allLearners = (from user in Db.Users
                               where userIds.Contains(user.User_Id)
                               select new UserWithMetaData
                               {
                                   UserId = user.User_Id,
                                   userMetaDataItems = user.User_Meta_Data.ToList()
                               }).ToList();

            List<UserUdfForReport> usersList = DBEntityHelper.packageAsUserMetaList(dbPointer, allLearners, Db);

            var userManagers = (from userManager in Db.User_Managers
                                where userIds.Contains(userManager.User_Id) && userManager.Manager_Type_Definitions.Is_Filterable
                                select new UserManagerInfo
                                {
                                    userId = userManager.User_Id,
                                    managerId = userManager.Manager_Id,
                                    managerName = userManager.Users.Display_Name,
                                    managerTypeId = userManager.Manager_Type_Id
                                }).ToList();
            if (userManagers.Any())
            {
                usersList.ForEach(user =>
                {
                    user.managerList = userManagers.Where(um => um.userId == user.userId).ToList();
                });
            }
            return usersList;
        }

        [HttpPost, Route("api/user/getUsersWithUDF")]
        public List<UsersInfo> getUsersWithUDF(List<int> userIds)
        {
            var allLearners = (from user in Db.Users
                               where userIds.Contains(user.User_Id)
                               select new UserWithMetaData
                               {
                                   UserId = user.User_Id,
                                   UserName = user.User_Name,
                                   FirstName = user.First_Name,
                                   LastName = user.Last_Name,
                                   ProfilePic = user.Profile_Pic,
                                   userMetaDataItems = user.User_Meta_Data.ToList()
                               }).ToList();
            allLearners.ForEach(u => u.ProfilePic = AppHelpers.getIoHelper().getAbsoluteUrl(u.ProfilePic, false));
            var metaDataValues = DBEntityHelper.packageAsUserMetaList(dbPointer, allLearners.Select(s => new UserWithMetaData()
            {
                UserId = s.UserId,
                userMetaDataItems = s.userMetaDataItems
            }).ToList(), Db);

            var usersList = allLearners.Select(user => new UsersInfo()
            {
                userId = user.UserId,
                userName = user.UserName,
                userFirstName = user.FirstName,
                userLastName = user.LastName,
                ProfilePic = user.ProfilePic,
                userEmail = user.Email,
                userProfileLink = user.userProfileLinks,
                roleName = user.RoleName,
                userDefinedFields = metaDataValues.FirstOrDefault(s => s.userId == user.UserId).userDefinedFields
            }).ToList();

            return usersList;
        }

        [HttpPost, Route("api/user/getListOfUsers")]
        public List<Dictionary<string, string>> getListOfUsers(List<int> userIds)
        {
            var allLearners = (from user in Db.Users
                               where userIds.Contains(user.User_Id)
                               select new UserWithMetaData
                               {
                                   RoleName = user.Role_Name,
                                   contexts = user.User_Contexts,
                                   UserId = user.User_Id,
                                   UserName = user.User_Name,
                                   FirstName = user.First_Name,
                                   LastName = user.Last_Name,
                                   Email = user.Email,
                                   ProfilePic = user.Profile_Pic
                               }).ToList();
            allLearners.ForEach(user => user.userMetaDataItems = new List<User_Meta_Data>());
            allLearners.ForEach(u => u.ProfilePic = AppHelpers.getIoHelper().getAbsoluteUrl(u.ProfilePic, false));
            return DBEntityHelper.packageAsUserList(dbPointer, allLearners, Db);
        }

        [HttpPost, Route("api/user/getUnusedAccountOfUsers")]
        public int getUnusedAccountOfUsers(UserSearchRequest searchRequest)
        {
            return DBEntityHelper.getNotUsedUsersCount(Db);
        }

        /// <summary>
        /// Method to get searched users
        /// </summary>
        /// <param name="searchRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/user/searchUsers")]
        public UserSearchResult SearchUsers(UserSearchRequest searchRequest)
        {
            var userDetails = performSearchOperation(searchRequest);
            return ApplySearchFilters(userDetails, searchRequest);
        }

        /// <summary>
        /// Method to get searched users for OJT
        /// </summary>
        /// <param name="searchRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/user/searchUsersOJT")]
        public UserSearchResult SearchUsersOJT(UserSearchRequest searchRequest)
        {
            return performOJTSearchOperation(searchRequest);
        }

        /// <summary>
        /// Method to get searched users
        /// </summary>
        /// <param name="moduleId"></param>
        /// <param name="searchRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/user/searchReporteesForModuleEnrollment/{moduleId}")]
        public ReporteesSearchResult SearchReportees([FromUri] int moduleId, [FromBody] UserSearchRequest searchRequest)
        {
            int batchId = int.TryParse(Request.GetQueryString("batchId"), out batchId) ? batchId : 0;
            searchRequest.FetchReportees = true;
            searchRequest.fetchAllLearners = true;

            var userDetails = performSearchOperation(searchRequest);
            UserSearchResult result = ApplySearchFilters(userDetails, searchRequest);

            List<int> userIds = userDetails.Select(u => u.userId).ToList();
            object queryParam = new { managerId = userId, moduleId, batchId, userIds = string.Join(",", userIds) };

            List<JsonConverter> converters = new List<JsonConverter>
                {
                    new JsonStringEnumConverter<EnrollmentStatusCode>(),
                };

            SqlMapper.AddTypeHandler(new EnumTypeHandler<EnrollmentDetail>(converters));
            List<UsersEnrollmentDetail> usersEnrollmentDetail = _sqlFileHelper.ExecuteQuery(
                _sqlFileHelper.GetSqlFile()(SQLFileConstants.GetReporteesModuleEnrollmentDetails),
                queries => _dapperHelper.QueryList<UsersEnrollmentDetail>(queries, queryParam, dbPointer));
            SqlMapper.ResetTypeHandlers();

            Dictionary<int, EnrollmentDetail> enrollmentDetail = usersEnrollmentDetail.ToDictionary(u => u.UserId, u => u.EnrollmentDetail);

            var usersEnrollmentDetails = new List<UserWithEnrollmentDetail>();
            result.userDetails.ForEach(userDetail =>
            {
                var enrollmentDetails = enrollmentDetail[userDetail.userId];
                UserWithEnrollmentDetail user = new UserWithEnrollmentDetail(userDetail, enrollmentDetails);
                usersEnrollmentDetails.Add(user);
            });

            var response = new ReporteesSearchResult
            {
                TotalUserCount = result.totalUserCount,
                InactiveUserCount = result.inactiveUserCount,
                UserDetails = usersEnrollmentDetails
            };
            return response;
        }

        /// <summary>
        /// Method to get searched users for meeting schedule
        /// </summary>
        /// <param name="searchRequest"></param>
        /// <returns></returns>
        [HttpPost, Route("api/user/searchUserForMeeting")]
        public UserSearchResulForMeeting SearchUserForMeeting(UserSearchRequest searchRequest)
        {

            var userDetails = performSearchOperation(searchRequest);
            var userSearchResult = ApplySearchFilters(userDetails, searchRequest);
            var unAvailableUserIds = new List<int>();
            bool IsTrainerConflictDetectionEnabled = DBEntityHelper.IsSessionTrainerConflictDetectionEnabled(Db);

            if (IsTrainerConflictDetectionEnabled)
            {
                WebClient webClient = new WebClient
                {
                    Headers = {
                        ["Content-type"] = "application/json",
                        ["Access-Token"] = accessTokenString
                    },
                    Encoding = Encoding.UTF8
                };
                string classroomServiceBaseUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.CLASSROOMMICROSERVICEAPIURL, dbPointer);
                string endpoint = $"{classroomServiceBaseUrl}api/calendar/check-meeting-availability";
                var request = new
                {
                    StartTime = searchRequest.MeetingStartTime,
                    EndTime = searchRequest.MeetingEndTime,
                    UserIds = userSearchResult.userDetails.Select(u => u.userId),
                    EntityId = searchRequest.MeetingEntityId,
                    EntityType = searchRequest.MeetingEntityType
                };
                string requestString = JsonConvert.SerializeObject(request);

                try
                {
                    string response = webClient.UploadString(endpoint, "POST", requestString);
                    unAvailableUserIds = JsonConvert.DeserializeObject<List<int>>(response);
                }
                catch (WebException ex)
                {
                    LogHelper.logError("Error during SearchUserForMeeting", ex, request, dbPointer);
                    var resp = new StreamReader(ex.Response.GetResponseStream()).ReadToEnd();
                    HttpWebResponse res = (HttpWebResponse)ex.Response;

                    string responseContent;
                    using (var stream = res.GetResponseStream())
                    using (var reader = new StreamReader(stream))
                    {
                        responseContent = reader.ReadToEnd();
                    }
                    var message = new HttpResponseMessage((HttpStatusCode)res.StatusCode)
                    {
                        Content = new StringContent(responseContent, Encoding.UTF8, "application/json")
                    };

                    throw new HttpResponseException(message);
                }
            }
            var result = new UserSearchResulForMeeting
            {
                UserSearchResult = userSearchResult,
                UnAvailableUserIds = unAvailableUserIds
            };
            return result;
        }

        /// <summary>
        /// Save User with custom user management rules
        /// </summary>
        /// <param name="userInfo"></param>
        /// <returns></returns>
        [HttpPost, Route("api/user/custom-user-management/save-user")]
        public async Task<UserInfo> CustomUserMangementSaveUserAsync(UserInfo userInfo)
        {
            bool addAdminToAllSkills = false;
            bool canUpdateSkillMapping = false;
            bool toIncludeSensitiveFields = false;
            bool isApprovalNeeded = false;
            var isCreation = userInfo.UserId == 0;
            userInfo.UserName = userInfo.UserName.Trim();
            userInfo.FirstName = userInfo.FirstName.Trim();
            userInfo.LastName = userInfo.LastName.Trim();
            userInfo.Email = userInfo.Email.Trim();
            userInfo.mobileNumber = userInfo.mobileNumber.Trim();
           
            var userbasicInfo = new UserBasicDetailUpdateDTO
            {
                UserId = userInfo.UserId,
                FirstName = userInfo.FirstName,
                LastName = userInfo.LastName,
                Email = userInfo.Email,
                mobileNumber = userInfo.mobileNumber
            };
            var error = ValidateBasicUserDetails(userbasicInfo);
            if (error != null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, error.ErrorCode, error.Message);
            }
            if (userInfo.UserImage.IsValidUrl())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
            }
            if (string.IsNullOrWhiteSpace(userInfo.mobileNumber))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_User_002.ErrorCode, APIResponseErrors.DIS_User_002.Message);
            }
            if (string.IsNullOrWhiteSpace(userInfo.Email))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_User_001.ErrorCode, APIResponseErrors.DIS_User_001.Message);
            }
            var beforeUpdateUserInfo = !isCreation ? DBEntityHelper.getUserInfo(userInfo.UserId, Db, dbPointer) : new UserInfo();

            bool validateEmail = isCreation ||!beforeUpdateUserInfo.Email.Equals(userInfo.Email, StringComparison.OrdinalIgnoreCase);

            bool validateMobileNumber = isCreation || !beforeUpdateUserInfo.mobileNumber.Equals(userInfo.mobileNumber);
            if (validateEmail || validateMobileNumber)
            {
                var EmailAndMobileNumberExists = await DBEntityHelper.CheckIfEmailAndMobileNumberExists(userInfo.mobileNumber, userInfo.Email, dbPointer);
                if (EmailAndMobileNumberExists != null)
                {
                    if (validateEmail && EmailAndMobileNumberExists.EmailExists)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_User_009.ErrorCode, APIResponseErrors.DIS_User_009.Message);
                    }
                    if (validateMobileNumber && EmailAndMobileNumberExists.MobileNumberExists)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_User_008.ErrorCode, APIResponseErrors.DIS_User_008.Message);
                    }
                }
            }

            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var ioHelper = AppHelpers.getIoHelper();
            CustomUserMangementRule ruleSet = GetCustomUserManagementRule();
            //checking and setting permissions and admin restriction

            if (ruleSet.Permissions != null && ruleSet.Permissions.Any())
            {
                var (productPermissions, contexts) = GetMatchingPermissions(ruleSet.Permissions, userInfo.organizationalMetaDataFields);
                userInfo.productPermissions = productPermissions;

                if (string.IsNullOrWhiteSpace(contexts))
                {
                    //assigning default permissions and contexts
                    userInfo.contexts = JsonConvert.SerializeObject(new List<int> { (int)UserContexts.LEARNER });
                    userInfo.productPermissions = new List<UserPermission>();
                }
                else
                    userInfo.contexts = contexts;
            }
            if (ruleSet.AdminRestrictions != null && ruleSet.AdminRestrictions.Any())
                userInfo.adminRestrictionsData = GetMatchedRestrictionFields(ruleSet.AdminRestrictions, userInfo.organizationalMetaDataFields);
            //Auto population logic for custom fields

            if (ruleSet.AutoPopulateFields != null)
            {
                var sourceValue = userInfo.organizationalMetaDataFields.FirstOrDefault(m => m.fieldId == ruleSet.AutoPopulateFields.LookupFieldId).fieldValue;
                if (sourceValue != null && !string.IsNullOrWhiteSpace(sourceValue) && ruleSet.AutoPopulateFields.Conditions.Any())
                {
                    var conditions = ruleSet.AutoPopulateFields.Conditions;
                    conditions.Add(new AllowedFieldListItemIds()
                    {
                        listItemIds = new List<int> { Convert.ToInt32(sourceValue) },
                        fieldId = ruleSet.AutoPopulateFields.LookupFieldId
                    });
                    var targetMetadata = userInfo.organizationalMetaDataFields.FirstOrDefault(m => m.fieldId == ruleSet.AutoPopulateFields.TargetFieldId);
                    if (targetMetadata != null)
                    {
                        targetMetadata.fieldValue = await DBEntityHelper.GetUserWithMatchedFields(conditions, dbPointer)
                                                        ?? string.Empty;
                    }
                }
            }
            
            checkUserUpdateAccess(userInfo);
            //checking user for approval
            if (isCreation && ruleSet.ApprovalRequest != null && userInfo.userStatus == (int)UserStatus.ACTIVE)
            {
                var currUserDefinedField = DBEntityHelper.getUsersUdfs(Db, new List<int>() { userId });
                if (HasApprovalRequestAccess(ruleSet.ApprovalRequest, currUserDefinedField, userInfo.organizationalMetaDataFields))
                {
                    //making user as locked for approval flow
                    isApprovalNeeded = true;
                    userInfo.userStatus = (int)UserStatus.LOCKED;
                }
            }

            if (isCreation)
                 userInfo.Created_By = userId;

            if (!isCreation)
            {
                if (userInfo.userStatus == (int)UserStatus.INACTIVE)
                {
                    List<ManagerToUsersMapping> userWithReportees = DBEntityHelper.GetUsersWithReportees(Db, new List<int> { userInfo.UserId });
                    if (userWithReportees.Count != 0)
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "USER_HAS_REPORTEES", "User has reportees!");
                }
            }
            bool isSelfUpdateByNonAdmin = false;
            if (userInfo.UserId == userId)
            {
                //Validating whether the user is elevating himself
                bool isAllowed = true;
                string currentContexts = currUser.contexts;
                string updatedContexts = userInfo.contexts;
                if (!currUser.doesUserhasAdminRights())
                {
                    isSelfUpdateByNonAdmin = true;
                }
                if (currentContexts != updatedContexts && !currUser.doesUserhasAdminRights())
                {
                    isAllowed = false;
                }
                if (isAllowed && !AppHelpers.checkProductPermissionChange(currUser.getProductPermissions(Db), userInfo.productPermissions) &&
                    !currUser.doesUserhasAdminRights())
                {
                    isAllowed = false;
                }
                if (!isAllowed)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to Admin Screens.");
                }
                if (!currUser.doesUserhasAdminRights() && DBEntityHelper.checkIfReportingHierarchyChanged(userInfo, Db, userId))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, APIResponseErrors.DIS_Common_009.ErrorCode, APIResponseErrors.DIS_Common_009.Message);
                }

                //Validating whether the user has permission to update their profile
                if (!isCreation && !currUser.doesUserhasAdminRights() && DBEntityHelper.isProfileUpdateRestricted(dbPointer))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to update the profile");
                }
            }

            // Check whether user has permissions to provide access
            DBEntityHelper.checkWhetherUserHasProvidingAccessPermission(userInfo.productPermissions, userInfo.contexts, beforeUpdateUserInfo);
            var securitySettingObject =
                DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SECURITY_SETTINGS, Db);
            var securitySetting = AppHelpers.getSecuritySetting(securitySettingObject);
            bool shouldHash = securitySetting != null && securitySetting.isPasswordSalted;
            if (userInfo.UserId != 0 && !string.IsNullOrEmpty(userInfo.Password) && shouldHash)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Malformed request");
            }
            AppHelpers.ValidateRequestforFormulaInjection(userInfo);
            toIncludeSensitiveFields = toIncludeSensitiveFields && AccessHelper.DoesUserHasSensitiveFieldAccess();
            bool isSubAdmin = !isCreation ? DBModuleEntityHelper.hasRestrictedAdmin(userId, Db) : userInfo.adminRestrictionsData.Any();
            if (DBEntityHelper.IsUserUpdatedToSuperAdmin(currUser.contexts, userInfo.contexts, isSubAdmin))
            {
                addAdminToAllSkills = true;
                canUpdateSkillMapping = true;
            }
            var updatedUserInfo = DBEntityHelper.saveUserInfo(userInfo, dbPointer, shouldHash, false, addAdminToAllSkills, canUpdateSkillMapping, false, isSelfUpdateByNonAdmin, toIncludeSensitiveFields: toIncludeSensitiveFields);

            if (updatedUserInfo == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User with user name {userInfo.UserName} already exists");
            }
            updateAdminUserData(userInfo);

            if (isApprovalNeeded)
            {
                //restricting approval users to get notifications
                updatedUserInfo.triggerWelcomeEmail = false;
                await DBEntityHelper.CreateCustomUserApprovalRequest(updatedUserInfo.UserId, dbPointer);

            }

            //restricting approval users to get notifications
            updatedUserInfo.notifyUser = !isApprovalNeeded;
            var userInfoList = new List<UserInfo> { updatedUserInfo };

            await DBEntityHelper.triggerMethodsOnUserCreation(new UserCreationSupplementalActions
            {
                userInfoList = userInfoList,
                dbPointer = dbPointer,
                shouldHash = shouldHash,
                toTriggerSkillMapping = true,
                checkDefaultSkillAssignment = false,
                accessTokenString = accessTokenString
            });
            if (userId == userInfo.UserId)
            {
                var authRepo = new AuthRepository();
                var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
                var userIdentity = authRepo.getUserIdentity(currentSessionIdentifier);
                userIdentity.User.FirstName = updatedUserInfo.FirstName;
                userIdentity.User.LastName = updatedUserInfo.LastName;
                userIdentity.User.Email = updatedUserInfo.Email;
                userIdentity.User.UserImage = updatedUserInfo.UserImage;
                authRepo.updateUserProfileFromUserSessionIdentity(userIdentity, currentSessionIdentifier);
            }

            if (addAdminToAllSkills && (userInfo.contexts.Contains(Convert.ToString((int)UserContexts.SKILLMASTER)) && userInfo.contexts.Contains(Convert.ToString((int)UserContexts.ADMIN))) && !userInfo.adminRestrictionsData.Any())
            {
                TaskWithContext.Run(() =>
                {
                    DBEntityHelper.addSuperAdminInAllSkills(dbPointer, new List<int> { userInfo.UserId }, currLanguage);
                });
            }

            DBEntityHelper.invalidateDefaultUdfFilterForLeaderboardInCache(userInfo.UserId, dbPointer);
            updatedUserInfo.Password = shouldHash ? "" : updatedUserInfo.Password;
            if (DBEntityHelper.isUserNameEncoded(dbPointer) || DBEntityHelper.isColumnEncryptionEnabled(new Skilltron_ClientConnection(dbPointer)))
            {
                updatedUserInfo.FirstName = AppHelpers.toTitleCase(updatedUserInfo.FirstName);
                updatedUserInfo.LastName = AppHelpers.toTitleCase(updatedUserInfo.LastName);
            }

            //Auditlog for user creation/modification/deactivation
            //Skipping audit event for approval user
            if (!isApprovalNeeded)
            {
                var auditlogEvent = "";

                var performedByUserName = currUser.FirstName + (!string.IsNullOrWhiteSpace(currUser.LastName) ? $" {currUser.LastName}" : "");
                var actionDetail = "";
                if (isCreation)
                {
                    auditlogEvent = AuditLogEvents.USERCREATION.ToString();
                    actionDetail = $"User - {userInfo.FirstName} {(!string.IsNullOrWhiteSpace(userInfo.LastName) ? userInfo.LastName : "")} created by {performedByUserName}";
                }
                else
                {
                    auditlogEvent = (userInfo.userStatus == 2 ? AuditLogEvents.USERDEACTIVATION : AuditLogEvents.USERMODIFICATION).ToString();
                    if (userInfo.userStatus == (int)UserStatus.INACTIVE)
                    {
                        actionDetail = $"User - {userInfo.FirstName} {(!string.IsNullOrWhiteSpace(userInfo.LastName) ? userInfo.LastName : "")} deactivated by {performedByUserName}";
                    }
                    else
                    {
                        var terminologyMaster = DBEntityHelper.initTerminology(Db);
                        var beforeUpdateUserContextsList = JsonConvert.DeserializeObject<List<int>>(beforeUpdateUserInfo.contexts);
                        var afterUpdateUserContextsList = JsonConvert.DeserializeObject<List<int>>(userInfo.contexts);

                        var addedUserContexts = afterUpdateUserContextsList.Where(auc => !beforeUpdateUserContextsList.Any(buc => buc == auc)).ToList();
                        var removedUserContexts = beforeUpdateUserContextsList.Where(buc => !afterUpdateUserContextsList.Any(auc => auc == buc)).ToList();

                        var afterUpdateUserPermissions = DBEntityHelper.GetUserPermissions(Db, userInfo.UserId);
                        var addedPermissions = afterUpdateUserPermissions.Where(up => !beforeUpdateUserInfo.productPermissions.Any(bp => bp.permissionId == up.permissionId)).ToList();
                        var removedPermissions = beforeUpdateUserInfo.productPermissions.Where(bp => !afterUpdateUserPermissions.Any(up => up.permissionId == bp.permissionId)).ToList();

                        var addedPermissionNames = addedPermissions.Select(p => terminologyMaster.curateText(p.permissionName, updatedUserInfo.userPreferredLanguage)).ToList();
                        addedPermissionNames.AddRange(addedUserContexts.Select(p => $"{AppHelpers.GetUserContextTypeText(p, terminologyMaster, updatedUserInfo.userPreferredLanguage)} Context").ToList());

                        var removedPermissionNames = removedPermissions.Select(p => terminologyMaster.curateText(p.permissionName, updatedUserInfo.userPreferredLanguage)).ToList();
                        removedPermissionNames.AddRange(removedUserContexts.Select(p => $"{AppHelpers.GetUserContextTypeText(p, terminologyMaster, updatedUserInfo.userPreferredLanguage)} Context").ToList());

                        actionDetail = $"User - {userInfo.FirstName} {(!string.IsNullOrWhiteSpace(userInfo.LastName) ? userInfo.LastName : "")} modified by {performedByUserName}; ";
                        if (addedPermissionNames.Any() || removedPermissionNames.Any())
                        {
                            actionDetail += $"Permissions added - {(addedPermissionNames.Any() ? string.Join(", ", addedPermissionNames) : "None")}; " +
                                            $"Permissions removed - {(removedPermissionNames.Any() ? string.Join(", ", removedPermissionNames) : "None")} ";
                        }
                    }
                }
                var auditRequest = new
                {
                    auditEvent = auditlogEvent.ToString(),
                    auditLogInfo = new
                    {
                        userId = userInfo.UserId,
                        actionDetail
                    },
                    performedBy = userId,
                    performedByName = performedByUserName,
                    performedOn = DateTime.UtcNow,
                    dbPointer,
                    uniqueIdentifier = null as string
                };
                AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
            }
            return updatedUserInfo;

        }

        /// <summary>
        /// User approval action
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("api/user/custom-user-management/update-approval-status")]
        public async Task<bool> UserApprovalActionAsync(UserApprovalRequest request)
        {
            CustomUserMangementRule ruleSet = GetCustomUserManagementRule();

            var loggedInUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var isSuperAdmin = loggedInUser.doesUserhasAdminRights() && !DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            var currUserDefinedField = DBEntityHelper.getUsersUdfs(Db, new List<int>() { userId });
            var approvedUserFields = DBEntityHelper.getUsersUdfs(Db, request.UserIds);
            if (!isSuperAdmin)
            {
                if (!CanCurrentUserApproveAnyRequest(ruleSet.ApprovalRequest, currUserDefinedField, approvedUserFields))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_User_006.ErrorCode, APIResponseErrors.DIS_User_006.Message);
                }
            }
            if (request.IsApproved)
            {
                UserStatusUpdateRequest updateRequest = new UserStatusUpdateRequest
                {
                    userStatus = (int)UserStatus.ACTIVE,
                    userIds = request.UserIds
                };
                DBEntityHelper.updateUserStatusForUsers(dbPointer, updateRequest, userId);
                await DBEntityHelper.DeleteApproval(request, dbPointer);

            }
            else
            {
                await DBEntityHelper.UpdateApprovalStatusAsync(request, userId, dbPointer);
            }

            var eventRequest = new
            {
                userIds = request.UserIds,
                isApproved = request.IsApproved,
                approvedBy = userId
            };

            await DBEntityHelper.PublishEventMessagesAsync(CloudEventTypes.APPROVAL_STATUS_CHANGE, dbPointer, new List<dynamic> { eventRequest }, errorString: " Error publishing approval status change event via event core framework");

            return true;
        }

        /// <summary>
        /// Get user management rule
        /// </summary>
        /// <returns></returns>
        [HttpGet, Route("api/user/custom-user-management/user-management-rule")]
        public async Task<CustomUserMangementRule> GetUserManagementRule()
        {
            return GetCustomUserManagementRule();
        }

        /// <summary>
        /// User approval action
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        [HttpPost, Route("api/user/custom-user-management/approvals")]
        public async Task<CommonModels.PaginatedResult<UserApprovalResponse>> GetApprovalsAsync([FromBody] GetApprovalRequest request)
        {
            bool isSuperAdmin = false;
            if (request.UserConditions is null || !request.UserConditions.Any())
            {
                var loggedInUser = DBEntityHelper.getLoggedInUser(userId, Db);
                isSuperAdmin = loggedInUser.doesUserhasAdminRights() && !DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
                if (!isSuperAdmin)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_User_006.ErrorCode, APIResponseErrors.DIS_User_006.Message);
                }
            }
            int? approverFieldId = request.UserConditions.FirstOrDefault(x => x.IsSpecificValue)?.fieldId;
            string fieldValueFetch =null;
            if (approverFieldId !=null && approverFieldId != 0)
            {
                var logginUserUdfs = DBEntityHelper.getUsersUdfs(Db, new List<int>() { userId });
                fieldValueFetch = logginUserUdfs.FirstOrDefault(x => !string.IsNullOrWhiteSpace(x.Field_Value) && x.Field_Id == approverFieldId)?.Field_Value;
            }
            return await DBEntityHelper.GetApprovalAsync(request, isSuperAdmin, fieldValueFetch, dbPointer);
        }

        internal UserSearchResult ApplySearchFilters(IQueryable<UserDetails> userDetails, UserSearchRequest searchRequest, int totalUserCount = 0)
        {
            var searchResult = new UserSearchResult();
            var isAdmin = AccessHelper.doesUserHasAdminRights();
            var isColumnEncryptionEnabled = DBEntityHelper.isColumnEncryptionEnabled(Db);
            var skillId = searchRequest?.skillFilterInfo?.skillId ?? 0;
            var toIncludeSensitiveFields = searchRequest.toIncludeSensitiveFields ? AccessHelper.DoesUserHasSensitiveFieldAccess() : false;
            if (skillId == 0 && searchRequest.moduleId > 0 && searchRequest.includeSkillScore)
            {
                skillId = (from module in Db.Modules
                           where module.Module_ID == searchRequest.moduleId
                           select module.Skill_ID).FirstOrDefault();
            }
            var isUserDetailsEmpty = Enumerable.Empty<UserDetails>().AsQueryable().GetType().Name == userDetails.GetType().Name;
            if (skillId > 0 && searchRequest.includeSkillScore && !isUserDetailsEmpty)
            {
                userDetails = (from user in userDetails
                               join skillMap in Db.Skill_Users_Mapping
                               on user.userId equals skillMap.User_Id into skillMap
                               from skillUserMap in
                                   skillMap.Where(s => s.Skill_ID == skillId && s.User_Context_Id == (int)UserContexts.LEARNER).DefaultIfEmpty()
                               select new UserDetails
                               {
                                   email = user.email,
                                   userFirstName = user.userFirstName,
                                   userLastName = user.userLastName,
                                   userName = user.userName,
                                   userId = user.userId,
                                   mobileNumber = isAdmin ? user.mobileNumber : null,
                                   profilePic = user.profilePic,
                                   status = user.status,
                                   userContexts = user.userContexts,
                                   createdOn = user.createdOn,
                                   skillScore = skillUserMap == null ? null : (skillUserMap.Current_Skill_Score.HasValue ? (skillUserMap.Current_Skill_Score < 100 ? skillUserMap.Current_Skill_Score : 100) : null),
                                   userPreferredLanguage = user.userPreferredLanguage
                               });
            }

            //check for all numeric filters
            foreach (var prop in searchRequest.GetType().GetProperties().Where(p => p.PropertyType == typeof(NumericFilter)))
            {
                //apply numeric filter
                var numericFilter = (NumericFilter)prop.GetValue(searchRequest);
                if (numericFilter != null && !String.IsNullOrWhiteSpace(numericFilter.conditionalOperator))
                {
                    //build expression
                    //below expression gets converted to (userDetails => userDetails.<numericProperty> <operator> <value>)
                    //for eg (userDetails => userDetails.skillScore > 10)

                    var expPrm = System.Linq.Expressions.Expression.Parameter(typeof(UserDetails), "userDetail");
                    var expProp = System.Linq.Expressions.Expression.Property(expPrm, prop.Name);

                    //Need to convert constant to comparing property type when the property is of nullable type
                    var comparererValue = System.Linq.Expressions.Expression.Convert(System.Linq.Expressions.Expression.Constant(numericFilter.value), expProp.Type);
                    System.Linq.Expressions.BinaryExpression relationOperator;

                    switch (numericFilter.conditionalOperator)
                    {
                        case "gt":
                            relationOperator = System.Linq.Expressions.Expression.GreaterThan(expProp, comparererValue);
                            break;
                        case "ge":
                            relationOperator = System.Linq.Expressions.Expression.GreaterThanOrEqual(expProp, comparererValue);
                            break;
                        case "lt":
                            relationOperator = System.Linq.Expressions.Expression.LessThan(expProp, comparererValue);
                            break;
                        case "le":
                            relationOperator = System.Linq.Expressions.Expression.LessThanOrEqual(expProp, comparererValue);
                            break;
                        case "ne":
                            relationOperator = System.Linq.Expressions.Expression.NotEqual(expProp, comparererValue);
                            break;
                        case "empty":
                            relationOperator = System.Linq.Expressions.Expression.Equal(expProp, System.Linq.Expressions.Expression.Constant(null));
                            break;
                        case "notempty":
                            relationOperator = System.Linq.Expressions.Expression.NotEqual(expProp, System.Linq.Expressions.Expression.Constant(null));
                            break;
                        case "eq":
                        default:
                            relationOperator = System.Linq.Expressions.Expression.Equal(expProp, comparererValue);
                            break;
                    }

                    var filterQueryExp = System.Linq.Expressions.Expression.Lambda<Func<UserDetails, bool>>(relationOperator, expPrm);
                    userDetails = userDetails.Where(filterQueryExp);
                }
            }

            if (!userDetails.Any())
            {
                searchResult.totalUserCount = 0;
                searchResult.userDetails = new List<UserDetails>();
                return searchResult;
            }
            var sortByField = !string.IsNullOrWhiteSpace(searchRequest.sortByField) ? searchRequest.sortByField.ToLower() : string.Empty;
            var sortOrder = !string.IsNullOrWhiteSpace(searchRequest.sortOrder) ? searchRequest.sortOrder.ToLower() : "asc";
            IQueryable<SortableUserDetails> sortableUserDetails;
            if (searchRequest.ojtId > 0)
            {
                sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                {
                    userDetails = u,
                    sortByField = "1"
                });
            }
            else if (sortByField.StartsWith("udf_"))
            {
                int.TryParse(sortByField.Replace("udf_", string.Empty), out int fieldId);
                var userDefinedFields = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetOrganizationMetaData), queries =>
                {
                    return _dapperHelper.QueryList<OrganizationMetaField>(queries, new { toIncludeSensitiveFields }, dbPointer);
                });

                if (userDefinedFields.Any(x => x.fieldId == fieldId && x.isSensitive))
                {
                    sortableUserDetails = (from user in userDetails
                                           join usermeta in Db.User_Sensitive_Meta_Data on user.userId equals usermeta.User_Id into usermeta
                                           from umd in usermeta.Where(x => x.Field_Id == fieldId).DefaultIfEmpty()

                                           join orgmeta in Db.Organisation_Meta_Data_Definitions_Sensitive on umd.Field_Id equals orgmeta.Field_ID into orgmeta
                                           from omdd in orgmeta.DefaultIfEmpty()

                                           join udflist in Db.User_Defined_Fields_List_Master on
                                                new { umd.Field_Id, umd.Field_Value }
                                                equals new { udflist.Field_Id, Field_Value = udflist.List_Item_Id.ToString() }
                                                into udflist
                                           from udflm in udflist.DefaultIfEmpty()
                                           select new SortableUserDetails
                                           {
                                               userDetails = user,
                                               sortByField = omdd.Field_Type.ToLower() == "string" ? umd.Field_Value : udflm.List_Item_Value
                                           });
                }
                else
                {
                    sortableUserDetails = (from user in userDetails
                                           join usermeta in Db.User_Meta_Data on user.userId equals usermeta.User_Id into usermeta
                                           from umd in usermeta.Where(x => x.Field_Id == fieldId).DefaultIfEmpty()

                                           join orgmeta in Db.Organisation_Meta_Data_Definitions on umd.Field_Id equals orgmeta.Field_ID into orgmeta
                                           from omdd in orgmeta.DefaultIfEmpty()

                                           join udflist in Db.User_Defined_Fields_List_Master on
                                                new { umd.Field_Id, umd.Field_Value }
                                                equals new { udflist.Field_Id, Field_Value = udflist.List_Item_Id.ToString() }
                                                into udflist
                                           from udflm in udflist.DefaultIfEmpty()
                                           select new SortableUserDetails
                                           {
                                               userDetails = user,
                                               sortByField = omdd.Field_Type.ToLower() == "string" ? umd.Field_Value : udflm.List_Item_Value
                                           });
                }
            }
            else
            {
                switch (sortByField)
                {
                    case "status":
                        sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                        {
                            userDetails = u,
                            sortByField = u.status == (int)UserStatus.ACTIVE ? "ACTIVE"
                                : (u.status == (int)UserStatus.GUEST ? "GUEST"
                                    : (u.status == (int)UserStatus.INACTIVE ? "INACTIVE"
                                        : (u.status == (int)UserStatus.LOCKED ? "LOCKED" : u.status.ToString())))
                        });
                        break;
                    case "username":
                        if (true == isColumnEncryptionEnabled)
                        {
                            sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                            {
                                userDetails = u,
                                sortByField = null
                            });
                        }
                        else
                        {
                            sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                            {
                                userDetails = u,
                                sortByField = u.userName
                            });
                        }
                        break;
                    case "email":
                        if (true == isColumnEncryptionEnabled)
                        {
                            sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                            {
                                userDetails = u,
                                sortByField = null
                            });
                        }
                        else
                        {
                            sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                            {
                                userDetails = u,
                                sortByField = u.email
                            });
                        }
                        break;
                    case "userdisplayname":
                        if (true == isColumnEncryptionEnabled)
                        {
                            sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                            {
                                userDetails = u,
                                sortByField = null
                            });
                        }
                        else
                        {
                            sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                            {
                                userDetails = u,
                                sortByField = u.userFirstName + " " + u.userLastName
                            });
                        }
                        break;
                    case "createdon":
                        sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                        {
                            userDetails = u,
                            sortByField = u.createdOn.ToString()
                        });
                        break;
                    case "skillscore":
                        sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                        {
                            userDetails = u,
                            sortByDecimalField = u.skillScore
                        });
                        break;
                    default:
                        sortableUserDetails = userDetails.Select(u => new SortableUserDetails
                        {
                            userDetails = u,
                            sortByField = "1"
                        });
                        break;
                }
            }

            if (searchRequest.moduleId > 0 && !searchRequest.excludeSelectedUsers && sortByField == string.Empty)
            {
                sortableUserDetails = (from sortableUser in sortableUserDetails
                                       join moduleAudiences in Db.Module_Audiences on sortableUser.userDetails.userId equals moduleAudiences.User_Id into moduleAudiences
                                       from audience in moduleAudiences.Where(m => m.Module_ID == searchRequest.moduleId).DefaultIfEmpty()
                                       select new SortableUserDetails
                                       {
                                           userDetails = sortableUser.userDetails,
                                           sortByField = sortByField == string.Empty ? (audience == null ? "2" : "1") : sortableUser.sortByField
                                       });
                if (!sortableUserDetails.Any())
                {
                    searchResult.totalUserCount = userDetails.Count();
                    return searchResult;
                }
            }
            if (searchRequest.sortSelectedUsers != null && searchRequest.sortSelectedUsers.Any() && string.IsNullOrEmpty(sortByField))
            {
                sortableUserDetails = (from sortableUser in sortableUserDetails
                                       join sortableUserId in searchRequest.sortSelectedUsers on sortableUser.userDetails.userId equals sortableUserId into sortableUserIds
                                       from userId in sortableUserIds.DefaultIfEmpty()
                                       select new SortableUserDetails
                                       {
                                           userDetails = sortableUser.userDetails,
                                           sortByField = (userId == 0 ? "2" : "1")
                                       });
            }
            if (true == isColumnEncryptionEnabled)
            {
                if (sortOrder == "asc")
                {
                    //Skip won't work without order by, so provided a default order by
                    if (sortByField == "skillscore")
                    {
                        sortableUserDetails = sortableUserDetails.OrderBy(u => u.sortByDecimalField);
                    }
                    else
                    {
                        sortableUserDetails = sortableUserDetails.OrderBy(u => u.sortByField);
                    }
                }
                else
                {
                    if (sortByField == "skillscore")
                    {
                        sortableUserDetails = sortableUserDetails.OrderByDescending(u => u.sortByDecimalField);
                    }
                    else
                    {
                        sortableUserDetails = sortableUserDetails.OrderByDescending(u => u.sortByField);
                    }
                }

            }
            else
            {
                if (sortOrder == "asc")
                {
                    //Find a better way to do this.Maybe use Expression to form dynamic predicate and supply it
                    if (sortByField == "skillscore")
                    {
                        sortableUserDetails = sortableUserDetails.OrderBy(u => u.sortByDecimalField)
                            .ThenBy(u => u.userDetails.userFirstName)
                            .ThenBy(u => u.userDetails.userLastName);
                    }
                    else
                    {
                        sortableUserDetails = sortableUserDetails.OrderBy(u => u.sortByField)
                            .ThenBy(u => u.userDetails.userFirstName)
                            .ThenBy(u => u.userDetails.userLastName);
                    }
                }
                else
                {
                    //Find a better way to do this.Maybe use Expression to form dynamic predicate and supply it
                    if (sortByField == "skillscore")
                    {
                        sortableUserDetails = sortableUserDetails.OrderByDescending(u => u.sortByDecimalField)
                            .ThenBy(u => u.userDetails.userFirstName)
                            .ThenBy(u => u.userDetails.userLastName);
                    }
                    else
                    {
                        sortableUserDetails = sortableUserDetails.OrderByDescending(u => u.sortByField)
                            .ThenBy(u => u.userDetails.userFirstName)
                            .ThenBy(u => u.userDetails.userLastName);
                    }
                }

            }

            var filteredUsersList = searchRequest.ojtId > 0 ? userDetails.ToList() : sortableUserDetails
                    .Skip((searchRequest.pagingInfo.pageNumber - 1) * searchRequest.pagingInfo.pageSize)
                    .Take(searchRequest.pagingInfo.pageSize)
                    .ToList()
                    .Select(su => su.userDetails)
                    .ToList();
            var userIdsForMetaData = filteredUsersList.Select(user => user.userId).ToList();
            var userMetaData = getUDFOfUsers(userIdsForMetaData);
            var orgMetaData = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, false, toIncludeSensitiveFields: toIncludeSensitiveFields);
            filteredUsersList.ForEach(user =>
            {
                user.profilePic = AppHelpers.getIoHelper().getAbsoluteUrl(user.profilePic, false);
                user.createdOn = AppHelpers.getDateInUTCFormatForClient(user.createdOn);
                var currentUdfFields = userMetaData.Where(udfUser => udfUser.userId == user.userId).FirstOrDefault();
                user.userFields = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUdfValueForUserById), queries =>
                {
                    return _dapperHelper.QueryList<OrganizationMetaFieldBase>(queries, new { user.userId, toIncludeSensitiveFields }, dbPointer);
                });

                if (DBEntityHelper.isUserNameEncoded(dbPointer))
                {
                    user.userName = user.userName.Decode();
                }
            });
            searchResult.totalUserCount = searchRequest.ojtId > 0 ? totalUserCount : userDetails.Count();
            if (!searchRequest.fetchOnlyActiveUsers)
            {
                var userLicenseConfig = DBEntityHelper.getSystemConfiguration(Db)?.ClientDefaults?.UserLicenseConfig;
                var noLicenseAssignedFiledValue = userLicenseConfig.UserLicenceUdfValues[UserLicenseConstants.No_License_Assigned];
                var unlicensedUsersCount = (from user in userDetails
                                            join userMeta in Db.User_Meta_Data
                                            on user.userId equals userMeta.User_Id
                                            where userMeta.Field_Id == userLicenseConfig.UserLicenceUdfId && userMeta.Field_Value == noLicenseAssignedFiledValue
                                            select user).Count();
                searchResult.inactiveUserCount = userDetails.Count(user => user.status == (int)UserStatus.INACTIVE);
                if (searchResult.inactiveUserCount > 0 && unlicensedUsersCount > 0)
                    searchResult.unlicensedUserCount = Math.Max(unlicensedUsersCount - searchResult.inactiveUserCount, 0); // excluding inactive user in Unlicensed user count
                else
                    searchResult.unlicensedUserCount = unlicensedUsersCount;
            }

            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var contexts = JsonConvert.DeserializeObject<List<int>>(currentUser.contexts);
            if (contexts.Count == 1 && contexts[0] == (int)UserContexts.LEARNER)
            {
                var systemConfiguration = DBEntityHelper.getSystemConfiguration(Db);
                if (systemConfiguration.ClientDefaults.RestrictedUserFields.Any())
                {
                    var learnerRestrictedFields = systemConfiguration.ClientDefaults.RestrictedUserFields.Where(a => a.UserContext == (int)UserContexts.LEARNER).FirstOrDefault();
                    if (learnerRestrictedFields != null)
                    {
                        if (learnerRestrictedFields.RestrictedFields.BasicFields.Any())
                        {
                            learnerRestrictedFields.RestrictedFields.BasicFields.ForEach(basicField =>
                            {
                                filteredUsersList.ForEach(filteredUser =>
                                {
                                    // DTO properties cannot be removed, so updating as NULL
                                    filteredUser.GetType().GetProperty(basicField.ToLower()).SetValue(filteredUser, null);
                                });
                            });
                        }
                        if (learnerRestrictedFields.RestrictedFields.UdfFieldIds.Any())
                        {
                            filteredUsersList.ForEach(user =>
                            {
                                user.userFields = user.userFields.Where(u => !learnerRestrictedFields.RestrictedFields.UdfFieldIds.Contains(u.fieldId)).ToList();
                            });
                        }
                    }
                }
            }

            searchResult.userDetails = filteredUsersList;
            return searchResult;
        }
        internal IQueryable<UserDetails> performSearchOperation(UserSearchRequest searchRequest)
        {
            return DBEntityHelper.performUserSearchOperation(searchRequest, Db, userId);
        }

        internal UserSearchResult performOJTSearchOperation(UserSearchRequest searchRequest)
        {
            var (userDetails, totalUserCount) = DBEntityHelper.performOJTUserSearchOperation(searchRequest, Db, userId, dbPointer);

            return ApplySearchFilters(userDetails, searchRequest, totalUserCount);
        }

        [HttpPost, Route("api/user/searchAllUsers")]
        public List<int> searchAllUsers(UserSearchRequest searchRequest)
        {
            var userDetails = performSearchOperation(searchRequest);
            var userIdsForMetaData = userDetails.Select(user => user.userId).ToList();
            return userIdsForMetaData;
        }

        [HttpGet, Route("api/module/getLiveEventsUrl")]
        public object getLiveEventsUrl()
        {
            var user = DBEntityHelper.getLoggedInUser(userId, Db);
            var moocModuleUrl = SkillModule.getMoocModuleUrlForUser("https://learn.myacademy.io", user, "https://myacademyevents.io/",
                MoocPartners.MYACADEMYEVENTS, null, null, null);
            return new { url = moocModuleUrl };
        }

        [HttpGet, Route("api/leaderboard/getRedemptionUrl")]
        public IHttpActionResult getRedemptionUrl()
        {
            var redemptionDetails = DBEntityHelper.getRedemptionconfig(Db);
            if (!redemptionDetails.enabled)
            {
                return BadRequest();
            }
            var user = DBEntityHelper.getLoggedInUser(userId, Db);
            string orgUrl = (from dbOrg in Db.Organization_Information
                             select dbOrg.Client_Url).First();
            var redumptionUrl = SkillModule.getMoocModuleUrlForUser(orgUrl, user, redemptionDetails.launchUrl,
                MoocPartners.XOXODAY, null, null, null);
            return Ok(new { url = redumptionUrl });
        }

        [HttpPost, Route("api/user/updateUserLanguage")]
        public AuthResponse updateUserLanguage(UpdateLanguageModel updatedLanguage)
        {
            AuthResponse authResponse = new AuthResponse
            {
                authResult = true,
                authFailureReasonCode = 0
            };
            var accesstokenString = AccessHelper.getAccessTokenString(HttpContext.Current.Request);
            AccessToken accessToken = CryptoHelper.Decrpt<AccessToken>(accesstokenString);
            accessToken.currLanguage = updatedLanguage.language;
            //Just prepare a dummy user to prepare the cookie.
            var user = new
            {
                User_Id = userId,
                User_Name = "",
                First_Name = "",
                Last_Name = "",
                Password = "",
                Email = "",
                Profile_Pic = "",
                Field_Name = "",
                Organization_Name = "",
                Logo = "",
                Role_Name = "",
                clientIdentifier = dbPointer,
                Client_Segment = "",
                User_Contexts = "",
                userPrefence = new UserPreference(),
                userStatus = 1,
                createdOn = DateTime.UtcNow,
                userPreferredLanguage = updatedLanguage.language
            };
            authResponse.authenticatedUser = new AuthenticatedUser(user, null, null);
            authResponse.accessToken = CryptoHelper.Encrypt(accessToken);
            var httpCookie = authResponse.prepareAuthCookie(Request);
            HttpContext.Current.Response.SetCookie(httpCookie);

            // Updating the user's preferred language on his profile.
            var dbUser = Db.Users.Find(userId);
            dbUser.User_Preferred_Language = updatedLanguage.language;
            dbUser.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();

            string cacheKey = $"userPreferredLang~{dbPointer.ToLower()}~{userId}";
            RedisHelper.saveItem(cacheKey, updatedLanguage.language);
            //Returning authresponse as the new cookie is sent out and accesstoken is available in json response too.
            return authResponse;
        }

        [HttpGet, Route("api/user/getUserDefinedFields")]
        public dynamic getUserDefinedFields([FromUri] bool toIncludeSensitiveFields = false)
        {
            toIncludeSensitiveFields = toIncludeSensitiveFields && AccessHelper.DoesUserHasSensitiveFieldAccess();

            var userDefinedField = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetOrganizationMetaData), queries =>
            {
                return _dapperHelper.QueryList<OrganizationMetaField>(queries, new { toIncludeSensitiveFields }, dbPointer);
            });

            return userDefinedField;
        }

        [HttpGet, Route("api/user/getUserDefinedFieldList")]
        public dynamic getUserDefinedFieldList()
        {
            var fieldIdList = Request.GetQueryString("fieldId", "").Split(',').Select(int.Parse).ToList();
            var userDefinedFieldList = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUDFList), queries =>
            {
                return _dapperHelper.QueryList<FieldListModel>(queries, new { jsonFieldIds = JsonConvert.SerializeObject(fieldIdList) }, dbPointer);
            });

            var fieldListObj = (from udfml in userDefinedFieldList
                                group new
                                {
                                    listItemId = udfml.listItemId,
                                    listItemValue = udfml.listItemValue,
                                    listItemCondition = udfml.listItemCondition
                                }
                                by new { udfml.fieldId } into fieldListValue
                                select new
                                {
                                    fieldId = fieldListValue.Key.fieldId,
                                    fieldListValue = fieldListValue
                                }).ToList();
            return fieldListObj;
        }

        #region User Certificates

        // API method written for Utility to update user certs
        [HttpGet, Route("api/user/getCertificatesByUserId")]
        public async Task<dynamic> getCertificatesByUserId(int forUserId)
        {
            DateTime fromDate;
            DateTime toDate;
            DateTime? fromTimePeriod = DateTime.TryParse(Request.GetQueryString("fromTimePeriod"), out fromDate) ? (DateTime?)fromDate : null;
            DateTime? toTimePeriod = DateTime.TryParse(Request.GetQueryString("toTimePeriod"), out toDate) ? (DateTime?)toDate : null;
            return await DBEntityHelper.getCertificatesForUser(Db, forUserId, dbPointer, false, fromTimePeriod, toTimePeriod);
        }

        [HttpGet, Route("api/user/getCertificatesForUser")]
        public async Task<dynamic> getCertificatesForUser()
        {
            DateTime fromDate;
            DateTime toDate;
            DateTime? fromTimePeriod = DateTime.TryParse(Request.GetQueryString("fromTimePeriod"), out fromDate) ? (DateTime?)fromDate : null;
            DateTime? toTimePeriod = DateTime.TryParse(Request.GetQueryString("toTimePeriod"), out toDate) ? (DateTime?)toDate : null;
            // Get list of user certificates for the userId
            return await DBEntityHelper.getCertificatesForUser(Db, userId, dbPointer, false, fromTimePeriod, toTimePeriod);
        }

        #endregion

        #region PublicVibe

        [HttpGet, Route("api/user/getPublicVibeFeeds")]
        public PublicVibeContentResponse getPublicVibeFeeds()
        {
            var response = new PublicVibeContentResponse();
            var accessToken = PublicvibeHelper.getAccessToken();

            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var userName = currUser.UserName;
            response.feeds = new List<PublicVibeFeed> {
                new PublicVibeFeed (PVFeedType.AGRICULTURE,accessToken,userName),
                new PublicVibeFeed (PVFeedType.AUTO,accessToken,userName),
                new PublicVibeFeed (PVFeedType.GEOPOLICATL,accessToken,userName),
                new PublicVibeFeed (PVFeedType.MAHINDRA,accessToken,userName),
                new PublicVibeFeed (PVFeedType.LATEST,accessToken,userName),
                new PublicVibeFeed (PVFeedType.TRENDING,accessToken,userName)

               // new PublicVibeFeed (PVFeedType.TECH,accessToken,userName),
               // new PublicVibeFeed (PVFeedType.FARM,accessToken,userName)
            };
            /*response.feeds.ForEach(feed =>
            {
                feed.articles.Add(new PublicVibeArticle
                {
                    source = feed.feedCategoryName + "- SRC",
                    postId = Guid.NewGuid().ToString(),
                    timestamp = DateTime.UtcNow.AddSeconds(-300),
                    title = feed.feedCategoryName + "- This bike will run 75 km only in Rs 20",
                    thumbnailUrl = "https://pvibe.in/post_images/20190107/p-319128953_0_medium_236x450.jpg",
                    description = feed.feedCategoryName + "- This bike will run 75 km only in Rs 20",
                    postUrl = "https://mahindra.publicvibe.com/#/"
                });
            });*/
            return response;
        }

        [HttpPost, Route("api/user/getPublicVibeNewArticlesCount")]
        public int getPublicVibeNewArticlesCount(PublicVibeNewArticlesRequest request)
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var userName = currUser.UserName;
            return PublicvibeHelper.getNotificationCount(userName, request.sinceTimestamp);
        }

        #endregion

        #region LearningWallet
        [HttpGet, Route("api/user/getLearnerWalletHighlights")]
        public LearnerLearingWalletDTO getLearnerWalletHighlights()
        {
            Dictionary<string, string> headers = new Dictionary<string, string>();
            headers.Add("Access-Token", accessTokenString);
            string apiUrl = $"{AppHelpers.getExternalConfigUrl(ExternalConfigs.WALLETSERVICEURL, dbPointer)}/api/wallet/analytics/getLearnerWalletHighlights";
            var response = ApiHelper.makeAPIGetCall<LearnerLearingWalletDTO>
                (apiUrl, headers);
            return response;
        }

        [HttpGet, Route("api/user/getMonthlyLearningWalletReport")]
        public List<MonthlyLearningWalletReport> getMonthlyLearningWalletReport(DateTime fromDate, DateTime toDate)
        {
            Dictionary<string, string> headers = new Dictionary<string, string>();
            headers.Add("Access-Token", accessTokenString);
            string apiUrl = $"{CustomConfigurationProvider.AppSettings("WalletServiceUrl")}/api/wallet/analytics/getMonthlyLearningWalletReport?fromDate={fromDate.ToString("MM-dd-yyyy")}&toDate={toDate.ToString("MM-dd-yyyy")}";
            var response = ApiHelper.makeAPIGetCall<List<MonthlyLearningWalletReport>>
                (apiUrl, headers);
            return response;
        }

        #endregion

        #region private

        //        private string getMetaFieldName(List<OrganizationMetaField> metaDetails, int fieldId)
        //        {
        //            foreach (var meta in metaDetails)
        //            {
        //                if (meta.fieldId == fieldId)
        //                    return meta.fieldName.Replace(" ", "_");
        //            }
        //            return "";
        //        }

        private void checkAndPopulateMetaFieldAllowedValues(List<OrganizationMetaField> organizationMetaFields)
        {
            if (organizationMetaFields.Any(f => f.isListType()))
            {
                var listTypeValues = (from listItem in Db.User_Defined_Fields_List_Master
                                      select new { listItem.Field_Id, listItem.List_Item_Id, listItem.List_Item_Value,listItem.List_Item_Condition }).ToList();
                organizationMetaFields.ForEach(f =>
                {
                    f.allowedValues = listTypeValues
                        .Where(item => item.Field_Id == f.fieldId)
                        .Select(item => new OrganizationMetaFieldListTypeItem
                        {
                            listItemId = item.List_Item_Id,
                            listItemValue = item.List_Item_Value,
                            listItemCondition=item.List_Item_Condition // added list item as it is expected in User update
                        }).ToList();
                });
            }
        }

        //        private List<Dictionary<string, string>> packageAsUserList(List<UserWithMetaData> usersWithMetaData)
        //        {
        //            List<Dictionary<string, string>> usersList = new List<Dictionary<string, string>>();
        //            if (!usersWithMetaData.Any())
        //            {
        //                return usersList;
        //            }
        //            var orgMetaDatas = (from orgMeta in Db.Organisation_Meta_Data_Definitions
        //                                select new OrganizationMetaField
        //                                {
        //                                    fieldId = orgMeta.Field_ID,
        //                                    fieldName = orgMeta.Field_Name
        //                                }).ToList();
        //
        //            foreach (var learner in usersWithMetaData)
        //            {
        //                var userInfo = new Dictionary<string, string>
        //                {
        //                    {"userId", learner.UserId.ToString()},
        //                    {"userFullName", learner.FirstName + " " + learner.LastName},
        //                    {"userName", learner.UserName},
        //                    {"contexts", learner.contexts },
        //                    {"userEmail", learner.Email},
        //                    {"userImage",learner.ProfilePic }
        //                };
        //                foreach (var metaData in learner.userMetaDataItems)
        //                {
        //                    userInfo.Add(getMetaFieldName(orgMetaDatas, metaData.Field_Id), metaData.Field_Value);
        //                }
        //                usersList.Add(userInfo);
        //            }
        //            return usersList;
        //        }

        private List<Dictionary<string, string>> getUserInfo(int userId, Skilltron_ClientConnection db)
        {
            var user = Db.Users.Find(userId);
            if (user == null)
            {
                return null;
            }
            var userswithMetaData = new List<UserWithMetaData>();
            var userObj = new UserWithMetaData
            {
                RoleName = user.Role_Name,
                contexts = user.User_Contexts,
                UserId = user.User_Id,
                userMetaDataItems = user.User_Meta_Data.ToList(),
                UserName = user.User_Name,
                FirstName = user.First_Name,
                LastName = user.Last_Name,
                Email = user.Email,
                ProfilePic = user.Profile_Pic
            };
            userswithMetaData.Add(userObj);
            userswithMetaData.ForEach(u => u.ProfilePic = AppHelpers.getIoHelper().getAbsoluteUrl(u.ProfilePic, false));
            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, userswithMetaData, Db);
            return usersList;
        }

        private static Dictionary<string, string> ToDictionaryObject(object value)
        {
            IDictionary<string, object> dapperRowProperties = value as IDictionary<string, object>;

            Dictionary<string, string> obj = new Dictionary<string, string>();

            foreach (KeyValuePair<string, object> property in dapperRowProperties)
                obj.Add(property.Key, Convert.ToString(property.Value));

            return obj;
        }


        private bool DoFieldsMatchConditions<T>(List<T> fields, List<AllowedFieldListItemIds> conditions, Func<T, int> fieldIdSelector, Func<T, string> fieldValueSelector, Func<T, bool> isListTypePredicate = null)
        {
            if (conditions == null || !conditions.Any())
                return false;
            return conditions.All(condition =>
            {
                var field = fields.FirstOrDefault(f =>
                    fieldIdSelector(f) == condition.fieldId &&
                    (isListTypePredicate?.Invoke(f) ?? true) // if predicate provided
                );

                if (field == null || string.IsNullOrWhiteSpace(fieldValueSelector(field)))
                    return false;

                if (int.TryParse(fieldValueSelector(field), out int fieldValue))
                    return condition.listItemIds.Contains(fieldValue);

                return false;
            });
        }


        private (List<UserPermission> permission, string contexts) GetMatchingPermissions(List<PermissionRule> permissions, List<OrganizationMetaField> userFields)
        {

            var matchedPermissions = new List<int>();
            string matchedContexts = null;
            foreach (var rule in permissions)
            {
                if (!DoFieldsMatchConditions(userFields, rule.Conditions, f => f.fieldId, f => f.fieldValue, f => f.isListType()))
                    continue;

                matchedPermissions.AddRange(rule.PermissionIds);
                matchedContexts = rule.Contexts;

                // Take only first matching rule
                break;
            }

            return (matchedPermissions.Distinct()
                    .Select(permissionId => new UserPermission { permissionId = permissionId })
                    .ToList(), matchedContexts);
        }

        private List<AdminUserDataAccessRestrictions> GetMatchedRestrictionFields(List<CustomAdminRestriction> restrictionRules, List<OrganizationMetaField> userFields)
        {
            var matchedRestrictions = new List<AdminUserDataAccessRestrictions>();

            foreach (var rule in restrictionRules)
            {
                if (!DoFieldsMatchConditions(userFields, rule.Conditions, f => f.fieldId, f => f.fieldValue, f => f.isListType()))
                    continue;

                foreach (var restriction in rule.RestrictionFields)
                {
                    if (restriction.AdminForOwnField)
                    {
                        var userField = userFields.FirstOrDefault(f => f.fieldId == restriction.fieldId && f.isListType());
                        if (userField != null && int.TryParse(userField.fieldValue, out int ownValue))
                            matchedRestrictions.Add(new AdminUserDataAccessRestrictions { fieldId = restriction.fieldId, listItemId = ownValue });
                    }
                    else if (restriction.listItemIds.Any())
                    {
                        matchedRestrictions.AddRange(
                            restriction.listItemIds.Select(id => new AdminUserDataAccessRestrictions { fieldId = restriction.fieldId, listItemId = id })
                        );
                    }
                }

                //taking only permissions which satsifies 1st condition
                break;
            }

            return matchedRestrictions
                .Distinct()
                .OrderBy(x => x.fieldId)
                .ToList();
        }
        private bool HasApprovalRequestAccess(UserAdminApprovalRequest approvalRequest, List<User_Meta_Data> currentUserFields, List<OrganizationMetaField> targetUserFields)
        {
            if (approvalRequest.ConditionsForAdmin == null || approvalRequest.RequestCondition == null)
            {
                return false;
            }

            bool isAdminMatched = DoFieldsMatchConditions(currentUserFields, approvalRequest.ConditionsForAdmin, f => f.Field_Id, f => f.Field_Value);
            if (!isAdminMatched)
                return false;
            bool isUserMatched = false;
            foreach (var routingRule in approvalRequest.RequestCondition)
            {
                if (routingRule.UserConditions == null || !routingRule.UserConditions.Any() || routingRule.UserConditions.Any(x => x.IsSpecificValue))
                    continue;

                var conditions= routingRule.UserConditions.Where(x => !x.IsSpecificValue).Select(item=>new AllowedFieldListItemIds() { listItemIds=item.listItemIds,fieldId=item.fieldId }).ToList();
                // Check if current user satisfies conditio to be approved
                isUserMatched = DoFieldsMatchConditions(targetUserFields, conditions, f => f.fieldId, f => f.fieldValue, f => f.isListType());
                //after first user matches break
                if (isUserMatched)
                    break;
            }
            return isUserMatched;
        }
        private bool CanCurrentUserApproveAnyRequest(UserAdminApprovalRequest approvalRequest, List<User_Meta_Data> currentUserFields, List<User_Meta_Data> allUsersFields)
        {
            if (approvalRequest?.RequestCondition == null || !approvalRequest.RequestCondition.Any())
                return false;

            var usersGrouped = allUsersFields
                .GroupBy(u => u.User_Id)
                .ToDictionary(g => g.Key, g => g.ToList());


            foreach (var routingRule in approvalRequest.RequestCondition)
            {
                // Check if current user satisfies approverConditions
                bool adminMatches = DoFieldsMatchConditions(currentUserFields, routingRule.ApproverConditions, f => f.Field_Id, f => f.Field_Value);
                if (!adminMatches || routingRule.UserConditions == null || !routingRule.UserConditions.Any())
                    continue;
 
                var userConditions = routingRule.UserConditions.Where(x => !x.IsSpecificValue).Select(item => new AllowedFieldListItemIds() { listItemIds = item.listItemIds, fieldId = item.fieldId }).ToList();
                //specific field will have single object always 
                var specificUserConditions = routingRule.UserConditions.FirstOrDefault(x => x.IsSpecificValue);
                string specificUserFieldValue = null;
                if (specificUserConditions != null)
                {
                    specificUserFieldValue = currentUserFields.FirstOrDefault(item => item.Field_Id == specificUserConditions.fieldId).Field_Value;
                }
                bool allUsersMatch = true;

                foreach (var userFields in usersGrouped.Values)
                {
                    bool match;

                    if (specificUserConditions != null)
                    {
                        //check if approver and user's field matches 
                        var userFieldValue = userFields
                            .FirstOrDefault(item => item.Field_Id == specificUserConditions.fieldId)
                            ?.Field_Value;

                        match = (userFieldValue == specificUserFieldValue);
                    }
                    else
                    {
                        match = DoFieldsMatchConditions(userFields, userConditions, f => f.Field_Id, f => f.Field_Value);
                    }

                    // If any user fails to match, break early
                    if (!match)
                    {
                        allUsersMatch = false;
                        break;
                    }
                }

                return allUsersMatch;
            }
            return false;
        }
        private CustomUserMangementRule GetCustomUserManagementRule()
        {
            CustomUserMangementRule ruleSet = null;
            string filePath = string.Format(CustomConfigurationProvider.AppSettings("userManagementConfigPath"), dbPointer.ToLower());
            var ioHelper = AppHelpers.getIoHelper();
            if (ioHelper.getBlobExist(filePath, true))
            {
                var fileStream = ioHelper.getFileAsStream(filePath, dbPointer, true);
                var fileContents = new StreamReader(fileStream).ReadToEnd();

                if (!string.IsNullOrEmpty(fileContents))
                {
                    ruleSet = JsonConvert.DeserializeObject<CustomUserMangementRule>(fileContents);
                }
            }
            if (ruleSet == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_User_007.ErrorCode, APIResponseErrors.DIS_User_007.Message);
            }
            return ruleSet;
        }
        #endregion

        #region Admin Certificates
        [DoesUserHasAdminContext]
        [HttpGet, Route("api/admin/getUsersForCertificateAnalytics")]
        public dynamic getUsersForCertificateAnalytics([FromUri] UserCertificateRequest userCertificateRequest)
        {
            int offset = userCertificateRequest.offset;
            int limit = userCertificateRequest.limit;
            string filterCriteriaQueryParam = userCertificateRequest?.filterCriteria ?? "";
            string filterCriteria = filterCriteriaQueryParam.Count() > 0 ? filterCriteriaQueryParam : null;
            string searchText = "";
            string certificateTypes = userCertificateRequest?.certificateType ?? "";
            string issuedBy = userCertificateRequest?.issuedBy ?? "";
            string issuedOn = userCertificateRequest?.issuedOn ?? "";
            string validUntil = userCertificateRequest?.validUntil ?? "";
            string userNameSearch = userCertificateRequest?.userId ?? "";
            string emailSearch = userCertificateRequest?.email ?? "";
            string firstNameSearch = userCertificateRequest?.firstName ?? "";
            string lastNameSearch = userCertificateRequest?.lastName ?? "";
            string uniqueIdSearch = userCertificateRequest?.uniqueId ?? "";
            int timeZoneOffset = userCertificateRequest.timeZoneOffset;
            bool isZipReport = userCertificateRequest.isZipReport;
            List<ApplicableFilter> applicableFilters = new List<ApplicableFilter>() { };
            List<Dictionary<string, object>> usersWithCertificates = new List<Dictionary<string, object>>() { };
            SqlParameter totalCountParam = new SqlParameter("@totalCount", 0);
            if (!String.IsNullOrEmpty(userCertificateRequest.searchText))
            {
                searchText = userCertificateRequest.searchText.Trim().ToLower();
            }
            ;
            List<Dictionary<string, string>> userCertificates = new List<Dictionary<string, string>>() { };
            var ioHelper = AppHelpers.getIoHelper();
            var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            if (isUserNameEncoded)
            {
                userNameSearch = userNameSearch.ToLower().Encode();
            }
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                if (sqlConnection.State == ConnectionState.Closed)
                {
                    sqlConnection.Open();
                }
                DynamicParameters queryParameters = new DynamicParameters();
                var cmd = sqlConnection.CreateCommand();
                cmd.CommandType = CommandType.StoredProcedure;
                cmd.CommandText = "GetUsersWithCertificates";
                SqlParameter offsetParam = new SqlParameter("@offset", offset);
                cmd.Parameters.Add(offsetParam);
                SqlParameter limitParam = new SqlParameter("@limit", limit);
                cmd.Parameters.Add(limitParam);
                totalCountParam.Direction = ParameterDirection.Output;
                cmd.Parameters.Add(totalCountParam);
                SqlParameter filterCriteriaParam = new SqlParameter("@udfFilterCriteria", filterCriteria);
                cmd.Parameters.Add(filterCriteriaParam);
                SqlParameter certificateTypesParam = new SqlParameter("@certificateTypes", certificateTypes);
                cmd.Parameters.Add(certificateTypesParam);
                SqlParameter issuedByParam = new SqlParameter("@issuedBy", issuedBy);
                cmd.Parameters.Add(issuedByParam);
                SqlParameter issuedOnParam = new SqlParameter("@issuedOn", issuedOn);
                cmd.Parameters.Add(issuedOnParam);
                SqlParameter validUntilParam = new SqlParameter("@validUntil", validUntil);
                cmd.Parameters.Add(validUntilParam);
                SqlParameter isZipReportParam = new SqlParameter("@isZipReport", isZipReport);
                cmd.Parameters.Add(isZipReportParam);
                if (true == DBEntityHelper.isColumnEncryptionEnabled(Db))
                {
                    if (isUserNameEncoded)
                    {
                        searchText = searchText.ToLower().Encode();
                    }
                    SqlParameter searchTextParam = new SqlParameter("@searchText", null);
                    searchTextParam.DbType = DbType.String;
                    searchTextParam.Size = 150;
                    cmd.Parameters.Add(searchTextParam);
                    SqlParameter emailSearchParam = new SqlParameter("@emailSearch", null);
                    emailSearchParam.DbType = DbType.String;
                    emailSearchParam.Size = 150;
                    cmd.Parameters.Add(emailSearchParam);
                    SqlParameter userNameSearchParam = new SqlParameter("@userIdSearch", null);
                    userNameSearchParam.DbType = DbType.String;
                    userNameSearchParam.Size = 150;
                    cmd.Parameters.Add(userNameSearchParam);
                    SqlParameter searchTextParamForEncryption = new SqlParameter("@searchStringForEncryption", !String.IsNullOrEmpty(searchText) ? searchText : null);
                    searchTextParamForEncryption.DbType = DbType.String;
                    searchTextParamForEncryption.Size = 150;
                    cmd.Parameters.Add(searchTextParamForEncryption);
                    SqlParameter emailSearchParamForEncryption = new SqlParameter("@emailForEncryption", !String.IsNullOrEmpty(emailSearch) ? emailSearch : null);
                    emailSearchParamForEncryption.DbType = DbType.String;
                    emailSearchParamForEncryption.Size = 150;
                    cmd.Parameters.Add(emailSearchParamForEncryption);
                    SqlParameter userNameSearchParamForEncryption = new SqlParameter("@userNameForEncryption", !String.IsNullOrEmpty(userNameSearch) ? userNameSearch : null);
                    userNameSearchParamForEncryption.DbType = DbType.String;
                    userNameSearchParamForEncryption.Size = 150;
                    cmd.Parameters.Add(userNameSearchParamForEncryption);
                }
                else
                {
                    SqlParameter searchTextParam = new SqlParameter("@searchText", searchText);
                    cmd.Parameters.Add(searchTextParam);
                    SqlParameter emailSearchParam = new SqlParameter("@emailSearch", emailSearch);
                    cmd.Parameters.Add(emailSearchParam);
                    SqlParameter userNameSearchParam = new SqlParameter("@userIdSearch", userNameSearch);
                    cmd.Parameters.Add(userNameSearchParam);
                }
                SqlParameter firstNameParam = new SqlParameter("@firstNameSearch", firstNameSearch);
                cmd.Parameters.Add(firstNameParam);
                SqlParameter lastNameParam = new SqlParameter("@lastNameSearch", lastNameSearch);
                cmd.Parameters.Add(lastNameParam);
                SqlParameter uniqueIdParam = new SqlParameter("@uniqueIdSearch", uniqueIdSearch);
                cmd.Parameters.Add(uniqueIdParam);
                SqlParameter timeZoneOffsetParam = new SqlParameter("@timeZoneOffset", timeZoneOffset);
                cmd.Parameters.Add(timeZoneOffsetParam);
                SqlParameter adminUserIdParam = new SqlParameter("@adminUserId", userId);
                cmd.Parameters.Add(adminUserIdParam);
                var reader = cmd.ExecuteReader();
                // If isZipReport is true then sp will only return the list of certificate ids
                if (isZipReport && reader.HasRows)
                {
                    List<int> certificateIds = new List<int>();
                    while (reader.Read())
                    {
                        if (!reader.IsDBNull(0)) // Check for null values
                        {
                            int intValue = reader.GetInt32(0);
                            certificateIds.Add(intValue);
                        }
                    }
                    return certificateIds;

                }
                /*
				 * Reader will return the following sql  results in order
				 * 1.Applicable Filters as Filter_Section,Filter_Name,Filter_Value_Id,Filter_Count
				 * 2. Users with certificates with dynamic columns
				 */
                if (reader.HasRows)
                {
                    DataTable applicableFiltersTable = new DataTable();
                    applicableFiltersTable.Load(reader);
                    applicableFilters = AppHelpers.DataTableToList<ApplicableFilter>(applicableFiltersTable);
                }

                if (!reader.IsClosed && reader.HasRows)
                {
                    DataTable usersWithCertificatesTable = new DataTable();
                    usersWithCertificatesTable.Load(reader);
                    usersWithCertificates = usersWithCertificatesTable.AsEnumerable().Select(r => r.Table.Columns.Cast<DataColumn>()
                            .Select(c => new KeyValuePair<string, object>(c.ColumnName, r[c.Ordinal])
                           ).ToDictionary(z => z.Key, z => z.Value)
                    ).ToList();

                    usersWithCertificates.ForEach(userCert =>
                    {
                        userCert["certificateImageUrl"] = ioHelper.getAbsoluteUrl((string)userCert["certificateImageUrl"], false);
                        userCert["certificatePdfUrl"] = ioHelper.getAbsoluteUrl((string)userCert["certificatePdfUrl"], false);
                        userCert["issuedOn"] = (DateTime)AppHelpers.getDateInUTCFormatForClient((DateTime)userCert["issuedOn"]);
                        userCert["updatedOn"] = (DateTime)AppHelpers.getDateInUTCFormatForClient((DateTime)userCert["updatedOn"]);
                        var validUntilField = userCert["validUntil"].ToString();
                        if (!String.IsNullOrEmpty(validUntilField))
                        {
                            userCert["validUntil"] = (DateTime)AppHelpers.getDateInUTCFormatForClient((DateTime)userCert["validUntil"]);
                        }
                    });

                }
                if (usersWithCertificates != null && usersWithCertificates.Count > 0 && DBEntityHelper.isUserNameEncoded(dbPointer))
                {
                    AppHelpers.DecodeEncryptedColumns<object>(usersWithCertificates, new List<string> { "userName" });
                }
            }

            var userDefinedFields = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, new List<int>() { }, false);

            return new
            {
                usersWithCertificates,
                totalCount = totalCountParam.Value,
                userDefinedFields,
                applicableFilters
            };
        }

        [HttpPost, Route("api/user/parseExcelOfUserCertificates")] //Request body contains binary data
        public async Task<HttpResponseMessage> parseExcelOfUsersWithCertificates([FromUri] string assetFileUrl)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();

            WebClient client = new WebClient();
            MemoryStream zipFileBuffer = new MemoryStream();

            if (!String.IsNullOrEmpty(assetFileUrl))
            {
                zipFileBuffer = new MemoryStream(client.DownloadData(assetFileUrl));
            }

            var response = new List<UserCertificateWithEmail>() { };
            if (buffer == null)     // The file might be corrupt or empty so return empty list
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
            }
            AppHelpers.validateMultiExtension(fileName);
            string[] fileDetails = fileName.Split('.');
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Import))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty  list
            }
            try
            {
                var userNames = new List<string>();
                var userEmails = new List<string>();

                // Check whether the user is a trainer-cum-restricted-admin and restrict the user set to allow
                var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);

                var isRestrictedAdmin = currentUser.isSkillMaster() && currentUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string xlUserName = dr[UserCertificateExcelColumns.UserName].ToString().Trim().ToLower();
                    if (!String.IsNullOrEmpty(xlUserName))
                    {
                        userNames.Add(xlUserName);
                    }
                    else
                    {
                        userEmails.Add(dr[UserCertificateExcelColumns.Email].ToString().Trim().ToLower());
                    }
                }
                // var users = isRestrictedAdmin ? Db.getAdminRestrictedUsers(userId) : Db.Users.AsQueryable();
                var validUsers = DBEntityHelper.getUserInfoFromDetailsFromUserSet(dbPointer, userNames, userEmails, null, isRestrictedAdmin, false);
                var validUserNames = validUsers.Select(u => u.User_Name).ToList();
                var validEmails = validUsers.Select(u => u.Email).ToList();
                Dictionary<int, bool> hashCodeTracer = new Dictionary<int, bool>();
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {

                    string userName = dr[UserCertificateExcelColumns.UserName].ToString().Trim();
                    string email = dr[UserCertificateExcelColumns.Email].ToString().Trim();
                    if (!string.IsNullOrEmpty(userName) || !string.IsNullOrEmpty(email))
                    {

                        int userIdOfRecord = validUsers
                                            .Where(u =>
                                                (!string.IsNullOrEmpty(userName) && string.Equals(u.User_Name, userName, StringComparison.InvariantCultureIgnoreCase))
                                                 ||
                                                (!string.IsNullOrEmpty(email) && string.Equals(u.Email, email, StringComparison.InvariantCultureIgnoreCase))
                                            )
                                            .Select(u => u.User_Id)
                                            .FirstOrDefault();
                        string courseAccreditationName = dr[UserCertificateExcelColumns.Accreditation].ToString().Trim();
                        string issuingAuthority = dr[UserCertificateExcelColumns.AccreditationAuthority].ToString().Trim();
                        string issuedOnStr = dr[UserCertificateExcelColumns.IssuedOn].ToString().Trim();
                        string validTillStr = dr[UserCertificateExcelColumns.ValidTill].ToString().Trim();
                        string filePath = "";
                        try
                        {
                            filePath = dr[UserCertificateExcelColumns.FilePath].ToString().Trim();
                        }
                        catch
                        {
                            if (!String.IsNullOrEmpty(assetFileUrl))
                            {
                                AppHelpers.getIoHelper().deleteFilesFromBlobPath(assetFileUrl, false, false);
                            }
                            var error = new
                            {
                                errorCode = UserCertificateImportFileErrorCode.INVALID_TEMPLATE,
                                message = "You may be using an old template. Please download the new template to import your certificates."
                            };
                            return Request.CreateErrorResponse(HttpStatusCode.ExpectationFailed, JsonConvert.SerializeObject(error));
                        }

                        if (!String.IsNullOrEmpty(filePath) && String.IsNullOrEmpty(assetFileUrl))
                        {
                            var error = new
                            {
                                errorCode = UserCertificateImportFileErrorCode.ASSET_FILE_MISSING,
                                message = $"Zip file is missing"
                            };
                            return Request.CreateErrorResponse(HttpStatusCode.ExpectationFailed, JsonConvert.SerializeObject(error));
                        }

                        if (!String.IsNullOrEmpty(filePath) && !String.IsNullOrEmpty(assetFileUrl))
                        {
                            if (filePath.ToLower().Trim().EndsWith(".jpg") || filePath.ToLower().Trim().EndsWith(".pdf"))
                            {
                                var fileStream = new ZipArchive(zipFileBuffer).GetEntry($@"{filePath}");
                                if (fileStream == null)
                                {
                                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(assetFileUrl, false, false);
                                    var error = new
                                    {
                                        errorCode = UserCertificateImportFileErrorCode.INVALID_FILE_PATH,
                                        errorValue = filePath,
                                        message = $"Unable to find filepath (`{filePath}`) in the given Zip file."
                                    };
                                    return Request.CreateErrorResponse(HttpStatusCode.ExpectationFailed, JsonConvert.SerializeObject(error));
                                }
                            }
                            else
                            {
                                AppHelpers.getIoHelper().deleteFilesFromBlobPath(assetFileUrl, false, false);
                                var error = new
                                {
                                    errorCode = UserCertificateImportFileErrorCode.INVALID_FORMAT,
                                    errorValue = filePath,
                                    message = $"Invalid file format in `{filePath}`."
                                };
                                return Request.CreateErrorResponse(HttpStatusCode.ExpectationFailed, JsonConvert.SerializeObject(error));
                            }
                        }

                        string[] issuedOnArr = issuedOnStr.Split('-');
                        string[] validTillArr = validTillStr.Split('-');
                        DateTime? issuedOn = null;
                        DateTime? validTill = null;
                        //DateFormat to be in plain text as MM-dd-yyyy
                        try
                        {
                            if ((String.IsNullOrEmpty(validTillStr) || validTillArr.Length == 3) && (String.IsNullOrEmpty(issuedOnStr) || issuedOnArr.Length == 3))
                            {
                                if (issuedOnArr.Length == 3)
                                {
                                    issuedOn = new DateTime(Int32.Parse(issuedOnArr[2]), Int32.Parse(issuedOnArr[0]), Int32.Parse(issuedOnArr[1]));
                                }
                                if (validTillArr.Length == 3)
                                {
                                    validTill = new DateTime(Int32.Parse(validTillArr[2]), Int32.Parse(validTillArr[0]), Int32.Parse(validTillArr[1]));
                                }
                            }
                            else
                            {
                                throw new Exception("Inavlid Date Field");
                            }
                        }
                        catch
                        {
                            if (!String.IsNullOrEmpty(assetFileUrl))
                            {
                                AppHelpers.getIoHelper().deleteFilesFromBlobPath(assetFileUrl, false, false);
                            }
                            var error = new
                            {
                                errorCode = UserCertificateImportFileErrorCode.INVALID_DATE,
                                message = "Date Fields are not formatted correctly, please ensure date fields are formatted in plain text as MM-dd-yyyy"
                            };
                            return Request.CreateErrorResponse(HttpStatusCode.ExpectationFailed, JsonConvert.SerializeObject(error));
                        }

                        UserCertificateWithEmail newRecordToAdd = new UserCertificateWithEmail()
                        {
                            userId = userIdOfRecord,
                            userName = userName,
                            userEmail = email,
                            courseAccreditationName = courseAccreditationName,
                            issuingAuthority = issuingAuthority,
                            issuedOn = issuedOn,
                            validUntil = validTill,
                            filePath = filePath,
                        };
                        int currentUniqueHashCode = newRecordToAdd.GetUniqueHashCodeForCertificate();

                        if (userIdOfRecord != 0)
                        {

                            if (!hashCodeTracer.ContainsKey(currentUniqueHashCode))
                            {
                                hashCodeTracer.Add(currentUniqueHashCode, true);
                                newRecordToAdd.excelImportStatus = (int)UserCertificateImportStatus.SUCCESS;
                            }
                            else
                            {
                                newRecordToAdd.excelImportStatus = (int)UserCertificateImportStatus.DUPLICATE_FOUND;
                            }
                        }
                        else
                        {
                            newRecordToAdd.excelImportStatus = (int)UserCertificateImportStatus.INVALID_INPUT;
                        }
                        response.Add(newRecordToAdd);
                    }
                }
            }
            catch (Exception ex)
            {
                if (!String.IsNullOrEmpty(assetFileUrl))
                {
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(assetFileUrl, false, false);
                }
                LogHelper.logError("Import Certificates Error", ex);
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, ex.Message);
            }

            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }

        public async void BulkCertificateInsert(List<UserCertificateModel> userCertificates)
        {
            var param = new { certificatesJson = JsonConvert.SerializeObject(userCertificates), dbPointer };
            List<int> newCertificateIds = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.BulkInsertCertificates), queries =>
            {
                return _dapperHelper.QueryList<int>(queries, param, dbPointer);
            });
            for (int i = 0; i < userCertificates.Count(); i++)
            {
                var certificateCreationPayload = new CertificateCreationPayload
                {
                    dbPointer = dbPointer,
                    addedBy = userId,
                    userId = userCertificates[i].userId,
                    userCertificateId = newCertificateIds[i]
                };
                DBEntityHelper.generatePayloadAndAddServiceQueue(certificateCreationPayload, "certificateaddedforuser");
            }
        }

        [HttpPost, Route("api/user/importUserCertificates")]
        public bool importUsersWithCertificates([FromBody] List<UserCertificateWithEmail> userCertificates, [FromUri] string assetFileUrl)
        {
            try
            {
                WebClient client = new WebClient();
                MemoryStream zipFileBuffer = new MemoryStream();
                if (!String.IsNullOrEmpty(assetFileUrl))
                {
                    zipFileBuffer = new MemoryStream(client.DownloadData(assetFileUrl));
                }

                List<UserCertificateModel> convertedUserCertificates = new List<UserCertificateModel>();
                var defaultIssuingAuthority = Db.Organization_Information.FirstOrDefault().Organization_Name;
                foreach (UserCertificateWithEmail userCertificate in userCertificates)
                {
                    UserCertificateModel newUserCertificateRecord = new UserCertificateModel();
                    UserCertificateURLModel certificateUrlObj = new UserCertificateURLModel();

                    if (!String.IsNullOrEmpty(userCertificate.filePath) && assetFileUrl != null)
                    {
                        var fileEntry = new ZipArchive(zipFileBuffer, ZipArchiveMode.Read).GetEntry(userCertificate.filePath);
                        FileInfo fileInfo = new FileInfo(userCertificate.filePath);
                        string fileExtension = fileInfo.Extension.Replace(".", "");
                        using (MemoryStream memoryStream = new MemoryStream())
                        {
                            fileEntry.Open().CopyTo(memoryStream);
                            certificateUrlObj = newUserCertificateRecord.persistCertificateImageAndPDF(dbPointer, memoryStream, fileExtension);
                        }
                    }

                    newUserCertificateRecord.certificateType = (int)UserCertificateTypes.EXTERNAL;
                    newUserCertificateRecord.userId = userCertificate.userId;
                    newUserCertificateRecord.courseAccreditationName = userCertificate.courseAccreditationName;
                    newUserCertificateRecord.issuedOn = userCertificate.issuedOn ?? DateTime.UtcNow;
                    newUserCertificateRecord.MetaData = "";
                    newUserCertificateRecord.certificateImageUrl = certificateUrlObj.CertificateImageUrl;
                    newUserCertificateRecord.certificatePDFUrl = certificateUrlObj.CertificatePDFUrl;
                    newUserCertificateRecord.validUntil = userCertificate.validUntil;

                    if (String.IsNullOrEmpty(userCertificate.issuingAuthority.Trim()))
                    {
                        newUserCertificateRecord.issuingAuthority = defaultIssuingAuthority;
                    }
                    else
                    {
                        newUserCertificateRecord.issuingAuthority = userCertificate.issuingAuthority;
                    }

                    convertedUserCertificates.Add(newUserCertificateRecord);
                }

                List<List<UserCertificateModel>> chunks = AppHelpers.ListPartitionToChunks<UserCertificateModel>(convertedUserCertificates, 500);
                foreach (List<UserCertificateModel> chunk in chunks)
                {
                    BulkCertificateInsert(chunk);
                }
                if (!String.IsNullOrEmpty(assetFileUrl))
                {
                    //AppHelpers.getIoHelper().deleteFilesFromBlobPath(assetFileUrl, false, false);
                }
                return true;
            }
            catch
            {
                if (!String.IsNullOrEmpty(assetFileUrl))
                {
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(assetFileUrl, false, false);
                }
                return false;
            }
        }

        [HttpPost, Route("api/user/saveUserCertificate")]
        public UserCertificateModel saveUserCertificate(UserCertificateModel userCertificate)
        {
            if (!string.IsNullOrWhiteSpace(userCertificate.certificateImageUrl) && !AppHelpers.isBase64String(userCertificate.certificateImageUrl))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
            }
            try
            {
                var loggedInUser = DBEntityHelper.getLoggedInUser(userId, Db);
                var isUserSkillMasterOnly = loggedInUser.isSkillMaster() && !loggedInUser.isLearner() && !AccessHelper.isUserSuperAdmin();
                var isUserSubAdminOnly = !AccessHelper.isUserSuperAdmin() && !loggedInUser.isLearner();
                var isUserNotAllowedToCreateForOthers = userCertificate.userId != userId && !AccessHelper.isUserSuperAdmin();// Only Super Admin can create certificate for others
                var isUserNotAllowedToCreateForThem = userCertificate.userId == userId && (isUserSkillMasterOnly || isUserSubAdminOnly); // Only Learner and SuperAdmin can create certificate for them
                if (isUserNotAllowedToCreateForOthers || isUserNotAllowedToCreateForThem)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "User doesn't have access to create a certificate.");
                }

                var ioHelper = AppHelpers.getIoHelper();
                byte[] bytes = new byte[0];
                UserCertificateURLModel certificateUrlObj = new UserCertificateURLModel();
                string fileExtension = "";

                User_Certificates updatedCertificate;
                if (userCertificate.isNew())
                {
                    updatedCertificate = Db.User_Certificates.Create();
                }
                else
                {
                    updatedCertificate = Db.User_Certificates.Find(userCertificate.userCertificateId);
                    //Delete existing certificate image and pdf url if it has one
                    if (!String.IsNullOrEmpty(updatedCertificate.Certificate_Image_Url))
                    {
                        ioHelper.deleteFilesFromBlobPath(updatedCertificate.Certificate_Image_Url, false, false);
                    }
                    if (!String.IsNullOrEmpty(updatedCertificate.Certificate_PDF_Url))
                    {
                        ioHelper.deleteFilesFromBlobPath(updatedCertificate.Certificate_PDF_Url, false, false);
                    }
                }

                if (!string.IsNullOrEmpty(userCertificate.certificatePDFUrl))
                {
                    Uri uriAddress = new Uri(userCertificate.certificatePDFUrl);
                    if (uriAddress.Scheme != Uri.UriSchemeHttps)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Invalid URL provided");
                    }
                    using (var client = new WebClient())
                    {
                        bytes = client.DownloadData(userCertificate.certificatePDFUrl);
                        fileExtension = Path.GetExtension(uriAddress.AbsolutePath).Replace(".", "");
                    }
                }
                else if (!string.IsNullOrEmpty(userCertificate.certificateImageUrl))
                {
                    string base64WithoutHeader = userCertificate.certificateImageUrl.Split(',')[1];
                    fileExtension = userCertificate.certificateImageUrl.Split(';')[0].Split('/')[1];
                    bytes = Convert.FromBase64String(base64WithoutHeader);
                }

                using (MemoryStream pdfOrImageStream = new MemoryStream(bytes))
                {
                    certificateUrlObj = userCertificate.persistCertificateImageAndPDF(dbPointer, pdfOrImageStream, fileExtension);
                }

                updatedCertificate.Certificate_Type = (int)UserCertificateTypes.EXTERNAL;
                updatedCertificate.User_Id = userCertificate.userId;
                updatedCertificate.Issued_On = (DateTime)userCertificate.issuedOn;
                updatedCertificate.Issuing_Authority = userCertificate.issuingAuthority;
                updatedCertificate.Course_Accreditation_Name = userCertificate.courseAccreditationName;
                updatedCertificate.Certificate_Image_Url = certificateUrlObj.CertificateImageUrl;
                updatedCertificate.Certificate_PDF_Url = certificateUrlObj.CertificatePDFUrl;
                updatedCertificate.Valid_Until = userCertificate.validUntil;
                updatedCertificate.MetaData = "";
                updatedCertificate.Updated_On = DateTime.UtcNow;
                if (userCertificate.isNew())
                {
                    Db.User_Certificates.Add(updatedCertificate);
                }
                Db.SaveChanges();
                if (userCertificate.isNew())
                {
                    var certificateCreationPayload = new CertificateCreationPayload
                    {
                        dbPointer = dbPointer,
                        addedBy = userId,
                        userId = updatedCertificate.User_Id,
                        userCertificateId = updatedCertificate.User_Certificate_Id
                    };
                    DBEntityHelper.generatePayloadAndAddServiceQueue(certificateCreationPayload, "certificateaddedforuser");
                }
                //Modifying the user certificate image and pdf urls to send back
                userCertificate.certificateImageUrl = updatedCertificate.Certificate_Image_Url;
                userCertificate.certificatePDFUrl = updatedCertificate.Certificate_PDF_Url;
                return userCertificate;
            }
            catch (Exception ex)
            {
                throw ex;
            }
        }

        [HttpGet, Route("api/user/getAccreditationInformation")]
        public dynamic getTagsForCertificates()
        {
            var tags = (from certificate in Db.User_Certificates
                        where certificate.Certificate_Type == (int)UserCertificateTypes.EXTERNAL
                        select new
                        {
                            issuingAuthority = certificate.Issuing_Authority,
                            accreditationName = certificate.Course_Accreditation_Name
                        }).Distinct().ToList();
            HashSet<string> issuingAuthorityTags = new HashSet<string>() { };
            HashSet<string> accreditationTags = new HashSet<string>() { };

            tags.ForEach(tag =>
            {
                issuingAuthorityTags.Add(tag.issuingAuthority.Trim());
                accreditationTags.Add(tag.accreditationName.Trim());
            });

            return new
            {
                issuingAuthorityTags,
                accreditationTags
            };
        }

        #endregion
        [HttpGet, Route("api/user/impersonate/{impersonateUserId}")]
        public IHttpActionResult impersonate(int impersonateUserId)
        {
            var impersonateUser = DBEntityHelper.getLoggedInUser(impersonateUserId, Db);
            var currentUser = DBEntityHelper.getLoggedInUser(userId, Db);
            if (impersonateUser == null)
            {
                return NotFound();
            }
            var isOnlyLearner = AppHelpers.IsOnlyLearner(impersonateUser.contexts);
            var IsCurrentUserSuperAdmin = AccessHelper.isUserSuperAdmin();
            if (!string.IsNullOrEmpty(impersonateUser.Email) && isOnlyLearner && IsCurrentUserSuperAdmin)
            {
                var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
                if (isUserNameEncoded)
                {
                    impersonateUser.UserName = impersonateUser.UserName.Decode();
                    currentUser.UserName = currentUser.UserName.Decode();
                }
                var uniqueIdentifier = Guid.NewGuid();
                var result = AppHelpers.GetAuthenticatedUrlForUser(impersonateUser.UserName, dbPointer, userId);
                var auditRequest = new
                {
                    auditEvent = AuditLogEvents.IMPERSONATEUSER.ToString(),
                    auditLogInfo = new
                    {
                        actionDetail = $"{currentUser.UserName} has been logged in as {impersonateUser.UserName}",
                    },
                    performedBy = currentUser.UserId,
                    performedByName = currentUser.DisplayName,
                    performedOn = DateTime.UtcNow,
                    dbPointer,
                    uniqueIdentifier
                };
                AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                AppHelpers.SendImpersonateUserEmailAsync(currentUser, impersonateUser, dbPointer);
                return Ok(result);
            }
            return Unauthorized();
        }
    }
}

