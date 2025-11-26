using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Web.Http;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.Common;
using WebApiService.Models;
using WebApiService.AppClasses.Enums;
using System.Data.Entity.Infrastructure;
using System.Threading.Tasks;
using Newtonsoft.Json;
using System.Data;
using WebApiService.DbModels;
using WebApiService.Models.UserSession;
using Newtonsoft.Json.Serialization;
using System.Data.SqlClient;
using Dapper;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.Admin.UserDeviceManagement;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Authorization.User;
using DisprzCommonLibrary.Models.Enums;
using DisprzCommonLibrary.Extensions;

namespace WebApiService.Controllers.Corporate
{
    public class UserManagementController : AppApiController
    {
        [CanUserAccessOtherUserDetails]
        [HttpGet, Route("api/usermanagement/getUserDetails")]
        public SkillUserInfo getUserDetails(int inputUserId, bool checkForAdminAccess=true)
        {
            var dbUser = Db.Users.Find(inputUserId);
            if (dbUser == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No User exists with User Id: {inputUserId}");
            }

            var userDetails = DBEntityHelper.getUserDetails(inputUserId.ToString(), checkForAdminAccess ? userId : 0, Db).FirstOrDefault();

            List<OrganizationMetaField> fields = DBEntityHelper.getOrganizationalMetaFields(Db, false);

            foreach (var field in fields)
            {
                field.fieldValue = userDetails[field.fieldName];
            }

            SkillUserInfo response = new SkillUserInfo
            {
                UserId = inputUserId,
                Email = dbUser.Email,
                LastName = dbUser.Last_Name,
                FirstName = dbUser.First_Name,
                userImage = AppHelpers.getIoHelper().getAbsoluteUrl(dbUser.Profile_Pic, false),
                UserName = dbUser.User_Name,
                userFullName = dbUser.Display_Name,
                ProfilePic = AppHelpers.getIoHelper().getAbsoluteUrl(dbUser.Profile_Pic, false),
                managers = (from userManagers in Db.User_Managers
                            join manager in Db.Users on userManagers.Manager_Id equals manager.User_Id
                            where userManagers.User_Id == inputUserId
                            select new SkillUserInfo
                            {
                                userFullName = manager.Display_Name,
                            }).ToList(),
                organizationalMetaDataFields = fields
            };

            if (!string.IsNullOrEmpty(dbUser.User_Profile_Links))
            {
                response.userProfileUrlInfo = new UserProfileUrlInfo(dbUser.User_Profile_Links);
            }

            return response;
        }

        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/usermanagement/getUsersUnderRole")]
        public dynamic getUsersUnderRole(int skillId, string roleName)
        {

            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 20;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
            var details = bool.Parse(Request.GetQueryString("details", "true"));
            int userStatus = int.TryParse(Request.GetQueryString("userStatus"), out userStatus) ? userStatus : -1;
            var searchReq = new UserSearchRequest
            {
                firstName = Request.GetQueryString("firstName"),
                lastName = Request.GetQueryString("lastName"),
                userId = Request.GetQueryString("userId"),
                email = Request.GetQueryString("email"),
                searchString = Request.GetQueryString("searchString"),
                userStatus = userStatus,
                userFieldFilters = AppHelpers.getUdfFiltersFromQueryString(Request.GetMatchingQueryStrings("(udf_).*"))
            };

            List<int> teamFilterIds = new List<int>();
            if (!string.IsNullOrEmpty(Request.GetQueryString("teamFilterIds")))
            {
                teamFilterIds = Request.GetQueryString("teamFilterIds")?.Split(',').Select(Int32.Parse).ToList();
            }

            var storedProc = "GetUsersUnderRoleInSkill";
            var resultMap = new List<Dictionary<string, object>>();
            using (var sqlConn = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@skillId", skillId);
                queryParameters.Add("@adminUserId", userId);
                queryParameters.Add("@roleName", roleName);
                queryParameters.Add("@limit", limit);
                queryParameters.Add("@offset", offset);
                queryParameters.Add("@firstname", searchReq.firstName.Trim());
                queryParameters.Add("@lastname", searchReq.lastName.Trim());
                queryParameters.Add("@teamFilterIds", teamFilterIds.Any() ? JsonConvert.SerializeObject(teamFilterIds) : null);

                var isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
                if (!string.IsNullOrEmpty(searchReq.searchString))
                {
                    if (isUserNameEncoded)
                    {
                        searchReq.searchString = searchReq.searchString.ToLower().Trim().Encode();
                    }
                    else
                    {
                        searchReq.searchString = searchReq.searchString.ToLower().Trim();
                    }
                }
                if (!string.IsNullOrEmpty(searchReq.userId))
                {
                    if (isUserNameEncoded)
                    {
                        searchReq.userId = searchReq.userId.ToLower().Trim().Encode();
                    }
                    else
                    {
                        searchReq.userId = searchReq.userId.ToLower().Trim();
                    }
                }
                if (true == DBEntityHelper.isColumnEncryptionEnabled(Db))
                {
                    queryParameters.Add("@searchString", null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@userId", null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@email", null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@searchStringForEncryption", !string.IsNullOrEmpty(searchReq.searchString) ? (object)searchReq.searchString : null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@userNameForEncryption", !string.IsNullOrEmpty(searchReq.userId) ? (object)searchReq.userId : null, dbType: DbType.String, size: 150);
                    queryParameters.Add("@emailForEncryption", !string.IsNullOrEmpty(searchReq.email) ? (object)searchReq.email.ToLower().Trim() : null, dbType: DbType.String, size: 150);
                }
                else
                {
                    queryParameters.Add("@searchString", string.IsNullOrEmpty(searchReq.searchString) ? null : searchReq.searchString);
                    queryParameters.Add("@userId", !string.IsNullOrEmpty(searchReq.userId) ? (object)searchReq.userId : null);
                    queryParameters.Add("@email", !string.IsNullOrEmpty(searchReq.email) ? (object)searchReq.email.Trim() : null);
                }
                queryParameters.Add("@userStatus", searchReq.userStatus);
                queryParameters.Add("@details", details);
                queryParameters.Add("@totalCount", dbType: DbType.Int32, direction: ParameterDirection.Output);
                queryParameters.Add("@searchCount", dbType: DbType.Int32, direction: ParameterDirection.Output);

                if (searchReq.userFieldFilters.Count > 0)
                {
                    string test = JsonConvert.SerializeObject(searchReq.userFieldFilters.Select(udf => new
                    {
                        udf.fieldId,
                        udf.fieldType,
                        stringVal = udf.fieldType == "String" ? udf.fieldValueSearchString : null,
                        listVal = udf.fieldType == "List" ? String.Join(",", udf.listItemIds) : null
                    }));
                    queryParameters.Add("@udfFilters", JsonConvert.SerializeObject(searchReq.userFieldFilters.Select(udf => new
                    {
                        udf.fieldId,
                        udf.fieldType,
                        stringVal = udf.fieldType == "String" ? udf.fieldValueSearchString : null,
                        listVal = udf.fieldType == "List" ? String.Join(",", udf.listItemIds) : null
                    })));
                }
                var q = sqlConn.QueryMultiple(storedProc, queryParameters, commandTimeout: 600, commandType: CommandType.StoredProcedure);
                resultMap = q.Read().Select(x => (Dictionary<string, object>)AppHelpers.ToDictionaryObj(x)).ToList();

                if (details == false)
                {
                    return resultMap;
                }

                resultMap.ForEach(rec =>
                {
                    if (rec["ProfilePic"] != null)
                    {
                        rec["ProfilePic"] = AppHelpers.getIoHelper().getAbsoluteUrl(rec["ProfilePic"].ToString(), false);
                    }
                });

                return new
                {
                    userDetails = resultMap,
                    totalCount = queryParameters.Get<int>("@totalCount"),
                    searchCount = queryParameters.Get<int>("@searchCount")
                };

            }
        }

