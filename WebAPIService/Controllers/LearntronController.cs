using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.DbHelper.Interfaces;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using OfficeOpenXml.FormulaParsing.Excel.Functions.Text;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification;
using WebApiService.AppClasses.Observables;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Admin;
using WebApiService.DTOs.Buzz;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.DisprzOriginals;
using WebApiService.DTOs.K12.Batches;
using WebApiService.DTOs.LiveAPI;
using WebApiService.DTOs.MyJourney;
using WebApiService.DTOs.Notification;
using WebApiService.DTOs.SSO;
using WebApiService.Models;
using WebApiService.Models.UserSession;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using MinimalisticUser = WebApiService.DTOs.Common.MinimalisticUser;
using UserRefRequest = WebApiService.DTOs.Common.UserRefRequest;
using UserManager = DisprzCommonLibrary.Models.Users.UserManager;
using DisprzCommonLibrary.Extensions;
using WebApiService.Errors;

namespace WebApiService.Controllers
{
    public class LearntronController : ApiController
    {
        public static readonly string API_KEY_HEADER = "Learntron-Access-Key";
        public static readonly string API_KEY = "Access-Key-Value";
        public static readonly string API_TOKEN_HEADER = "Learntron-Api-Token";
        public static readonly string API_TOKEN = "Api-Token-Value";
        private string accessTokenString = "";
        readonly ISqlFileHelper _sqlFileHelper;
        readonly IDapperHelper _dapperHelper;
        public LearntronController(ISqlFileHelper sqlFileHelper, IDapperHelper dapperHelper)
        {
            _sqlFileHelper = sqlFileHelper;
            _dapperHelper = dapperHelper;
        }
        [HttpGet, Route("api/learntron/generateApiKey/{dbPointer}/{passcode}")]
        public string generateApiKey(string dbPointer, string passcode)
        {
            if (passcode != "LearnTron2015")
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "You need a valid passcode to generate an API Key.");
            }
            if (!AppHelpers.dbExists(dbPointer))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "");
            }
            var apiKey = ApiAccessModerator.generateApiKey(dbPointer);
            return apiKey;
        }

        [HttpGet, Route("api/learntron/getTokenForCosmosHelper/{parameter}")]
        public string getTokenForCosmosHelper(string parameter)
        {
            return JwtHelper.GenerateToken(parameter);
        }

        [ApiKeyInspector]
        [HttpGet, Route("api/learntron/generateApiToken")]
        public string generateApiToken()
        {
            var apiKey = Request.Properties[API_KEY].ToString(); // Will be set by successful execution of ApiKeyInspector
            var accessTokenObject = ApiAccessModerator.generateAccessToken(apiKey);
            var dbPointer = accessTokenObject.dbPointer;
            if (!AppHelpers.dbExists(dbPointer))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "");
            }
            return accessTokenObject.accessToken;
        }
        [AccessTokenInspector]
        [HttpGet, Route("api/learntron/getModuleDetails/{moduleId}")]
        public IHttpActionResult getModuleDetails(int moduleId)
        {
            var dbPointer = getDbPointer();
            Modules module = null;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                module = db.Modules.Find(moduleId);
            }
            if (module == null)
            {
                return BadRequest($"No modules with id {moduleId}");
            }
            var moduleDetail = new
            {
                moduleName = module.Module_Name,
                moduleDescription = module.Module_Description,
                moduleImage = !String.IsNullOrEmpty(module.Module_Image_URL)
                    ? AppHelpers.getIoHelper().getAbsoluteUrl(module.Module_Image_URL, false)
                    : ""
            };
            return Ok(moduleDetail);
        }
        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getSkillIUrlForTrainer")]

        public object getSkillIUrlForTrainer(SkillUrlRequest request)
        {
            if (String.IsNullOrEmpty(request.userName))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "The userName parameter cannot be empty for this service call.");
            }
            if (request.skillId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "The skillId parameter cannot be zero for this service call.");
            }
            var dbPointer = getDbPointer();
            string hostName = "https://corporate.disprz.com";
            Users user = null;
            string url = "";
            var result = new { status = false, url = "" };
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                request.userName = getEncodedUserName(request.userName, db).userName;
                user = (from dbUsers in db.Users
                        where dbUsers.User_Name.Equals(request.userName, StringComparison.InvariantCultureIgnoreCase)
                        select dbUsers).FirstOrDefault();
                if (user == null)
                {
                    return "";
                }
                var skill = db.Skills.Find(request.skillId);
                if (skill == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No Skill with id as {request.skillId}");
                }
                var skillUserMapping = (from dbMapping in db.Skill_Users_Mapping
                                        where dbMapping.Skill_ID == request.skillId
                                              && dbMapping.User_Id == user.User_Id
                                        select dbMapping).FirstOrDefault();
                if (skillUserMapping == null)
                {
                    return "";
                }
                // ReSharper disable once PossibleNullReferenceException
                hostName = (from dbInfo in db.Organization_Information
                            select dbInfo).FirstOrDefault().Client_Url;
                url = string.Format(NotificationConstants.SKILLAREA_URL, skill.Skill_ID);
            }
            if (!string.IsNullOrEmpty(url))
            {
                UserRefRequest userRef = new UserRefRequest
                {
                    dbPointer = dbPointer,
                    userId = user.User_Id
                };
                string actionUrl = string.Empty;
                var userRefValue = HttpUtility.UrlEncode(userRef.getEncryptedForm());
                actionUrl =
                    $"{hostName}#!/auth/{userRefValue}/{HttpUtility.UrlEncode(url)}/{(int)UserContexts.SKILLMASTER}";
                result = new { status = true, url = actionUrl };
            }
            return result;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getModuleUrlForLearner")]
        public object getModuleUrlForLearner(ModuleUrlRequest request)
        {
            var dbPointer = getDbPointer();
            string url = "";
            string hostName = "https://corporate.disprz.com";
            if (String.IsNullOrEmpty(request.userName))
            {
                return Content(HttpStatusCode.BadRequest, new { error = "User name cannot be empty" });
            }
            if (request.moduleId == 0)
            {
                return Content(HttpStatusCode.BadRequest, new { error = "Module Id cannot be zero" });
            }
            Users user = null;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                request.userName = getEncodedUserName(request.userName, db).userName;
                user = (from dbUsers in db.Users
                        where dbUsers.User_Name.Equals(request.userName, StringComparison.InvariantCultureIgnoreCase)
                        select dbUsers).FirstOrDefault();
                if (user == null)
                {
                    return Content(HttpStatusCode.BadRequest, new { error = $"User not found with user name {request.userName}" });
                }
                var module = db.Modules.Find(request.moduleId);
                if (module == null)
                {
                    return Content(HttpStatusCode.BadRequest, new { error = $"No Module with id as {request.moduleId}" });
                }

                // ReSharper disable once PossibleNullReferenceException
                hostName = (from dbInfo in db.Organization_Information
                            select dbInfo).FirstOrDefault().Client_Url;
                url = string.Format(NotificationConstants.NOMINATION_URL, request.moduleId);
            }
            if (!string.IsNullOrEmpty(url))
            {
                string actionUrl = string.Empty;
                UserRefRequest userRef = new UserRefRequest
                {
                    dbPointer = dbPointer,
                    userId = user.User_Id
                };
                var userRefValue = HttpUtility.UrlEncode(userRef.getEncryptedForm());
                actionUrl =
                    $"{hostName}#!/auth/{userRefValue}/{HttpUtility.UrlEncode(url)}/{(int)UserContexts.LEARNER}";
                url = actionUrl;
            }
            return Content(HttpStatusCode.OK, new { moduleUrl = url });
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getSkillUrlForLearner")]
        public string getSkillUrlForUser(SkillUrlRequest request)
        {
            var dbPointer = getDbPointer();
            string url = "";
            string hostName = "https://corporate.disprz.com";
            if (String.IsNullOrEmpty(request.userName))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "The userName parameter cannot be empty for this service call.");
            }
            if (request.skillId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "The skillId parameter cannot be zero for this service call.");
            }
            Users user = null;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                request.userName = getEncodedUserName(request.userName, db).userName;
                user = (from dbUsers in db.Users
                        where dbUsers.User_Name.Equals(request.userName, StringComparison.InvariantCultureIgnoreCase)
                        select dbUsers).FirstOrDefault();
                if (user == null)
                {
                    return "";
                }
                var skill = db.Skills.Find(request.skillId);
                if (skill == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No Skill with id as {request.skillId}");
                }
                var skillUserMapping = (from dbMapping in db.Skill_Users_Mapping
                                        where dbMapping.Skill_ID == request.skillId
                                              && dbMapping.User_Id == user.User_Id
                                        select dbMapping).FirstOrDefault();
                if (skillUserMapping == null)
                {
                    return "";
                }
                // ReSharper disable once PossibleNullReferenceException
                hostName = (from dbInfo in db.Organization_Information
                            select dbInfo).FirstOrDefault().Client_Url;
                url = string.Format(NotificationConstants.LEARNER_SKILL_URL, skill.Skill_ID);
            }
            if (!string.IsNullOrEmpty(url))
            {
                UserRefRequest userRef = new UserRefRequest
                {
                    dbPointer = dbPointer,
                    userId = user.User_Id
                };
                string actionUrl = string.Empty;

                var userRefValue = HttpUtility.UrlEncode(userRef.getEncryptedForm());
                actionUrl =
                    $"{hostName}#!/auth/{userRefValue}/{HttpUtility.UrlEncode(url)}/{(int)UserContexts.LEARNER}";

                url = actionUrl;
            }
            return url;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getSearchPageUrl")]
        public object getSearchPageUrl(SearchInput request)
        {
            if (string.IsNullOrEmpty(request.searchQuery) || string.IsNullOrEmpty(request.userName))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "");
            }
            var dbPointer = getDbPointer();
            var mobileAuthenticatedUrl = "";
            var result = new { status = false, url = "" };
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                request.userName = getEncodedUserName(request.userName, Db).userName;
                var user = (from userRecord in Db.Users
                            where userRecord.User_Name.Equals(request.userName)
                            select userRecord).FirstOrDefault();

                if (user == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User with userName '{request.userName}' does not exist.");
                }

                // Get the learntron URL for client
                var clientInfo = Db.Organization_Information.First(); // This will have 1 record with client info.           
                var hostName = clientInfo.Client_Url;
                hostName = (hostName.EndsWith("/")) ? hostName : hostName + "/";
                var authenticatedUrl = hostName;

                var userRef = new UserRefRequest
                {
                    dbPointer = dbPointer,
                    userId = user.User_Id
                };
                var userRefValue = HttpUtility.UrlEncode(userRef.getEncryptedForm());
                authenticatedUrl =
                    $"{hostName}#!/auth/{userRefValue}/{HttpUtility.UrlEncode($"/l/search/0/{request.searchQuery}")}/2";

                result = new
                {
                    status = true,
                    url = authenticatedUrl
                };
            }
            return result;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getProgramsForUser")]
        public List<ProgramApiResult> getProgramsForUser(SafeHttpStringParameterWrapper request)
        {
            var dbPointer = getDbPointer();

            string userName = request.stringParameter;
            if (String.IsNullOrEmpty(userName))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "The userName parameter cannot be empty for this service call.");
            }
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                userName = getEncodedUserName(userName, Db).userName;
                var user = (from userRecord in Db.Users
                            where userRecord.User_Name == userName
                            select userRecord).FirstOrDefault();

                if (user == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User with userName '{userName}' does not exist.");
                }

                // Use the allowed contexts for the user, to get the Programs he/she has access to
                var allowedContexts = user.User_Contexts;
                List<ProgramEntity> programs = new List<ProgramEntity>();
                if (allowedContexts.Contains(((int)UserContexts.LEARNER).ToString()))
                {
                    programs.AddRange(DBEntityHelper.getProgramsForLearner(Db, user.User_Id));
                }

                if (allowedContexts.Contains(((int)UserContexts.SKILLMASTER).ToString()))
                {
                    var skillMasterPrograms = DBEntityHelper.getProgramsForSkillMaster(Db, user.User_Id);
                    if (skillMasterPrograms.Any())
                    {
                        // Add each program under skillMasterPrograms, only if it does not already exist under programs
                        var alreadyAddedProgramIds = programs.Select(p => p.programId).ToList();
                        skillMasterPrograms.ForEach(skillMasterProgram =>
                        {
                            if (!alreadyAddedProgramIds.Contains(skillMasterProgram.programId))
                            {
                                programs.Add(skillMasterProgram);
                            }
                        });
                    }
                }

                // Get the learntron URL for client
                var clientInfo = Db.Organization_Information.First(); // This will have 1 record with client info.

                var result = new List<ProgramApiResult>();
                var userRef = new UserRefRequest
                {
                    dbPointer = dbPointer,
                    userId = user.User_Id
                };

                var hostName = clientInfo.Client_Url;
                var uaString = HttpContext.Current.Request.UserAgent;
                if (uaString != null && uaString.ToLower().IndexOf("learntronwebview", StringComparison.InvariantCultureIgnoreCase) != -1) // Android App
                {
                    hostName = "http://learntron.net/index.html";
                }
                else
                {
                    hostName = (hostName.EndsWith("/")) ? hostName : hostName + "/";
                }

                programs.ForEach(program =>
                {
                    var skillsUnderProgram = DBEntityHelper.getSkillsUnderProgramForUser(Db, program.programId, user.User_Id);

                    string programUrl;

                    var userRefValue = HttpUtility.UrlEncode(userRef.getEncryptedForm());
                    var programLandingPage = HttpUtility.UrlEncode("/programs/" + program.programId);
                    var desiredUserContextPreference = HttpUtility.UrlEncode(JsonConvert.SerializeObject(new UserPreference
                    {
                        lastLoggedInMode = getProminentUserContext(skillsUnderProgram)
                    }));
                    programUrl =
                            $"{hostName}#!/auth/{userRefValue}/{programLandingPage}/{desiredUserContextPreference}";


                    result.Add(new ProgramApiResult
                    {
                        programId = program.programId,
                        name = program.name,
                        programUrl = programUrl,
                        skills = skillsUnderProgram
                    });
                });
                return result;
            }
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/deleteUsers")]
        public async Task<object> deleteUsers(List<string> userNames)
        {
            string dbPointer = getDbPointer();
            var db = new Skilltron_ClientConnection(dbPointer);
            var existingUsers = (from dbUsers in db.Users
                                 where userNames.Contains(dbUsers.User_Name)
                                 select new
                                 {
                                     dbUsers.User_Id,
                                     dbUsers.User_Name
                                 }).ToList();
            if (existingUsers.Count == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "No users found to delete");
            }
            List<int> userIds = new List<int>();
            // Improvise the same with Set methods
            List<string> usersDeleted = new List<string>();
            List<string> usersNotFound = new List<string>();
            bool isUserNameEncoded = DBEntityHelper.isUserNameEncoded(db);
            foreach (var userName in userNames)
            {
                var encodedUserName = userName;
                if (isUserNameEncoded)
                {
                    encodedUserName = encodedUserName.ToLower().Encode();
                }
                var dbUser = existingUsers.FirstOrDefault(u =>
                    u.User_Name.Equals(encodedUserName, StringComparison.CurrentCultureIgnoreCase));
                if (dbUser != null)
                {
                    usersDeleted.Add(userName);
                    userIds.Add(dbUser.User_Id);
                }
                else
                {
                    usersNotFound.Add(userName);
                }
            }

            using (db)
            {
                AccessToken accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    referrer = HttpContext.Current.Request.Headers["Referer"],
                    expiry = 5,
                    dbPointer = dbPointer,
                    region = ConfigurationManager.AppSettings["DeploymentRegion"]
                };
                accessTokenString = CryptoHelper.Encrypt(accessToken);

                await DBEntityHelper.deleteUser(userIds.ToArray(), db, dbPointer, accessTokenString);
            }
            return new
            {
                deletedUsers = usersDeleted,
                usersNotFound
            };
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/createUser")]
        public async Task<bool> createUser(UserInfo userDetail)
        {
            string dbPointer = getDbPointer();
            bool shouldHash = false;
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                shouldHash = AppHelpers.shouldHashPassword(Db);
            }
            if (!CheckIfUserBasicUserDetailsValid(userDetail))
            {
                throw APIResponseErrors.DIS_User_005.CustomException(HttpStatusCode.BadRequest);
            }
            var updatedUserInfo = createUserInDB(userDetail, dbPointer, shouldHash);

            var userInfoList = new List<UserInfo> { updatedUserInfo };

            AccessToken accessToken = new AccessToken
            {
                generatedOn = DateTime.UtcNow,
                referrer = "",
                expiry = 5,
                dbPointer = dbPointer,
                userId = updatedUserInfo.UserId,
                region = ConfigurationManager.AppSettings["DeploymentRegion"]
            };
            accessTokenString = CryptoHelper.Encrypt(accessToken);

            await DBEntityHelper.triggerMethodsOnUserCreation(new UserCreationSupplementalActions
            {
                userInfoList = userInfoList,
                dbPointer = dbPointer,
                shouldHash = shouldHash,
                toTriggerSkillMapping = userDetail.triggerDefaultSkillAssignment,
                checkDefaultSkillAssignment = userDetail.triggerDefaultSkillAssignment,
                accessTokenString = accessTokenString
            });
            return true;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/updateManagersForUser")]
        public async Task<List<ManagerMappingResponse>> updateManagersForUser(ManagerMapping request)
        {
            List<ManagerMappingResponse> response = new List<ManagerMappingResponse>();
            string dbPointer = getDbPointer();

            bool isColumnEncryptionEnabled = DBEntityHelper.isColumnEncryptionEnabled(dbPointer);
            bool isUserNameEncoded = DBEntityHelper.isUserNameEncoded(dbPointer);
            if (isUserNameEncoded)
            {
                request.userName = request.userName.ToLower().Encode();
                request.managerMappings.Encode(obj => obj.managerName);
            }

            // Get Helper Injections
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var useDbHelper = UnityConfig.GetService<IUserDbHelper>();

            // Query users by user name
            var userNamesPayload = new List<string>() { request.userName };
            userNamesPayload.AddRange(request.managerMappings.Select(x => x.managerName));
            var users = await useDbHelper.GetUsersFromUserNames(userNamesPayload);

            var user = users.FirstOrDefault(l => l.UserName.Equals(request.userName, StringComparison.InvariantCultureIgnoreCase));
            users.Remove(user);
            if (user == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User with Username {(isUserNameEncoded ? request.userName.Decode() : request.userName)} does not exists");
            }

            var managers = new List<UserManager>();
            foreach (var i in request.managerMappings)
            {
                var manager = users.FirstOrDefault(l => l.UserName.Equals(i.managerName, StringComparison.InvariantCultureIgnoreCase));
                if (manager == null)
                {
                    response.Add(new ManagerMappingResponse()
                    {
                        managerName = i.managerName,
                        managerTypeId = i.managerTypeId,
                        isMapped = false,
                        errorResponse = $"Manager with user name {(isUserNameEncoded ? i.managerName.Decode() : i.managerName)} not found"
                    });
                    continue;
                }
                var userManager = new UserManager()
                {
                    ManagerTypeId = i.managerTypeId,
                    ManagerId = manager.UserId,
                    ManagerName = manager.UserName
                };
                managers.Add(userManager);
            }

            var managerUpdateRecords = await sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.ManageManagerMappingForUser), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryAsync<ManagerUpdateRecord>(queries, new
                {
                    userId = user.UserId,
                    newMappings = JsonConvert.SerializeObject(managers)
                }, dbPointer);
            });

            foreach (var i in managers)
            {
                response.Add(new ManagerMappingResponse()
                {
                    managerName = i.ManagerName,
                    managerTypeId = i.ManagerTypeId,
                    isMapped = true
                });
            }
            if(managerUpdateRecords!= null)
            {
                var userManagerChange = new BulkUserManagerChange
                {
                    UserId = managerUpdateRecords.UserId,
                    OldManagers = new List<UserManager>
                    {
                        new UserManager
                        {
                            ManagerTypeId = managerUpdateRecords.ManagerTypeId,
                            ManagerId = managerUpdateRecords.OldManagerId,

                        }
                    },
                    NewManagers = new List<UserManager>
                    {
                        new UserManager
                        {
                            ManagerTypeId = managerUpdateRecords.ManagerTypeId,
                            ManagerId = managerUpdateRecords.NewManagerId,

                        }
                    }
                };
                await DBEntityHelper.PublishEventForUserManagerChangeBulkAsync(new List<BulkUserManagerChange>() { userManagerChange }, dbPointer);
            }

            var updatedManagerTypes = request.managerMappings.Select(x => x.managerTypeId).Distinct().ToList();
            await DBEntityHelper.PublishEventForUserManagerChangeAsync(user.UserId, updatedManagerTypes, dbPointer);
            DBEntityHelper.AddNewManagersToSubmittedAssignmentAsEvaluator(user.UserId, dbPointer);

            return response;
        }


        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getUserByEmail")]
        public UserInfo getUserByEmail(SafeHttpStringParameterWrapper request)
        {
            var userEmail = request.stringParameter;
            var userObject = this.getUserByProperty("email", userEmail);
            return userObject;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getUserByUserName")]
        public UserInfo getUserByUserName(SafeHttpStringParameterWrapper request)
        {
            var userName = request.stringParameter;
            var userObject = this.getUserByProperty("userName", userName);
            return userObject;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/checkUserByUserName")]
        public bool checkUserByUserName(SafeHttpStringParameterWrapper request)
        {
            string dbPointer = getDbPointer();
            Users user;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                request.stringParameter = getEncodedUserName(request.stringParameter, db).userName;
                user = (from dbUsers in db.Users
                        where dbUsers.User_Name.Equals(request.stringParameter, StringComparison.InvariantCultureIgnoreCase)
                        select dbUsers).FirstOrDefault();
            }
            if (user == null)
            {
                return false;
            }
            return true;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/updateUser")]
        public async Task<bool> updateUser(UserInfo userDetail)
        {
            string dbPointer = getDbPointer();
            var isUserFound = false;
            var toIncludeSensitiveFields = userDetail.Creation_Source == (int)UserCreationSourceTypes.HRMS;
            if (!CheckIfUserBasicUserDetailsValid(userDetail))
            {
                throw APIResponseErrors.DIS_User_005.CustomException(HttpStatusCode.BadRequest);
            }
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                string userName = getEncodedUserName(userDetail.UserName, db).userName;
                var user = (from dbUsers in db.Users
                            where dbUsers.User_Name.Equals(userName, StringComparison.InvariantCultureIgnoreCase)
                            select dbUsers).FirstOrDefault();
                if (user != null)
                {
                    isUserFound = true;
                    //curate the request as the api consumer may send values for only changed fields
                    if (string.IsNullOrEmpty(userDetail.contexts))
                    {
                        userDetail.contexts = user.User_Contexts;
                    }
                    if (string.IsNullOrEmpty(userDetail.Email))
                    {
                        userDetail.Email = user.Email ?? "";
                    }
                    if (string.IsNullOrEmpty(userDetail.FirstName))
                    {
                        userDetail.FirstName = user.First_Name;
                    }
                    if (string.IsNullOrEmpty(userDetail.LastName))
                    {
                        userDetail.LastName = user.Last_Name;
                    }
                    if (string.IsNullOrEmpty(userDetail.mobileNumber))
                    {
                        userDetail.mobileNumber = user.Mobile_Number ?? "";
                    }
                    //Password need to be set as the user may leave it blank
                    /*if (string.IsNullOrEmpty(userDetail.Password))
                    {
                        userDetail.Password = user.Password;
                    }*/
                    if (!string.IsNullOrEmpty(userDetail.UserImage))
                    {
                        if (AppHelpers.isHttpOrHttpsUrl(userDetail.UserImage))
                        {
                            var base64Str = AppHelpers.getBase64DataForImageUrl(userDetail.UserImage);
                            if (!string.IsNullOrEmpty(base64Str))
                            {
                                userDetail.UserImage = base64Str;
                            }
                        }
                    }
                    else if (!string.IsNullOrEmpty(user.Profile_Pic)) //Need to set the existing value otherwise 
                    {
                        userDetail.UserImage = user.Profile_Pic;
                    }

                    userDetail.UserId = user.User_Id;
                    //Reportees need to be set to null as exisitng manager mappings to remain unaffected
                    userDetail.Reportees = null;
                    //ProductPermissions need to be set to null as exisitng permissions to remain unaffected
                    userDetail.productPermissions = null;
                    bool shouldHash = AppHelpers.shouldHashPassword(db);
                    //Just cloning to compare after updating the user
                    var inputUserDetail = JsonConvert.DeserializeObject<UserInfo>(JsonConvert.SerializeObject(userDetail));
                    var dbUserDetail = new UserInfo
                    {
                        FirstName = user.First_Name,
                        LastName = user.Last_Name,
                        userStatus = user.User_Status,
                        Email = user.Email,
                        mobileNumber = user.Mobile_Number,
                        contexts = user.User_Contexts
                    };
                    if (userDetail.organizationalMetaDataFields.Count > 0)
                    {
                        int numberOfNewUdfsInserted = 0;
                        string jsonInput = JsonConvert.SerializeObject(userDetail.organizationalMetaDataFields);

                        var queries = new SqlQueries
                        {
                            SqlQueryString = "EXEC InsertUserDefinedFieldsFromJsonInput @userId,@inputJson,@toIncludeSensitiveFields",
                            PostgreSqlQueryString = @"DROP TABLE IF EXISTS cursors;
                                              CREATE TEMP TABLE cursors AS
                                                    SELECT * from insert_userdefined_fields_from_json_input(@userId, @inputJson, 'p_refcur', 'p_refcur_2');
                                              FETCH ALL FROM p_refcur;
                                              FETCH ALL FROM p_refcur_2;"
                        };
                        var (updatedMetaDatas, insertedUdfCountData)  = UnityConfig.GetService<IDapperHelper>().QueryMultiple<OrganizationMetaField, int>(queries, new { userId = userDetail.UserId, inputJson = jsonInput, toIncludeSensitiveFields }, dbPointer);
                        userDetail.organizationalMetaDataFields = updatedMetaDatas;
                        dbUserDetail.organizationalMetaDataFields = updatedMetaDatas;

                        numberOfNewUdfsInserted = insertedUdfCountData.FirstOrDefault();

                        // The below configuration can be removed after determining the stabilitiy of the implementation.
                        if (CustomConfigurationProvider.AppSettings("FetchUdfForUserFromCache") != "1" && numberOfNewUdfsInserted > 0)
                        {
                            DBEntityHelper.invalidateUDFSummaryInCache(dbPointer);
                            DBEntityHelper.invalidateGranularUDFSummaryInCache(dbPointer);
                        }
                    }
                    UserChangeVerification userChangeVerification = AppHelpers.compareUserData(userName, dbUserDetail, inputUserDetail, db);
                    if (!userChangeVerification.IsUserInfoChanged && !userChangeVerification.IsUdfChanged)
                    {
                        LogHelper.logInfo("User update request ignored as there is no change", null, dbPointer);
                        return true;
                    }
                    // check if user has reportees
                    if (userDetail.userStatus == (int)UserStatus.INACTIVE)
                    {
                        List<ManagerToUsersMapping> userWithReportees = DBEntityHelper.GetUsersWithReportees(db, new List<int> { user.User_Id });
                        if (userWithReportees.Count != 0)
                            throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "USER_HAS_REPORTEES", "User has reportees!");
                    }
                    var updatedUserInfo = DBEntityHelper.saveUserInfo(userDetail, dbPointer, shouldHash, isPermissionsUpdate:false, toIncludeSensitiveFields: userDetail.Creation_Source == (int)UserCreationSourceTypes.HRMS);
                    //Auditlog for User deactivation/modification
                    var actionDetail = "";
                    if (userDetail.userStatus == (int)UserStatus.INACTIVE)
                    {
                        actionDetail = $"User - {user.First_Name} {(!string.IsNullOrWhiteSpace(user.Last_Name) ? user.Last_Name : "")} deactivated by HRMS Integration";
                    }
                    else
                    {
                        actionDetail = $"User - {user.First_Name} {(!string.IsNullOrWhiteSpace(user.Last_Name) ? user.Last_Name : "")} modified by HRMS Integration";
                    }
                    var auditlogData = new
                    {
                        auditEvent = userDetail.userStatus == (int)UserStatus.INACTIVE ? AuditLogEvents.USERDEACTIVATION.ToString() : AuditLogEvents.USERMODIFICATION.ToString(),
                        auditLogInfo = new
                        {
                            userId = user.User_Id,
                            actionDetail,
                        },
                        performedBy = "HRMS",
                        performedByName = "HRMS Integration",
                        performedOn = DateTime.UtcNow,
                        dbPointer,
                        uniqueIdentifier = null as string
                    };
                    AppHelpers.pushtoAuditLogAsync(auditlogData, dbPointer);
                    var userInfoList = new List<UserInfo> { updatedUserInfo };
                    AccessToken accessToken = new AccessToken
                    {
                        generatedOn = DateTime.UtcNow,
                        referrer = "",
                        expiry = 5,
                        dbPointer = dbPointer,
                        userId = updatedUserInfo.UserId,
                        region = ConfigurationManager.AppSettings["DeploymentRegion"]
                    };
                    accessTokenString = CryptoHelper.Encrypt(accessToken);

                    await DBEntityHelper.triggerMethodsOnUserCreation(new UserCreationSupplementalActions
                    {
                        userInfoList = userInfoList,
                        dbPointer = dbPointer,
                        shouldHash = shouldHash,
                        toTriggerSkillMapping = userDetail.triggerDefaultSkillAssignment,
                        checkDefaultSkillAssignment = userDetail.triggerDefaultSkillAssignment,
                        accessTokenString = accessTokenString
                    }, userChangeVerification.IsUdfChanged);
                }
            }
            if (!isUserFound)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User with Username {userDetail.UserName} does not exists");
            }
            return true;
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/learntron/getManagerTypeDefinitions")]
        public object getManagerTypes()
        {
            string dbPointer = getDbPointer();
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                return (from dbManagerTypes in db.Manager_Type_Definitions
                        select new
                        {
                            managerTypeId = dbManagerTypes.Manager_Type_Id,
                            managerTypeName = dbManagerTypes.Manager_Type_Name
                        }).ToList();
            }
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/learntron/getUserDefinedFields")]
        public object getUDFS()
        {
            string dbPointer = getDbPointer();
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                return (from metadatas in db.Organisation_Meta_Data_Definitions
                        select new
                        {
                            fieldId = metadatas.Field_ID,
                            fieldName = metadatas.Field_Name
                        }).ToList();
            }
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getAuthenticatedUrlForUser")]
        public object getAuthenticatedUrlForUser(SafeHttpStringParameterWrapper request)
        {
            var dbPointer = getDbPointer();
            var userName = request.stringParameter;
            return AppHelpers.GetAuthenticatedUrlForUser(userName,dbPointer);
        }

        [HttpGet, Route("api/learntron/getComprehensiveProgramDetails/{dbPointer}/{passcode}")]
        public object getComprehensiveProgramDetails(string dbPointer, string passcode)
        {
            if (passcode != "LearnTron2015")
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "You need a valid passcode to generate an API Key.");
            }

            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var programs = Db.Programs.ToList();

                var skills = Db.Skills.Include("modules").ToList();
                var result = new ComprehensiveProgramDetails();
                foreach (var program in programs)
                {
                    var programSkillDetails = new List<SkillItemDetails>();
                    var programSkills = skills.Where(s => s.Program_Id == program.Program_Id).ToList();
                    foreach (var skill in programSkills)
                    {
                        var modules = new List<ModuleItemDetails>();
                        foreach (var module in skill.Modules)
                        {
                            modules.Add(new ModuleItemDetails() { moduleId = module.Module_ID, moduleName = module.Module_Name, moduleType = module.Module_Type });
                        }

                        programSkillDetails.Add(new SkillItemDetails() { skillId = skill.Skill_ID, skillName = skill.Skill_Name, modules = modules });
                    }
                    result.programs.Add(new ProgramDetails()
                    {
                        programName = program.Program_Name,
                        programId = program.Program_Id,
                        skills = programSkillDetails
                    });
                }

                result.liveModuleParticipants = Db.Module_Audiences.Where(s => s.Modules.Module_Type == (int)ModuleTypes.LIVE).ToList().Select(s =>
                {
                    return new LiveModuleParticipants()
                    {
                        moduleId = s.Module_ID,
                        isCompleted = s.Is_Complete,
                        userId = s.User_Id,
                        participantDuration = s.Participant_Duration.HasValue ? s.Participant_Duration.Value : 0,
                        participationLog = s.Participation_Log,
                        publishedOn = s.Published_On
                    };
                }).ToList();
                return result;
            }
        }

        [HttpPost, Route("api/module/getWebhookResponse")]
        public async Task<string> getWebhookResponse()
        {
            try
            {
                string str = await Request.Content.ReadAsStringAsync();
                var webhookResponse = JsonConvert.DeserializeObject<WebhookResponse>(str);
                if (webhookResponse != null)
                {
                    //writeLogFile(JsonConvert.SerializeObject(webhookResponse));
                    string token = webhookResponse.form_response.hidden.token;
                    string decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
                    var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
                    int respondedUserId = webhookparams.userId;
                    int surveyModuleId = webhookparams.entityId;
                    string dbpointer = webhookparams.dbPointer;
                    int batchId = webhookparams.shareEntityId;
                    int contextType = webhookparams.contextType;

                    var blobFilePath = saveResponseInBlob(str, dbpointer, surveyModuleId, respondedUserId);

                    DBEntityHelper.generatePayloadAndAddServiceQueue(new SyncTypeFormDataToEvaluationsRequest
                    {
                        contextId = surveyModuleId,
                        contextType = contextType == (int)EvaluationContextTypes.JOURNEY ? (int)EvaluationContextTypes.JOURNEY : (int)EvaluationContextTypes.MODULE,
                        dbPointer = dbpointer,
                        responseFilePath = blobFilePath
                    }, "typeformevaluationsync");

                    using (var Db = new Skilltron_ClientConnection(dbpointer))
                    {

                        if (contextType == (int)EvaluationContextTypes.JOURNEY)
                        {
                            updateJourneySurveyResponsee(Db, webhookResponse);
                        }
                        else
                        {
                            var moduleAudience = (from moduleAudienceRecord in Db.Module_Audiences where moduleAudienceRecord.User_Id == respondedUserId && moduleAudienceRecord.Module_ID == surveyModuleId select new { audience = moduleAudienceRecord, moduleType = moduleAudienceRecord.Modules.Module_Type, skillId = moduleAudienceRecord.Modules.Skill_ID }).FirstOrDefault();

                            ClassroomAudienceMeta audienceMeta = (moduleAudience.audience.Audience_Metadata != null) ? JsonConvert.DeserializeObject<ClassroomAudienceMeta>(moduleAudience.audience.Audience_Metadata) : new ClassroomAudienceMeta();
                            var isSurveySubmissionImportant = false;
                            var subscribers = IOCContainer.getAll<IApplicationEvents>();
                            if (moduleAudience.moduleType == (int)ModuleTypes.CLASSROOM)
                            {
                                if (audienceMeta.batchId == batchId)
                                {
                                    audienceMeta.webhookResponse = "Submitted"; // Changing this since we are not using this response data anymore and when the response is large its causing an issue 
                                }
                                else if (audienceMeta.additionalBatches.Any())
                                {
                                    var currentBatch = audienceMeta.additionalBatches.Where(a => a.batchId == batchId).FirstOrDefault();
                                    if (currentBatch != null)
                                    {
                                        currentBatch.webhookResponse = "Submitted"; // Changing this since we are not using this response data anymore and when the response is large its causing an issue 
                                    }
                                }
                                var isSurveyAvailable = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.IsSurveyEnabled), queries =>
                                {
                                    return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new { moduleId = surveyModuleId }, dbpointer);
                                });

                                isSurveySubmissionImportant = isSurveyAvailable &&  DBEntityHelper.isCompletionOnlyOnSurveySubmission(Db);
                                if (isSurveySubmissionImportant && !moduleAudience.audience.Is_Complete)
                                {
                                    moduleAudience.audience.Is_Complete = true; // Classroom modules should be marked as completed, only after the participant submitted the survey if completionOnlyOnSurveySubmission is true
                                    moduleAudience.audience.Completion_Percentage = 100;
                                    moduleAudience.audience.Completed_On = DateTime.UtcNow;
                                    foreach (var s in subscribers)
                                    {
                                        await s.onClassroomModuleCompleted(new MinimalisticUser
                                        {
                                            UserId = respondedUserId,
                                            dbPointer = dbpointer
                                        }, surveyModuleId);                                        
                                    }
                                }
                                moduleAudience.audience.Audience_Metadata = JsonConvert.SerializeObject(audienceMeta);
                                moduleAudience.audience.Updated_On = DateTime.UtcNow;
                                Db.SaveChanges();
                            }
                            else
                            {
                                _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateWebhookResponseForUser), queries =>
                                {
                                    return _dapperHelper.Execute(queries, new { webhookResponseJson= JsonConvert.SerializeObject(webhookResponse), moduleId= surveyModuleId, userId= respondedUserId }, Db.DbPointer);
                                });
                            }

                            if (moduleAudience.moduleType == (int)ModuleTypes.CLASSROOM)
                            {
                                if (isSurveySubmissionImportant)
                                {
                                    //Update skill analytics of the corrsponding skill
                                    DBEntityHelper.updateSkillAnalyticsForUsers(Db, moduleAudience.skillId, new List<int> { respondedUserId }, 1);
                                }

                                var batchRecord = (from batch in Db.Module_Batches
                                                   where batch.Batch_Id == audienceMeta.batchId
                                                   select new ModuleBatch
                                                   {
                                                       batchId = batch.Batch_Id,
                                                       batchName = batch.Batch_Name,
                                                       batchStartDate = batch.Batch_Start_Date,
                                                       batchEndDate = batch.Batch_End_Date,
                                                       batchStatus = batch.Batch_Status,
                                                       batchMetaData = batch.Batch_MetaData
                                                   }).FirstOrDefault();
                                batchRecord.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batchRecord.batchStartDate);
                                batchRecord.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batchRecord.batchEndDate);
                                var userRecord = (from user in Db.Users
                                                  where user.User_Id == respondedUserId
                                                  select new MinimalisticUser
                                                  {
                                                      UserId = user.User_Id,
                                                      UserName = user.User_Name,
                                                      dbPointer = dbpointer
                                                  }).FirstOrDefault();

                                foreach (var s in subscribers)
                                {
                                    await s.onClassroomSurveySubmitted(userRecord, surveyModuleId, batchRecord.batchId, (DateTime)batchRecord.batchStartDate, (DateTime)batchRecord.batchEndDate, false);
                                }
                            }
                            else if (moduleAudience.moduleType == (int)ModuleTypes.SELFPACED)
                            {
                                var userRecord = (from user in Db.Users
                                                  where user.User_Id == respondedUserId
                                                  select new MinimalisticUser
                                                  {
                                                      UserId = user.User_Id,
                                                      UserName = user.User_Name,
                                                      dbPointer = dbpointer
                                                  }).FirstOrDefault();
                                foreach (var s in subscribers)
                                {
                                    await s.onSelfPacedModuleSurveySubmitted(userRecord, surveyModuleId);
                                }
                            }
                        }
                    }
                    LogHelper.logInfo($"Webhook Response for Module: {surveyModuleId} : By {respondedUserId}", webhookResponse);
                }
                return str;
            }
            catch (Exception e)
            {
                LogHelper.logError($"Error occurred while updating webhook response", e);
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Error occurred while updating webhook response: {e.Message}");
            }
        }


        public void updateJourneySurveyResponsee(Skilltron_ClientConnection Db, WebhookResponse webhookResponse)
        {
            string token = webhookResponse.form_response.hidden.token;
            string decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
            var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
            int respondedUserId = webhookparams.userId;
            int surveyJourneyId = webhookparams.entityId;
            string sql = "Update Journey_Users set Journey_User_Meta = JSON_MODIFY(ISNULL(NULLIF(Journey_User_Meta,''),'{}'),'$.webhookResponse',@webhookResponseJson),Updated_On = GETUTCDATE() where Journey_Id = @journeyId and User_Id = @userId";
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                DynamicParameters queryParameters = new DynamicParameters();
                queryParameters.Add("@webhookResponseJson", "Submitted"); // Changing this since we are not using this response data anymore and when the response is large its causing an issue 
                queryParameters.Add("@journeyId", surveyJourneyId);
                queryParameters.Add("@userId", respondedUserId);
                sqlConnection.Execute(sql, queryParameters);
            }
        }

        [HttpPost, Route("api/journey/deleteIDAPSurveyBuzz")]
        public async Task<string> deleteIDAPSurveyBuzz()
        {
            try
            {
                string str = await Request.Content.ReadAsStringAsync();
                var webhookResponse = JsonConvert.DeserializeObject<WebhookResponse>(str);
                // writeLogFile(JsonConvert.SerializeObject(webhookResponse));
                string token = webhookResponse.form_response.hidden.token;
                string decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
                var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
                int respondedUserId = webhookparams.userId;
                int surveyJourneyId = webhookparams.entityId;
                string dbpointer = webhookparams.dbPointer;
                using (var Db = new Skilltron_ClientConnection(dbpointer))
                {
                    var userJourneyBuzzPosts = (from buzzAudience in Db.BuzzPost_Audience where buzzAudience.User_Id == respondedUserId && !string.IsNullOrEmpty(buzzAudience.BuzzPosts.BuzzPost_MetaData) select new { buzzAudience = buzzAudience, buzzView = buzzAudience.BuzzPosts.BuzzPost_Views, buzzComment = buzzAudience.BuzzPosts.BuzzPost_Comments, buzzPost = buzzAudience.BuzzPosts }).ToList();
                    if (userJourneyBuzzPosts.Count > 0)
                    {
                        foreach (var buzzpost in userJourneyBuzzPosts)
                        {
                            var meta = JsonConvert.DeserializeObject<IDAPMeta>(buzzpost.buzzPost.BuzzPost_MetaData);
                            if (meta.journeyId == surveyJourneyId)
                            {
                                Db.BuzzPost_Comments.RemoveRange(buzzpost.buzzComment);
                                Db.BuzzPost_Views.RemoveRange(buzzpost.buzzView);
                                Db.BuzzPost_Audience.Remove(buzzpost.buzzAudience);
                                Db.BuzzPosts.Remove(buzzpost.buzzPost);
                            }
                        }
                        Db.SaveChanges();
                    }
                }
                LogHelper.logInfo($"Webhook Response for Journey: {surveyJourneyId} : By {respondedUserId}", webhookResponse);
                return str;
            }
            catch (Exception e)
            {
                LogHelper.logError($"Error occurred while updating webhook response", e);
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Error occurred while updating webhook response: {e.Message}");
            }
        }

        [HttpPost, Route("api/module/getFeedbackResponse")]
        public async Task<string> getFeedbackResponse()
        {
            string str = await Request.Content.ReadAsStringAsync();
            var webhookResponse = JsonConvert.DeserializeObject<WebhookResponse>(str);
            string token = webhookResponse.form_response.hidden.token;
            string decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
            webhookResponse.form_response.hidden.token = decryptedToken;
            var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
            int respondedUserId = webhookparams.userId;
            int feedbackId = webhookparams.entityId;
            int shareEntityId = webhookparams.shareEntityId;
            string dbpointer = webhookparams.dbPointer;
            using (var Db = new Skilltron_ClientConnection(dbpointer))
            {
                var feedbackResponseRecord = (from feedbackResponse in Db.Feedback_Responses
                                              where feedbackResponse.Feedback_Id == feedbackId &&
                                              feedbackResponse.User_Id == respondedUserId
                                              select feedbackResponse).FirstOrDefault();
                if (feedbackResponseRecord == null)
                {
                    var feedBackRecord = Db.Feedback_Responses.Create();
                    feedBackRecord.Feedback_Id = feedbackId;
                    feedBackRecord.User_Id = respondedUserId;
                    feedBackRecord.Response_MetaData = JsonConvert.SerializeObject(webhookResponse);
                    feedBackRecord.Updated_On = DateTime.UtcNow;
                    feedBackRecord.Responded_On = DateTime.UtcNow;
                    Db.Feedback_Responses.Add(feedBackRecord);
                    Db.SaveChanges();
                }
            }
            return str;
        }


        [HttpPost, Route("api/module/getProgramFeedbackResponse")]
        public async Task<string> getProgramFeedbackResponse()
        {
            string str = await Request.Content.ReadAsStringAsync();
            var webhookResponse = JsonConvert.DeserializeObject<WebhookResponse>(str);
            string token = webhookResponse.form_response.hidden.token;
            string decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
            webhookResponse.form_response.hidden.token = decryptedToken;
            var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
            int respondedUserId = webhookparams.userId;
            int feedbackId = webhookparams.entityId;
            int shareEntityId = webhookparams.shareEntityId;
            string dbpointer = webhookparams.dbPointer;
            using (var Db = new Skilltron_ClientConnection(dbpointer))
            {
                var feedBackRecord = Db.Feedback_Responses.Create();
                feedBackRecord.Feedback_Id = feedbackId;
                feedBackRecord.User_Id = respondedUserId;
                feedBackRecord.Response_MetaData = JsonConvert.SerializeObject(webhookResponse);
                feedBackRecord.Updated_On = DateTime.UtcNow;
                feedBackRecord.Responded_On = DateTime.UtcNow;
                Db.Feedback_Responses.Add(feedBackRecord);
                Db.SaveChanges();
            }
            return str;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/livemodule/process-live-events")]
        public async Task<bool> ProcessEventsForLiveModule(List<ModuleAudienceDataToUpdate> data)
        {
            string dbpointer = getDbPointer();
            using (var Db = new Skilltron_ClientConnection(dbpointer))
            {
                await DBEntityHelper.ProcessEventsForLiveModule(data, Db, dbpointer);
                return true;
            }
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/mapUsertoSkills")]
        public MapUsertoSkillsResponse mapUsertoSkills(MapUsertoSkills request)
        {
            string dbPointer = getDbPointer();
            var isUSerFound = false;
            if (request.skillIds.Count == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "No Skill ids provided");
            }
            if (request.userContext < 1 || request.userContext > 6)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Invalid User Contexts");
            }
            var isUserRoleValid = false;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                isUserRoleValid = (from dbUserRoles in db.User_Roles
                                   where dbUserRoles.User_Role_Name.Equals(request.userRole,
                                       StringComparison.InvariantCultureIgnoreCase)
                                   select dbUserRoles).Any();
            }
            if (!isUserRoleValid)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No role defined with name {request.userRole}");
            }
            var maptoSkillResponse = new MapUsertoSkillsResponse();
            using (var clientDb = new Skilltron_ClientConnection(dbPointer))
            {
                request.userName = getEncodedUserName(request.userName, clientDb).userName;
                var user = (from dbUser in clientDb.Users
                            where dbUser.User_Name.Equals(request.userName)
                            select dbUser).FirstOrDefault();

                if (user != null)
                {

                    isUSerFound = true;
                    maptoSkillResponse.skillsAlreadyMapped = (from dbskillmapping in clientDb.Skill_Users_Mapping
                                                              where request.skillIds.Contains(dbskillmapping.Skill_ID)
                                                                    && dbskillmapping.User_Id == user.User_Id
                                                              select dbskillmapping.Skill_ID).ToList();
                    foreach (var skillId in request.skillIds)
                    {
                        var dbSkill = clientDb.Skills.Find(skillId);
                        if (dbSkill == null)
                        {
                            maptoSkillResponse.skillNotFound.Add(skillId);
                            continue;
                        }
                        if (maptoSkillResponse.skillsAlreadyMapped.Contains(skillId))
                        {
                            //User Already mapped to this skill
                            continue;
                        }
                        var learnerRequest = new AddLearnerRequest
                        {
                            learnerIds = new List<int>() { user.User_Id },
                            skillId = skillId,
                            userContext = request.userContext > 0 ? request.userContext : (int)UserContexts.LEARNER,
                            userRoleName = request.userRole,
                            competencyLevel = 0
                        };

                        AccessToken accessToken = new AccessToken
                        {
                            generatedOn = DateTime.UtcNow,
                            referrer = HttpContext.Current.Request.Headers["Referer"],
                            expiry = 5,
                            dbPointer = dbPointer,
                            userId = user.User_Id,
                            region = ConfigurationManager.AppSettings["DeploymentRegion"]
                        };
                        accessTokenString = CryptoHelper.Encrypt(accessToken);

                        DBEntityHelper.mapUserstoSkill(learnerRequest, clientDb, dbPointer, false, accessTokenString);
                        maptoSkillResponse.skillIdsMapped.Add(skillId);

                    }
                }
            }
            if (!isUSerFound)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User with name {request.userName} not found");
            }

            return maptoSkillResponse;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/unmapUserfromSkills")]
        public async Task<UnMapUsertoSkillsResponse> unmapUserfromSkills(MapUsertoSkills request)
        {
            string dbPointer = getDbPointer();
            var isUSerFound = false;
            if (request.skillIds.Count == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "No Skill ids provided");
            }
            UnMapUsertoSkillsResponse response = new UnMapUsertoSkillsResponse();
            using (var clientdb = new Skilltron_ClientConnection(dbPointer))
            {
                request.userName = getEncodedUserName(request.userName, clientdb).userName;
                var user = (from dbUsers in clientdb.Users
                            where dbUsers.User_Name.Equals(request.userName, StringComparison.CurrentCultureIgnoreCase)
                            select dbUsers).FirstOrDefault();
                if (user != null)
                {
                    isUSerFound = true;
                    response.skillsUnmapped = (from skillmapping in clientdb.Skill_Users_Mapping
                                               where request.skillIds.Contains(skillmapping.Skill_ID)
                                                     && skillmapping.User_Id == user.User_Id
                                               select skillmapping.Skill_ID).ToList();
                    var currentUser = new MinimalisticUser
                    {
                        Email = user.Email
                    };
                    foreach (var skillId in request.skillIds)
                    {
                        var skill = clientdb.Skills.Find(skillId);
                        if (skill == null)
                        {
                            response.skillsNotFound.Add(skillId);
                            continue;
                        }
                        if (!response.skillsUnmapped.Contains(skillId))
                        {
                            //looks like the user is not mapped to this skill
                            response.skillsnotMapped.Add(skillId);
                            continue;
                        }

                        AccessToken accessToken = new AccessToken
                        {
                            generatedOn = DateTime.UtcNow,
                            referrer = HttpContext.Current.Request.Headers["Referer"],
                            expiry = 5,
                            dbPointer = dbPointer,
                            userId = user.User_Id,
                            region = ConfigurationManager.AppSettings["DeploymentRegion"]
                        };
                        accessTokenString = CryptoHelper.Encrypt(accessToken);

                        await DBEntityHelper.unmapUserFromSkill(skillId, user.User_Id, clientdb, dbPointer, "", currentUser, accessTokenString);

                    }
                }
            }
            if (!isUSerFound)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User with {request.userName} not found");
            }
            return response;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/changeUserDueDateForSkill")]
        public IHttpActionResult changeUserDueDateForSkill(SkillModulesChangeRequest request)
        {
            if (request.skillId == 0)
            {
                return BadRequest("Invalid Skill Id provided");
            }
            else if (String.IsNullOrEmpty(request.userName))
            {
                return BadRequest("Invalid UserName provided");
            }
            else if (request.newDueDate == null)
            {
                return BadRequest("Invalid Due Date provided");
            }

            SkillModulesChangeResponse response = new SkillModulesChangeResponse();
            string dbPointer = getDbPointer();
            var isUSerFound = false;
            using (var clientdb = new Skilltron_ClientConnection(dbPointer))
            {
                request.userName = getEncodedUserName(request.userName, clientdb).userName;
                var user = (from dbUsers in clientdb.Users
                            where dbUsers.User_Name.Equals(request.userName, StringComparison.CurrentCultureIgnoreCase)
                            select dbUsers).FirstOrDefault();
                if (user != null)
                {
                    isUSerFound = true;

                    // Update the user's due date on all SP modules under this Skill
                    var moduleAudiences = (from moduleAudience in clientdb.Module_Audiences
                                           where moduleAudience.Modules.Skill_ID == request.skillId &&
                                               (request.specificModuleIds.Count == 0 || request.specificModuleIds.Contains(moduleAudience.Module_ID)) &&
                                               moduleAudience.User_Id == user.User_Id &&
                                               moduleAudience.Modules.Module_Type == (int)ModuleTypes.SELFPACED
                                           select moduleAudience).ToList();
                    if (moduleAudiences.Count > 0)
                    {
                        response.totalModulesAssignedCount = moduleAudiences.Count;
                        response.completedModulesCount = moduleAudiences.Count(ma => ma.Is_Complete);

                        if (response.totalModulesAssignedCount != response.completedModulesCount)
                        { // there are incomplete modules to update due date
                            var incompleteModules = moduleAudiences.Where(ma => !ma.Is_Complete).ToList();
                            foreach (var audience in incompleteModules)
                            {
                                audience.Completion_Due_Date = (DateTime)request.newDueDate;
                                audience.Updated_On = DateTime.UtcNow;
                                response.updatedModulesCount++;
                            }
                            clientdb.SaveChanges();

                            // Send notifications for each module to this user.
                            AccessToken accessToken = new AccessToken
                            {
                                generatedOn = DateTime.UtcNow,
                                referrer = HttpContext.Current.Request.Headers["Referer"],
                                expiry = 5,
                                dbPointer = dbPointer,
                                userId = user.User_Id,
                                region = ConfigurationManager.AppSettings["DeploymentRegion"]
                            };
                            accessTokenString = CryptoHelper.Encrypt(accessToken);
                            incompleteModules.ForEach(audience =>
                            {
                                DBEntityHelper.sendModuleChangesNotification(clientdb, dbPointer, new ModuleChangeRequest
                                {
                                    moduleId = audience.Module_ID,
                                    userIds = new List<int> { audience.User_Id },
                                    modifiedDueDate = (DateTime)request.newDueDate
                                }, (int)NotificationEventTypes.MODULE_DUEDATE_CHANGE, (int)EmailTemplateTypes.MODULE_DUEDATE_CHANGE, accessTokenString);
                            });
                        }
                    }
                }
            }
            if (!isUSerFound)
            {
                return BadRequest($"User with {request.userName} not found");
            }

            return Ok(response);
        }


        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getUserNotifications")]
        public List<UserNotificationResponse> getUserNotifications(SafeHttpStringParameterWrapper request)
        {
            string dbPointer = getDbPointer();

            string userName = request.stringParameter;
            var response = new List<UserNotificationResponse>();



            using (var clientdb = new Skilltron_ClientConnection(dbPointer))
            {
                userName = getEncodedUserName(userName, clientdb).userName;

                int userId = (from user in clientdb.Users
                              where user.User_Name == userName
                              select user.User_Id
                              ).FirstOrDefault();
                AccessToken accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    referrer = HttpContext.Current.Request.Headers["Referer"],
                    expiry = 5,
                    dbPointer = dbPointer,
                    userId = userId,
                    region = ConfigurationManager.AppSettings["DeploymentRegion"]
                };
                accessTokenString = CryptoHelper.Encrypt(accessToken);

                var notificationResponse = NotificationService.GetNotificationsForUser(dbPointer, accessTokenString, userId, -1, null);
                var notifications = notificationResponse.Notifications;

                string hostName = DBEntityHelper.getHostName(clientdb);

                foreach (var notification in notifications)
                {
                    var expectedUsercontext = notification.expectedUsercontext;
                    var eventType = (NotificationEventTypes)notification.eventType;
                    UserNotificationResponse responseObject = new UserNotificationResponse();
                    responseObject.notificationText = notification.notificationText;
                    responseObject.actionUrl = notification.actionUrl;


                    if (!string.IsNullOrEmpty(responseObject.actionUrl))
                    {
                        UserRefRequest userRef = new UserRefRequest
                        {
                            dbPointer = dbPointer,
                            userId = notification.userId
                        };
                        string actionUrl = string.Empty;

                        var userRefValue = HttpUtility.UrlEncode(userRef.getEncryptedForm());
                        actionUrl =
                            $"{hostName}#!/auth/{userRefValue}/{HttpUtility.UrlEncode(responseObject.actionUrl)}/{expectedUsercontext}";

                        responseObject.actionUrl = actionUrl;
                    }

                    response.Add(responseObject);
                }

            }

            return response;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getAuthenticatedUrlForSkill")]
        public object getAuthenticatedUrlForSkill(SkillUrlRequest request)
        {
            var dbPointer = getDbPointer();

            string userName = request.userName;
            int skillId = request.skillId;

            var result = new { status = false, url = "" };
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                userName = getEncodedUserName(userName, Db).userName;
                var user = (from userRecord in Db.Users
                            where userRecord.User_Name == userName
                            select userRecord).FirstOrDefault();

                if (user == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "User with userName '" + userName + "' does not exist.");
                }

                string hostName = DBEntityHelper.getHostName(Db);

                var authenticatedUrl = hostName;
                var userRef = new UserRefRequest
                {
                    dbPointer = dbPointer,
                    userId = user.User_Id
                };
                var userRefValue = HttpUtility.UrlEncode(userRef.getEncryptedForm());
                string actionUrl = string.Format(NotificationConstants.LEARNER_SKILL_URL, skillId);
                authenticatedUrl = $"{hostName}#!/auth/{userRefValue}/{HttpUtility.UrlEncode(actionUrl)}/{(int)UserContexts.LEARNER}";

                result = new
                {
                    status = true,
                    url = authenticatedUrl
                };
            }

            return result;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getAuthenticatedUrlForPage")]
        public object getAuthenticatedUrlForPage(ApplicationPageReqest request)
        {
            var dbPointer = getDbPointer();
            string userName = request.stringParameter;

            var result = new { status = false, pageUrl = "" };
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                userName = getEncodedUserName(userName, Db).userName;
                var user = (from userRecord in Db.Users
                            where userRecord.User_Name == userName
                            select userRecord).FirstOrDefault();

                if (user == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "User with userName '" + userName + "' does not exist.");
                }

                string hostName = DBEntityHelper.getHostName(Db);

                string actionUrl = "";
                switch (request.pageType)
                {
                    case (int)ApplicationPageTypes.LEARNER_BUZZ_PAGE:
                        actionUrl = ApplicationPageReqest.LEARNER_BUZZ_URL;
                        break;
                    case (int)ApplicationPageTypes.LEARNER_TRAINING_CALENDAR_PAGE:
                        actionUrl = ApplicationPageReqest.TRAINING_CALENDAR_URL;
                        break;
                    case (int)ApplicationPageTypes.LEARNER_LANDING_PAGE:
                    default:
                        actionUrl = ApplicationPageReqest.LEARNER_LANDING_URL;
                        break;
                }

                var authenticatedUrl = "";

                var userRef = new UserRefRequest
                {
                    dbPointer = dbPointer,
                    userId = user.User_Id
                };
                var userRefValue = HttpUtility.UrlEncode(userRef.getEncryptedForm());
                authenticatedUrl = $"{hostName}#!/auth/{userRefValue}/{HttpUtility.UrlEncode(actionUrl)}/{(int)UserContexts.LEARNER}";


                result = new
                {
                    status = true,
                    pageUrl = authenticatedUrl
                };
            }

            return result;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/getLearnerProgressDataMetrics")]
        public Object getLearnerProgressDataMetrics(SafeHttpStringParameterWrapper request)
        {
            var dbPointer = getDbPointer();
            string userName = request.stringParameter;
            if (String.IsNullOrEmpty(userName))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "The userName parameter cannot be empty for this service call.");
            }

            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                userName = getEncodedUserName(userName, Db).userName;
                var user = (from userRecord in Db.Users
                            where userRecord.User_Name == userName
                            select userRecord).FirstOrDefault();

                if (user == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "User with userName '" + userName + "' does not exist.");
                }
                return DBEntityHelper.getHomePageAnalyticsSummaryForLearner(Db, user.User_Id, dbPointer);
            }
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/learntron/getModulesForSkill/{skillId}")]
        public List<LearnerDetailedModuleInfo> getModulesForSkill(int skillId)
        {
            var dbPointer = getDbPointer();
            var modulesList = new List<LearnerDetailedModuleInfo>();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var allSkillModules = (from module in Db.Modules.Include("Module_Tag_Mapping")
                                       where module.Skill_ID == skillId
                                       select new
                                       {
                                           moduleInfo = module,
                                           activities = module.Module_Activities_Mapping.Select(a => new ModuleActivity
                                           {
                                               activityId = a.Activities.Activity_ID,
                                               activityType = a.Activities.Activity_Type_ID,
                                               volume = a.Activities.Activity_Volume ?? 0
                                           })
                                       }).ToList();


                foreach (var module in allSkillModules)
                {
                    var isSelfPacedModule = module.moduleInfo.Module_Type == (int)ModuleTypes.SELFPACED;
                    var activities = new List<ModuleActivity>();
                    if (isSelfPacedModule)
                    {
                        activities.AddRange(module.activities);
                    }

                    var learnerSkillModule = new LearnerDetailedModuleInfo(module.moduleInfo)
                    {
                        metaInformation = module.moduleInfo.Module_Metadata,
                        activities = activities,
                        skillName = module.moduleInfo.Skills.Skill_Name,
                        discoverabilityData = new DiscoverabilitySettings
                        {
                            isSelfEnrollmentAllowed = module.moduleInfo.Allow_Self_Enrollment,
                            competencyLevel = module.moduleInfo.Target_Competency_Level,
                            searchKeyWords = module.moduleInfo.Search_Keywords,
                            moduleTags = module.moduleInfo.Module_Tag_Mapping.Select(tag => new ModuleTag
                            {
                                tagId = tag.Module_Tags.Tag_Id,
                                tagName = tag.Module_Tags.Tag_Name,
                                isPrimary = tag.Module_Tags.Is_Primary
                            }).ToList()
                        }
                    };
                    //if (module.moduleInfo.Module_Type == (int)ModuleTypes.LIVE)
                    //{
                    //    learnerSkillModule.liveClassConfig = liveClassConfig;
                    //}
                    modulesList.Add(learnerSkillModule);
                }

            }

            return modulesList;
        }






        [HttpGet, Route("api/module/saveTypeFormInMeta/{dbPointer}")]
        public bool saveTypeFormInMeta(string dbPointer)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var feedbacks = (from feedback in Db.Feedback_Collection select feedback).ToList();
                foreach (var feedback in feedbacks)
                {
                    var feedbackForm = getTypeForm(feedback.Survey_Id);
                    feedback.Survey_MetaData = feedbackForm;
                }
                Db.SaveChanges();
            }
            return true;
        }
        public string getTypeForm(string surveyId)
        {
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Authorization"] = string.Format("bearer {0}",  CustomConfigurationProvider.AppSettings("TypeFormToken"))
                },
                Encoding = Encoding.UTF8
            };

            string response = webClient.DownloadString($"{CustomConfigurationProvider.AppSettings("TypeFormUrl")}/{surveyId}");
            return response;
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/learntron/getAllUsers")]
        public List<Dictionary<string, string>> getAllUsers()
        {
            string dbPointer = getDbPointer();

            int totalCount;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                var userList = DBEntityHelper.getAllUsers(db, dbPointer, new List<int>(), out totalCount);

                return userList;
            }
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/resetUsersModuleProgress")]
        public bool resetUsersModuleProgress(ModuleChangeRequest moduleChangeRequest)
        {
            string dbPointer = getDbPointer();
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var moduleToReset = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleInfo), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<SkillModuleInfoDto>(queries, new { moduleChangeRequest.moduleId }, dbPointer);
            });
            if (moduleToReset?.moduleType != (int)ModuleTypes.SELFPACED)
            {
                throw AppHelpers.generateHttpException(HttpStatusCode.NotAcceptable, "Module Reset is not allowed for this module");
            }
            if (moduleChangeRequest.userIds == null || moduleChangeRequest.userIds.Count == 0)
            {
                using (var db = new Skilltron_ClientConnection(dbPointer))
                {
                    var userIds = (from moduleAudience in db.Module_Audiences
                                   where moduleAudience.Module_ID == moduleChangeRequest.moduleId
                                   select moduleAudience.User_Id).Distinct().ToList();

                    moduleChangeRequest.userIds = userIds;

                }
            }

            AccessToken accessToken = new AccessToken
            {
                generatedOn = DateTime.UtcNow,
                referrer = HttpContext.Current.Request.Headers["Referer"],
                expiry = 5,
                dbPointer = dbPointer,
                region = ConfigurationManager.AppSettings["DeploymentRegion"]
            };
            accessTokenString = CryptoHelper.Encrypt(accessToken);

            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                var userId = (from module in db.Modules
                              where module.Module_ID == moduleChangeRequest.moduleId
                              select module.Module_Author).FirstOrDefault();
                var currUser = DBEntityHelper.getLoggedInUser(userId, db);
                DBModuleEntityHelper.resetLearnerModuleProgress(dbPointer, moduleChangeRequest.moduleId, moduleChangeRequest.userIds, accessTokenString, currUser);
                DBEntityHelper.sendModuleChangesNotification(db, dbPointer, moduleChangeRequest, (int)NotificationEventTypes.MODULE_PROGRESS_RESET, (int)EmailTemplateTypes.MODULE_PROGRESS_RESET, accessTokenString);
            }

            return true;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/enrollUsertoDisprzOriginals")]
        public DOModuleResponse enrollUsertoDisprzOriginals(DisprzOriginalEnrollRequest request)
        {
            if (request.moduleId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Module Id cannot be zero");
            }
            if (string.IsNullOrEmpty(request.userName))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "User name cannot be empty");
            }
            var dbPointer = getDbPointer();
            bool newUser = false;
            //Client
            Modules module = null;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                module = db.Modules.Find(request.moduleId);
            }

            if (module == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Unable to find module with id {request.moduleId}");
            }
            string url = string.Empty;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                var appSettings = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.IS_PASSWORD_SALTED, db);
                bool isPasswordSalted = appSettings != null && Convert.ToBoolean(appSettings.Setting_Value);
                request.userName = getEncodedUserName(request.userName, db).userName;
                var user = (from dbUsers in db.Users
                            where dbUsers.User_Name.Equals(request.userName)
                            select dbUsers).FirstOrDefault();
                var userInfo = new UserInfo
                {
                    UserName = request.userName,
                    DBPointer = dbPointer,
                    Email = request.email,
                    FirstName = request.firstName,
                    LastName = request.lastName,
                    RoleName = "",
                    Password = "Disprz@Originals",
                    UserImage = "",
                    contexts = "[2]",
                    authType = 3,
                    userProfileUrlInfo = new UserProfileUrlInfo
                    {
                        privateDocumentLinks = new List<ProfileLink>(),
                        profileDocumentLink = new ProfileLink("")
                    },
                    organizationalMetaDataFields = new List<OrganizationMetaField>()
                    {
                        new OrganizationMetaField
                        {
                            fieldId = 4,
                            fieldName = "Company",
                            fieldType = "List",
                            fieldValue = request.company
                        },
                        new OrganizationMetaField
                        {
                            fieldId = 5,
                            fieldName = "Region",
                            fieldType = "List",
                            fieldValue = request.region
                        }
                    }

                };
                if (user != null)
                {
                    userInfo.UserId = user.User_Id;
                }
                if (userInfo.organizationalMetaDataFields.Count > 0)
                {
                    var listTypeFields = userInfo.organizationalMetaDataFields.Where(field => field.isListType()).ToList();
                    var listTypeFieldIds = listTypeFields.Select(field => field.fieldId).ToList();
                    if (listTypeFields != null && listTypeFields.Any())
                    {
                        var existingListItems = (from listItem in db.User_Defined_Fields_List_Master
                                                 where listTypeFieldIds.Contains(listItem.Field_Id)
                                                 select listItem).ToList();

                        DBEntityHelper.updateUserDefinedFields(dbPointer, userInfo, existingListItems);
                    }
                }
                userInfo = DBEntityHelper.saveUserInfo(userInfo, dbPointer, isPasswordSalted);
                AccessToken accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    referrer = HttpContext.Current.Request.Headers["Referer"],
                    expiry = 5,
                    dbPointer = dbPointer,
                    userId = userInfo.UserId,
                    region = ConfigurationManager.AppSettings["DeploymentRegion"]
                };
                accessTokenString = CryptoHelper.Encrypt(accessToken);
                DBEntityHelper.checkAndMapUsersToSkill(db, dbPointer, new List<int>() { userInfo.UserId }, module.Skill_ID, accessTokenString, false);
                var moduleAudience = (from dbModuleAudience in db.Module_Audiences
                                      where dbModuleAudience.User_Id == userInfo.UserId
                                            && dbModuleAudience.Module_ID == module.Module_ID
                                      select dbModuleAudience).FirstOrDefault();
                if (moduleAudience == null)
                {
                    moduleAudience = db.Module_Audiences.Create();
                    moduleAudience.Module_ID = module.Module_ID;
                    moduleAudience.User_Id = userInfo.UserId;
                    moduleAudience.Completion_Due_Date = DateTime.UtcNow.AddDays(1);
                    moduleAudience.Published_On = DateTime.UtcNow;
                    moduleAudience.Is_Complete = false;
                    moduleAudience.Updated_On = DateTime.UtcNow;
                    moduleAudience.Enrollment_Type = (int)ModuleEnrollmentTypes.SELF_ENROLLED;
                    db.Module_Audiences.Add(moduleAudience);
                    db.SaveChanges();
                    IOCContainer
                    .getAll<IUserEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleEnroll(userInfo.UserId, dbPointer, module.Module_ID, (ModuleTypes)module.Module_Type, new
                    {
                        module.Module_ID,
                        accessTokenString,
                        meta = new
                        {
                            moduleType = (int)ModuleTypes.MOOC
                        }
                    }));
                }
                // ReSharper disable once PossibleNullReferenceException
                var hostName = (from dbInfo in db.Organization_Information
                                select dbInfo).FirstOrDefault().Client_Url;
                url = string.Format(NotificationConstants.MODULE_URL, request.moduleId);
                UserRefRequest userRef = new UserRefRequest
                {
                    dbPointer = dbPointer,
                    userId = userInfo.UserId
                };
                var userRefValue = HttpUtility.UrlEncode(userRef.getEncryptedForm());
                url = $"{hostName}#!/auth/{userRefValue}/{HttpUtility.UrlEncode(url)}/{(int)UserContexts.LEARNER}";
            }
            return new DOModuleResponse
            {
                moduleUrl = url
            };
        }
        /// <summary>
        /// API To Update Evaluation Status to the journeys
        /// </summary>
        /// <param name="response"></param>
        /// <returns></returns>
        [AccessTokenInspector]
        [HttpPost, Route("api/myJourney/updateEvaluationStatusToJourney")]
        public async Task<bool> updateEvaluationStatusToJourney(ItemResponse response)
        {
            var user = new MinimalisticUser
            {
                UserId = response.userId,
                dbPointer = getDbPointer()
            };
            await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(user, response.itemId, (int)LearningItemType.EVALUATION);
            return true;
        }
        /// <summary>
        /// API to update the live module completion to journeys.
        /// </summary>
        /// <param name="response"></param>
        /// <returns></returns>
        [AccessTokenInspector]
        [HttpPost, Route("api/myJourney/updateLiveStatusToJourney")]
        public async Task<bool> updateLiveCompletionToJourney(ItemResponse response)
        {
            var user = new MinimalisticUser
            {
                UserId = response.userId,
                dbPointer = getDbPointer()
            };
            await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(user, response.itemId, (int)LearningItemType.MODULE);
            return true;
        }


        [AccessTokenInspector]
        [HttpPost, Route("api/myJourney/assignJourneyUsersToModules")]
        public bool assignJourneyUsersToModules(JourneyPublishRequest request)
        {
            using (var Db1 = new Skilltron_ClientConnection(request.dbPointer))
            {
                var currUser = DBEntityHelper.getLoggedInUser(request.userId, Db1);
                var users = request.userIds;
                if (!users.Any())
                {
                    users = (from journeyUsers in Db1.Journey_Users
                             where journeyUsers.Journey_Id == request.journeyId
                             select journeyUsers.User_Id).ToList();
                }
                var accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    referrer = HttpContext.Current.Request.Headers["Referer"],
                    expiry = 5,
                    dbPointer = request.dbPointer,
                    userId = request.userId,
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    isSystemLogin = true
                };
                accessTokenString = CryptoHelper.Encrypt(accessToken);
                TaskWithContext.Run(() =>
                {
                    using (var Db2 = new Skilltron_ClientConnection(request.dbPointer))
                    {
                        foreach (var learnerId in users)
                        {
                            DBModuleEntityHelper.assignMandatoryLearningToJourneyUsers(Db2, request.journeyId, learnerId, request.dbPointer, currUser, accessTokenString, request.logoIdentifier);
                        }
                    }
                });
            }
            return true;
        }

        #region ExternalRequest Methods
        [HttpGet, Route("api/learntron/getSkillsForLearner/{userId}/{dbPointer}")]
        public List<dynamic> getSkillsForLearner(int userId, string dbPointer)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var skillsForUser = (from skillUsers in Db.Skill_Users_Mapping
                                     join program in Db.Programs on skillUsers.Skills.Program_Id equals program.Program_Id
                                     where skillUsers.User_Id.Equals(userId) &&
                                           skillUsers.User_Context_Id.Equals((int)SkillEngagementTypes.LEARNER)
                                     select skillUsers.Skills).ToList();
                var skillChoices = new List<dynamic>();
                foreach (var skill in skillsForUser)
                {
                    skillChoices.Add(new { label = skill.Skill_Name });
                }
                return skillChoices;
            }
        }

        [HttpGet, Route("api/learntron/getReportees/{userId}/{dbPointer}")]
        public List<User> getReporteesRequests(int userId, string dbPointer)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var myReportees = (from user in Db.User_Managers
                                   where user.Manager_Id == userId
                                   select new User
                                   {
                                       UserName = user.Users1.User_Name,
                                       UserId = user.User_Id,
                                       FirstName = user.Users1.First_Name,
                                       LastName = user.Users1.Last_Name
                                   }).ToList();
                return myReportees;
            }
        }

        [HttpPost, Route("api/learntron/deleteListOfBuzzPosts")]
        public bool deleteListOfBuzzPosts(DeleteBuzzListDTO deleteBuzzListDTO)
        {
            using (var Db = new Skilltron_ClientConnection(deleteBuzzListDTO.dbPointer))
            {
                TaskWithContext.Run(async () =>
                {
                    var Db1 = new Skilltron_ClientConnection(deleteBuzzListDTO.dbPointer);
                    foreach (var buzzpostId in deleteBuzzListDTO.buzzPostIds)
                    {
                        AccessToken accessToken = new AccessToken
                        {
                            generatedOn = DateTime.UtcNow,
                            referrer = HttpContext.Current.Request.Headers["Referer"],
                            expiry = 5,
                            dbPointer = deleteBuzzListDTO.dbPointer,
                            region = ConfigurationManager.AppSettings["DeploymentRegion"]
                        };
                        accessTokenString = CryptoHelper.Encrypt(accessToken);

                        await DBEntityHelper.deleteBuzzPostById(Db1, buzzpostId, deleteBuzzListDTO.dbPointer, accessTokenString);
                        Db1.SaveChanges();
                    }
                });
                return true;
            }
        }

        [HttpGet, Route("api/learntron/enrolltoClassroomModule/{moduleId}/{batchId}/{enrollingUserId}/{enrollingMode}/{dbPointer}")]
        public async Task<dynamic> enrolltoClassroomModule(int moduleId, int batchId, int enrollingUserId, int enrollingMode, string dbPointer)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var skillId = Db.Modules.Find(moduleId).Skill_ID;

                AccessToken accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    referrer = HttpContext.Current.Request.Headers["Referer"],
                    expiry = 5,
                    dbPointer = dbPointer,
                    userId = enrollingUserId,
                    region = ConfigurationManager.AppSettings["DeploymentRegion"],
                    isSystemLogin = true
                };
                accessTokenString = CryptoHelper.Encrypt(accessToken);

                DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, new List<int> { enrollingUserId }, skillId, accessTokenString);
                var result = await DBEntityHelper.enrolltoClassroomModule(Db, moduleId, batchId, enrollingUserId, enrollingMode, null, dbPointer, accessTokenString);

                IOCContainer
                    .getAll<IUserEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleEnroll(enrollingUserId, dbPointer, moduleId, ModuleTypes.CLASSROOM, new
                    {
                        moduleId,
                        accessTokenString,
                        meta = new
                        {
                            moduleType = (int)ModuleTypes.CLASSROOM
                        }
                    }));

                return result;
            }
        }

        #endregion


        #region IDAP Report Methods
        [HttpPost, Route("api/learntron/getUsersJourneyDetail/{dbPointer}")]
        public List<dynamic> getUsersJourneyDetail(string dbPointer, List<int> userIds)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var reponses = new List<dynamic>();
                var toReturn = (from journeyInfo in Db.Learner_Journeys
                                join user in Db.Users on journeyInfo.Created_By equals user.User_Id
                                where userIds.Contains(journeyInfo.Created_By)
                                select new
                                {
                                    journeyId = journeyInfo.Journey_Id,
                                    journeyName = journeyInfo.Journey_Name,
                                    journeyDescription = journeyInfo.Journey_Description,
                                    journeyMonth = (journeyInfo != null) ? journeyInfo.Duration_Days : 0,
                                    journeyMetaData = journeyInfo.Journey_MetaData,
                                    userwithMetaData = new UserWithMetaData
                                    {
                                        FirstName = user.First_Name,
                                        LastName = user.Last_Name,
                                        ProfilePic = user.Profile_Pic,
                                        Email = user.Email,
                                        RoleName = user.Role_Name,
                                        UserId = user.User_Id,
                                        UserName = user.User_Name,
                                        userMetaDataItems = user.User_Meta_Data.ToList()
                                    }
                                }).ToList();
                var journeyIds = toReturn.Select(a => a.journeyId).ToList();

                var journeyModules = (from moduleItem in Db.Journey_Modules
                                      join moduleSequence in Db.Journey_User_Module_Sequencing
                                          on moduleItem.Journey_Module_Key equals moduleSequence.Journey_Module_Key
                                          into moduleCollection
                                      from moduleData in moduleCollection.DefaultIfEmpty()
                                      join program in Db.Programs on moduleItem.Modules.Skills.Program_Id equals program.Program_Id
                                      where journeyIds.Contains(moduleItem.Journey_Id)
                                      select new JourneyModule()
                                      {
                                          moduleId = moduleItem.Module_Id,
                                          journeyId = moduleItem.Journey_Id,
                                          name = moduleItem.Modules.Module_Name,
                                          skillName = moduleItem.Modules.Skills.Skill_Name,
                                          programName = program.Program_Name,
                                          skillId = moduleItem.Modules.Skill_ID,
                                          moduleType = moduleItem.Modules.Module_Type,
                                          journeyModuleKey = moduleItem.Journey_Module_Key,
                                          moduleStartDate = (moduleData != null) ? moduleData.Module_Start_Date : DateTime.UtcNow,
                                          moduleEndDate = (moduleData != null) ? moduleData.Module_End_Date : DateTime.UtcNow,
                                          metaData = moduleData.MetaData != null ? moduleData.MetaData : ""
                                      }).Distinct().ToList();

                var classroomModuleIds = journeyModules.Where(a => a.moduleType == (int)ModuleTypes.CLASSROOM).Select(b => b.moduleId).ToList();
                var classroomBatches = (from batch in Db.Module_Batches where classroomModuleIds.Contains(batch.Module_Id) select batch).ToList();
                foreach (var moduleItem in journeyModules)
                {
                    moduleItem.moduleDueDate = AppHelpers.getDateInUTCFormatForClient(moduleItem.moduleDueDate);
                    if (moduleItem.moduleType == (int)ModuleTypes.CLASSROOM && !string.IsNullOrEmpty(moduleItem.metaData))
                    {
                        var journeyBatch = JsonConvert.DeserializeObject<JourneyModuleMeta>(moduleItem.metaData);
                        if (journeyBatch != null)
                        {
                            var moduleBatch = classroomBatches.Where(a => a.Batch_Id == journeyBatch.batchId).FirstOrDefault();
                            if (moduleBatch != null)
                            {
                                moduleItem.moduleStartDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.Batch_Start_Date) ??
                                                       moduleItem.moduleStartDate;
                                moduleItem.moduleEndDate = AppHelpers.getDateInUTCFormatForClient(moduleBatch.Batch_End_Date) ??
                                                             moduleItem.moduleStartDate;
                            }
                            else
                            {
                                moduleItem.moduleStartDate = AppHelpers.getDateInUTCFormatForClient(moduleItem.moduleStartDate) ??
                                                        moduleItem.moduleStartDate;
                                moduleItem.moduleEndDate = AppHelpers.getDateInUTCFormatForClient(moduleItem.moduleEndDate) ??
                                                             moduleItem.moduleEndDate;
                            }
                        }
                        else
                        {
                            moduleItem.moduleStartDate = AppHelpers.getDateInUTCFormatForClient(moduleItem.moduleStartDate) ??
                                                    moduleItem.moduleStartDate;
                            moduleItem.moduleEndDate = AppHelpers.getDateInUTCFormatForClient(moduleItem.moduleEndDate) ??
                                                         moduleItem.moduleEndDate;
                        }
                    }
                    else
                    {
                        moduleItem.moduleStartDate = AppHelpers.getDateInUTCFormatForClient(moduleItem.moduleStartDate) ??
                                                     moduleItem.moduleStartDate;
                        moduleItem.moduleEndDate = AppHelpers.getDateInUTCFormatForClient(moduleItem.moduleEndDate) ??
                                                     moduleItem.moduleEndDate;
                    }
                }

                var userIdList = toReturn.Select(a => a.userwithMetaData.UserId).ToList();
                var hrManagers = (from manager in Db.User_Managers
                                  where userIdList.Contains(manager.User_Id) && manager.Manager_Type_Id == 2
                                  select new
                                  {
                                      userId = manager.User_Id,
                                      managerName = manager.Users.Display_Name
                                  }).ToList();

                var userList = toReturn.Select(a => a.userwithMetaData).ToList();
                var packagedUserList = DBEntityHelper.packageAsUserList(dbPointer, userList, Db);

                foreach (var journeyRecord in toReturn)
                {
                    var managerName = hrManagers.Where(a => a.userId == journeyRecord.userwithMetaData.UserId).Select(a => a.managerName).FirstOrDefault();
                    var userDetail = new Dictionary<string, string>();
                    foreach (var packagedUser in packagedUserList)
                    {
                        var userValue = packagedUser.Where(a => a.Key == "userId" && a.Value == journeyRecord.userwithMetaData.UserId.ToString()).ToList();
                        if (userValue.Any())
                        {
                            userDetail = packagedUser;
                        }
                    }
                    var modulesDetail = journeyModules.Where(a => a.journeyId == journeyRecord.journeyId).ToList();
                    reponses.Add(new
                    {
                        userId = journeyRecord.userwithMetaData.UserId,
                        managerName = managerName,
                        userDetail = userDetail,
                        modulesDetail = modulesDetail
                    });
                }
                return reponses;
            }
        }


        [HttpPost, Route("api/learntron/getSkillNames/{dbPointer}")]
        public dynamic getSkillNames(string dbPointer, List<int> skillIds)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var skills = (from skill in Db.Skills
                              join program in Db.Programs on skill.Program_Id equals program.Program_Id
                              where skillIds.Contains(skill.Skill_ID)
                              select new
                              {
                                  skillId = skill.Skill_ID,
                                  skillName = skill.Skill_Name,
                                  programName = program.Program_Name
                              }).ToList();
                return skills;
            }
        }

        #endregion


        #region Edcast API
        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/createmodule")]
        public object createModule(SkillModule request)
        {
            if (string.IsNullOrEmpty(request.authorName))
            {
                return Content(HttpStatusCode.BadRequest, new { error = "User name cannot be empty" });
            }
            if (request.skillId == 0)
            {
                return Content(HttpStatusCode.BadRequest, new { error = "Skill id cannot be Zero" });
            }
            if (request.moduleType == 0)
            {
                return Content(HttpStatusCode.BadRequest, new { error = "Module Type cannot be Zero" });
            }
            if (string.IsNullOrEmpty(request.name))
            {
                return Content(HttpStatusCode.BadRequest, new { error = "Module name cannot be empty" });
            }
            string dbPointer = getDbPointer();
            var db = new Skilltron_ClientConnection(dbPointer);
            var user = (from dbUsers in db.Users
                        where dbUsers.User_Name.Equals(request.authorName)
                        select dbUsers).FirstOrDefault();
            if (user == null)
            {
                return Content(HttpStatusCode.BadRequest,
                    new { error = $"No user found with name {request.authorName}" });
            }
            var skillmoduleRequest = new SkillModuleRequest
            {
                author = user.User_Id,
                description = request.description,
                name = request.name,
                skillId = request.skillId,
                moduleImageUrl = request.moduleImageUrl,
                topicName = request.moduleType == (int)ModuleTypes.LIVE ? "Live Modules" : "Classroom Module",
                moduleType = request.moduleType,
                lessonId = 0
            };
            var module = DBEntityHelper.createModule(skillmoduleRequest, db, user.User_Id);
            // ReSharper disable once PossibleNullReferenceException
            var hostName = (from dbInfo in db.Organization_Information
                            select dbInfo).FirstOrDefault().Client_Url;
            UserRefRequest userRef = new UserRefRequest
            {
                dbPointer = dbPointer,
                userId = user.User_Id
            };
            string userRefValue = HttpUtility.UrlEncode(userRef.getEncryptedForm());
            string baseUrl = $"{hostName}#!/auth/{userRefValue}/";
            string moduleUrl = "";
            if (request.moduleType == (int)ModuleTypes.LIVE)
            {
                moduleUrl = $"{string.Format(NotificationConstants.TRAINER_LIVE_MODULE_URL, request.skillId, module)}/2";
            }
            else
            {
                moduleUrl = $"{string.Format(NotificationConstants.INSTRUCTOR_CLASSROOM_URL, request.skillId, module)}/1";
            }
            db.Dispose();

            return new
            {
                moduleId = module,
                moduleUrl = $"{baseUrl}{HttpUtility.UrlEncode(moduleUrl)}/1"
            };

        }
        #endregion


        #region Utility API Methods
        [HttpGet, Route("api/learntron/updateWebhookResponsesForAudience/{moduleId}/{surveyId}/{dbPointer}")]
        public bool updateWebhookResponsesForAudience(int moduleId, string surveyId, string dbPointer)
        {
            string url = string.Format("{0}/{1}/responses?page_size=1000", CustomConfigurationProvider.AppSettings("TypeFormUrl"), surveyId);
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Authorization"] = string.Format("bearer {0}",  CustomConfigurationProvider.AppSettings("TypeFormToken"))
                },
                Encoding = Encoding.UTF8
            };
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var audiences = (from moduleAudience in Db.Module_Audiences
                                 where moduleAudience.Module_ID == moduleId
                                 select moduleAudience).ToList();

                string typeFormDefinition = getTypeForm(surveyId);
                string response = webClient.DownloadString(url);
                var surveyResponses = JsonConvert.DeserializeObject<SurveyResponses>(response);
                var batchResponse = new SurveyResponses();
                List<int> userIds = new List<int>();
                foreach (var surveyResponse in surveyResponses.items)
                {
                    if (surveyResponse.hidden != null)
                    {
                        string token = surveyResponse.hidden.token;
                        if (!string.IsNullOrEmpty(token))
                        {
                            var decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
                            var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
                            surveyResponse.webhookParams = webhookparams;
                            var audience = audiences.Where(a => a.User_Id == webhookparams.userId).FirstOrDefault();
                            if (audience != null)
                            {
                                var webhookResponse = new WebhookResponse
                                {
                                    event_id = surveyResponse.landing_id,
                                    event_type = "form_response",
                                    form_response = new
                                    {
                                        form_id = surveyId,
                                        token = surveyResponse.landing_id,
                                        landed_at = surveyResponse.landed_at,
                                        submitted_at = surveyResponse.submitted_at,
                                        hidden = new
                                        {
                                            token = token
                                        },
                                        definition = JsonConvert.DeserializeObject(typeFormDefinition),
                                        answers = surveyResponse.answers
                                    }
                                };
                                AudienceMetaInfo audienceMeta = (audience.Audience_Metadata != null) ? JsonConvert.DeserializeObject<AudienceMetaInfo>(audience.Audience_Metadata) : new AudienceMetaInfo();
                                audienceMeta.webhookResponse = JsonConvert.SerializeObject(webhookResponse);
                                audience.Audience_Metadata = JsonConvert.SerializeObject(audienceMeta);
                            }
                        }
                    }
                }
                Db.SaveChanges();
            }
            return true;
        }

        [HttpGet, Route("api/learntron/updateInstructorRatings/{dbPointer}")]
        public bool updateInstructorRatings(string dbPointer)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var modules = (from module in Db.Modules where module.Module_Type == (int)ModuleTypes.CLASSROOM && !string.IsNullOrEmpty(module.Module_Metadata) select module).ToList();
                var moduleIds = modules.Select(a => a.Module_ID).ToList();
                var moduleBatchInstructors = (from instructor in Db.Module_Batch_Instructors where moduleIds.Contains(instructor.Module_Id) select instructor).ToList();

                foreach (var module in modules)
                {
                    var moduleMeta = JsonConvert.DeserializeObject<ModuleMetaData>(module.Module_Metadata);
                    var batchInstructorsRatings = new List<BatchInstructorRating>();
                    if (!string.IsNullOrEmpty(moduleMeta.surveyId))
                    {
                        string typeFormDefinition = getTypeForm(moduleMeta.surveyId);
                        var typeformDefinitionObject = JsonConvert.DeserializeObject<dynamic>(typeFormDefinition);
                        var instructorRatingQuestionId = "";
                        if (typeformDefinitionObject.fields != null)
                        {
                            foreach (var typeformField in typeformDefinitionObject.fields)
                            {
                                if (typeformField.title == "The facilitator had a good understanding of the concepts and could resolve all my queries.")
                                {
                                    instructorRatingQuestionId = typeformField.id;
                                }
                            }
                            if (!string.IsNullOrEmpty(instructorRatingQuestionId))
                            {
                                string url = string.Format("{0}/{1}/responses?page_size=1000", CustomConfigurationProvider.AppSettings("TypeFormUrl"), moduleMeta.surveyId);
                                WebClient webClient = new WebClient
                                {
                                    Headers = { ["Authorization"] = string.Format("bearer {0}", CustomConfigurationProvider.AppSettings("TypeFormToken")) },
                                    Encoding = Encoding.UTF8
                                };
                                string responseString = webClient.DownloadString(url);
                                var surveyResponses = JsonConvert.DeserializeObject<SurveyResponses>(responseString);
                                if (surveyResponses.items.Count > 0)
                                {
                                    foreach (var response in surveyResponses.items)
                                    {
                                        if (response.hidden != null)
                                        {
                                            string token = response.hidden.token;
                                            if (!string.IsNullOrEmpty(token))
                                            {
                                                var decryptedToken = CryptoHelper.Decrpt(token.Replace(" ", "+"));
                                                var webhookparams = JsonConvert.DeserializeObject<WebhookParams>(decryptedToken);
                                                foreach (var answer in response.answers)
                                                {
                                                    if (answer.field.id == instructorRatingQuestionId)
                                                    {
                                                        batchInstructorsRatings.Add(new BatchInstructorRating
                                                        {
                                                            batchId = webhookparams.shareEntityId,
                                                            instructorRating = answer.number
                                                        });
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    if (batchInstructorsRatings.Count > 0)
                                    {
                                        var groupedRatings = batchInstructorsRatings.GroupBy(a => a.batchId).ToList();
                                        foreach (var batchRating in groupedRatings)
                                        {
                                            var batchInstructors = moduleBatchInstructors.Where(a => a.Batch_Id == batchRating.Key).ToList();
                                            batchInstructors.ForEach(batchInstructor =>
                                            {
                                                batchInstructor.Instructor_Rating = (decimal)batchRating.Average(a => a.instructorRating);
                                            });
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Db.SaveChanges();
            }
            return true;
        }

        [HttpGet, Route("api/learntron/deleteDeletedUsersResponse/{dbPointer}/{moduleId}")]
        public void deleteDeletedUsersResponse(string dbPointer, int moduleId)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var audiences = (from moduleAudience in Db.Module_Audiences
                                 where moduleAudience.Module_ID == moduleId
                                 select new
                                 {
                                     audience = moduleAudience,
                                     module = moduleAudience.Modules
                                 }).ToList();
                var answerTokenStrings = new List<string>();
                var audienceIds = audiences.Select(a => a.audience.User_Id).ToList();
                var module = audiences[0].module;
                if (!string.IsNullOrEmpty(module.Module_Metadata))
                {
                    var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(module.Module_Metadata);
                    string url = string.Format("{0}/{1}/responses?page_size=1000", CustomConfigurationProvider.AppSettings("TypeFormUrl"), moduleMeta.surveyId);
                    WebClient webClient = new WebClient
                    {
                        Headers = { ["Authorization"] = string.Format("bearer {0}", CustomConfigurationProvider.AppSettings("TypeFormToken")) },
                        Encoding = Encoding.UTF8
                    };
                    string responseString = webClient.DownloadString(url);
                }
            }
        }

        [HttpGet, Route("api/learntron/updateCompletionRecordsandRecomputeProgress/{dbPointer}")]
        public async Task<bool> updateCompletionRecordsandRecomputeProgress(string dbPointer)
        {
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {

                var quizScores = (from quizScoreRecord in Db.QuizScore_View
                                  where quizScoreRecord.Result.ToLower() == "fail"
                                  && quizScoreRecord.UserId == 5
                                  select quizScoreRecord).ToList();
                if (quizScores.Any())
                {
                    var quizActivityIds = quizScores.Select(a => a.ActivityId).ToList();

                    var quizResponses = (from quizParticipantResponse in Db.Quiz_Participants where quizActivityIds.Contains(quizParticipantResponse.Quiz_ID) select quizParticipantResponse).ToList();

                    var quizModuleIds = (from moduleActivityMap in Db.Module_Activities_Mapping
                                         where quizActivityIds.Contains(moduleActivityMap.Activity_ID) && moduleActivityMap.Activities.Activity_Type_ID == (int)(ActivityTypes.QUIZ)
                                         select moduleActivityMap.Module_ID).ToList();

                    if (quizModuleIds.Any())
                    {
                        var modulesWithQuiz = (from module in Db.Modules
                                               where quizModuleIds.Contains(module.Module_ID)
                                               select new ModuleProgressUpdateClass
                                               {
                                                   skillId = module.Skill_ID,
                                                   moduleId = module.Module_ID,
                                                   activities = module.Module_Activities_Mapping.Select(a => a.Activities).ToList(),
                                                   audiences = module.Module_Audiences.ToList()
                                               }).ToList();

                        foreach (var moduleDetail in modulesWithQuiz)
                        {
                            try
                            {
                                var audienceIds = moduleDetail.audiences.Select(a => a.User_Id).ToList();
                                var activityIds = moduleDetail.activities.Select(a => a.Activity_ID).ToList();

                                var learnerActivityAnalytics = (from analytics in Db.Learner_Activity_Analytics
                                                                where
                                                                    audienceIds.Contains(analytics.User_Id) &&
                                                                    activityIds.Contains(analytics.Activity_Id)
                                                                select analytics).ToList();

                                var learnerActivityCompletion = (from completion in Db.Learner_Activity_Completion
                                                                 where
                                                                    audienceIds.Contains(completion.User_Id) &&
                                                                    activityIds.Contains(completion.Activity_Id)
                                                                 select completion).ToList();

                                var isChanged = false;
                                foreach (var audience in moduleDetail.audiences)
                                {
                                    var quizScoreRecords = quizScores.Where(a => a.UserId == audience.User_Id && activityIds.Contains(a.ActivityId)).ToList();
                                    if (quizScoreRecords.Any())
                                    {
                                        foreach (var quizRecord in quizScoreRecords)
                                        {
                                            var completionRecord = learnerActivityCompletion.Where(a => a.Activity_Id == quizRecord.ActivityId && a.User_Id == audience.User_Id).FirstOrDefault();
                                            if (completionRecord == null)
                                            {
                                                isChanged = true;
                                                var analyticsRecords = learnerActivityAnalytics.Where(a => a.Activity_Id == quizRecord.ActivityId && a.User_Id == audience.User_Id).ToList();
                                                var latestCompletionDate = (analyticsRecords.Any()) ? analyticsRecords.Max(a => a.End_Time) : DateTime.UtcNow;
                                                if (analyticsRecords.Any())
                                                {
                                                    addCompletionRecord(Db, quizRecord.ActivityId, audience.User_Id, latestCompletionDate);
                                                }
                                                else
                                                {
                                                    var participantRecord = quizResponses.Where(a => a.Quiz_ID == quizRecord.ActivityId && a.Participant_User_Id == audience.User_Id).FirstOrDefault();
                                                    addAnalyticsRecord(Db, quizRecord.ActivityId, audience.User_Id, participantRecord.Updated_On);
                                                }

                                            }
                                        }
                                    }
                                }
                                Db.SaveChanges(); //Need to call this to ensure new records are updated while recomputing

                                if (isChanged)
                                {
                                    await DBModuleEntityHelper.recomputeModuleAndSkillAnalyticsInThread(dbPointer, moduleDetail.moduleId, moduleDetail.skillId, 0);
                                }
                            }
                            catch (Exception e)
                            {
                                LogHelper.logError($"Error while recomputing progress of {moduleDetail.moduleId}", e, moduleDetail, dbPointer);
                                return false;
                            }
                        }
                    }
                }

                return true;
            }
        }

        [HttpGet, Route("api/learntron/updateCompletionRecordsandRecomputeProgress/{moduleId}/{skillId}/{dbPointer}")]
        public async Task<bool> reComputeSelfpacedModuleProgressAndSkillAnalytics(int moduleId, int skillId, string dbPointer)
        {
            await DBModuleEntityHelper.recomputeModuleAndSkillAnalyticsInThread(dbPointer, moduleId, skillId, 0);
            return true;
        }

        [HttpGet, Route("api/learntron/reComputeSkillAnalytics/{skillId}/{dbPointer}")]
        public bool reComputeSkillAnalytics(int skillId, string dbPointer)
        {
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                DBEntityHelper.updateLearnerSkillAnalyticsForSkill(dbPointer, skillId);
            }
            return true;
        }
        [AccessTokenInspector]
        [HttpPost, Route("api/learntron/updateXAPICompletion")]
        public async Task<IHttpActionResult> updateXAPICompletion(xAPIAnalytics analytics)
        {
            var userIdentifierSplits = analytics.lrsUserName.Split('~');
            if (userIdentifierSplits.Length != 4)
            {
                return BadRequest(JsonConvert.SerializeObject(new { error = "Invalid LRS USer Name" }));
            }

            int activityId = Convert.ToInt32(userIdentifierSplits[3]);
            var accessToken = new AccessToken
            {
                uniqueId = "123123123",
                dbPointer = userIdentifierSplits[2],
                userId = Convert.ToInt32(userIdentifierSplits[1]),
                currLanguage = "en",
                origin = null,
                isK12Segment = false,
                expiry = 60,
                generatedOn = DateTime.UtcNow,
                referrer = "",
                region = ConfigurationManager.AppSettings["DeploymentRegion"]
            };
            using (var db = new Skilltron_ClientConnection(accessToken.dbPointer))
            {
                var moduleDetails = (from dbModuleActivities in db.Module_Activities_Mapping
                                     where dbModuleActivities.Activity_ID == activityId
                                     select new
                                     {
                                         moduleId = dbModuleActivities.Module_ID,
                                         skillId = dbModuleActivities.Modules.Skill_ID
                                     }).FirstOrDefault();
                if (moduleDetails == null)
                {
                    return BadRequest(JsonConvert.SerializeObject(new { error = "xAPI content is not under valid Module" }));
                }

                var user = DBEntityHelper.getLoggedInUser(accessToken.userId, db);
                await DBEntityHelper.markActivityAsComplete(moduleDetails.skillId, moduleDetails.moduleId, activityId, user, db, JsonConvert.SerializeObject(accessToken));
            }
            return Ok();
        }
        #endregion

        #region impartusintegration
        [AccessTokenInspector]
        [HttpGet, Route("api/learntron/getCourses")]
        public IHttpActionResult getCourses()
        {
            var parameters = getCommonResultSetParameters();
            var dbPointer = getDbPointer();
            object details;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                var query = (from dbSkills in db.Skills
                             join programs in db.Programs
                                 on dbSkills.Program_Id equals programs.Program_Id
                             select new
                             {
                                 courseId = dbSkills.Skill_ID,
                                 courseName = programs.Program_Name + " - " + dbSkills.Skill_Name
                             });
                query = query.OrderBy(c => c.courseId);
                query = query.Skip(parameters.offset);
                parameters.limit = parameters.limit > 50 ? 50 : parameters.limit;
                query = query.Take(parameters.limit);
                details = query.ToList();
            }
            return Ok(details);
        }
        [AccessTokenInspector]
        [HttpGet, Route("api/learntron/getCourseUsers")]
        public IHttpActionResult getCourseUsers(int courseId)
        {
            if (courseId <= 0)
            {
                return BadRequest("Course Id not passed");
            }
            var parameters = getCommonResultSetParameters();
            var dbPointer = getDbPointer();
            List<UserBaseClass> details;
            Skills skill = null;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                skill = db.Skills.Find(courseId);
            }
            if (skill == null)
            {
                return BadRequest($"No course with id {courseId}");
            }
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                var query = (from dbMapping in db.Skill_Users_Mapping
                             where dbMapping.Skill_ID == courseId
                             select new UserBaseClass
                             {
                                 UserId = dbMapping.User_Id,
                                 UserName = dbMapping.Users.User_Name,
                                 FirstName = dbMapping.Users.First_Name,
                                 LastName = dbMapping.Users.Last_Name,
                                 Email = dbMapping.Users.Email,
                                 organizationalMetaDataFields = dbMapping.Users.User_Meta_Data.Select(usermeta => new OrganizationMetaField
                                 {
                                     fieldId = usermeta.Field_Id,
                                     fieldName = usermeta.Organisation_Meta_Data_Definitions.Field_Name,
                                     fieldValue = usermeta.Field_Value,
                                     fieldType = usermeta.Organisation_Meta_Data_Definitions.Field_Type
                                 }).ToList()
                             });
                query = query.OrderBy(c => c.UserId);
                query = query.Skip(parameters.offset);
                parameters.limit = parameters.limit > 50 ? 50 : parameters.limit;
                query = query.Take(parameters.limit);
                details = query.ToList();
                List<UserWithMetaData> userMetas = new List<UserWithMetaData>();
                foreach (var user in details)
                {
                    var userwithMeta = new UserWithMetaData
                    {
                        UserId = user.UserId,
                        UserName = user.UserName,
                        FirstName = user.FirstName,
                        LastName = user.LastName,
                        Email = user.Email,
                        userMetaDataItems = new List<User_Meta_Data>()
                    };
                    userMetas.Add(userwithMeta);
                    foreach (var meta in user.organizationalMetaDataFields)
                    {
                        userwithMeta.userMetaDataItems.Add(new User_Meta_Data
                        {
                            Field_Id = meta.fieldId,
                            Field_Value = meta.fieldValue
                        });
                    }
                }
                List<UserUdfForReport> usersList = DBEntityHelper.packageAsUserMetaList(dbPointer, userMetas, db);
                foreach (var user in usersList)
                {
                    var existinguser = details.FirstOrDefault(f => f.UserId == user.userId);
                    if (existinguser != null)
                    {
                        existinguser.organizationalMetaDataFields = user.userDefinedFields;
                    }
                }
                details = details.DistinctBy(d => d.UserId).ToList();
            }
            return Ok(details);
        }
        #endregion


        #region internalMethods

        protected CommonResultSetParameters getCommonResultSetParameters()
        {
            int limit = int.TryParse(Request.GetQueryString("limit"), out limit) ? limit : 50;
            int offset = int.TryParse(Request.GetQueryString("offset"), out offset) ? offset : 0;
            /* var sortBy = Request.GetQueryString("sortBy", "").Split('_').ToList();
             var order = Request.GetQueryString("order", "asc").ToLower();
             var createdBy = Request.GetQueryString("createdBy", "me").ToLower();
             var searchText = Request.GetQueryString("searchText", "").ToLower();*/

            return new CommonResultSetParameters
            {
                limit = limit,
                offset = offset/*,
                order = order,
                createdBy = createdBy,
                sortBy = sortBy,
                searchText = searchText*/

            };
        }

        private int getProminentUserContext(List<SkillCreationRequest> skills)
        {
            if (skills.Count == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "getProminentUserContext attempted on an empty set of skills.");
            }

            var userContextsBySkillCount = skills.GroupBy(s => s.userContext).
                Select(group => new
                {
                    userContext = group.Key,
                    skillCount = group.Count()
                }).OrderByDescending(group => group.skillCount).First();

            return userContextsBySkillCount.userContext;
        }

        private string getDbPointer()
        {
            var apiToken =
                Request.Properties[API_TOKEN].ToString(); // Will be set by successful execution of ApiKeyInspector
            string dbPointer = ApiAccessModerator.getDBPointerFromApiKeyOrToken(apiToken);
            if (!AppHelpers.dbExists(dbPointer))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized,"","");
            }
            return dbPointer;
        }

        private string getRelativeTimeText(DateTime date)
        {
            const int SECOND = 1;
            const int MINUTE = 60 * SECOND;
            const int HOUR = 60 * MINUTE;
            const int DAY = 24 * HOUR;
            const int MONTH = 30 * DAY;

            var ts = new TimeSpan(DateTime.UtcNow.Ticks - date.Ticks);
            double delta = Math.Abs(ts.TotalSeconds);

            if (delta < 1 * MINUTE)
                return ts.Seconds == 1 ? "one second ago" : ts.Seconds + " seconds ago";

            if (delta < 2 * MINUTE)
                return "a minute ago";

            if (delta < 45 * MINUTE)
                return ts.Minutes + " minutes ago";

            if (delta < 90 * MINUTE)
                return "an hour ago";

            if (delta < 24 * HOUR)
                return ts.Hours + " hours ago";

            if (delta < 48 * HOUR)
                return "yesterday";

            if (delta < 30 * DAY)
                return ts.Days + " days ago";

            if (delta < 12 * MONTH)
            {
                int months = Convert.ToInt32(Math.Floor((double)ts.Days / 30));
                return months <= 1 ? "one month ago" : months + " months ago";
            }
            else
            {
                int years = Convert.ToInt32(Math.Floor((double)ts.Days / 365));
                return years <= 1 ? "one year ago" : years + " years ago";
            }
        }

        private string getTypeNameForActivityType(int activityType)
        {
            string activityTypeName = string.Empty;
            switch ((ActivityTypes)activityType)
            {
                case ActivityTypes.DIGITALWHITEBOARD:
                    activityTypeName = NotificationConstants.DOCUMENT;
                    break;
                case ActivityTypes.QUIZ:
                    activityTypeName = NotificationConstants.QUIZ;
                    break;
                case ActivityTypes.VIDEO:
                    activityTypeName = NotificationConstants.VIDEO;
                    break;
                case ActivityTypes.YOUTUBE:
                    activityTypeName = NotificationConstants.YOUTUBEVIDEO;
                    break;
                case ActivityTypes.INTERACTIVE:
                    activityTypeName = NotificationConstants.INTERACTIVE;
                    break;
                case ActivityTypes.WEBLINK:
                    activityTypeName = NotificationConstants.WEBLINK;
                    break;
                case ActivityTypes.ASSIGNMENT:
                    activityTypeName = NotificationConstants.ASSIGNMENT;
                    break;
                case ActivityTypes.FLASHCARD:
                    activityTypeName = NotificationConstants.FLASHCARDS;
                    break;
            }

            return activityTypeName;
        }

        private string buildBulkUserOperationEmail(int successCount, List<dynamic> failedUserDetails, bool isCreation)
        {
            StringBuilder emailBody = new StringBuilder();
            emailBody.Append($@"<html>
                                <head>
                                    <style>
                                        .innertable table,.innertable td,.innertable th {{
                                        border: 1px solid black;
                                        }}
                                    </style>
                                    <title></title>
                                </head>
                                <body>
                                    <table>
                                        <tr>
                                        <td >
                                             {(isCreation ? "Created" : "Updated")} Count :
                                        </td>
                                        <td >
                                            {successCount}
                                        </td>
                                        </tr>
                                        <tr>
                                        <td >
                                            Failed Count :
                                        </td>
                                        <td >
                                            {failedUserDetails.Count}
                                        </td>
                                        </tr>
                                    </table>");
            if (failedUserDetails != null && failedUserDetails.Count > 0)
            {
                emailBody.Append("<p>Failure Details:</p>");
                emailBody.Append("<table>");
                foreach (var failedUserDetail in failedUserDetails)
                {
                    emailBody.Append($@" <tr>
                                <td width='100'>{failedUserDetail.userName}</td>
                                <td width='350'>{failedUserDetail.message}</td>
                            </tr>");
                }
                emailBody.Append($@"</table>");
            }

            emailBody.Append($@"</body>
                                </html>");

            return emailBody.ToString();
        }

        private void addCompletionRecord(Skilltron_ClientConnection Db, int activityId, int userId, DateTime completionDate)
        {
            var activityCompletion = Db.Learner_Activity_Completion.Create();
            activityCompletion.Activity_Id = activityId;
            activityCompletion.User_Id = userId;
            activityCompletion.Is_Complete = true;
            activityCompletion.Completion_Metadata = "";
            activityCompletion.Completed_On = completionDate;
            activityCompletion.Cumulative_Time_Spent = 0;
            activityCompletion.Updated_On = DateTime.UtcNow;
            Db.Learner_Activity_Completion.Add(activityCompletion);
        }

        private void addAnalyticsRecord(Skilltron_ClientConnection Db, int activityId, int userId, DateTime updatedOn)
        {
            var activityAnalytics = Db.Learner_Activity_Analytics.Create();
            activityAnalytics.Activity_Id = activityId;
            activityAnalytics.Start_Time = updatedOn;
            activityAnalytics.End_Time = updatedOn;
            activityAnalytics.User_Id = userId;
            activityAnalytics.Meta_Data = "";
            activityAnalytics.Updated_On = updatedOn;
            activityAnalytics.Is_Accessed_Online = true;
            Db.Learner_Activity_Analytics.Add(activityAnalytics);
            addCompletionRecord(Db, activityId, userId, updatedOn);
        }
        private UserInfo getUserByProperty(string propertyName, string propertyValue)
        {
            string dbPointer = getDbPointer();
            UserInfo user = null;
            bool isUserNameEncoded = false;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                isUserNameEncoded = DBEntityHelper.isUserNameEncoded(db);
                var userQuery = (from dbUser in db.Users select dbUser);
                switch (propertyName)
                {
                    case "email":
                        userQuery = userQuery.Where(dbUser => dbUser.User_Status == (int)UserStatus.ACTIVE && dbUser.Email.Equals(propertyValue, StringComparison.InvariantCultureIgnoreCase));
                        break;
                    case "userName":
                        if (isUserNameEncoded)
                        {
                            propertyName = propertyName.ToLower().Encode();
                        }
                        userQuery = userQuery.Where(dbUser => dbUser.User_Status == (int)UserStatus.ACTIVE && dbUser.User_Name.Equals(propertyValue, StringComparison.InvariantCultureIgnoreCase));
                        break;
                    default:
                        break;
                }
                user = userQuery.Select(dbUser => new UserInfo
                {
                    UserName = dbUser.User_Name,
                    Email = dbUser.Email,
                    FirstName = dbUser.First_Name,
                    LastName = dbUser.Last_Name,
                    organizationalMetaDataFields = dbUser.User_Meta_Data.Select(usermeta => new OrganizationMetaField
                    {
                        fieldId = usermeta.Field_Id,
                        fieldName = usermeta.Organisation_Meta_Data_Definitions.Field_Name,
                        fieldValue = usermeta.Field_Value,
                        fieldType = usermeta.Organisation_Meta_Data_Definitions.Field_Type
                    }).ToList()
                }).FirstOrDefault();

                if (user != null)
                {
                    if (isUserNameEncoded)
                    {
                        user.UserName = user.UserName.Decode();
                    }
                    var listFieldsWithValidValue = user.organizationalMetaDataFields
                        .Where(f => f.isListType() && !String.IsNullOrEmpty(f.fieldValue)).ToList();
                    if (listFieldsWithValidValue.Any())
                    {
                        var listItemsToExtract = listFieldsWithValidValue.Select(listField => Convert.ToInt32(listField.fieldValue)).ToList();
                        if (listItemsToExtract.Any())
                        {
                            var listItems = (from listItem in db.User_Defined_Fields_List_Master
                                             where listItemsToExtract.Contains(listItem.List_Item_Id)
                                             select listItem).ToList();
                            listFieldsWithValidValue.ForEach(listField =>
                            {
                                var intValueOflistField = Convert.ToInt32(listField.fieldValue);
                                listField.fieldValue = listItems.FirstOrDefault(listItem => listItem.List_Item_Id == intValueOflistField).List_Item_Value;
                            });
                        }
                    }
                }
            }

            return user;
        }

        private UserInfo createUserInDB(UserInfo userDetail, string dbPointer, bool shouldHash)
        {
            if (string.IsNullOrEmpty(userDetail.UserName))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "User Name cannot be empty");
            }
            bool isUserAlreadyExists;
            bool toIncludeSensitiveFields = userDetail.Creation_Source == (int)UserCreationSourceTypes.HRMS;
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                string userName = getEncodedUserName(userDetail.UserName, Db).userName;
                isUserAlreadyExists = (from dbUsers in Db.Users
                                       where dbUsers.User_Name.Equals(userName, StringComparison.InvariantCultureIgnoreCase)
                                       select dbUsers).Any();
                if (!isUserAlreadyExists)
                {
                    if (!string.IsNullOrEmpty(userDetail.UserImage))
                    {
                        if (AppHelpers.isHttpOrHttpsUrl(userDetail.UserImage))
                        {
                            var base64Str = AppHelpers.getBase64DataForImageUrl(userDetail.UserImage);
                            if (!string.IsNullOrEmpty(base64Str))
                            {
                                userDetail.UserImage = base64Str;
                            }
                        }
                    }

                    if (userDetail.organizationalMetaDataFields.Count > 0)
                    {
                        int numberOfNewUdfsInserted = 0;
                        string jsonInput = JsonConvert.SerializeObject(userDetail.organizationalMetaDataFields);

                        var queries = new SqlQueries
                        {
                            SqlQueryString = "EXEC InsertUserDefinedFieldsFromJsonInput @userId,@inputJson,@toIncludeSensitiveFields",
                            PostgreSqlQueryString = @"DROP TABLE IF EXISTS temp_user_details;
                                              CREATE TEMP TABLE temp_user_details AS
                                                    SELECT * from insert_userdefined_fields_from_json_input(@userId, @inputJson, 'p_refcur', 'p_refcur_2');
                                              FETCH ALL FROM p_refcur;
                                              FETCH ALL FROM p_refcur_2;"
                        };
                        var (updatedMetaDatas, insertedUdfCountData)= UnityConfig.GetService<IDapperHelper>().QueryMultiple<OrganizationMetaField, int>(queries, new { userId = userDetail.UserId, inputJson = jsonInput, toIncludeSensitiveFields }, dbPointer);
                        userDetail.organizationalMetaDataFields = updatedMetaDatas;
                        numberOfNewUdfsInserted = insertedUdfCountData.FirstOrDefault();


                        // The below configuration can be removed after determining the stabilitiy of the implementation.
                        if (CustomConfigurationProvider.AppSettings("FetchUdfForUserFromCache") != "1" && numberOfNewUdfsInserted > 0)
                        {
                            DBEntityHelper.invalidateUDFSummaryInCache(dbPointer);
                            DBEntityHelper.invalidateGranularUDFSummaryInCache(dbPointer);
                        }
                    }
                    userDetail = DBEntityHelper.saveUserInfo(userDetail, dbPointer, shouldHash, toIncludeSensitiveFields: toIncludeSensitiveFields);
                }
            }
            if (isUserAlreadyExists)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"User with user name {userDetail.UserName} already exists");
            }
            return userDetail;
        }

        private string saveResponseInBlob(string response, string dbPointer, int entityId, int userId)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var contentPaths = ioHelper.getContentFolderPath("typeformresponses", true, dbPointer, true);
            string fileName = $"typeformresponse-{entityId}-{userId}.json";
            var savedFilePath = ioHelper.saveFile($"{contentPaths[0]}/{fileName}", GenerateStreamFromString(response), MimeMapping.GetMimeMapping(fileName), false);
            return ioHelper.getAbsoluteUrl(savedFilePath, false);
        }
        private Stream GenerateStreamFromString(string stringValue)
        {
            MemoryStream stream = new MemoryStream();
            StreamWriter writer = new StreamWriter(stream);
            writer.Write(stringValue);
            writer.Flush();
            stream.Position = 0;
            return stream;
        }
        private dynamic getEncodedUserName(string userName, Skilltron_ClientConnection db)
        {
            bool isUserNameEncoded = DBEntityHelper.isUserNameEncoded(db);
            return new { isUserNameEncoded, userName = isUserNameEncoded ? userName.ToLower().Encode() : userName };
        }

        private bool CheckIfUserBasicUserDetailsValid(UserInfo userDetails)
        {
            if (!string.IsNullOrWhiteSpace(userDetails.FirstName) && !AppHelpers.IsValidName(userDetails.FirstName))
            {
                return false;
            }
            if (!string.IsNullOrWhiteSpace(userDetails.LastName) && !AppHelpers.IsValidName(userDetails.LastName))
            {
                return false;
            }
            return true;
        }

        #endregion
    }


    public class ModuleProgressUpdateClass
    {
        public int moduleId { get; set; }
        public int skillId { get; set; }
        public List<Activities> activities { get; set; }
        public List<Module_Audiences> audiences { get; set; }
    }

}