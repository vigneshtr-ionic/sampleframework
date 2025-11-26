
using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data.SqlClient;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using Azure.Messaging.ServiceBus;
using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Notification;
using WebApiService.AppClasses.Observables;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.MyJourney;
using WebApiService.DTOs.SSO;
using WebApiService.DTOs.WebHook;
using WebApiService.Models;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using EmailTypePreference = DisprzCommonLibrary.Models.EmailTypePreference;
using NativeApps = DisprzCommonLibrary.Models.NativeApps;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using WebAPIService.Models;
using DisprzEventCore.Models;
using DisprzEventCore.Enums;
namespace WebApiService.Controllers
{
    public class WebhookController : ApiController
    {
        private string accessTokenString = "";

        [AccessTokenInspector]
        [HttpGet, Route("api/webhook/mapDefaultSkillsForUser/{userId}")]
        public bool mapDefaultSkillsForUser(int userId)
        {
            string dbPointer = getDbPointer(Request);
            List<UserInfo> userInfos = new List<UserInfo>
            {
                new UserInfo
                {
                    UserId = userId
                }
            };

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

            DBEntityHelper.assignMandatorySkillsToUsers(userInfos, dbPointer, accessTokenString);
            return true;
        }

        [HttpPost, Route("api/webhook/triggersblistener")]
        public async Task<IHttpActionResult> TriggerServiceBusListener([FromBody] WebAPIService.Models.WebhookRequest request)
        {
            if (request == null || string.IsNullOrWhiteSpace(request.Action))
            {
                return BadRequest("Action is required.");
            }

            var eventConfig = AppHelpers.getEventConfig();
            var serviceBusDetails = eventConfig.ServiceBusDetails;
            var connectionString = serviceBusDetails.FirstOrDefault().ConnectionString;
            string topicName = CustomConfigurationProvider.AppSettings("devopAsyncTopicName");

            var client = new ServiceBusClient(connectionString);
            var sender = client.CreateSender(topicName);

            var message = new ServiceBusMessage(JsonConvert.SerializeObject(new WebhookRequest
            {
                Action = request.Action.ToLower()
            }));

            await sender.SendMessageAsync(message);
            return Ok($"{request.Action} message sent to Service Bus successfully.");
        }

        [HttpGet, Route("api/webhook/getclientAuthConfig/{dbPointer}")]
        public dynamic getclientAuthConfig(string dbPointer)
        {
            if (dbPointer.Equals("none", StringComparison.InvariantCultureIgnoreCase))
            {
                dbPointer = "";
            }
            string url = AppHelpers.getExternalConfigUrl(ExternalConfigs.CLIENTAUTHAPIURL, dbPointer);
            return new { url };
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/webhook/getUsersUnderRole/{roleName}")]
        public List<Dictionary<string, string>> getUsersUnderRole(string roleName)
        {
            string dbPointer = getDbPointer(Request);
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                return DBEntityHelper.getUsersUnderRole(Db, dbPointer, roleName);
            }
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/webhook/getAllUserDefinedFields")]
        public List<OrganizationMetaFieldWithValuesSummary> getAllUserDefinedFields()
        {
            string dbPointer = getDbPointer(Request);
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                return DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, false);
            }
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/saveUser")]
        public async Task<UserInfo> saveUser(UserInfo request)
        {
            var userInfo = new UserInfo();
            string dbPointer = getDbPointer(Request);
            request.userStatus = 1;
            bool shouldHash = false;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                shouldHash = AppHelpers.shouldHashPassword(db);
                if (userInfo.organizationalMetaDataFields.Count > 0)
                {
                    string jsonInput = JsonConvert.SerializeObject(userInfo.organizationalMetaDataFields);

                    string sqlQuery = @"InsertUserDefinedFieldsFromJsonInput @userId,@inputJson";

                    SqlParameter userIdParameter = new SqlParameter("@userId", userInfo.UserId);
                    SqlParameter inputJsonParameter = new SqlParameter("@inputJson", jsonInput);

                    object[] parameters = new object[] { userIdParameter, inputJsonParameter };

                    var updatedMetaDatas = db.Database.SqlQuery<OrganizationMetaField>(sqlQuery, parameters).ToList();
                    userInfo.organizationalMetaDataFields = updatedMetaDatas;
                }
                userInfo = DBEntityHelper.saveUserInfo(request, dbPointer, shouldHash);
                userInfo.notifyUser = true;
            }
            var userInfoList = new List<UserInfo> { userInfo };
            await DBEntityHelper.triggerMethodsOnUserCreation(new UserCreationSupplementalActions
            {
                userInfoList = userInfoList,
                dbPointer = dbPointer,
                shouldHash = shouldHash,
                toTriggerSkillMapping = false,
                checkDefaultSkillAssignment = false,
                accessTokenString = accessTokenString
            });
            return userInfo;
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/webhook/getUser/{userId}")]
        public UserInfo getUser(int userId)
        {
            UserInfo userInfo;
            string dbPointer = getDbPointer(Request);
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                userInfo = DBEntityHelper.getUserInfo(userId, new Skilltron_ClientConnection(dbPointer), dbPointer);
            }
            return userInfo;
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/webhook/getCourseDetails")]
        public object getCourseDetails()
        {
            using (var Db = new Skilltron_ClientConnection(getDbPointer(Request)))
            {
                var fromLesson = (from lesson in Db.Lessons
                                  join course in Db.Courses.Include("Programs") on lesson.Course_Id equals course.Course_Id
                                  select new
                                  {
                                      courseId = course.Course_Id,
                                      displayName = course.Course_Name + "  -  " + lesson.Lesson_Name + " (" + course.Programs.Program_Name.ToUpper() + ")",
                                      lessonId = lesson.Lesson_Id
                                  }).ToList();

                var toCourse = (from course in Db.Courses.Include("Programs")
                                select new
                                {
                                    courseId = course.Course_Id,
                                    displayName = course.Course_Name + " (" + course.Programs.Program_Name.ToUpper() + ")"
                                }).ToList();

                return new
                {
                    fromLesson,
                    toCourse
                };
            }
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/checkAndCreateUser")]
        public async Task<UserInfo> checkAndCreateUser(UserInfo userDetail)
        {
            string dbPointer = getDbPointer(Request);
            UserInfo user = null;
            bool shouldHash = false;
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {

                user = (from dbUsers in Db.Users
                        where dbUsers.User_Name.Equals(userDetail.UserName, StringComparison.InvariantCultureIgnoreCase)
                        select new UserInfo
                        {
                            UserId = dbUsers.User_Id,
                            FirstName = dbUsers.First_Name,
                            LastName = dbUsers.Last_Name,
                            Email = dbUsers.Email

                        }).ToList().FirstOrDefault();
                if (user == null)
                {
                    shouldHash = AppHelpers.shouldHashPassword(Db);
                    if (userDetail.organizationalMetaDataFields.Count > 0)
                    {
                        string jsonInput = JsonConvert.SerializeObject(userDetail.organizationalMetaDataFields);

                        string sqlQuery = @"InsertUserDefinedFieldsFromJsonInput @userId,@inputJson";

                        SqlParameter userIdParameter = new SqlParameter("@userId", userDetail.UserId);
                        SqlParameter inputJsonParameter = new SqlParameter("@inputJson", jsonInput);

                        object[] parameters = new object[] { userIdParameter, inputJsonParameter };

                        var updatedMetaDatas = Db.Database.SqlQuery<OrganizationMetaField>(sqlQuery, parameters).ToList();
                        userDetail.organizationalMetaDataFields = updatedMetaDatas;
                    }

                    user = DBEntityHelper.saveUserInfo(userDetail, dbPointer, shouldHash);
                    user.notifyUser = true;
                }
                var userInfoList = new List<UserInfo> { user };
                await DBEntityHelper.triggerMethodsOnUserCreation(new UserCreationSupplementalActions
                {
                    userInfoList = userInfoList,
                    dbPointer = dbPointer,
                    shouldHash = shouldHash,
                    toTriggerSkillMapping = false,
                    checkDefaultSkillAssignment = false,
                    accessTokenString = accessTokenString
                });
            }
            return user;
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/webhook/getParticipantsBySkillRole/{skillId}/{skillRoleName}")]
        public List<Dictionary<string, string>> getParticipantsBySkillRole(int skillId, string skillRoleName)
        {
            string dbPointer = getDbPointer(Request);
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var allLearners = (from skillUser in Db.Skill_Users_Mapping
                                   where skillUser.Skill_User_Role_Name == skillRoleName &&
                                         skillUser.Skill_ID == skillId
                                   select new UserWithMetaData
                                   {
                                       UserId = skillUser.User_Id,
                                       UserName = skillUser.Users.User_Name,
                                       FirstName = skillUser.Users.First_Name,
                                       LastName = skillUser.Users.Last_Name,
                                       Email = skillUser.Users.Email
                                   }).ToList();

                allLearners.ForEach(user => user.userMetaDataItems = new List<User_Meta_Data>());
                List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, allLearners, Db);
                return usersList;
            }

        }


        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/getSkillsForSearchText")]
        public List<SkillInfo> getSkillsForSearchText(SafeHttpStringParameterWrapper searchRequest)
        {
            var searchText = searchRequest.stringParameter;
            string dbPointer = getDbPointer(Request);
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var skills = (from skill in Db.Skills
                              where skill.Skill_Name.Contains(searchText.ToLower().Trim())
                              select new SkillInfo
                              {
                                  skillId = skill.Skill_ID,
                                  name = skill.Skill_Name,
                                  description = skill.Skill_Description,
                                  imageUrl = skill.Skill_Image_URL
                              }).ToList();

                var ioHelper = AppHelpers.getIoHelper();
                foreach (var skill in skills)
                {
                    skill.imageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false);
                }