        private static String getMetaFieldValue(List<OrganizationMetaFieldWithValuesSummary> fields, int fieldId, string fieldValue)
        {
            var field = fields.FirstOrDefault(f => f.fieldId == fieldId);
            var toReturn = fieldValue;
            if (field != null && field.isListType() && !String.IsNullOrEmpty(fieldValue))
            {
                var allowedValue = field.allowedValues.FirstOrDefault(v => v.listItemId.ToString() == fieldValue);
                if (allowedValue != null)
                {
                    toReturn = allowedValue.listItemValue;
                }
            }
            return toReturn;
        }

        //not used
        private IQueryable<User> getUserSearchQuery(List<string> searchWords, int skillId, float searchScore)
        {
            return (from user in Db.Skill_Users_Mapping
                    where (user.Skill_ID == skillId && (searchWords.Any(s => user.Users.First_Name.ToLower().Contains(s.ToLower()))) || searchWords.Any(s => user.Users.Last_Name.ToLower().Contains(s.ToLower())) || searchWords.Any(s => user.Users.User_Name.ToLower().Contains(s.ToLower())))
                    select new SkillUser
                    {
                        UserId = user.Users.User_Id,
                        searchScore = searchScore
                    });
        }

        [HttpPost, Route("api/user/importUserForSkill")] //Request body contains binary data and URL params are used for business logic.
        public async Task<HttpResponseMessage> importUserForSkill(int skillId)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var response = new List<UserWithMetaData>();
            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            AppHelpers.validateMultiExtension(fileName);
            string[] fileDetails = fileName.Split('.');
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Import))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Malicious file found");
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            try
            {
                var userNames = new List<string>();
                var userEmailIds = new List<string>();
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string userID = dr["User ID"].ToString().TrimStart().TrimEnd().ToLower();
                    userNames.Add(dr["User ID"].ToString().TrimStart().TrimEnd().ToLower());
                    string emailId = dr["User Email"].ToString().TrimStart().TrimEnd().ToLower();
                    if (string.IsNullOrEmpty(userID) && !string.IsNullOrEmpty(emailId))
                    {
                        userEmailIds.Add(dr["User Email"].ToString().TrimStart().TrimEnd().ToLower());
                    }
                }
                var currUser = DBEntityHelper.getLoggedInUser(userId, Db);

                // Check whether the user is a trainer-cum-restricted-admin and restrict the user set to allow
                var isRestrictedAdmin = currUser.isSkillMaster() && currUser.doesUserhasAdminRights() && DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
                var userSet = isRestrictedAdmin ? Db.getAdminRestrictedUsers(userId) : Db.Users.AsQueryable();
                //var learnerContext = Convert.ToString((int)UserContexts.LEARNER);
                var userSetUserIds = isRestrictedAdmin ? userSet.Select(u => u.User_Id).ToList() : null;
                var users = DBEntityHelper.getUserInfoFromDetailsFromUserSet(dbPointer, userNames, userEmailIds, userSetUserIds, isRestrictedAdmin, false/*excludeInActiveUser*/);
               
                var usersMappedToSkill = (from skillUserMapping in Db.Skill_Users_Mapping
                                          where skillUserMapping.Skill_ID == skillId
                                          select new
                                          {
                                              skillUserMapping.User_Id,
                                              skillUserMapping.Skill_User_Role_Name
                                          }).ToList();
                var existingUserNames = users.Select(a => a.User_Name.ToLower()).ToList();
                var userEmails = users.Where(a => !string.IsNullOrEmpty(a.Email)).Select(b => b.Email.ToLower()).ToList();
                var availableRoles = DBEntityHelper.getAvailableRoles(Db);
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string userName = dr["User ID"].ToString().Trim().ToLower();
                    string emailId = dr["User Email"].ToString().Trim().ToLower();
                    string roleName = dr["RoleName"].ToString().Trim().ToLower();

                    var existingRecord = response.Any(a => a.RoleName.ToLower() == roleName.ToLower() && ((string.IsNullOrEmpty(userName) || a.UserName.ToLower() == userName) && (string.IsNullOrEmpty(emailId) || a.Email == emailId)));
                    if (existingRecord)
                    {
                        continue;
                    }

                    if (!string.IsNullOrEmpty(userName) || !string.IsNullOrEmpty(emailId))
                    {

                        if (existingUserNames.Contains(userName) || userEmails.Contains(emailId))
                        {
                            var userRecord = new Users();
                            if (!string.IsNullOrEmpty(userName))
                            {
                                userRecord = users.Find(x => (x.User_Name.ToLower() == userName));
                            }
                            else
                            {
                                userRecord = users.Find(x => (x.Email.ToLower() == emailId));
                            }
                            var userRolesFromExcel = roleName.Split(',');
                            var userRolesAssigned = userRecord.User_Contexts;

                            if (!String.IsNullOrEmpty(userRolesFromExcel[0]))
                            {
                                foreach (var role in userRolesFromExcel)
                                {
                                    var userInfo = new UserWithMetaData
                                    {
                                        UserName = userRecord.User_Name,
                                        UserId = userRecord.User_Id,
                                        FirstName = userRecord.First_Name,
                                        LastName = userRecord.Last_Name,
                                        Email = userRecord.Email,
                                        userFullName = userRecord.Display_Name,
                                        userProfileLinks = userRecord.User_Profile_Links
                                    };

                                    if (userRecord.User_Status == (int)UserStatus.INACTIVE)
                                    {
                                        userInfo.ReasonCode = (int)InvalidUserReasonTypes.deactivated;
                                    } 
                                    else if (userRecord.User_Status == (int)UserStatus.LOCKED)
                                    {
                                        userInfo.ReasonCode = (int)InvalidUserReasonTypes.locked;
                                    }

                                    var existingRole = availableRoles.Where(skillRole => skillRole.roleName.ToLower() == role.ToLower()).FirstOrDefault();
                                    var userMappedToskill = usersMappedToSkill.Where(user => user.User_Id == userRecord.User_Id && user.Skill_User_Role_Name.ToLower() == role.ToLower()).FirstOrDefault();
                                    if (userMappedToskill != null)
                                    {
                                        userInfo.RoleName = userMappedToskill.Skill_User_Role_Name;
                                        userInfo.userStatus = 1; //User already mapped with the role.
                                    }
                                    else if (existingRole != null)
                                    {
                                        userInfo.RoleName = existingRole.roleName;
                                        if (userRolesAssigned.Contains(existingRole.contextId.ToString()))
                                        {
                                            userInfo.userStatus = 2;
                                            userInfo.contexts = existingRole.contextId.ToString();
                                        }
                                        else
                                        {
                                            userInfo.userStatus = 4; // Not a valid rolename from excel.
                                        }
                                    }
                                    else
                                    {
                                        userInfo.RoleName = role;
                                        userInfo.userStatus = 3; // user does not have the required context for the role.
                                    }
                                    response.Add(userInfo);
                                }
                            }
                            else
                            {
                                var userInfo = new UserWithMetaData
                                {
                                    UserName = userRecord.User_Name,
                                    UserId = userRecord.User_Id,
                                    FirstName = userRecord.First_Name,
                                    LastName = userRecord.Last_Name,
                                    Email = userRecord.Email,
                                    userFullName = userRecord.Display_Name,
                                    userProfileLinks = userRecord.User_Profile_Links,
                                    RoleName = "",
                                    userStatus = 3
                                };
                                if (userRecord.User_Status == (int)UserStatus.INACTIVE)
                                {
                                    userInfo.ReasonCode = (int)InvalidUserReasonTypes.deactivated;
                                } 
                                else if (userRecord.User_Status == (int)UserStatus.LOCKED)
                                {
                                    userInfo.ReasonCode = (int)InvalidUserReasonTypes.locked;
                                }
                                response.Add(userInfo);
                            }

                        }
                    }
                }
            }
            catch (Exception ex)
            {
                return Request.CreateErrorResponse(HttpStatusCode.InternalServerError, JsonConvert.SerializeObject(ex));
            }
            var ioHelper = AppHelpers.getIoHelper();
            response.ForEach(u => u.ProfilePic = ioHelper.getAbsoluteUrl(u.ProfilePic, false));
            foreach (var learner in response)
            {
                var profileDocumentLink = "";
                if (!string.IsNullOrEmpty(learner.userProfileLinks))
                {
                    var userProfileLink = new UserProfileUrlInfo(learner.userProfileLinks);
                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
                }
                learner.consumableProfileLink = profileDocumentLink;
            }
            return Request.CreateResponse(HttpStatusCode.OK,
                JsonConvert.SerializeObject(response, new JsonSerializerSettings
                {
                    ContractResolver = new CamelCasePropertyNamesContractResolver()
                }));
        }

        [HttpPost, Route("api/user/importUserToUnenrollForSkill")]
        public async Task<HttpResponseMessage> importUserToUnenrollForSkill(int skillId)
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw new HttpResponseException(HttpStatusCode.UnsupportedMediaType);
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var response = new List<UserWithMetaData>();
            if (buffer == null)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            AppHelpers.validateMultiExtension(fileName);
            string[] fileDetails = fileName.Split('.');
            var fileType = fileDetails.Last().ToLower();
            if (!AppHelpers.validWithSignature(fileType, buffer, Db, FileUploadTypes.Import))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Malicious file found");
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "EMPTY_EXCEL", "Input file did not contain any data to import from.");
                // The file might be corrupt or empty so return empty users list
            }
            try
            {
                var userNames = new List<string>();
                var userEmailIds = new List<string>();
                var uploadedUserDetails = new List<UserWithMetaData>();
                foreach (DataRow dr in dataset.Tables[0].Rows)
                {
                    string userID = dr["User ID"].ToString().TrimStart().TrimEnd().ToLower();
                    userNames.Add(dr["User ID"].ToString().TrimStart().TrimEnd().ToLower());
                    string emailId = dr["User Email"].ToString().TrimStart().TrimEnd().ToLower();
                    if (string.IsNullOrEmpty(userID) && !string.IsNullOrEmpty(emailId))
                    {
                        userEmailIds.Add(dr["User Email"].ToString().TrimStart().TrimEnd().ToLower());
                    }
                    string roleName = dr["RoleName"].ToString().Trim().ToLower();

                    if (!string.IsNullOrWhiteSpace(roleName))
                    {
                        var userRolesFromExcel = roleName.Split(',');
                        foreach (var role in userRolesFromExcel)
                        {
                            if (!string.IsNullOrWhiteSpace(role))
                            {
                                var userDetail = new UserWithMetaData
                                {
                                    UserName = userID,
                                    Email = emailId,
                                    RoleName = role.Trim()
                                };
                                uploadedUserDetails.Add(userDetail);
                            }
                        }
                    }
                    else
                    {
                        var userDetail = new UserWithMetaData
                        {
                            UserName = userID,
                            Email = emailId,
                            RoleName = string.Empty
                        };
                        uploadedUserDetails.Add(userDetail);
                    }
                }
                List<UserInformation> userdetails = DBEntityHelper.getUserInfoFromDetails(dbPointer, uploadedUserDetails.Select(u => u.UserName).ToList(), uploadedUserDetails.Select(u => u.Email).ToList());
                var users = new List<UserWithMetaData>();
                var availableRoles = DBEntityHelper.getAvailableRoles(Db);
         
                var userInfo = (from uploadedUserList in uploadedUserDetails
                        from userList in userdetails
                        where (uploadedUserList.UserName.ToLower() == userList.userName.ToLower() || uploadedUserList.Email.ToLower() == userList.emailId.ToLower())
                        select new
                        {
                            userList.userId,
                            uploadedUserList.RoleName
                        }).Distinct();
                var userDetailsJson = JsonConvert.SerializeObject(userInfo.Select(a => new { userId = a.userId, roleName = a.RoleName }).ToList());
                using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                {
                    DynamicParameters queryParameters = new DynamicParameters();
                    queryParameters.Add("@userDetailsJson", userDetailsJson);
                    queryParameters.Add("@adminUserId", userId);
                    queryParameters.Add("@roleDetailsJson", JsonConvert.SerializeObject(availableRoles));
                    queryParameters.Add("@skillId", skillId);
                    users = sqlConnection.Query<UserWithMetaData>("GetUserDetailsForSkillImport @userDetailsJson,@roleDetailsJson,@adminUserId,@skillId", queryParameters, commandTimeout: 600).Distinct().ToList();
                }
                if (users.Any())
                {
                    if (DBEntityHelper.isUserNameEncoded(dbPointer))
                    {
                        users.Decode(obj => obj.UserName);
                    }
                    response.AddRange(users);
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
    }


}