                return skills;
            }

        }

        [AccessTokenInspector]
        [HttpGet, Route("api/webhook/getAllTrainers/{roleName}")]
        public List<UserInfo> getAllTrainers(string roleName)
        {
            string dbPointer = getDbPointer(Request);
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                var users = (from skillUserMapping in Db.Skill_Users_Mapping
                             where skillUserMapping.Skill_User_Role_Name.ToLower() == roleName.ToLower()
                             select new UserInfo
                             {
                                 UserId = skillUserMapping.Users.User_Id,
                                 UserName = skillUserMapping.Users.User_Name,
                                 FirstName = skillUserMapping.Users.First_Name,
                                 LastName = skillUserMapping.Users.Last_Name,
                                 Email = skillUserMapping.Users.Email
                             }).Distinct().ToList();

                return users;
            }

        }
        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/modules/live/complete")]
        public void CompleteLiveModule(ModuleUser payload)
        {
            string dbPointer = getDbPointer(Request);
            var userEventSubscribers = IOCContainer.getAll<IUserEvents>().ToList();
            TaskWithContext.Run(() =>
            {
                userEventSubscribers.ForEach(async s => await s.onModuleComplete(payload.UserId, dbPointer, payload.ModuleId, ModuleTypes.LIVE, new
                {
                    payload.ModuleId,
                    meta = new
                    {
                        moduleType = ModuleTypes.LIVE,
                        Region = ConfigurationManager.AppSettings["DeploymentRegion"]
                    }
                }));
            });
        }

        #region SelfServiceRelatedFunctions

        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/notifyColleguesaboutUserSignup")]
        public bool notifyColleguesaboutUserSignup(NotifyColleagueRequest notifyRequest)
        {
            string dbPointer = getDbPointer(Request);
            List<string> existingUsers;
            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                existingUsers = (from dbUsers in db.Users
                                 where notifyRequest.colleaguesEmailIds.Contains(dbUsers.User_Name)
                                 select dbUsers.User_Name).ToList();
            }
            var usersDoesntExists = notifyRequest.colleaguesEmailIds.Except(existingUsers);

            //Note : Send mail to existing users seperate and not existing user seperate

            return true;
        }
        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/sendEmailVerificationCode")]
        public dynamic sendEmailVerificationCode(dynamic request)
        {
            string email = request.email;
            string verificationCode = request.verificationCode;
            var applicationSettings = new List<ApplicationSetting>();
            int userId = 0;
            using (var db = new Skilltron_ClientConnection(getDbPointer(Request)))
            {
                var dbUser = (from dbUsers in db.Users
                              where dbUsers.User_Name.Equals(email, StringComparison.InvariantCultureIgnoreCase)
                              select dbUsers).FirstOrDefault();
                if (dbUser != null)
                {
                    var userUDFValuesOnMandatoryFields = (from udf in db.User_Meta_Data
                                                          join field in db.Organisation_Meta_Data_Definitions
                                                             on udf.Field_Id equals field.Field_ID
                                                          where udf.User_Id == dbUser.User_Id &&
                                                              field.Is_Mandatory == true
                                                          select udf.Field_Value).ToList();
                    var allUDFFieldsPresent = userUDFValuesOnMandatoryFields.Count > 0 &&
                            userUDFValuesOnMandatoryFields.All(value => !String.IsNullOrEmpty(value));
                    if (allUDFFieldsPresent)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.Conflict, "", "");
                    }
                    userId = dbUser.User_Id;
                }
                var orgInfo = (from dbOrgInfo in db.Organization_Information
                               select new
                               {
                                   dbOrgInfo.Email_Title,
                                   dbOrgInfo.Email_From_Address
                               }).First();
                EmailTypePreference emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.EMAIL_VERIFICATION, db, dbUser.User_Preferred_Language ?? "en");
                EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);
                var data = new EmailVerificationDTO()
                {
                    firstName = "User",
                    lastName = "",
                    verificationCode = verificationCode
                };
                var recipients = new List<EmailRecipients> { new EmailRecipients() { emailAddress = email } };

                var result = emailHelper.sendEmail(recipients, data, getDbPointer(Request));
                if (result)
                {
                    LogHelper.logInfo($"Email type {emailTypePref.EmailTypeId} send to {email}");
                }
                applicationSettings = DBEntityHelper.getAllApplicationSettings(db);

            }
            return new
            {
                userId = userId,
                applicationSettings = applicationSettings
            };
        }


        #endregion
        #region Private Methods

        private string getDbPointer(HttpRequestMessage request)
        {
            var apiToken = request.Properties[LearntronController.API_TOKEN].ToString();
            var dbPointer = ApiAccessModerator.getDBPointerFromApiKeyOrToken(apiToken);
            return dbPointer;
        }
        private void SendWelcomeEmailToUser(Skilltron_ClientConnection Db, Users dbUser)
        {
            var userToWelcome = new WelcomeUserEmailDTO(CryptoHelper.Decrpt(dbUser.Password))
            {
                UserId = dbUser.User_Id,
                UserName = dbUser.User_Name,
                Email = dbUser.Email,
                FirstName = dbUser.First_Name,
                LastName = dbUser.Last_Name,
                clientName = dbUser.Organization_Identifier
            };
            var emailTypePref = DBEntityHelper.getEmailTypePreference((int)EmailTemplateTypes.NEW_USER_WELCOME_NOTIFICATION, Db);

            var userOrgInfo = (from orgInfo in Db.Organization_Information
                               select orgInfo).First();

            var emailHelper = new EmailHelper(emailTypePref, userOrgInfo.Email_Title, userOrgInfo.Email_From_Address);

            userToWelcome.clientWebUrl = userOrgInfo.Client_Url;
            var nativeAppIds = JsonConvert.DeserializeObject<NativeApps>(userOrgInfo.Native_Apps);
            if (nativeAppIds.AppConfig != null && nativeAppIds.AppConfig.Any())
            {
                nativeAppIds.AppConfig.ForEach(nativeApp =>
                {
                    if (nativeApp.AppType.ToLower() == "android")
                    {
                        userToWelcome.clientAndroidAppUrl = nativeApp.AppStoreUrl;
                    }
                });
            }
            userToWelcome.clientName = userOrgInfo.Organization_Name;

            if (!String.IsNullOrEmpty(userToWelcome.Email))
            {
                emailHelper.sendEmail(new List<EmailRecipients>() { new EmailRecipients{
                        emailAddress = userToWelcome.Email,
                        displayName = $"{userToWelcome.FirstName} {userToWelcome.LastName}"
                    }}, userToWelcome, Db.DbPointer);
            }

        }
        private string getCommenceMessage(double totalMinutes, DateTime scheduleDate)
        {
            string commencementMessage;
            if (totalMinutes <= (12 * 60))
            {
                int hour = (int)(totalMinutes / 60);
                int minites = (int)(totalMinutes % 60);
                if (minites > 55)
                {
                    hour++;
                    minites = 0;
                }
                var timeMessage = "";
                if (hour > 0)
                {
                    timeMessage = hour == 1 ? "one hr" : $"{hour} hrs";
                }
                if (minites > 5)
                {
                    if (timeMessage != "")
                    {
                        timeMessage += " and";
                    }
                    timeMessage += $" {minites} mins";
                }
                commencementMessage = $" is going to start in {timeMessage}";
            }
            else
            {
                commencementMessage =
                    $" is scheduled on {scheduleDate: hh:mm tt, dd MMMM, yyyy}";

            }
            return commencementMessage;
        }


        #endregion

        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/pushModulesToLearner")]
        public async Task<List<int>> pushModulesToLearner(ModulePublishToLearners request)
        {
            return await DBModuleEntityHelper.pushModulesToLearner(request);
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/pushArtifactsToLearner")]
        public async Task<bool> pushArtefactsToLearner(ArtifactsPublishToLearners request)
        {
            return await DBModuleEntityHelper.pushArtifcatsToLearner(request);
        }

        [HttpPost, Route("api/webhook/journey/evaluations/sync")]
        public async Task<bool> syncJourneyEvaluations(JourneySyncRequest journeySyncRequest)
        {
            return await DBEntityHelper.syncJourneyEvaluations(journeySyncRequest);
        }
        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/triggerJourneyCompletion")]
        public async Task<bool> triggerJourneyCompletion(JourneyPublishRequest request)
        {
            await DBEntityHelper.triggerJourneyCompletion(request);
            return true;
        }

        [HttpPost, Route("api/webhook/checkAndAddParticipantToClassroombatch")]
        public bool checkAndAddParticipantToClassroombatch(List<int> userIds)
        {
            var dbPointer = Request.GetQueryString("dbPointer", "");
            int authorUserId = int.TryParse(Request.GetQueryString("authorUserId"), out authorUserId) ? authorUserId : 0;
            int sessionId = int.TryParse(Request.GetQueryString("sessionId"), out sessionId) ? sessionId : 0;
            string referer = HttpContext.Current.Request.Headers["Referer"];
            AccessToken accessToken = new AccessToken
            {
                generatedOn = DateTime.UtcNow,
                referrer = referer,
                expiry = 5,
                dbPointer = dbPointer,
                userId = authorUserId,
                region = ConfigurationManager.AppSettings["DeploymentRegion"]
            };
            accessTokenString = CryptoHelper.Encrypt(accessToken);
            userIds.ForEach(userId =>
            {
                DBModuleEntityHelper.checkAndAddUserToClassroomBatch(userId, sessionId, dbPointer, accessTokenString, string.Empty);
            });
            return true;
        }

        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/publishSelfpacedByJob")]
        public async Task<bool> publishSelfpacedByJob(ModulePublishRequest request)
        {
            var eventConfig = AppHelpers.getEventConfig();
            var dbPointer = Request.GetQueryString("dbPointer", "");
            int trainerUserId = int.TryParse(Request.GetQueryString("trainerUserId"), out trainerUserId) ? trainerUserId : 0;
            try
            {
                var publishLaterRequest = new { request , trainerUserId, dbPointer };

                var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.module.publishlater", null, publishLaterRequest, new MessageContext(
                        dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], null, AgentType.WEB_UI
                    )
                );
                await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
   
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error in Scheduled publish task for module - {request.moduleId}", ex, null, dbPointer);
                throw ex;
            }
            return true;
        }


        private bool assignMoocModuleToUsers(string dbPointer, int skillId, int moduleId, List<int> userIds, string accessTokenString)
        {
            TaskWithContext.Run(() =>
            {
                foreach (var userId in userIds)
                {
                    DBModuleEntityHelper.assignMoocModule(dbPointer, moduleId, userId, (int)ModuleEnrollmentTypes.PUSH_ENROLLMENT, accessTokenString);
                }
            });

            IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onModuleUpdate(dbPointer, moduleId));
            return true;
        }

        #region DisprzOriginals

        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/updateMoocModuleAnalytics")]
        public async Task<HttpResponseMessage> updateMoocModuleAnalytics(MoocAnalytics request)
        {
            var dbPointer = getDbPointer(Request);
            var db = new Skilltron_ClientConnection(dbPointer);
            var user = (from dbUsers in db.Users
                        where dbUsers.User_Name.Equals(request.userName, StringComparison.InvariantCultureIgnoreCase)
                        select dbUsers).FirstOrDefault();
            if (user == null)
            {
                return new HttpResponseMessage(HttpStatusCode.BadRequest);
            }
            var moocCourse = (from dbMoocCourses in db.MOOC_Course_Catalog
                              where dbMoocCourses.Partner_Course_ID.Equals(request.partnerCourseid)
                                    && dbMoocCourses.Partner_ID.Equals(request.partnerId)
                              select dbMoocCourses).FirstOrDefault();
            if (moocCourse == null)
            {
                return new HttpResponseMessage(HttpStatusCode.BadRequest);
            }
            var module = db.Modules.FirstOrDefault(l=> l.Module_Type == 3 
                                                    && l.Module_LessonId == moocCourse.MOOC_Course_ID);
            if (module == null)
            {
                return new HttpResponseMessage(HttpStatusCode.BadRequest);
            }
            bool enrollingForFirstTime = false;
            var moduleAudience = (from dbModuleAudiences in db.Module_Audiences
                                  where dbModuleAudiences.User_Id.Equals(user.User_Id)
                                        && dbModuleAudiences.Module_ID == module.Module_ID
                                  select dbModuleAudiences).FirstOrDefault();

            bool shouldFireEvent = request.completionPercentage == 100;
            var audienceMetaData = db.Module_Audience_MOOC_Metadata
                                   .FirstOrDefault(m => m.Module_Id == module.Module_ID
                                                     && m.User_Id == user.User_Id);
            if (request.attempts > 0 || request.remainingAttempts > 0)
            {
                if (audienceMetaData == null)
                {
                    audienceMetaData = db.Module_Audience_MOOC_Metadata.Create();
                    audienceMetaData.User_Id = user.User_Id;
                    audienceMetaData.Module_Id = module.Module_ID;
                    audienceMetaData.Created_On = DateTime.UtcNow;
                    db.Module_Audience_MOOC_Metadata.Add(audienceMetaData);
                }
                audienceMetaData.Attempts = request.attempts;
                audienceMetaData.RemainingAttempts = request.remainingAttempts;
                audienceMetaData.AssessmentResult = request.assessmentResult;
                audienceMetaData.OverallResult = request.overallResult;
                audienceMetaData.ProctoringResult = request.proctoringResult;
                audienceMetaData.Updated_On = DateTime.UtcNow;
                if (moduleAudience != null)
                {
                    moduleAudience.Completion_Percentage = request.completionPercentage;
                }
            }
            if (moduleAudience == null)
            {
                enrollingForFirstTime = true;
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
                DBEntityHelper.checkAndMapUsersToSkill(db, dbPointer, new List<int>() { user.User_Id }, module.Skill_ID, accessTokenString, false);
                moduleAudience = db.Module_Audiences.Create();
                moduleAudience.Module_ID = module.Module_ID;
                moduleAudience.User_Id = user.User_Id;
                moduleAudience.Audience_Metadata = null; // Setting null, to avoid multiple conditions in sql procedures/views
                if (request.completionPercentage == 100)
                {
                    moduleAudience.Completed_On = request.completedOn;
                }
                if (request.enrolledOn != null)
                {
                    moduleAudience.Completion_Due_Date = request.enrolledOn.Value.AddDays(1);
                    moduleAudience.Published_On = request.enrolledOn.Value;
                    moduleAudience.Started_On = request.enrolledOn.Value;
                }
                else
                {
                    moduleAudience.Completion_Due_Date = DateTime.UtcNow.AddDays(-1);
                    moduleAudience.Published_On = DateTime.UtcNow.AddDays(-2);
                    moduleAudience.Started_On = DateTime.UtcNow;
                }
                moduleAudience.Average_Score = request.score;
                moduleAudience.Completion_Percentage = request.completionPercentage;
                moduleAudience.Cumulative_Time_Spent = request.timeSpent;
                moduleAudience.Enrollment_Type = (int)ModuleEnrollmentTypes.SELF_ENROLLED;
                moduleAudience.Is_Complete = request.completionPercentage == 100;
                moduleAudience.Is_Replay_Accessible = false;
                moduleAudience.Participant_Duration = 0;
                moduleAudience.Participation_Log = "";

                moduleAudience.Updated_On = DateTime.UtcNow;
                moduleAudience.Last_Accessed_On = request.lastAccessedOn is null ? DateTime.UtcNow : request.lastAccessedOn;
                db.Module_Audiences.Add(moduleAudience);
                // Deduct wallet balance if module is priced
                DBEntityHelper.updateUserWalletBalanceInThread(dbPointer, new List<int> { user.User_Id }, moduleAudience.Module_ID);
            }
            else
            {
                if (moduleAudience.Is_Complete == true)
                {
                    //if the completion already marked no need to 
                    shouldFireEvent = false;
                }

                if (request.completionPercentage == 100 && moduleAudience.Completion_Percentage != 100)
                {
                    moduleAudience.Completed_On = request.completedOn;
                }

                if (request.timeSpent > 0)
                {
                    moduleAudience.Cumulative_Time_Spent = request.timeSpent;
                }
                if (moduleAudience.Completion_Percentage != request.completionPercentage && moduleAudience.Completion_Percentage < request.completionPercentage)
                {
                    moduleAudience.Completion_Percentage = request.completionPercentage;
                }

                if (!moduleAudience.Is_Complete)
                {
                    moduleAudience.Is_Complete = request.completionPercentage == 100;
                }

                moduleAudience.Average_Score = request.score;
                moduleAudience.Updated_On = DateTime.UtcNow;
                moduleAudience.Last_Accessed_On = request.lastAccessedOn is null ? DateTime.UtcNow : request.lastAccessedOn;
                moduleAudience.Started_On = moduleAudience.Started_On ?? request.enrolledOn;
            }
            db.SaveChanges();

            if (shouldFireEvent)
            {
                var subscribers = IOCContainer.getAll<IApplicationEvents>();
                foreach (var s in subscribers)
                {
                    await s.onMoocModuleCompleted(new MinimalisticUser
                    {
                        Email = user.Email,
                        FirstName = user.First_Name,
                        LastName = user.Last_Name,
                        UserId = user.User_Id,
                        UserImage = user.Profile_Pic,
                        UserName = user.User_Name,
                        contexts = user.User_Contexts,
                        dbPointer = user.Organization_Identifier,
                    }, module.Module_ID);
                }

                await PublishModuleCompletionEvent(moduleAudience.Module_ID, user.User_Id, dbPointer);

                await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(new MinimalisticUser
                {
                    Email = user.Email,
                    FirstName = user.First_Name,
                    LastName = user.Last_Name,
                    UserId = user.User_Id,
                    UserImage = user.Profile_Pic,
                    UserName = user.User_Name,
                    contexts = user.User_Contexts,
                    dbPointer = user.Organization_Identifier,
                }, moduleAudience.Module_ID);
            }

            if (enrollingForFirstTime) //Should call the event subscribers if this for the first time
            {
                IOCContainer
                    .getAll<IUserEvents>()
                    .ToList()
                    .ForEach(s => s.onModuleEnroll(user.User_Id, dbPointer, moduleAudience.Module_ID, ModuleTypes.MOOC, new
                    {
                        moduleAudience.Module_ID,
                        accessTokenString,
                        meta = new
                        {
                            moduleType = (int)ModuleTypes.MOOC
                        }
                    }));
            }
            db.Dispose();
            return new HttpResponseMessage(HttpStatusCode.OK);
        }
        /// <summary>
        /// Updating mooc module analytics in a batch
        /// </summary>
        /// <param name="moocAnalyticsRequest"></param>
        /// <returns></returns>
        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/updateMoocModuleAnalytics/bulk")]
        public async Task<IHttpActionResult> updateMoocAnalyticsInBulk(MoocAnalyticsRequest moocAnalyticsRequest)
        {
            if (moocAnalyticsRequest == null)
            {
                return BadRequest();
            }
            MoocAnalyticsResponse response = new MoocAnalyticsResponse();
            var dbPointer = getDbPointer(Request);
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var dapperHelper = UnityConfig.GetService<IDapperHelper>();
            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {
                using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                {
                    var userIds = moocAnalyticsRequest.data.Select((req) => req.userId).Distinct().ToList();
                    var partnerCourseIds = moocAnalyticsRequest.data.Select((req) => req.partnerCourseid).Distinct().ToList();

                    var userDetails = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserDetailsFromUserIds), queries =>
                    {
                        return dapperHelper.QueryList<Users>(queries, new { userIds = String.Join(",", userIds) }, dbPointer);
                    });

                    var moduleDetails = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetMOOCModulesDetails), queries =>
                    {
                        return dapperHelper.QueryList<MoocModuleDetails>(queries, new { partnerCourseIds = String.Join(",", partnerCourseIds), partnerId = moocAnalyticsRequest.partnerId, moocModuleType = (int)ModuleTypes.MOOC }, dbPointer);
                    });
                    if (moduleDetails.Count == 0)
                    {
                        return Ok("No items matched to sync records");
                    }

                    var toSyncUserIds = moocAnalyticsRequest.data.Select((req) => req.userId).ToList();
                    var moduleIdsToSync = moduleDetails.Select(x => x.moduleId).Distinct().ToList();
                    // Build valid pairs from request
                    var validPairs = (from r in moocAnalyticsRequest.data
                                      join m in moduleDetails on r.partnerCourseid equals m.partnerCourseId
                                      join u in userDetails on r.userName equals u.User_Name
                                      select new
                                      {
                                          m.moduleId,
                                          u.User_Id,
                                          r.partnerCourseid,
                                          u.User_Name
                                      }).ToHashSet();

                    var module_audience_mooc_metaData = Db.Module_Audience_MOOC_Metadata
                                                        //Added addtional where to avoid large datapull and filter in memory
                                                        .Where(ma => userIds.Contains(ma.User_Id) && moduleIdsToSync.Contains(ma.Module_Id))
                                                        .ToList()
                                                        .Join(validPairs,
                                                              meta => new { meta.Module_Id, meta.User_Id },
                                                              vp => new { Module_Id = vp.moduleId, vp.User_Id },
                                                              (meta, vp) => meta).ToList();

                    var moduleAudienceDetails = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleAudiencesDetailsFromUserIdsAndModuleIds), queries =>
                    {
                        return dapperHelper.QueryList<Module_Audiences>(queries, new { userIds = String.Join(",", toSyncUserIds), moduleIds = String.Join(",", moduleIdsToSync) }, dbPointer);
                    });

                    foreach (var moduleDetail in moduleDetails)
                    {
                        List<MoocBulkUpdate> updateRecords = new List<MoocBulkUpdate>();
                        List<MoocBulkUpdate> insertRecords = new List<MoocBulkUpdate>();
                        var analyticsRequest = moocAnalyticsRequest.data.Where((req) => req.partnerCourseid == moduleDetail.partnerCourseId).ToList();
                        try
                        {
                            analyticsRequest.ForEach((audienceRequest) =>
                            {
                                MoocBulkUpdate updateRecord = new MoocBulkUpdate();
                                var moduleAudienceUser = moduleAudienceDetails.FirstOrDefault((user) => user.User_Id == audienceRequest.userId && user.Module_ID == moduleDetail.moduleId);
                                updateRecord.Is_Complete = audienceRequest.completionPercentage == 100;
                                updateRecord.Updated_On = DateTime.UtcNow;
                                updateRecord.Participation_Log = "";
                                updateRecord.Participant_Duration = 0;
                                updateRecord.Is_Replay_Accessible = false;
                                updateRecord.Module_ID = moduleDetail.moduleId;
                                updateRecord.User_Id = audienceRequest.userId;
                                updateRecord.Audience_Metadata = null; // Setting null, to avoid multiple conditions in sql procedures/views
                                updateRecord.Last_Accessed_On = audienceRequest.lastAccessedOn is null ? DateTime.UtcNow : audienceRequest.lastAccessedOn;
                                if (audienceRequest.completionPercentage == 100)
                                {
                                    updateRecord.shouldFireEvent = true;
                                }
                                if (audienceRequest.attempts > 0 || audienceRequest.remainingAttempts > 0)
                                {
                                    var audienceMetaData = module_audience_mooc_metaData
                                       .FirstOrDefault(m => m.Module_Id == moduleDetail.moduleId
                                                         && m.User_Id == audienceRequest.userId);
                                    if (audienceMetaData == null)
                                    {
                                        audienceMetaData = Db.Module_Audience_MOOC_Metadata.Create();
                                        audienceMetaData.Created_On = DateTime.UtcNow;
                                        audienceMetaData.Module_Id = moduleDetail.moduleId;
                                        audienceMetaData.User_Id = audienceRequest.userId;
                                        Db.Module_Audience_MOOC_Metadata.Add(audienceMetaData);
                                    }
                                    audienceMetaData.Attempts = audienceRequest.attempts;
                                    audienceMetaData.RemainingAttempts = audienceRequest.remainingAttempts;
                                    audienceMetaData.AssessmentResult = audienceRequest.assessmentResult;
                                    audienceMetaData.OverallResult = audienceRequest.overallResult;
                                    audienceMetaData.ProctoringResult = audienceRequest.proctoringResult;
                                    audienceMetaData.Updated_On = DateTime.UtcNow;
                                }
                                if (moduleAudienceUser == null)
                                {
                                    updateRecord.enrollingForFirstTime = true;
                                    if (audienceRequest.enrolledOn != null)
                                    {
                                        updateRecord.Completion_Due_Date = audienceRequest.enrolledOn.Value.AddDays(1);
                                        updateRecord.Published_On = audienceRequest.enrolledOn.Value;
                                        updateRecord.Started_On = audienceRequest.enrolledOn.Value;
                                    }
                                    else
                                    {
                                        updateRecord.Completion_Due_Date = DateTime.UtcNow.AddDays(-1);
                                        updateRecord.Published_On = DateTime.UtcNow.AddDays(-2);
                                        updateRecord.Started_On = DateTime.UtcNow;
                                    }
                                    if (audienceRequest.completionPercentage == 100)
                                    {
                                        updateRecord.Completed_On = audienceRequest.completedOn;
                                    }
                                    updateRecord.Completion_Percentage = audienceRequest.completionPercentage;
                                    updateRecord.Cumulative_Time_Spent = audienceRequest.timeSpent;
                                    updateRecord.Enrollment_Type = (int)ModuleEnrollmentTypes.SELF_ENROLLED;
                                    updateRecord.Average_Score = audienceRequest.score;
                                    insertRecords.Add(updateRecord);
                                }
                                else
                                {
                                    updateRecord.Module_ID = moduleAudienceUser.Module_ID;
                                    updateRecord.User_Id = moduleAudienceUser.User_Id;
                                    updateRecord.Completion_Due_Date = moduleAudienceUser.Completion_Due_Date;
                                    updateRecord.Published_On = moduleAudienceUser.Published_On;
                                    updateRecord.Started_On = moduleAudienceUser.Started_On ?? audienceRequest.enrolledOn;
                                    updateRecord.Enrollment_Type = moduleAudienceUser.Enrollment_Type;
                                    updateRecord.Average_Score = audienceRequest.score;
                                    updateRecord.Completed_On = moduleAudienceUser.Completed_On;
                                    updateRecord.Cumulative_Time_Spent = moduleAudienceUser.Cumulative_Time_Spent;
                                    updateRecord.Completion_Percentage = moduleAudienceUser.Completion_Percentage;

                                    if (audienceRequest.completionPercentage == 100 && moduleAudienceUser.Completion_Percentage != 100)
                                    {
                                        updateRecord.Completed_On = audienceRequest.completedOn;
                                    }

                                    if (audienceRequest.timeSpent > 0)
                                    {
                                        updateRecord.Cumulative_Time_Spent = audienceRequest.timeSpent;
                                    }
                                    if (moduleAudienceUser.Completion_Percentage != audienceRequest.completionPercentage && moduleAudienceUser.Completion_Percentage < audienceRequest.completionPercentage)
                                    {
                                        updateRecord.Completion_Percentage = audienceRequest.completionPercentage;
                                    }

                                    if (moduleAudienceUser.Is_Complete == true)
                                    {
                                        //if the completion already marked no need to fire events
                                        updateRecord.shouldFireEvent = false;
                                    }
                                    updateRecords.Add(updateRecord);
                                }

                            });
                            var enrollingUsers = insertRecords.Where((rec) => rec.enrollingForFirstTime).ToList();
                            if (enrollingUsers.Count > 0)
                            {
                                AccessToken accessToken = new AccessToken
                                {
                                    generatedOn = DateTime.UtcNow,
                                    referrer = HttpContext.Current.Request.Headers["Referer"],
                                    expiry = 5,
                                    dbPointer = dbPointer,
                                    userId = enrollingUsers.First().User_Id,
                                    region = ConfigurationManager.AppSettings["DeploymentRegion"]
                                };
                                accessTokenString = CryptoHelper.Encrypt(accessToken);
                                var enrollingUserIds = enrollingUsers.Select(a => a.User_Id).ToList();
                                DBEntityHelper.checkAndMapUsersToSkill(Db, dbPointer, enrollingUserIds, moduleDetail.skillId, accessTokenString, false);
                            }
                            if (insertRecords.Count > 0)
                            {
                                sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.InsertModuleAudienceDetails), queries =>
                                {
                                    return dapperHelper.Execute(queries, insertRecords, dbPointer);
                                });
                            }
                            else if (updateRecords.Count > 0)
                            {
                                sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateModuleAudienceDetails), queries =>
                                {
                                    return dapperHelper.Execute(queries, updateRecords, dbPointer);
                                });
                            }
                            response.successCount += updateRecords.Count + insertRecords.Count;

                            var fireEvents = updateRecords.Where((a) => a.shouldFireEvent).ToList();
                            fireEvents = fireEvents.Concat(insertRecords.Where((a) => a.shouldFireEvent).ToList()).ToList();
                            foreach (var fireEvent in fireEvents)
                            {
                                var subscribers = IOCContainer.getAll<IApplicationEvents>();
                                var currentUser = userDetails.FirstOrDefault((a) => a.User_Id == fireEvent.User_Id);

                                if (currentUser != null)
                                {
                                    foreach (var s in subscribers)
                                    {
                                        await s.onMoocModuleCompleted(new MinimalisticUser
                                        {
                                            Email = currentUser.Email,
                                            FirstName = currentUser.First_Name,
                                            LastName = currentUser.Last_Name,
                                            UserId = currentUser.User_Id,
                                            UserImage = currentUser.Profile_Pic,
                                            UserName = currentUser.User_Name,
                                            contexts = currentUser.User_Contexts,
                                            dbPointer = currentUser.Organization_Identifier,
                                        }, fireEvent.Module_ID);
                                    }

                                    await PublishModuleCompletionEvent(fireEvent.Module_ID, currentUser.User_Id, dbPointer);

                                    await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(new MinimalisticUser
                                    {
                                        Email = currentUser.Email,
                                        FirstName = currentUser.First_Name,
                                        LastName = currentUser.Last_Name,
                                        UserId = currentUser.User_Id,
                                        UserImage = currentUser.Profile_Pic,
                                        UserName = currentUser.User_Name,
                                        contexts = currentUser.User_Contexts,
                                        dbPointer = currentUser.Organization_Identifier,
                                    }, fireEvent.Module_ID);
                                }
                            }

                            //Should call the event subscribers if this for the first time
                            enrollingUsers.ForEach((enrollingUser) =>
                            {
                                IOCContainer
                                   .getAll<IUserEvents>()
                                   .ToList()
                                   .ForEach(s => s.onModuleEnroll(enrollingUser.User_Id, dbPointer, enrollingUser.Module_ID, ModuleTypes.MOOC, new
                                   {
                                       enrollingUser.Module_ID,
                                       accessTokenString,
                                       meta = new
                                       {
                                           moduleType = (int)ModuleTypes.MOOC
                                       }
                                   }));
                            });
                        }
                        catch (Exception ex)
                        {
                            response.failedCount += analyticsRequest.Count;
                            response.failedObjects = response.failedObjects.Concat(analyticsRequest).ToList();
                        }
                    }

                    Db.SaveChanges();
                }
            }
            return Ok(response);
        }

        [AccessTokenInspector]
        [HttpGet, Route("api/webhook/getUDFForUSer")]
        public List<UserUdfForReport> getUDFForUSer(int userId)
        {
            var dbPointer = getDbPointer(Request);
            var Db = new Skilltron_ClientConnection(dbPointer);
            var allLearners = (from user in Db.Users
                               where user.User_Id.Equals(userId)
                               select new UserWithMetaData
                               {
                                   UserId = user.User_Id,
                                   userMetaDataItems = user.User_Meta_Data.ToList()
                               }).ToList();

            List<UserUdfForReport> usersList = DBEntityHelper.packageAsUserMetaList(dbPointer, allLearners, Db);
            Db.Dispose();
            return usersList;
        }
        #endregion

        [AccessTokenInspector]
        [HttpGet, Route("api/webhook/generateModuleRecommendationForLearner")]
        public void generateModuleRecommendationForLearner()
        {
            var isValidUserId = int.TryParse(Request.GetQueryString("userId"), out int userId);
            var dbPointer = Request.GetQueryString("dbPointer", "");
            if (isValidUserId && !String.IsNullOrWhiteSpace(dbPointer))
            {
                DBModuleEntityHelper.triggerModuleRecommendationGenerationForUser(userId, dbPointer);
            }
        }
        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/abortFileProcessingOperation")]
        public IHttpActionResult abortFileProcessingOperation(FileResponse request)
        {
            using (var Db = new Skilltron_ClientConnection(request.clientIdentifier))
            {
                if (request.isConversionRequired)
                {
                    AppHelpers.getIoHelper().deleteQueue(request.conversionToken);
                }
                FileOperationsContext context = FileOperationsContext.getContext(request.contextId, request.contextType, Db, request.uploadedBy, request.uploadedFor);
                context.clearEarlierActivities(Db, request.attachmentId);
                Db.SaveChanges();
            }
            return Ok();
        }
        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/clearAndInsertActivityDetails")]
        public IHttpActionResult clearAndInsertFileDetails(FileOperationRequest request)
        {

            if (request.contextId == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Context id is not supplied");
            }

            if (request.contextType == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Context type is not supplied");
            }
            var contextType = (ContextTypes)request.contextType;
            var contextId = request.contextId;
            var fileUrl = request.fileUrl;
            var attachmentId = request.attachmentId;
            var extension = request.extension;
            using (var Db = new Skilltron_ClientConnection(request.clientIdentifier))
            {
                FileOperationsContext context = FileOperationsContext.getContext(contextId, contextType, Db, request.userId, request.learnerId);

                if (context == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"Context not found for Id {contextId}");
                }

                context.clearEarlierActivities(Db, attachmentId);
                attachmentId = context.insertOriginalFileDetails(Db, contextId, request.userId, extension, fileUrl, attachmentId, request.learnerId);
                if (request.createDocumentPage)
                {
                    context.createDocumentPage(Db, contextId, fileUrl, JsonConvert.SerializeObject(request.size), attachmentId);
                }
                Db.SaveChanges();
            }

            return Ok(new { attachmentId });
        }
        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/completeUploadConversation")]
        public FileResponse CompleteUploadConversation(FileResponse request)
        {
            using (var clientDb = new Skilltron_ClientConnection(request.clientIdentifier))
            {
                FileOperationsContext context = FileOperationsContext.getContext(request.contextId, request.contextType, clientDb, request.uploadedBy, request.uploadedFor);
                if (context == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "", "");
                }

                var convertedPagesInfo = context.getConvertedPages(clientDb);
                request.convertedPagesInfo = convertedPagesInfo ?? request.convertedPagesInfo;
                if (request.convertedPagesInfo != null)
                {
                    var ioHelper = AppHelpers.getIoHelper();
                    foreach (var page in request.convertedPagesInfo)
                    {
                        page.previewUrl = ioHelper.getSharedAccessUrl(page.previewUrl);
                        page.pageUrl = ioHelper.getSharedAccessUrl(page.pageUrl);
                    }
                }
            }
            return request;

        }
        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/updateAudienceAttendance")]
        public async Task<bool> updateAudienceAttendance(ClassRoomModuleAudienceWebhookRequest moduleAudience)
        {
            try
            {
                var accessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    referrer = HttpContext.Current.Request.Headers["Referer"],
                    expiry = 5,
                    dbPointer = moduleAudience.dbPointer,
                    userId = moduleAudience.userId,
                    region = ConfigurationManager.AppSettings["DeploymentRegion"]
                };
                var accessTokenString = CryptoHelper.Encrypt(accessToken);
                await DBModuleEntityHelper.UpdateClassroomAttendance(moduleAudience, moduleAudience.userId, moduleAudience.dbPointer, accessTokenString);
                if (moduleAudience.syncStatus > 0)
                {
                    DBEntityHelper.UpdateSyncStatus(moduleAudience.sessionId, moduleAudience.syncStatus, moduleAudience.dbPointer);
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Unable to update classroom audience attendance - {moduleAudience.moduleId} - {moduleAudience.batchId} = {moduleAudience.userId}", ex, moduleAudience.dbPointer);
                if (moduleAudience.syncStatus > 0)
                {
                    DBEntityHelper.UpdateSyncStatus(moduleAudience.sessionId, (int)syncStatus.ERROR, moduleAudience.dbPointer);
                }

            }
            return true;
        }
        /// <summary>
        /// Reset journey completion on selfface changes
        /// </summary>
        /// <param name="journeyModuleUsersRequest"></param>
        /// <returns></returns>
        [AccessTokenInspector]
        [HttpPost, Route("api/webhook/updateModuleChangesToJourneyByUsers")]
        public async Task<bool> updateModuleChangesToJourneyByUser(JourneyModuleUsersRequest journeyModuleUsersRequest)
        {

            using (var Db = new Skilltron_ClientConnection(journeyModuleUsersRequest.dbPointer))
            {
                using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
                {
                    try
                    {
                        var moduleAuthor = sqlConnection.Query<int>($"select Module_Author from modules where Module_ID = {journeyModuleUsersRequest.moduleId}").FirstOrDefault();
                        var accessToken = new AccessToken
                        {
                            generatedOn = DateTime.UtcNow,
                            referrer = HttpContext.Current.Request.Headers["Referer"],
                            expiry = 5,
                            dbPointer = journeyModuleUsersRequest.dbPointer,
                            userId = moduleAuthor,
                            region = ConfigurationManager.AppSettings["DeploymentRegion"]
                        };
                        var accessTokenString = CryptoHelper.Encrypt(accessToken);
                        if (journeyModuleUsersRequest.userId > 0)
                        {
                            await DBEntityHelper.updateModuleChangesToJourneyByUsers(journeyModuleUsersRequest.moduleId, journeyModuleUsersRequest.dbPointer, new List<int> { journeyModuleUsersRequest.userId }, canUpdatePoints: true, accessTokenString, canMarkComplete: false);
                        }
                        else
                        {
                            DBEntityHelper.UpdateModuleChangesToJourney(journeyModuleUsersRequest.moduleId, journeyModuleUsersRequest.dbPointer, canUpdatePoints: true, accessTokenString, true);
                        }
                        LogHelper.logDebug("updatedModuleChangesToJourney by webhook", new { journeyModuleUsersRequest.moduleId, journeyModuleUsersRequest.userId }, journeyModuleUsersRequest.dbPointer);

                    }
                    catch (Exception ex)
                    {
                        LogHelper.logError($"Unable to update modulechanget to journey {journeyModuleUsersRequest.moduleId}", ex, journeyModuleUsersRequest, dbPointer: journeyModuleUsersRequest.dbPointer);
                    }
                }
            }

            return true;
        }
        [ApiKeyInspector]
        [HttpGet, Route("api/webhook/module/reset/bulk")]
        public async Task bulkResetUserModule()
        {
            var apiKey = Request.Properties[LearntronController.API_KEY].ToString();
            var dbPointer = ApiAccessModerator.getDBPointerFromApiKeyOrToken(apiKey);
            var blobUrls = new List<string>();
            var region = ConfigurationManager.AppSettings["DeploymentRegion"];
            var referrer = HttpContext.Current.Request.Headers["Referer"];
            var modules = new List<ResetModule>();
            var clientConnectionString = string.Empty;
            var surveyResponsesToReset = new Dictionary<int, List<string>>();
            string evaluationApiUrl = string.Empty;

            using (var db = new Skilltron_ClientConnection(dbPointer))
            {
                clientConnectionString = db.Database.Connection.ConnectionString;
                evaluationApiUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.EVALUATIONSERVICEURL, dbPointer);
            }

            if (string.IsNullOrWhiteSpace(clientConnectionString))
            {
                LogHelper.logError($"AutoReset :: No valid connection string found for {dbPointer} in region {region}", null, dbPointer: dbPointer);
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No valid connection string found for {dbPointer} in region {region}");
            }

            //get all modules for reset
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            modules = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetAllModulesForReset), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<ResetModule>(queries, dbPointer: dbPointer);
            });

            if (modules.Count > 0)
            {
                AccessToken commonAccessToken = new AccessToken
                {
                    generatedOn = DateTime.UtcNow,
                    referrer = HttpContext.Current.Request.Headers["Referer"],
                    expiry = 5,
                    dbPointer = dbPointer,
                    region = ConfigurationManager.AppSettings["DeploymentRegion"]
                };
                string commonAccessTokenString = CryptoHelper.Encrypt(commonAccessToken);
                var modulesEvaluationDetail = DBModuleEntityHelper.getEvaluationAndRunDetails(dbPointer, commonAccessTokenString, evaluationApiUrl, modules.Select(a => a.moduleId).ToList());

                foreach (var module in modules)
                {
                    try
                    {
                        var assignmentIds = new List<int>();
                        var userIds = new List<int>();
                        var surveyResponseTokens = new List<string>();
                        var resetCount = 0;
                        using (var sqlConnection = new SqlConnection(clientConnectionString))
                        {
                            DynamicParameters queryParameters = new DynamicParameters();
                            queryParameters.Add("@moduleId", module.moduleId);
                            userIds = sqlConnection.Query<int>("GetModuleUserIdsForAutoReset @moduleId", queryParameters, commandTimeout: 600).ToList();
                        }
                        if (userIds.Count == 0)
                        {
                            continue;
                        }
                        int moduleAuthor = module.authorUserId;
                        var accessToken = new AccessToken
                        {
                            generatedOn = DateTime.UtcNow,
                            referrer = referrer,
                            expiry = 5,
                            dbPointer = dbPointer,
                            userId = moduleAuthor,
                            region = region
                        };
                        var accessTokenString = CryptoHelper.Encrypt(accessToken);

                        //batch the records in multiples of 1000
                        var chunks = userIds
                                .Select((userId, index) => new { userId, index })
                                .GroupBy(g => g.index / 10000)
                                .Select(g => g.Select(u => u.userId).ToList())
                                .ToList();
                        chunks.ForEach(usersToResetModule =>
                        {
                            var autoResetSucceeded = true;
                            using (var sqlConnection = new SqlConnection(clientConnectionString))
                            {
                                DynamicParameters queryParameters = new DynamicParameters();
                                queryParameters.Add("@userIdsJson", JsonConvert.SerializeObject(usersToResetModule));
                                queryParameters.Add("@moduleId", module.moduleId);
                                queryParameters.Add("@isAutoReset", true);
                                var gridReader = sqlConnection.QueryMultiple("SelfPacedAudienceBulkReset @userIdsJson, @moduleId, @isAutoReset", queryParameters, commandTimeout: 600);
                                var errors = gridReader.Read<string>();
                                if (errors.Any(e => !String.IsNullOrWhiteSpace(e)))
                                {
                                    autoResetSucceeded = false;
                                    LogHelper.logError($"AutoReset :: Error occured while doing bulk reset form module {module.moduleId}", new Exception(errors.Where(e => !String.IsNullOrWhiteSpace(e)).FirstOrDefault()), new
                                    {
                                        action = ScheduleTaskActions.RESET_MODULE,
                                        module.moduleId,
                                        userIds = string.Join(",", usersToResetModule),
                                    }, dbPointer);
                                }
                                else
                                {
                                    resetCount += usersToResetModule.Count;
                                    blobUrls.AddRange(gridReader.Read<string>());
                                    assignmentIds.AddRange(gridReader.Read<int>());
                                    surveyResponseTokens.AddRange(gridReader.Read<string>());
                                }
                            }

                            if (autoResetSucceeded)
                            {
                                //capture all the survey responses that needs to be reset
                                if (!string.IsNullOrWhiteSpace(module.surveyId) && surveyResponseTokens.Count > 0)
                                {
                                    if (!surveyResponsesToReset.ContainsKey(module.moduleId))
                                    {
                                        surveyResponsesToReset.Add(module.moduleId, new List<string>());
                                    }
                                    surveyResponsesToReset[module.moduleId].AddRange(surveyResponseTokens);
                                }

                                var evaluationDetailOfModule = modulesEvaluationDetail.Where(a => a.evaluationEntityId == module.moduleId).FirstOrDefault();
                                if (evaluationDetailOfModule != null)
                                {
                                    DBModuleEntityHelper.removeEvaluationResponses(dbPointer, evaluationApiUrl, accessTokenString, new DeleteEvaluationResponsesRequest
                                    {
                                        evaluationAudiences = usersToResetModule,
                                        evaluationId = evaluationDetailOfModule.evaluationId,
                                        evaluationRunId = evaluationDetailOfModule.evaluationRunId
                                    });
                                }


                                //if the module mapped with e-Signature then we need to reset the learnrs to the e-signature audit.
                                TaskWithContext.Run(async () =>
                                {
                                    //This Task.run will use separate thread to execute the operation
                                    await DBModuleEntityHelper.TriggerActionForESignatureIfModuleIsMapped(CloudEventTypes.E_SIGNATURE_AUDIT_RESET, module.moduleId, usersToResetModule, dbPointer);
                                });


                                TaskWithContext.Run(() =>
                                {
                                    try
                                    {
                                        //send notifications
                                        using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                                        {
                                            var notiyUserChunks = usersToResetModule
                                                    .Select((userId, index) => new { userId, index })
                                                    .GroupBy(g => g.index / 1000)
                                                    .Select(g => g.Select(u => u.userId).ToList())
                                                    .ToList();
                                            notiyUserChunks.ForEach(notifyUserIds =>
                                            {
                                                //send module notification for reset
                                                DBEntityHelper.sendModuleChangesNotification(
                                                    clientDb,
                                                    dbPointer,
                                                    new ModuleChangeRequest { moduleId = module.moduleId, userIds = notifyUserIds },
                                                    (int)NotificationEventTypes.MODULE_PROGRESS_RESET,
                                                    (int)EmailTemplateTypes.MODULE_PROGRESS_RESET,
                                                    accessTokenString
                                                );
                                            });
                                        }
                                    }
                                    catch (Exception ex)
                                    {
                                        LogHelper.logError($"AutoReset :: Error occured while sending module changes notification for {module.moduleId}", ex, new
                                        {
                                            action = ScheduleTaskActions.RESET_MODULE,
                                            module.moduleId,
                                            userIds = string.Join(",", usersToResetModule),
                                        }, dbPointer);
                                    }
                                });
                            }
                        });


                        //remove assignment notifications if any
                        if (assignmentIds.Count > 0 && moduleAuthor > 0 && !string.IsNullOrEmpty(accessTokenString))
                        {
                            TaskWithContext.Run(async () =>
                            {
                                List<Func<Task>> notificationRemoveTasks = new List<Func<Task>>();
                                foreach (var userId in userIds)
                                {
                                    notificationRemoveTasks.Add(new Func<Task>(() => DBEntityHelper.removeAssignmentNotificationForUser(dbPointer, assignmentIds, userId, moduleAuthor, accessTokenString)));

                                }
                                await AppHelpers.ParallelForEachAsync(notificationRemoveTasks, 20, async notificationRemoveTask =>
                                {
                                    await notificationRemoveTask();
                                });

                            });
                        }

                        if (resetCount > 0)
                        {
                            using (var db = new Skilltron_ClientConnection(dbPointer))
                            {
                                if (module.skillId > 0)
                                {
                                    DBEntityHelper.updateLearnerSkillAnalyticsForSkill(dbPointer, module.skillId);
                                }
                                await DBEntityHelper.updateModuleChangesToJourneyByUsers(module.moduleId, dbPointer, userIds, true, accessTokenString);
                            }
                        }

                        LogHelper.logInfo($"AutoReset :: Successfully resetted modules for a total of {resetCount}", new
                        {
                            module.moduleId
                        }, dbPointer: dbPointer);
                    }
                    catch (Exception ex)
                    {
                        LogHelper.logError($"AutoReset :: Error occured while trying to auto reset users of module {module.moduleId} for client {dbPointer}", ex, new
                        {
                            module.moduleId
                        }, dbPointer: dbPointer);
                    }
                }
            }

            if (blobUrls.Count > 0)
            {
                //move blob urls to deleted folder
                TaskWithContext.Run(() =>
                {
                    var ioHelper = AppHelpers.getIoHelper();
                    Parallel.ForEach(blobUrls, new ParallelOptions { MaxDegreeOfParallelism = 20 }, blobUrl =>
                    {
                        ioHelper.moveFilestoDeletedStorage(blobUrl, true);
                    });
                });
            }
        }

        private async Task PublishModuleCompletionEvent(int moduleId, int userId, string dbPointer)
        {
            var userEventSubscribers = IOCContainer.getAll<IUserEvents>().ToList();
            foreach (var userEventSubscriber in userEventSubscribers)
            {
                await userEventSubscriber.onModuleComplete(userId, dbPointer, moduleId, ModuleTypes.MOOC, new
                {
                    moduleId,
                    accessTokenString,
                    meta = new
                    {
                        moduleType = ModuleTypes.MOOC,
                        Region = ConfigurationManager.AppSettings["DeploymentRegion"]
                    }
                });
            }
        }
    }
}
