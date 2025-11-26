using Dapper;
using DeviceDetectorNET;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzCommonLibrary.Models.Enums;
using DisprzEventCore.Enums;
using DisprzEventCore.Models;
using DisprzEventCore.Utils;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using System.Web.Routing;
using WebApiService.App_Start;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Authorization.Admin;
using WebApiService.AppClasses.Authorization.User;
using WebApiService.AppClasses.Constants;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Extensions;
using WebApiService.AppClasses.Helpers;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Admin;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.Leaderboard;
using WebApiService.DTOs.OJT;
using WebApiService.Errors;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using PlatformModuleConfiguration = DisprzCommonLibrary.Models.PlatformModuleConfiguration;
using PostgreSQLConfiguration = DisprzCommonLibrary.Models.PostgreSQLConfiguration;

namespace WebApiService.Controllers.Common
{
    [SkilltronAuthFilter]
    public class AdminController : AppApiController
    {
        readonly IDapperHelper _dapperHelper;
        readonly ISqlFileHelper _sqlFileHelper;
        readonly IApiEnvironmentHelper _apiEnvironmentHelper;
        public AdminController(IDapperHelper dapperHelper, ISqlFileHelper sqlFileHelper, IApiEnvironmentHelper apiEnvironmentHelper)
        {
            _dapperHelper = dapperHelper;
            _sqlFileHelper = sqlFileHelper;
            _apiEnvironmentHelper = apiEnvironmentHelper;
        }
        [DoesUserHasAdminContext]
        [HttpGet, Route("api/admin/product-permissions")]
        public List<UserContextPermissions> getConfigurationDataForUserAdministration()
        {
            List<UserContextPermissions> permissions = new List<UserContextPermissions>();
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
                    permissions.Find(r => r.contextName == roleandPermission.User_Context_Name);
                if (detail == null)
                {
                    detail = new UserContextPermissions
                    {
                        contextTypeId = roleandPermission.User_Context_Id,
                        contextName = roleandPermission.User_Context_Name,
                        permissions = new List<UserPermission>()
                    };
                    permissions.Add(detail);
                }
                detail.permissions.Add(new UserPermission
                {
                    permissionId = roleandPermission.permissionId,
                    permissionName = roleandPermission.permissionName
                });
            }

            return permissions;
        }

        [HttpGet, Route("api/Admin/getUserConfig")]
        public UserConfig getUserConfig()
        {

            UserConfig config = new UserConfig
            {
                OrganizationMetas = new List<OrganizationMetaField>(),
                roleNames = new List<string>()
            };
            //Getting the roleNames
            var permissionQuery = from rolePermission in Db.Constants_Role_Permissions
                                  where rolePermission.User_Role_Permission_Segment == "Corporate" //need to remove this later on
                                  select rolePermission.User_Role_Permission_Id;
            var allRoleNames = (from roles in Db.User_Roles
                                where permissionQuery.Contains(roles.User_Role_Permission_Id)
                                select roles.User_Role_Name).ToList();
            foreach (var role in allRoleNames)
            {
                if (config.roleNames.Find(c => c.Contains(role)) == null)
                {
                    config.roleNames.Add(role);
                }
            }
            config.OrganizationMetas = (from metadata in Db.Organisation_Meta_Data_Definitions
                                        select new OrganizationMetaField
                                        {
                                            fieldId = metadata.Field_ID,
                                            fieldName = metadata.Field_Name,
                                            fieldType = metadata.Field_Type
                                        }).ToList();
            return config;

        }

        [HttpPost, Route("api/Admin/getUsageAnalyticsWithUserDetails")]
        public object getUsageAnalyticsWithUserDetails(ContentEngagementAnalyticsRequest request)
        {
            var today = DateTime.UtcNow;
            var userSessions = (from userLoginSession in Db.getAdminRestrictedUserSessions(userId)
                                where (userLoginSession.Login_Time >= request.startTime && userLoginSession.Logout_Time <= request.endTime)
                                select new
                                {
                                    userId = userLoginSession.User_Id,
                                    userName = userLoginSession.Users.User_Name,
                                    firstName = userLoginSession.Users.First_Name,
                                    lastName = userLoginSession.Users.Last_Name,
                                    browserDetails = userLoginSession.Browser_Details
                                }).ToList();

            var userDefinedFields = Db.Organisation_Meta_Data_Definitions.Select(s => new
            {
                fieldId = s.Field_ID,
                fieldName = s.Field_Name,
                fieldType = s.Field_Type
            }).ToList();

            return new
            {
                userSessions = userSessions,
                userDefinedFields
            };
        }

        private List<UserWithRole> getUserWithRoles()
        {
            return (from skillUser in Db.getAdminRestrictedSkillUsersMapping(userId)
                    select new UserWithRole() { UserId = skillUser.User_Id, RoleName = skillUser.Skill_User_Role_Name })
                         .Distinct().ToList();
        }

        [DoesUserHasAdminContext]
        [HttpGet, Route("api/admin/getTerminologyInformation")]
        public HttpResponseMessage getTerminologyInformation()
        {
            var terminologyInfo = (from orgInfo in Db.Organization_Information
                                   select orgInfo.Terminology_Information).FirstOrDefault();

            // Since terminologyInfo is JSON string which we want to return as-is, we use 
            // this approach - http://stackoverflow.com/a/17097919

            var response = this.Request.CreateResponse(HttpStatusCode.OK);
            response.Content = new StringContent(terminologyInfo ?? "", Encoding.UTF8, "application/json");
            return response;
        }
        [DoesUserHasAdminContext]
        [HttpPost, Route("api/admin/saveTerminologyInformation")]
        public async Task<bool> saveTerminologyInformation(HttpRequestMessage terminologyInfoRequest)
        {
            var orgInfoRecord = (from orgInfo in Db.Organization_Information
                                 select orgInfo).FirstOrDefault();

            if (orgInfoRecord == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.MethodNotAllowed, "", $"No Organization_Information record exists for the Client - {dbPointer}");
            }

            // Since this method expects raw JSON string posted to it, we use the approach here 
            // to read it as-is and persist - http://bizcoder.com/posting-raw-json-to-web-api
            orgInfoRecord.Terminology_Information = await terminologyInfoRequest.Content.ReadAsStringAsync();
            orgInfoRecord.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();

            // Update the saved terminology info under the current UserIdentity
            /*var authRepo = new AuthRepository();
            var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
            var userIdentity = authRepo.getUserIdentity(currentSessionIdentifier);
            userIdentity.Terminology = new TerminologyMaster { terminologyJSON = orgInfoRecord.Terminology_Information };
            authRepo.updateUserProfileFromUserSessionIdentity(userIdentity, currentSessionIdentifier);*/

            return true;
        }

        [HttpPost, Route("api/admin/saveApplicationSettings")]
        public bool saveApplicationSettings(List<ApplicationSetting> applicationSettings)
        {
            // Retrieve all DB entities corresponding to applicationSettings
            var dbEntities = (from setting in Db.Application_Settings
                              select setting).ToList();

            var now = DateTime.UtcNow;

            // Set the new values in the DB entities
            foreach (var updatedSetting in applicationSettings)
            {
                var dbEntityToUpdate =
                    dbEntities.FirstOrDefault(setting => setting.Setting_Id == updatedSetting.settingId);
                if (dbEntityToUpdate != null)
                {
                    dbEntityToUpdate.Setting_Value = updatedSetting.settingValue;
                    dbEntityToUpdate.Updated_On = now;
                }
            }

            // Trigger a save
            Db.SaveChanges();

            return true;
        }

        #region Leaderboard

        [DoesUserHasAdminContext]
        [HttpPost, Route("api/admin/saveLeaderboardSettings")]
        public async Task<bool> saveLeaderboardSettings(LeaderboardSettingSaveRequest request)
        {
            // Retrieve all DB entities corresponding to applicationSettings
            var eventConfig = AppHelpers.getEventConfig();
            var leaderboardSetting =
                DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.GAMIFICATION_POINTS_CONFIG,
                    Db);
            var oldSetting = JsonConvert.DeserializeObject<LeaderboardConfiguration>(leaderboardSetting.Setting_Value);
            var newSetting = JsonConvert.DeserializeObject<LeaderboardConfiguration>(request.leaderboardSettingValue);
            bool thresholdChanged = false;
            decimal newCompletionPercent = newSetting.pointsTable.liveClassParticipationPercentage;
            decimal oldCompletionPercent = oldSetting.pointsTable.liveClassParticipationPercentage;
            if (leaderboardSetting != null)
            {
                leaderboardSetting.Setting_Value = request.leaderboardSettingValue;
                leaderboardSetting.Updated_On = DateTime.UtcNow;
                if(oldCompletionPercent != newCompletionPercent)
                {
                    thresholdChanged = true;
                    var moduleConfig = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.MODULES_CONFIGURATION, Db);
                    var platformConfig = JsonConvert.DeserializeObject<PlatformModuleConfiguration>(moduleConfig.Setting_Value);
                    platformConfig.LiveModuleConfig.CompletionThreshold = newSetting.pointsTable.liveClassParticipationPercentage;
                    var settings = new JsonSerializerSettings
                    {
                        ContractResolver = new CamelCasePropertyNamesContractResolver()
                    };
                    moduleConfig.Setting_Value = JsonConvert.SerializeObject(platformConfig, settings);
                    moduleConfig.Updated_On = DateTime.UtcNow;
                }
                Db.SaveChanges();  
                
                if (request.recomputeExistingPoints)
                {
                    int newCompletionPercentToSend = (int)newCompletionPercent;
                    int oldCompletionPercentToSend = (int)oldCompletionPercent;
                    var recomputeExistsingPointsData = new
                    {
                        thresholdChanged = thresholdChanged,
                        newCompletionPercent = newCompletionPercentToSend,
                        oldCompletionPercent = oldCompletionPercentToSend,
                        task = "leaderboard-existingpoints-recompute"
                    };
                    try
                    {
                        //Update Postgres db if app setting is enabled
                        await raisePostgresUpdateEventAsync(thresholdChanged, newCompletionPercent, oldCompletionPercent, newSetting.pointsTable);

                        var disprzMessageBase = new DisprzMessage(null, CustomConfigurationProvider.AppSettings("ApiUrl"), "EVENT", "com.skilltronapi.leaderboard-existingpoints-recompute", null, recomputeExistsingPointsData, new MessageContext(
                                dbPointer, ConfigurationManager.AppSettings["DeploymentRegion"], userId, AgentType.WEB_UI
                            )
                        );
                        await DisprzEventServiceProvider.CloudEventHelper.PublishEvent(eventConfig.EventGridEndpoint, eventConfig.EventGridKey, disprzMessageBase);
                    }
                    catch (Exception e)
                    {
                        LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming leaderbard points recalculation ", e);
                    }

                }
            }

            return true;
        }

        private async Task raisePostgresUpdateEventAsync(bool thresholdChanged, decimal newCompletionPercent, decimal oldCompletionPercent, GamificationPointsSetting pointsTable)
        {
            //Update Postgres db if app setting is enabled
            var recomputeRecords = new List<LeaderboardRecomputeObject>();
            PostgreSQLConfiguration sysConfigPostgres = null;
            try
            {
                sysConfigPostgres = AppHelpers.getSystemConfigurationPostgreSQL(dbPointer);
                if (sysConfigPostgres != null && sysConfigPostgres.EnableLeaderboard)
                {
                    if (thresholdChanged)
                    {
                        //In case of Live module => Get list of users with their module id to be deleted from leaderboard_log in case the newPercent is greater than older one
                        if (newCompletionPercent > oldCompletionPercent)
                        {
                            recomputeRecords = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetLeaderboardRecomputeDataForLiveModuleUsers), queries =>
                            {
                                return _dapperHelper.QueryList<LeaderboardRecomputeObject>(queries, new { newPercent = newCompletionPercent }, dbPointer);
                            });
                        }

                    }
                    //Raising event for PostgresDB update if it is enabled
                    await DBEntityHelper.publishLeaderboardLogRecomputeEvent(dbPointer, recomputeRecords, newCompletionPercent, pointsTable);
                }
            }
            catch (Exception e)
            {
                LogHelper.logError(EventCoreConstants.EventHandlerCode + " - Error while perfoming leaderbard points recalculation on postgres db when the Application setting for PostgreSQLConfiguration for Leaderboard is set to " + sysConfigPostgres.EnableLeaderboard.ToString(), e, recomputeRecords, dbPointer);
                throw e;
            }
        }

        [HttpGet, Route("api/admin/getLeaderboardPointDefinitions")]
        public object getLeaderboardPointDefinitions()
        {
            var pointDefs = (from def in Db.Constants_Leaderboard_Point_Definitions
                             orderby def.Event_Id
                             select new LeaderboardPointDefinition
                             {
                                 eventName = def.Event_Name,
                                 description = def.Description,
                                 category = def.Category,
                                 localeSettings = def.Locale_Settings
                             }).ToList();

            // Get translations from Lokalise
            var textTranslations = AppHelpers.getTranslationsForSkilltronDBObjects("Constants_Leaderboard_Point_Definitions", currLanguage, dbPointer);
            pointDefs.ForEach(def =>
            {
                def.textTranslations = textTranslations;
                def.initLocale(currLanguage);
            });

            return pointDefs;
        }

        #endregion

        #region Custom Leaderboard Events
        [DoesUserHasAdminContext]
        [HttpGet, Route("api/leaderboard/custom-events")]
        public async Task<IList<LeaderboardPointDefinition>> GetCustomLeaderboardPointDefinitions()
        {
            List<LeaderboardPointDefinition> customLeaderboardPointDefs = new List<LeaderboardPointDefinition>();

            customLeaderboardPointDefs = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetLeaderboardPointDefinitions), queries =>
            {
                return _dapperHelper.QueryList<LeaderboardPointDefinition>(queries, new { startingCustomEventId = LeaderboardEvents.StartingCustomLeaderboardEventId }, dbPointer);
            });

            // Get translations from Lokalise
            var textTranslations = AppHelpers.getTranslationsForSkilltronDBObjects("Constants_Leaderboard_Point_Definitions", currLanguage, dbPointer);
            customLeaderboardPointDefs.ForEach(def =>
            {
                def.textTranslations = textTranslations;
                def.initLocale(currLanguage);
            });
            return customLeaderboardPointDefs;            
        }

        [DoesUserHasAdminContext]
        [HttpPost, Route("api/leaderboard/custom-events")]
        public async Task<HttpResponseMessage> AddCustomLeaderboardPointDefinitionsAsync(CustomLeaderboardPointDefinition customLeaderboardPointDefinition)
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);

            if (customLeaderboardPointDefinition == null)
            {
                return new HttpResponseMessage(HttpStatusCode.NoContent);
            }

            await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.AddCustomLeaderboardPointDefinitions), queries =>
            {
                return _dapperHelper.ExecuteAsync(queries, new { startingCustomEventId = LeaderboardEvents.StartingCustomLeaderboardEventId, eventName = (customLeaderboardPointDefinition.Description ?? String.Empty).Replace(' ', '_'), eventDescription = customLeaderboardPointDefinition.Description ?? String.Empty, eventCategory = "Custom", eventLocaleSettings = (string)null }, dbPointer);
            });

            return response;
        }

        [HttpPut, Route("api/leaderboard/custom-events/{eventId}")]
        public async Task<HttpResponseMessage> UpdateCustomLeaderboardPointDefinitionsAsync([FromUri] int eventId, [FromBody] CustomLeaderboardPointDefinition leaderboardPointDefinition)
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);

            if (leaderboardPointDefinition == null)
            {
                return new HttpResponseMessage(HttpStatusCode.NoContent);
            }

            if (eventId < LeaderboardEvents.StartingCustomLeaderboardEventId)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.InternalServerError, "CUSTOM_EVENTID_INVALID", $"Custom leaderboard point event Id :{eventId} is invalid.");
            }

            var rowsAffectedCount = await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateCustomLeaderboardPointDefinitions), queries =>
            {
                return _dapperHelper.ExecuteAndQueryAsync<int>(queries, new { eventId, eventName = (leaderboardPointDefinition.Description ?? String.Empty).Replace(' ', '_'), eventDescription = leaderboardPointDefinition.Description ?? String.Empty, eventCategory = String.Empty, eventLocaleSettings = String.Empty }, dbPointer);
            });

            if (rowsAffectedCount == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.InternalServerError, "CUSTOM_EVENTID_INVALID", $"Custom leaderboard point event Id :{eventId} doesn't exists.");
            }

            return response;
        }

        [HttpDelete, Route("api/leaderboard/custom-events/{eventId}")]
        public async Task<HttpResponseMessage> DeleteCustomLeaderboardPointDefinitionsAsync(int eventId)
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);

            if (eventId < LeaderboardEvents.StartingCustomLeaderboardEventId)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.InternalServerError, "CUSTOM_EVENTID_INVALID", $"Custom leaderboard point event Id :{eventId} is invalid.");
            }

            var rowsAffectedCount = await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.DeleteCustomLeaderboardPointDefinitions), queries =>
            {
                return _dapperHelper.ExecuteAndQueryAsync<int>(queries, new { eventId }, dbPointer);
            });

            if (rowsAffectedCount == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.InternalServerError, "CUSTOM_EVENTID_INVALID", $"Custom leaderboard point event Id :{eventId} doesn't exists.");
            }

            return response;
        }

        [HttpPost, Route("api/leaderboard/custom-events/points")]
        public async Task<HttpResponseMessage> UpdateUserScoreForCustomLeaderboardPointDefsAsync([FromBody] List<LeaderboardEventPoints> leaderboardEventPoints)
        {
            HttpResponseMessage response = new HttpResponseMessage(HttpStatusCode.OK);
            await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateUserScoreForCustomLeaderboardPointDefinitons), queries =>
            {
                return _dapperHelper.ExecuteAsync(queries, leaderboardEventPoints, dbPointer);
            });
            
            return response;
        }

        #endregion

        #region AppLevelRoles
        [CanUserAccessRolesAndPermissions]
        [HttpGet, Route("api/admin/getAllRolesAndPermissions")]
        public object getAllRolesAndPermissions()
        {
            var rolesAndPermissions = (from userRole in Db.User_Roles
                                       join appRolePermission in Db.Constants_Role_Permissions
                                           on userRole.User_Role_Permission_Id equals appRolePermission.User_Role_Permission_Id
                                       join contextInfo in Db.Constants_User_Contexts
                                           on userRole.User_Role_Context_Id equals contextInfo.User_Context_Id
                                       where appRolePermission.User_Role_Permission_Level != "Product" &&
                                             appRolePermission.User_Role_Permission_Segment == "Corporate"
                                       select new
                                       {
                                           userRole.User_Role_Name,
                                           userRole.User_Role_Context_Id,
                                           contextInfo.User_Context_Name,
                                           appRolePermission.User_Role_Permission_Id,
                                           appRolePermission.User_Role_Permission_Name,
                                           appRolePermission.User_Role_Permission_Level,
                                           appRolePermission.User_Role_Permission_Context_Id,
                                           appRolePermission.Locale_Settings,
                                           userRole.User_Role_Context_Metadata
                                       }).ToList();

            List<AppLevelRole> roleUserCounts = (from skillUser in Db.Skill_Users_Mapping
                                                 select new
                                                 {
                                                     skillUser.User_Id,
                                                     skillUser.Skill_User_Role_Name
                                                 }).Distinct()
                                                .GroupBy(record => record.Skill_User_Role_Name)
                                                .Select(entry => new AppLevelRole
                                                {
                                                    roleName = entry.Key,
                                                    userCount = entry.Count()
                                                }).ToList();

            // Get translations from Lokalise
            var textTranslations = AppHelpers.getTranslationsForSkilltronDBObjects("Constants_Role_Permissions", currLanguage, dbPointer);

            List<AppLevelRole> rolesAndPermissionsList = new List<AppLevelRole>();
            foreach (var roleInfo in rolesAndPermissions)
            {
                AppLevelRole appLevelRole = rolesAndPermissionsList.Find(s => s.roleName == roleInfo.User_Role_Name);
                if (appLevelRole == null)
                {
                    var userCountInfoForRole = roleUserCounts.FirstOrDefault(r => r.roleName == roleInfo.User_Role_Name);
                    appLevelRole = new AppLevelRole
                    {
                        roleName = roleInfo.User_Role_Name,
                        userCount = userCountInfoForRole != null ? userCountInfoForRole.userCount : 0,
                        associatedContextId = roleInfo.User_Role_Context_Id,
                        associatedContextName = roleInfo.User_Context_Name
                    };
                    rolesAndPermissionsList.Add(appLevelRole);
                }
                appLevelRole.permissions.Add(new UserPermission
                {
                    permissionId = roleInfo.User_Role_Permission_Id,
                    permissionName = roleInfo.User_Role_Permission_Name,
                    level = roleInfo.User_Role_Permission_Level,
                    permissionMetaData = roleInfo.User_Role_Context_Metadata,
                    localeSettings = roleInfo.Locale_Settings,
                    textTranslations = textTranslations
                });
                appLevelRole.permissions.ForEach(p => p.initLocale(currLanguage));
            }

            var permissionsList = DBEntityHelper.getMasterCorpPermissionList(Db, currLanguage, textTranslations);

            return new
            {
                rolesAndPermissionsList,
                permissionsList
            };
        }

        [DoesUserHasAdminContext]
        [HttpPost, Route("api/admin/saveRoleAndPermissions")]
        public bool saveRoleAndPermissions(RoleAndPermissionsSaveRequest saveRequest)
        {
            // Remove existing role permissions, under saveRequest.oldRoleName
            var existingRolePermissions = (from userRole in Db.User_Roles
                                           where userRole.User_Role_Name == saveRequest.oldRoleName
                                           select userRole).ToList();
            Db.User_Roles.RemoveRange(existingRolePermissions);

            // Add new role permissions, to saveRequest.roleName
            var now = DateTime.UtcNow;
            foreach (var rolePermission in saveRequest.permissions)
            {
                var rolePermissionRecord = Db.User_Roles.Create();
                rolePermissionRecord.User_Role_Name = saveRequest.roleName;
                rolePermissionRecord.User_Role_Permission_Id = rolePermission.permissionId;
                rolePermissionRecord.User_Role_Context_Id = (int)rolePermission.context;
                rolePermissionRecord.Updated_On = now;
                rolePermissionRecord.User_Role_Context_Metadata = rolePermission.permissionMetaData;
                Db.User_Roles.Add(rolePermissionRecord);
            }

            // If role name has changed
            if (!saveRequest.oldRoleName.Equals(saveRequest.roleName))
            {

                var existingSkillUsersMapping = (from skillUsersMapping in Db.Skill_Users_Mapping
                                                 where skillUsersMapping.Skill_User_Role_Name == saveRequest.oldRoleName
                                                 select skillUsersMapping).ToList();
                foreach (var skillMapping in existingSkillUsersMapping)
                {
                    skillMapping.Skill_User_Role_Name = saveRequest.roleName;
                }

            }

            Db.SaveChanges();

            return true;
        }

        [DoesUserHasAdminContext]
        [HttpGet, Route("api/admin/deleteRole/{roleName}")]
        public bool deleteRole(string roleName)
        {
            var mappedSkillUsersCount = (from skillUsersMapping in Db.Skill_Users_Mapping
                                         where skillUsersMapping.Skill_User_Role_Name == roleName
                                         select skillUsersMapping).Count();

            if (mappedSkillUsersCount > 0)
            {
                throw new HttpResponseException(new HttpResponseMessage
                {
                    StatusCode = HttpStatusCode.NotAcceptable,
                    Content = new StringContent(JsonConvert.SerializeObject(new { errorCode = "DELETION_NOT_ALLOWED" }))
                });
            }

            var roleRecordsToDelete = (from userRole in Db.User_Roles
                                       where userRole.User_Role_Name == roleName
                                       select userRole).ToList();
            Db.User_Roles.RemoveRange(roleRecordsToDelete);
            Db.SaveChanges();
            return true;
        }

        #endregion

        #region UserDefinedFields
        [HttpGet, Route("api/admin/getGranularUserDefinedFieldsMetadata")]
        public List<OrganizationMetaFieldWithValuesSummary> getGranularUserDefinedFieldsMetadata([FromUri] bool toIncludeSensitiveFields = false)
        {
            try
            {
                return DBEntityHelper.getGranularUserDefinedFieldsSummary(Db, dbPointer, null, false, null, toIncludeSensitiveFields);
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error while getting granular UDF Metadata summary", ex, null, dbPointer);
                throw;
            }

        }

        [HttpGet, Route("api/admin/getGranularUserDefinedFieldsAllowedValues/{fieldId}")]
        public OrganizationMetaFieldWithValuesSummary getGranularUserDefinedFieldsAllowedValues(int fieldId)
        {
            try
            {
                var result = DBEntityHelper.getGranularUserDefinedFieldsSummary(Db, dbPointer, null, false, fieldId);

                var udf = result.First();
                if (!udf.isListType())
                {
                    udf.allowedValues = new List<OrganizationMetaFieldListTypeItem>();
                }

                return result.FirstOrDefault();
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error while getting granular UDF field allowed values ", ex, null, dbPointer);
                throw;
            }

        }
        // This method is expensive!
        //  [DoesUserHasAdminContext] // commenting out  as this needs to be used in Disprz app by learner. 
        [HttpGet, Route("api/admin/getUserDefinedFieldsSummary")]
        public List<OrganizationMetaFieldWithValuesSummary> getUserDefinedFieldsSummary([FromUri] bool toIncludeSensitiveFields = false)
        {
            return DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, false, toIncludeSensitiveFields:toIncludeSensitiveFields);
        }

        [HttpGet, Route("api/admin/getLimitedUserDefinedFieldsSummary")]
        public List<OrganizationMetaFieldWithValuesSummary> getLimitedUserDefinedFieldsSummary([FromUri] bool toIncludeSensitiveFields = false)
        {
            var orgMetaSummary = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, false, toIncludeSensitiveFields:toIncludeSensitiveFields);
            foreach (var udf in orgMetaSummary)
            {
                //values are not used at all. So we can remove
                udf.values.Clear();
                //If the field is not list then allowed values are not required.
                if (!udf.isListType())
                {
                    udf.allowedValues = new List<OrganizationMetaFieldListTypeItem>();

                }
            }

            return orgMetaSummary;
        }

        [HttpPost, Route("api/admin/getUserDefinedFieldsbyIds")]
        public List<OrganizationMetaFieldWithValuesSummary> getUserDefinedFieldsbyIds(List<int> fieldIds)
        {
            var metaFieldWithValuesSummaries = DBEntityHelper.getUserDefinedFieldsSummary(getDBConnectionToUseForHomePageData(), dbPointer, null, false);
            var filteredMetaFieldWithValuesSummaries = metaFieldWithValuesSummaries.Where(obj => fieldIds.Contains(obj.fieldId)).ToList();
            return filteredMetaFieldWithValuesSummaries;
        }

        [IsManageUserDefinedFieldsAccessEnabled]
        [HttpPost, Route("api/admin/saveUserDefinedField")]
        public OrganizationMetaField saveUserDefinedField(UserDefinedFieldSaveRequest saveRequest)
        {
            AppHelpers.ValidateRequestforFormulaInjection(saveRequest);
            var isCreation = saveRequest.fieldId == 0;
            var utcNow = DateTime.UtcNow;

            if (saveRequest.isSensitive)
            {
                if(!AccessHelper.DoesUserHasSensitiveFieldAccess())
                {
                    throw new HttpResponseException(new HttpResponseMessage
                    {
                        StatusCode = HttpStatusCode.MethodNotAllowed,
                        Content = new StringContent(JsonConvert.SerializeObject(new { message = "You don't have access to sensitive fields" }))
                    });
                }
            }
            // Create or Update Organisation_Meta_Data_Definitions entity for the Field save request
            if (!isCreation)
            {
                if(saveRequest.fieldType.ToLower() == "string")
                {
                    var isKPIMappedUnderUDF = DBEntityHelper.IsKPIMappedWithUDF(saveRequest.fieldId, null, Db);
                    if (isKPIMappedUnderUDF)
                    {
                        throw new HttpResponseException(new HttpResponseMessage
                        {
                            StatusCode = HttpStatusCode.NotAcceptable,
                            Content = new StringContent(JsonConvert.SerializeObject(new { errorCode = "MAPPED_WITH_KPI" }))
                        });
                    }
                }
                if (saveRequest.isMandatory && saveRequest.isSensitive)
                {
                    throw new HttpResponseException(new HttpResponseMessage
                    {
                        StatusCode = HttpStatusCode.NotAcceptable,
                        Content = new StringContent(JsonConvert.SerializeObject(new { message = "A field cannot be both mandatory and sensitive. Please choose one option for the field" }))
                    });
                }
                var userdefinedFieldInDb = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, false, toIncludeSensitiveFields: true).Where(obj => obj.fieldId == saveRequest.fieldId).FirstOrDefault();
                if (userdefinedFieldInDb != null && userdefinedFieldInDb.isSensitive != saveRequest.isSensitive)
                {
                    throw new HttpResponseException(new HttpResponseMessage
                    {
                        StatusCode = HttpStatusCode.NotAcceptable,
                        Content = new StringContent(JsonConvert.SerializeObject(new { message = "You cannot modify the sensitivity of this field" }))
                    });
                }
                List<SqlParameter> parameterList = new List<SqlParameter>();
                parameterList.Add(new SqlParameter("@fieldId", saveRequest.fieldId));
                parameterList.Add(new SqlParameter("@fieldType", saveRequest.fieldType));
                parameterList.Add(new SqlParameter("@fieldName", saveRequest.fieldName));
                parameterList.Add(new SqlParameter("@isMandatory", saveRequest.isMandatory));
                parameterList.Add(new SqlParameter("@isSensitive", saveRequest.isSensitive));

                SqlParameter[] parameters = parameterList.ToArray();
                string updateQuery = "UpdateUserDefinedField @fieldId,@fieldType,@fieldName,@isMandatory,@isSensitive";
                Db.Database.CommandTimeout = 600;
                List<OrganizationMetaFieldListTypeItem> updateFieldResponse = Db.Database.SqlQuery<OrganizationMetaFieldListTypeItem>(updateQuery, parameters).ToList();

                if (updateFieldResponse != null && updateFieldResponse.Count > 0)
                {
                    saveRequest.allowedValues = updateFieldResponse;
                }
                else
                {
                    saveRequest.allowedValues.Clear();
                }
            }
            else
            {
                List<SqlParameter> parameterList = new List<SqlParameter>();
                parameterList.Add(new SqlParameter("@fieldType", saveRequest.fieldType));
                parameterList.Add(new SqlParameter("@fieldName", saveRequest.fieldName));
                parameterList.Add(new SqlParameter("@isMandatory", saveRequest.isMandatory));
                parameterList.Add(new SqlParameter("@allowedValues", JsonConvert.SerializeObject(saveRequest.allowedValues)));
                parameterList.Add(new SqlParameter("@isSaveAPI", true)); //To Skip insert of User_Meta_Data inside SP
                parameterList.Add(new SqlParameter("@isSensitive", saveRequest.isSensitive));

                SqlParameter[] parameters = parameterList.ToArray();
                string insertQuery = "InsertUserDefinedField @fieldType,@fieldName,@isMandatory,@allowedValues,@isSaveAPI,@isSensitive";
                Db.Database.CommandTimeout = 600;
                List<ListItemSaveRequest> insertedFieldResponse = Db.Database.SqlQuery<ListItemSaveRequest>(insertQuery, parameters).ToList();

                saveRequest.fieldId = insertedFieldResponse.First().fieldID;
                if (saveRequest.allowedValues != null && saveRequest.allowedValues.Count > 0)
                {
                    if (saveRequest.fieldType == "List")
                    {
                        foreach (var updatedAllowedValue in insertedFieldResponse)
                        {
                            saveRequest.allowedValues.First(obj => obj.listItemValue == updatedAllowedValue.listItemValue).listItemId = updatedAllowedValue.listItemId;
                        }
                    }
                }
                //The insertion of User_Meta_Data for all Users inside the SP, is causing the screen to freeze.
                //Hence skipped the insertion of User_Meta_Data from SP using isSaveAPI flag and added to API task .
                if (saveRequest.fieldId > 0)
                {
                    TaskWithContext.Run(() =>
                    {
                        using (var dbConnection = new Skilltron_ClientConnection(dbPointer))
                        {
                            try
                            {
                                _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.InsertUserMetaData), queries =>
                                {
                                    return _dapperHelper.Execute(queries, new { fieldId = saveRequest.fieldId, saveRequest.isSensitive }, dbPointer);
                                });
                            }
                            catch (Exception e)
                            {
                                LogHelper.logError($"Error while inserting User_Meta_Data for Field_Id : {saveRequest.fieldId}", e, null, dbPointer);
                            }
                        }
                    });
                }
                DBEntityHelper.invalidateGranularUDFSummaryInCache(dbPointer, saveRequest.fieldId);
            }

            // Update the User Search Widget Config, since the saved User Defined Field, may impact this
            if (!String.IsNullOrEmpty(saveRequest.updatedUserSearchWidgetConfig))
            {
                this.updateUserSearchWidgetConfiguration(saveRequest.updatedUserSearchWidgetConfig);
            }

            Db.SaveChanges();

            //Remove cache for UserDefinedFieldsSummary
            DBEntityHelper.invalidateGranularUDFSummaryInCache(dbPointer);
            DBEntityHelper.invalidateUDFSummaryInCache(dbPointer);
            return saveRequest;
        }
        
        [IsManageUserDefinedFieldsAccessEnabled]
        [HttpPost, Route("api/admin/deleteUserDefinedField")]
        public bool deleteUserDefinedField(UserDefinedFieldSaveRequest deleteFieldRequest)
        {
            var result = DBEntityHelper.IsUDFMappedwithSkillMapping(deleteFieldRequest.fieldId,Db);
            if(result)
            {
                throw new HttpResponseException(new HttpResponseMessage
                {
                    StatusCode = HttpStatusCode.NotAcceptable,
                    Content = new StringContent(JsonConvert.SerializeObject(new { errorCode = "DELETION_NOT_ALLOWED" }))
                });
            }
            var isKPIMappedUnderUDF = DBEntityHelper.IsKPIMappedWithUDF(deleteFieldRequest.fieldId, null, Db);
            if (isKPIMappedUnderUDF)
            {
                throw new HttpResponseException(new HttpResponseMessage
                {
                    StatusCode = HttpStatusCode.NotAcceptable,
                    Content = new StringContent(JsonConvert.SerializeObject(new { errorCode = "MAPPED_WITH_KPI" }))
                });
            }
            var IsContentPermissionMappedWithUDF = DBEntityHelper.IsContentPermissionMappedWithUDF(deleteFieldRequest.fieldId, null, Db);
            if (IsContentPermissionMappedWithUDF)
            {
                throw new HttpResponseException(new HttpResponseMessage
                {
                    StatusCode = HttpStatusCode.NotAcceptable,
                    Content = new StringContent(JsonConvert.SerializeObject(new { errorCode = "MAPPED_WITH_CONTENT_PERMISSION" }))
                });
            }

            var parameterLists = new
            {
                fieldId = deleteFieldRequest.fieldId
            };
            var sqlQuery = new SqlQueries()
            {
                SqlQueryString = "EXEC DeleteUserDefinedField @fieldId",
                PostgreSqlQueryString = "CALL public.delete_user_defined_field(@fieldId)"
            };
            _dapperHelper.Execute(sqlQuery, parameterLists, dbPointer);


            // Update the User Search Widget Config, since the deleted User Defined Field, may impact this
            if (!String.IsNullOrEmpty(deleteFieldRequest.updatedUserSearchWidgetConfig))
            {
                this.updateUserSearchWidgetConfiguration(deleteFieldRequest.updatedUserSearchWidgetConfig);
            }

            Db.SaveChanges();

            //Remove cache for UserDefinedFieldsSummary
            DBEntityHelper.invalidateUDFSummaryInCache(dbPointer);

            DBEntityHelper.invalidateGranularUDFSummaryInCache(dbPointer, deleteFieldRequest.fieldId);
            DBEntityHelper.invalidateGranularUDFSummaryInCache(dbPointer);

            return true;
        }

        private void updateUserSearchWidgetConfiguration(string userSearchWidgetConfig)
        {
            var orgInfoRecord = Db.Organization_Information.FirstOrDefault();
            if (orgInfoRecord != null)
            {
                orgInfoRecord.User_Search_Widget_Configuration = userSearchWidgetConfig;

                // Update the saved User_Search_Widget_Configuration info under the current UserIdentity
                /* var authRepo = new AuthRepository();
                 var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
                 var userIdentity = authRepo.getUserIdentity(currentSessionIdentifier);
                 userIdentity.UserSearchWidgetConfigString = userSearchWidgetConfig;
                 authRepo.updateUserProfileFromUserSessionIdentity(userIdentity, currentSessionIdentifier);*/
            }
        }

        [HttpPost, Route("api/admin/updateUserDefinedFieldListItem")]
        public int updateUserDefinedFieldListItem(ListItemSaveRequest request)
        {
            AppHelpers.ValidateRequestforFormulaInjection(request);
            var updatedListItemId = 0;
            var timeNow = DateTime.UtcNow;
            if (request.listItemId > 0)
            {
                var listItemToUpdate = (from item in Db.User_Defined_Fields_List_Master
                                        where item.List_Item_Id == request.listItemId
                                        select item).FirstOrDefault();

                if (listItemToUpdate != null)
                {
                    listItemToUpdate.List_Item_Value = request.listItemValue;
                    listItemToUpdate.Updated_On = timeNow;
                    Db.SaveChanges();
                }
                updatedListItemId = request.listItemId;
            }
            else
            {
                var newListItem = Db.User_Defined_Fields_List_Master.Create();
                newListItem.Field_Id = request.fieldID;
                newListItem.List_Item_Value = request.listItemValue;
                newListItem.List_Item_Condition = "";
                newListItem.Updated_On = timeNow;
                Db.User_Defined_Fields_List_Master.Add(newListItem);
                Db.SaveChanges();
                updatedListItemId = newListItem.List_Item_Id;
            }

            //Remove cache for UserDefinedFieldsSummary
            DBEntityHelper.invalidateUDFSummaryInCache(dbPointer);
            DBEntityHelper.invalidateGranularUDFSummaryInCache(dbPointer, request.fieldID);

            return updatedListItemId;
        }

        [HttpGet, Route("api/admin/deleteUserDefinedFieldListItem/{listItemId}")]
        public bool deleteUserDefinedFieldListItem(int listItemId)
        {
            var listItemToDelete = (from listItem in Db.User_Defined_Fields_List_Master
                                    where listItem.List_Item_Id == listItemId
                                    select new
                                    {
                                        listItem,
                                        listItem.Admin_User_Data_Access_Restrictions,
                                        listItem.UDFS_Mapping_Field_Value_Associations,
                                        listItem.Module_User_Defined_Field_Associations
                                    }).FirstOrDefault();
            if (listItemToDelete != null)
            {
                var isUserMappedUnderUdf = DBEntityHelper.IsUserMappedWithUDF(listItemToDelete.listItem.Field_Id, listItemToDelete.listItem.List_Item_Id.ToString(), Db);
                         
                if (isUserMappedUnderUdf)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "DELETION_NOT_ALLOWED", "The Value is in use and can’t be deleted");
                }

                var isKPIMappedUnderUDF = DBEntityHelper.IsKPIMappedWithUDF(listItemToDelete.listItem.Field_Id, listItemToDelete.listItem.List_Item_Id, Db);
                if (isKPIMappedUnderUDF)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "MAPPED_WITH_KPI", "This value cannot be deleted because it is used in a KPI Mapping");
                }
                
                var IsContentPermissionMappedWithUDF = DBEntityHelper.IsContentPermissionMappedWithUDF(listItemToDelete.listItem.Field_Id, listItemToDelete.listItem.List_Item_Id, Db);
                if (IsContentPermissionMappedWithUDF)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "MAPPED_WITH_CONTENT_PERMISSION", "This value cannot be deleted because it is used in a Content Permission");
                }
                
                Db.Module_User_Defined_Field_Associations.RemoveRange(listItemToDelete.Module_User_Defined_Field_Associations);
                Db.Admin_User_Data_Access_Restrictions.RemoveRange(listItemToDelete.Admin_User_Data_Access_Restrictions);
                Db.UDFS_Mapping_Field_Value_Associations.RemoveRange(listItemToDelete.UDFS_Mapping_Field_Value_Associations);
                Db.User_Defined_Fields_List_Master.Remove(listItemToDelete.listItem);

                var parameterLists = new
                {
                    elementToRemove = listItemId
                };
                var sqlQuery = new SqlQueries()
                {
                    SqlQueryString = "EXEC UpdateUdfAssociationSettingForListDeletion @elementToRemove",
                    PostgreSqlQueryString = "CALL public.update_udfassociation_for_list_deletion(@elementToRemove)"
                };
                _dapperHelper.Execute(sqlQuery, parameterLists, dbPointer);

                Db.SaveChanges();
            }

            //Remove cache for UserDefinedFieldsSummary
            DBEntityHelper.invalidateUDFSummaryInCache(dbPointer);
            DBEntityHelper.invalidateGranularUDFSummaryInCache(dbPointer, listItemToDelete.listItem.Field_Id);

            return true;
        }

        #endregion

        #region Business Roles

        /*[HttpGet, Route("api/admin/getAllBusinessRoles")]
        public object getAllBusinessRoles()
        {
            return DBEntityHelper.getAllBusinessRoles(Db);
        }

        [HttpPost, Route("api/admin/saveBusinessRoleAndDefaultSkills")]
        public int saveBusinessRoleAndDefaultSkills(BusinessRole saveRequest)
        {
            var isCreation = false;
            Business_Roles businessRole;
            if (saveRequest.roleId > 0)
            {
                businessRole = this.removeExistingReferencesToBusinessRole(saveRequest.roleId);
            }
            else
            {
                isCreation = true;
                businessRole = Db.Business_Roles.Create();
                businessRole.Created_On = DateTime.UtcNow;
                Db.Business_Roles.Add(businessRole);
            }

            // Set the values on businessRole entity
            businessRole.Role_Name = saveRequest.roleName;
            businessRole.Updated_On = DateTime.UtcNow;

            if (isCreation)
            {
                Db.SaveChanges(); // Saving here so that businessRole.Role_Id gets generated
            }

            // Map the skills in saveRequest under businessRole
            foreach (var skill in saveRequest.defaultSkills)
            {
                var defaultSkill = Db.Business_Role_Skills_Mapping.Create();
                defaultSkill.Role_Id = businessRole.Role_Id;
                defaultSkill.Skill_Id = skill.skillId;
                defaultSkill.Target_Competency_Level = skill.competencyLevel;
                defaultSkill.Updated_On = DateTime.UtcNow;
                Db.Business_Role_Skills_Mapping.Add(defaultSkill);
            }

            // Add new associations to the User Defined fields
            foreach (var associatedUserDefinedField in saveRequest.associatedUserDefinedFields)
            {
                // For each user defined field, map each chosen value (out of the list of values for the field) to the Business Role
                foreach (var listItemIdString in associatedUserDefinedField.values)
                {
                    var fieldAssociation = Db.Business_Role_User_Defined_Field_Associations.Create();
                    fieldAssociation.Role_Id = businessRole.Role_Id;
                    fieldAssociation.Field_Id = associatedUserDefinedField.fieldId;
                    fieldAssociation.List_Item_Id = Convert.ToInt32(listItemIdString);
                    fieldAssociation.Updated_On = DateTime.UtcNow;
                    Db.Business_Role_User_Defined_Field_Associations.Add(fieldAssociation);
                }
            }

            Db.SaveChanges();
            return businessRole.Role_Id;
        }

        private Business_Roles removeExistingReferencesToBusinessRole(int roleId)
        {
            var roleDetails = (from role in Db.Business_Roles
                               where role.Role_Id == roleId
                               select new
                               {
                                   businessRole = role,
                                   defaultSkills = role.Business_Role_Skills_Mapping,
                                   associatedUserDefinedFields = role.Business_Role_User_Defined_Field_Associations
                               }).FirstOrDefault();

            if (roleDetails != null)
            {
                // Remove existing default skill mappings
                if (roleDetails.defaultSkills.Any())
                {
                    Db.Business_Role_Skills_Mapping.RemoveRange(roleDetails.defaultSkills);
                }
                // Remove existing User Defined Field Associations
                if (roleDetails.associatedUserDefinedFields.Any())
                {
                    Db.Business_Role_User_Defined_Field_Associations.RemoveRange(roleDetails.associatedUserDefinedFields);
                }

                return roleDetails.businessRole;
            }
            else
            {
                throw new Exception("No Business Role with roleId " + roleId);
            }
        }

        [HttpGet, Route("api/admin/deleteBusinessRole/{roleId}")]
        public bool deleteBusinessRole(int roleId)
        {
            var userCountOfThisRole = Db.User_Business_Role_Mapping.Count(userRole => userRole.Role_Id == roleId);
            if (userCountOfThisRole > 0)
            {
                throw new Exception(userCountOfThisRole + " Users are currently mapped to this role.");
            }

            var businessRoleToRemove = this.removeExistingReferencesToBusinessRole(roleId);
            Db.Business_Roles.Remove(businessRoleToRemove);
            Db.SaveChanges();
            return true;
        }*/

        #endregion

        #region User Defined Field - Skill Mappings
        [DoesUserHasTrainerOrAdminContext]
        [HttpGet, Route("api/admin/getUDFSMappingsSummary")]
        public object getUDFSMappingsSummary(int? offset = null, int? fetchCount = null, string searchText = null, int? mappingId = null)
        {
            var userDefinedFields = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, true);

            if (searchText != null)
            {
                var wildcardChars = new char[] { '%', '_', '[' };
                searchText = string.Concat(searchText.Select(c => wildcardChars.Contains(c) ? $"[{c}]" : c == '\'' ? "''" : c.ToString()));
            }

            var queries = new SqlQueries
            {
                SqlQueryString = "EXEC GetDefaultSkillMappingDetails null, null, @searchText, @offset, @fetchCount, @mappingId",
                PostgreSqlQueryString = "SELECT * FROM get_default_skill_mapping_details(null, null, @offset, @fetchCount, @searchText, @mappingId)"
            };
            List<UserDefinedFieldsToSkillsMappingInternal> udfSkillsMappingsFromDB = UnityConfig.GetService<IDapperHelper>().QueryList<UserDefinedFieldsToSkillsMappingInternal>(queries, new { offset, fetchCount = (offset ?? 0) + fetchCount + 1, searchText, mappingId }, dbPointer: dbPointer);

            var isTruncated = false;
            if(fetchCount > 0)
            {
                isTruncated = udfSkillsMappingsFromDB.Count > fetchCount;
                udfSkillsMappingsFromDB = udfSkillsMappingsFromDB.Take(fetchCount ?? 0).ToList();
            }

            List<UserDefinedFieldsToSkillsMapping> udfSkillsMappings = new List<UserDefinedFieldsToSkillsMapping>();

            foreach (var udfSkillMappingDBObject in udfSkillsMappingsFromDB)
            {
                var returnObject = new UserDefinedFieldsToSkillsMapping();

                returnObject.mappingId = udfSkillMappingDBObject.mappingId;
                returnObject.userCount = udfSkillMappingDBObject.userCount;

                if (!string.IsNullOrEmpty(udfSkillMappingDBObject.defaultSkillsJson))
                {
                    returnObject.defaultSkills = JsonConvert.DeserializeObject<List<SkillMappingRequest>>(udfSkillMappingDBObject.defaultSkillsJson);
                }

                if (!string.IsNullOrEmpty(udfSkillMappingDBObject.qualifyingFieldsJson))
                {
                    returnObject.qualifyingFields = JsonConvert.DeserializeObject<List<OrganizationMetaFieldWithValuesSummary>>(udfSkillMappingDBObject.qualifyingFieldsJson);
                }

                udfSkillsMappings.Add(returnObject);
            }

            return new
            {
                udfSkillsMappings,
                userDefinedFields,
                isTruncated 
            };
        }
        [DoesUserHasAdminContext]
        [HttpPost, Route("api/admin/saveUDFSMapping")]
        public int saveUDFSMapping(UserDefinedFieldsToSkillsMapping saveRequest)
        {
            var isCreation = false;
            User_Defined_Fields_Skills_Mapping udfsMapping;
            if (saveRequest.mappingId > 0)
            {
                udfsMapping = this.removeExistingReferencesToUDFSMapping(saveRequest.mappingId);
            }
            else
            {
                isCreation = true;
                udfsMapping = Db.User_Defined_Fields_Skills_Mapping.Create();
                Db.User_Defined_Fields_Skills_Mapping.Add(udfsMapping);
            }

            // Set the values on udfsMapping entity
            udfsMapping.Updated_On = DateTime.UtcNow;

            if (isCreation)
            {
                Db.SaveChanges(); // Saving here so that udfsMapping.Mapping_Id gets generated
            }

            // Map the skills in saveRequest under udfsMapping
            foreach (var skill in saveRequest.defaultSkills)
            {
                var defaultSkill = Db.UDFS_Mapping_Skill_Associations.Create();
                defaultSkill.Mapping_Id = udfsMapping.Mapping_Id;
                defaultSkill.Skill_Id = skill.skillId;
                defaultSkill.Is_Mandatory = skill.isMandatory;
                defaultSkill.Target_Competency_Level = skill.competencyLevel;
                defaultSkill.Updated_On = DateTime.UtcNow;
                Db.UDFS_Mapping_Skill_Associations.Add(defaultSkill);
            }

            // Add new associations to the User Defined fields
            foreach (var associatedUserDefinedField in saveRequest.qualifyingFields)
            {
                // For each user defined field, map each chosen value (out of the list of values for the field) to the UDFSMapping
                foreach (var listItemIdString in associatedUserDefinedField.values)
                {
                    var fieldAssociation = Db.UDFS_Mapping_Field_Value_Associations.Create();
                    fieldAssociation.Mapping_Id = udfsMapping.Mapping_Id;
                    fieldAssociation.Field_Id = associatedUserDefinedField.fieldId;
                    fieldAssociation.List_Item_Id = Convert.ToInt32(listItemIdString);
                    fieldAssociation.Updated_On = DateTime.UtcNow;
                    Db.UDFS_Mapping_Field_Value_Associations.Add(fieldAssociation);
                }
            }

            Db.SaveChanges();
            return udfsMapping.Mapping_Id;
        }


        private User_Defined_Fields_Skills_Mapping removeExistingReferencesToUDFSMapping(int mappingId)
        {
            var udfsMappingDetails = (from udfsMapping in Db.User_Defined_Fields_Skills_Mapping
                                      where udfsMapping.Mapping_Id == mappingId
                                      select new
                                      {
                                          udfsMapping = udfsMapping,
                                          defaultSkills = udfsMapping.UDFS_Mapping_Skill_Associations,
                                          associatedUserDefinedFields = udfsMapping.UDFS_Mapping_Field_Value_Associations
                                      }).FirstOrDefault();

            if (udfsMappingDetails != null)
            {
                // Remove existing default skill mappings
                if (udfsMappingDetails.defaultSkills.Any())
                {
                    Db.UDFS_Mapping_Skill_Associations.RemoveRange(udfsMappingDetails.defaultSkills);
                }
                // Remove existing User Defined Field Associations
                if (udfsMappingDetails.associatedUserDefinedFields.Any())
                {
                    Db.UDFS_Mapping_Field_Value_Associations.RemoveRange(udfsMappingDetails.associatedUserDefinedFields);
                }

                return udfsMappingDetails.udfsMapping;
            }
            else
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No UDFS mapping with roleId {mappingId}");
            }
        }
        [DoesUserHasAdminContext]
        [HttpGet, Route("api/admin/deleteUDFSMapping/{mappingId}")]
        public bool deleteUDFSMapping(int mappingId)
        {
            var udfsMappingToRemove = this.removeExistingReferencesToUDFSMapping(mappingId);
            Db.User_Defined_Fields_Skills_Mapping.Remove(udfsMappingToRemove);
            Db.SaveChanges();
            return true;
        }

        #endregion

        #region Feedback Survey Templates

        [HttpGet, Route("api/admin/getFeedbackSurveyTemplateDefinitions")]
        public List<SurveyTemplate> getFeedbackSurveyTemplateDefinitions()
        {
            var templates = (from template in Db.Feedback_Collection
                             select new SurveyTemplate
                             {
                                 feedbackId = template.Feedback_Id,
                                 feedbackName = template.Feedback_Name,
                                 contextType = template.Feedback_Context_Type,
                                 contextId = template.Feedback_Context_Id,
                                 surveyId = template.Survey_Id,
                                 surveyMetaData = template.Survey_MetaData
                             }).ToList();
            return templates;
        }

        [HttpGet, Route("api/admin/saveFeedbackSurveyTemplate")]
        public SurveyTemplate saveFeedbackSurveyTemplate(SurveyTemplateRequestDTO saveRequest)
        {
            var webClient = AppHelpers.getWebClientForTypeForm();
            foreach (var field in saveRequest.feedbackSurveyRequest.fields)
            {
                if (field.type == "group")
                {
                    var fields = new List<dynamic>();
                    foreach (var question in field.properties.fields)
                    {
                        fields.Add(new
                        {
                            properties = (question.properties == null) ? new { description = "" } : question.properties,
                            title = question.title,
                            type = question.type,
                            validations = (question.validations == null) ? new { required = true } : question.validations
                        });
                    }
                    if (field.validations == null)
                    {
                        field.validations = new { };
                    }
                    field.properties = new
                    {
                        show_button = false,
                        button_text = "",
                        fields = fields
                    };
                }
            }
            string payload = JsonConvert.SerializeObject(saveRequest.feedbackSurveyRequest);
            string response = webClient.UploadString(
                CustomConfigurationProvider.AppSettings("TypeFormUrl"), "POST", payload);
            ProviderSurvey moduleSurvey = JsonConvert.DeserializeObject<ProviderSurvey>(response);
            return saveFeedbackSurveyTemplateWithSettings(moduleSurvey.id, saveRequest);
        }

        private SurveyTemplate saveFeedbackSurveyTemplateWithSettings(string surveyId, SurveyTemplateRequestDTO saveRequest)
        {
            var feedBackCollection = Db.Feedback_Collection.Create();
            feedBackCollection.Feedback_Context_Type = saveRequest.lessonFeedback.contextType;
            feedBackCollection.Feedback_Context_Id = saveRequest.lessonFeedback.contextId;
            feedBackCollection.Feedback_Name = saveRequest.lessonFeedback.feedbackName;
            feedBackCollection.Survey_MetaData = saveRequest.lessonFeedback.surveyMetaData;
            feedBackCollection.Survey_Id = surveyId;
            feedBackCollection.Updated_On = DateTime.UtcNow;
            Db.Feedback_Collection.Add(feedBackCollection);
            Db.SaveChanges();
            return new SurveyTemplate
            {
                feedbackId = feedBackCollection.Feedback_Id,
                feedbackName = feedBackCollection.Feedback_Name,
                contextType = feedBackCollection.Feedback_Context_Type,
                contextId = feedBackCollection.Feedback_Context_Id,
                previewUrl = string.Format("{0}{1}?__dangerous-disable-submissions", CustomConfigurationProvider.AppSettings("TypeFormWebUrl"), surveyId),
                surveyId = surveyId,
                surveyMetaData = feedBackCollection.Survey_MetaData
            };
        }


        #endregion

        #region Certifications-related

        [HttpGet, Route("api/admin/getCertificationDesigns")]
        public List<CertificateDesign> getCertificationDesigns()
        {
            var certificateDesigns = (from design in Db.Certificate_Designs
                                      select new CertificateDesign
                                      {
                                          name = design.Template_Name,
                                          templateId = design.Template_Id,
                                          thumbnailImageUrl = design.Thumbnail_Image_Url,
                                          templateUrl = design.Template_Url,
                                          designConfiguration = design.Design_Configuration,
                                          updatedOn = design.Updated_On
                                      }).ToList();
            var ioHelper = AppHelpers.getIoHelper();
            foreach (var design in certificateDesigns)
            {
                var designConfig = JsonConvert.DeserializeObject<CertificateDesignConfiguration>(design.designConfiguration);
                if (!string.IsNullOrEmpty(designConfig.logoImageUrl) && !(designConfig.logoImageUrl.IndexOf(",") > 0))
                {
                    designConfig.logoImageUrl = ioHelper.getSharedAccessUrl(designConfig.logoImageUrl);
                }
                if (!string.IsNullOrEmpty(designConfig.signatureImageUrl) && !(designConfig.signatureImageUrl.IndexOf(",") > 0))
                {
                    designConfig.signatureImageUrl = ioHelper.getSharedAccessUrl(designConfig.signatureImageUrl);
                }
                if (!string.IsNullOrEmpty(designConfig.backgroundImageUrl) && !(designConfig.backgroundImageUrl.IndexOf(",") > 0))
                {
                    designConfig.backgroundImageUrl = ioHelper.getSharedAccessUrl(designConfig.backgroundImageUrl);
                }
                design.designConfiguration = JsonConvert.SerializeObject(designConfig);
            }
            return certificateDesigns;
        }

        [HttpPost, Route("api/admin/saveCertificationDesign/{templateId}")]
        public bool SaveCertificationDesign(int templateId, CertificateDesign saveRequest)
        {
            // Throw error if the template name already exists
            var isDuplicateTemplateName = (from certificateDesign in Db.Certificate_Designs
                                           where certificateDesign.Template_Name == saveRequest.name.Trim()
                                                 && certificateDesign.Template_Id != templateId
                                           select certificateDesign).Any();

            if (isDuplicateTemplateName)
            {
                throw APIResponseErrors.DIS_Certificate_001.CustomException(HttpStatusCode.NotAcceptable);
            }

            if (saveRequest.name.Length > 30)
            {
                throw APIResponseErrors.DIS_Certificate_002.CustomException(HttpStatusCode.NotAcceptable);
            }

            var designConfiguration = JsonConvert.DeserializeObject<CertificateDesignConfiguration>(saveRequest.designConfiguration);
            var ioHelper = AppHelpers.getIoHelper();
            var blobUrl = _apiEnvironmentHelper.GetEnvironment().BlobURL;
            var StorageContainerName = CustomConfigurationProvider.AppSettings("publicContainer");
            var defaultTemplateUrl = $"{blobUrl}/{StorageContainerName}/appassets/CertificateTemplates/PDF/Certificate1.pdf";

            DbModels.Certificate_Designs certificateConfig;

            if (templateId == 0)
            {
                int nextTemplateId = Db.Certificate_Designs.Max(x => (int?)x.Template_Id) ?? 0;
                designConfiguration.isConfiguredByBuilder = true;
                
                certificateConfig = new DbModels.Certificate_Designs
                {
                    Template_Name = saveRequest.name.Trim(),
                    Design_Configuration = JsonConvert.SerializeObject(designConfiguration),
                    Template_Id = nextTemplateId + 1,
                    Template_Url = defaultTemplateUrl,
                    Thumbnail_Image_Url = ""
                };

                Db.Certificate_Designs.Add(certificateConfig);
                Db.SaveChanges();

                templateId = certificateConfig.Template_Id;
            }
            else
            {
                certificateConfig = Db.Certificate_Designs.FirstOrDefault(x => x.Template_Id == templateId);
                if (certificateConfig == null) return false;
            }

            if (!string.IsNullOrEmpty(certificateConfig.Design_Configuration))
            {
                var oldConfig = JsonConvert.DeserializeObject<CertificateDesignConfiguration>(certificateConfig.Design_Configuration);

                if (!string.IsNullOrEmpty(oldConfig.logoImageUrl) && designConfiguration.logoImageUrl.StartsWith("http"))
                    designConfiguration.logoImageUrl = oldConfig.logoImageUrl;

                if (!string.IsNullOrEmpty(oldConfig.signatureImageUrl) && designConfiguration.signatureImageUrl.StartsWith("http"))
                    designConfiguration.signatureImageUrl = oldConfig.signatureImageUrl;

                if (!string.IsNullOrEmpty(oldConfig.backgroundImageUrl) && !string.IsNullOrEmpty(designConfiguration.backgroundImageUrl) && designConfiguration.backgroundImageUrl.StartsWith("http"))
                    designConfiguration.backgroundImageUrl = oldConfig.backgroundImageUrl;
            }
            var certificateConfigToUpdate = (from certificateDesign in Db.Certificate_Designs
                                     where certificateDesign.Template_Id == templateId
                                     select new CertificateDesign
                                     {
                                         templateId = certificateDesign.Template_Id,
                                         designConfiguration = certificateDesign.Design_Configuration,
                                         name = certificateDesign.Template_Name,
                                         templateUrl = certificateDesign.Template_Url,
                                         thumbnailImageUrl = certificateDesign.Thumbnail_Image_Url
                                     }).FirstOrDefault();
            designConfiguration.uniqueId = $"{userId}-{templateId}-{DateTime.UtcNow.ToString("yyyy-MM-dd-HH-mm-ss")}";

            if (!string.IsNullOrEmpty(designConfiguration.logoImageUrl) &&
                !designConfiguration.logoImageUrl.StartsWith("http") &&
                AppHelpers.isBase64String(designConfiguration.logoImageUrl))
            {
                var fileName = $"{dbPointer}_Certificate_{templateId}_logo.png".Replace(" ", "");
                designConfiguration.logoImageUrl = saveBase64Files(designConfiguration.logoImageUrl, fileName);
            }

            if (!string.IsNullOrEmpty(designConfiguration.signatureImageUrl) &&
                !designConfiguration.signatureImageUrl.StartsWith("http") &&
                AppHelpers.isBase64String(designConfiguration.signatureImageUrl))
            {
                var fileName = $"{dbPointer}_Certificate_{templateId}_signature.png".Replace(" ", "");
                designConfiguration.signatureImageUrl = saveBase64Files(designConfiguration.signatureImageUrl, fileName);
            }

            if (!string.IsNullOrEmpty(designConfiguration.backgroundImageUrl) &&
                !designConfiguration.backgroundImageUrl.StartsWith("http") &&
                AppHelpers.isBase64String(designConfiguration.backgroundImageUrl))
            {
                var fileName = $"{dbPointer}_Certificate_{templateId}_background.png".Replace(" ", "");
                designConfiguration.backgroundImageUrl = saveBase64Files(designConfiguration.backgroundImageUrl, fileName);
            }
            
            var responseStream = DBEntityHelper.getCertificate(designConfiguration, certificateConfigToUpdate, dbPointer);

            MemoryStream pdfStreamCopy = new MemoryStream();
            responseStream.CopyTo(pdfStreamCopy);
            responseStream.Position = 0;
            pdfStreamCopy.Position = 0;

            string[] contentPaths = ioHelper.getContentFolderPath("", false, dbPointer, true);
            var folderPath = contentPaths[0];
            string fileSaveName = "Certificate.pdf";
            var savedFilePath = $"{folderPath}/{fileSaveName}";

            var filePath = AppHelpers.getIoHelper().getSharedAccessUrl(
                ioHelper.saveFile(savedFilePath, responseStream, MimeMapping.GetMimeMapping(fileSaveName), true));

            // Generate new thumbnail
            string timestamp = DateTime.UtcNow.ToString("yyyyMMddHHmmss");
            string imageFileName = $"Certificate_{templateId}";
            var thumbnailPath = AppHelpers.convertPdfToImageSync(pdfStreamCopy, imageFileName, dbPointer, "Certificate_images");

            var thumbnailImageUrl = ioHelper.getAbsoluteUrl(thumbnailPath, false);
            certificateConfig.Thumbnail_Image_Url = thumbnailImageUrl;

            certificateConfig.Template_Name = saveRequest.name.Trim();
            certificateConfig.Updated_On = DateTime.UtcNow;
            certificateConfig.Design_Configuration = JsonConvert.SerializeObject(designConfiguration);
            Db.SaveChanges();

            return true;
        }

        private string saveBase64Files(string base64String, string fileName)
        {
            var folderName = "CertificateAssets";
            return AppHelpers.saveDataUriToFile(base64String, folderName, new Size(0, 0), fileName, true);
        }

        [HttpPost, Route("api/admin/saveCertificateGradeSettings")]
        public bool saveCertificateGradeSettings(List<CertificateDesign> certificateDesigns)
        {
            var templates = certificateDesigns.Select(a => a.templateId).ToList();
            var certificateConfigs = (from certificateDesign in Db.Certificate_Designs where templates.Contains(certificateDesign.Template_Id) select certificateDesign).ToList();

            if (certificateConfigs.Count > 0)
            {
                foreach (var certificateConfig in certificateConfigs)
                {
                    var updatedCertificateDesignConfig = certificateDesigns.Where(a => a.templateId == certificateConfig.Template_Id).FirstOrDefault();
                    if (updatedCertificateDesignConfig != null)
                    {
                        certificateConfig.Design_Configuration = updatedCertificateDesignConfig.designConfiguration;
                    }
                }
                Db.SaveChanges();
                return true;
            }
            return false;
        }


        [HttpGet, Route("api/admin/cloneCertificateAndAssignToCourse/{courseId}/{templateId}")]
        public CertificateDesign cloneCertificateAndAssignToCourse(int courseId, int templateId)
        {
            var templateRecords = (from certificate in Db.Certificate_Designs select certificate).ToList();
            var deletedTemplateIds = (from certificate in Db.Certificate_Designs_DELETED select certificate.Template_Id).ToList();
            var templateIds = templateRecords.Select(a => a.Template_Id).ToList();
            List<int> allTemplateRecordIds = new List<int>(deletedTemplateIds);
            allTemplateRecordIds.AddRange(templateIds);
            if (templateRecords.Count > 0)
            {
                var courseCertificatesCount = 0;
                templateRecords.ForEach(template =>
                {
                    var templateDesignConfig = JsonConvert.DeserializeObject<CertificateDesignConfiguration>(template.Design_Configuration);
                    if (templateDesignConfig.courseId == courseId)
                    {
                        courseCertificatesCount += 1;
                    }
                });

                var templateRecord = new Certificate_Designs();
                if (templateId == 0)
                {
                    templateRecord = templateRecords.FirstOrDefault();
                }
                else
                {
                    templateRecord = templateRecords.Where(a => a.Template_Id == templateId).FirstOrDefault();
                }

                var designConfig = JsonConvert.DeserializeObject<CertificateDesignConfiguration>(templateRecord.Design_Configuration);
                designConfig.courseId = courseId;
                designConfig.heading = designConfig.heading;
                designConfig.isConfigured = true;
                designConfig.grades = new List<string>();
                var courseCertificate = Db.Certificate_Designs.Create();
                courseCertificate.Design_Configuration = JsonConvert.SerializeObject(designConfig);
                courseCertificate.Template_Name = $"{designConfig.heading} ({courseCertificatesCount + 1})";
                courseCertificate.Template_Url = templateRecord.Template_Url;
                courseCertificate.Template_Id = allTemplateRecordIds.Max() + 1; //TODO: Need to make the tamplate_id columns as identity in certificate_designs table 
                courseCertificate.Thumbnail_Image_Url = templateRecord.Thumbnail_Image_Url;
                Db.Certificate_Designs.Add(courseCertificate);
                Db.SaveChanges();
                var ioHelper = AppHelpers.getIoHelper();
                if (!string.IsNullOrEmpty(designConfig.logoImageUrl) && !(designConfig.logoImageUrl.IndexOf(",") > 0))
                {
                    designConfig.logoImageUrl = ioHelper.getSharedAccessUrl(designConfig.logoImageUrl);
                }
                if (!string.IsNullOrEmpty(designConfig.signatureImageUrl) && !(designConfig.signatureImageUrl.IndexOf(",") > 0))
                {
                    designConfig.signatureImageUrl = ioHelper.getSharedAccessUrl(designConfig.signatureImageUrl);
                }
                return new CertificateDesign
                {
                    designConfiguration = JsonConvert.SerializeObject(designConfig),
                    name = courseCertificate.Template_Name,
                    templateId = courseCertificate.Template_Id,
                    templateUrl = courseCertificate.Template_Url,
                    thumbnailImageUrl = courseCertificate.Thumbnail_Image_Url
                };
            }
            return null;
        }



        [HttpPost, Route("api/admin/generateCertificatePreview/{templateId}")]
        public string generateCertificatePreview(int templateId, CertificateDesignConfiguration certificateDesignConfiguration)
        {
            var certificateConfig = (from certificateDesign in Db.Certificate_Designs
                                     where certificateDesign.Template_Id == templateId
                                     select new CertificateDesign
                                     {
                                         templateId = certificateDesign.Template_Id,
                                         designConfiguration = certificateDesign.Design_Configuration,
                                         name = certificateDesign.Template_Name,
                                         templateUrl = certificateDesign.Template_Url,
                                         thumbnailImageUrl = certificateDesign.Thumbnail_Image_Url
                                     }).FirstOrDefault();
            var designConfig = JsonConvert.DeserializeObject<CertificateDesignConfiguration>(certificateConfig.designConfiguration);
            var bodyText = certificateDesignConfiguration.body;

            bodyText = bodyText.Replace("{userName}", "John Doe").Replace("{moduleName}", "Advanced Concepts").Replace("{Arabic Name}", "اختبار التطبيق").Replace("{completionDate}", DateTime.UtcNow.ToString(designConfig.GetDateFormat()));
            certificateDesignConfiguration.body = bodyText;
            certificateDesignConfiguration.uniqueId = "24895-4085-2019-12-30"; // <UserId-ModuleId-ModuleCompletionDate.format('yyyy-mm-dd')>
            certificateDesignConfiguration.backgroundImageUrl = designConfig.backgroundImageUrl;
            if (designConfig.isCertificateExpiryEnabled)
            {
                var expiryDate = DateTime.UtcNow.AddDays(100);
                var certificateExpiryText = designConfig.certificateExpiry.Replace(
                    "{certificateExpiry}",
                    expiryDate.ToString(designConfig.GetDateFormat())
                );
                designConfig.certificateExpiry = certificateExpiryText;
            }
            var responseStream = DBEntityHelper.getCertificate(certificateDesignConfiguration, certificateConfig, dbPointer);
            var ioHelper = AppHelpers.getIoHelper();
            string[] contentPaths = ioHelper.getContentFolderPath("", false, dbPointer, true);
            var folderPath = contentPaths[0];
            string fileName = "Certificate.pdf";
            var savedFilePath = $"{folderPath}/{fileName}";
            var filePath = AppHelpers.getIoHelper().getSharedAccessUrl(ioHelper.saveFile(savedFilePath, responseStream, MimeMapping.GetMimeMapping(fileName), true));
            return filePath;
        }

        [HttpGet, Route("api/admin/deleteCertificate/{templateId}")]
        public bool deleteCertificate(int templateId)
        {
            var templateToDelete = (from template in Db.Certificate_Designs where template.Template_Id == templateId select template).FirstOrDefault();
            if (templateToDelete != null)
            {
                Db.Certificate_Designs.Remove(templateToDelete);
                Db.SaveChanges();
                return true;
            }
            return false;
        }


        [HttpPost, Route("api/admin/generateCertificateForUser")]
        public async Task<dynamic> generateCertificateForUser(CertificateRequestObject certificateRequestObject)
        {
            int certificateType = int.TryParse(Request.GetQueryString("certificateType"), out certificateType) ? certificateType : (int)UserCertificateTypes.INTERNAL_MODULE;
            int learnerUserId = int.TryParse(Request.GetQueryString("userId"), out learnerUserId) ? learnerUserId : userId;
            var ioHelper = AppHelpers.getIoHelper();
            bool canCreateCertificate = true;
            bool isCertificateAvailable = false;

            isCertificateAvailable = certificateType == (int)UserCertificateTypes.EXTERNAL || certificateRequestObject.gradeBookId > 0 ? true : DBEntityHelper.isCertificateEnabled(certificateRequestObject.courseId, certificateType, Db);
            if (!isCertificateAvailable)
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.BadRequest)
                {
                    Content = new StringContent("{ \"errorCode\": \"Certificate_Not_Found\", \"message\": \"Certificate Not found for the given request\" }", Encoding.UTF8, "application/json")
                });
            }
            if (certificateType == (int)UserCertificateTypes.INTERNAL_MODULE && certificateRequestObject.gradeBookId == 0)
            {
                var isUserCompleted = (from userModule in Db.Module_Audiences
                                       where userModule.Module_ID == certificateRequestObject.courseId && userModule.User_Id == learnerUserId && userModule.Is_Complete
                                       select userModule.User_Id).Any();
                canCreateCertificate = isUserCompleted;
            }
            else if (certificateType == (int)UserCertificateTypes.JOURNEY)
            {
                var isCompleted = DBEntityHelper.getJourneyUserStatus(certificateRequestObject.courseId, true, Db).Any();
                canCreateCertificate = isCompleted;
            }
            else if ((certificateType == (int)UserCertificateTypes.OJT))
            {
                var isOjtCompleted = DBEntityHelper.isOjtCompleted(certificateRequestObject.courseId,learnerUserId, Db);
                canCreateCertificate = isOjtCompleted;
            }
            if (!canCreateCertificate)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.MethodNotAllowed, "User_Not_Completed", $"User have not Completed the entity to generate Certificate");
            }
            var response = await DBEntityHelper.generateCertificateForUser(Db, learnerUserId, dbPointer, certificateRequestObject, false, certificateType);
            if (response == null)
            {
                throw new HttpResponseException(new HttpResponseMessage(HttpStatusCode.BadRequest)
                {
                    Content = new StringContent("{ \"errorCode\": \"Certificate_Not_Found\", \"message\": \"Certificate Not found for the given request\" }", Encoding.UTF8, "application/json")
                });
            }
            var imagePath = ioHelper.getAbsoluteUrl(response.imagePath, false); // Converting to absolute URL to download in Mobile app
            return new { response.pdfPath, imagePath };
        }

        private dynamic getUserCertificateObjectForPreview(int moduleId, int certificateType, MinimalisticUser user, dynamic certificateRequestObject)
        {
            if (certificateType == (int)UserCertificateTypes.JOURNEY)
            {
                var journeyRecord = Db.Learner_Journeys.Find(moduleId);
                return new
                {
                    moduleType = 100, // Denoting the journey
                    userFirstName = user.FirstName,
                    userLastName = user.LastName,
                    moduleId,
                    moduleName = journeyRecord.Journey_Name,
                    completedOn = DateTime.UtcNow,
                    moduleMetaData = journeyRecord.Journey_MetaData
                };
            }else if(certificateType == (int)UserCertificateTypes.OJT)
            {
                var ojtRecord = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetOJTDetails), queries =>
                {
                    return _dapperHelper.Query<OJTUserCompletion>(queries, new { ojtId = moduleId }, dbPointer);
                });
                if(ojtRecord != null)
                {
                    return new
                    {
                        moduleType = 101, // Denoting the OJT
                        userFirstName = user.FirstName,
                        userLastName = user.LastName,
                        moduleId,
                        moduleName = ojtRecord.ojtName,
                        completedOn = DateTime.UtcNow,
                        moduleMetaData = ojtRecord.metaData
                    };
                }
                return null;
            }
            else
            {
                if(moduleId > 0)
                {
                    var moduleRecord = Db.Modules.Find(moduleId);
                    if(moduleRecord == null)
                    {
                        throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "Module_Not_Found","Invalid module id.");
                    }
                    return new
                    {
                        moduleId,
                        moduleType = moduleRecord.Module_Type,
                        userFirstName = user.FirstName,
                        userLastName = user.LastName,
                        moduleName = moduleRecord.Module_Name,
                        completedOn = Convert.ToDateTime(certificateRequestObject.completedOnString.ToString()),
                        moduleMetaData = moduleRecord.Module_Metadata
                    };
                }
                else
                {
                    return new
                    {
                        moduleId,
                        moduleType = (int) certificateRequestObject.moduleType,
                        userFirstName = user.FirstName,
                        userLastName = user.LastName,
                        moduleName = Convert.ToString(certificateRequestObject.courseName),
                        completedOn = Convert.ToDateTime(certificateRequestObject.completedOnString.ToString()),
                        moduleMetaData = ""
                    };
                }
            }
        }

        [HttpPost, Route("api/admin/generateCertificateForPreview")]
        public dynamic generateCertificateForPreview([FromBody] dynamic certificateRequestObject, [FromUri] int? selectedCertificateDesign = null)
        {
            int certificateType = int.TryParse(Request.GetQueryString("certificateType"), out certificateType) ? certificateType : (int)UserCertificateTypes.INTERNAL_MODULE;
            int moduleId = certificateRequestObject.courseId == null ? 0 : (int)certificateRequestObject.courseId;
            int userIdToGenerateCertificate = certificateRequestObject.userId != null ? (int)certificateRequestObject.userId : userId;
            if (moduleId == 0)
            {
                if (String.IsNullOrEmpty(Convert.ToString(certificateRequestObject.courseName)))
                {
                    return Request.CreateErrorResponse(HttpStatusCode.BadRequest, "'courseName' attribute is required when 'courseId' is not supplied");
                }
                if (certificateRequestObject.moduleType == null)
                {
                    return Request.CreateErrorResponse(HttpStatusCode.BadRequest, "'moduleType' attribute is required when 'courseId' is not supplied");
                }
            }
            if (!String.IsNullOrEmpty(Convert.ToString(certificateRequestObject.completedOnString)))
            {
                try
                {
                    Convert.ToDateTime(certificateRequestObject.completedOnString.ToString());
                }
                catch
                {
                    return Request.CreateErrorResponse(HttpStatusCode.BadRequest, "Invalid date format supplied on `completedOnString`");
                }
            }
            else
            {
                certificateRequestObject.completedOnString = DateTime.UtcNow.ToString();
            }
            
            var user = DBEntityHelper.getLoggedInUser(userIdToGenerateCertificate, Db);
            var certificateObject = getUserCertificateObjectForPreview(moduleId, certificateType, user, certificateRequestObject);
            var templateSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.MODULE_CERTIFICATE_PREFERENCES, Db);
            if (templateSetting != null)
            {
                var templateObject = JsonConvert.DeserializeObject<List<ModuleTemplatesMapping>>(templateSetting.Setting_Value);
                var spTemplate = templateObject.Where(a => a.moduleType == certificateObject.moduleType).FirstOrDefault();
                var templateId = 0;
                if (selectedCertificateDesign.HasValue && selectedCertificateDesign.Value != 0)
                {
                    templateId = selectedCertificateDesign.Value;
                }
                else
                {
                    if (!string.IsNullOrEmpty(certificateObject.moduleMetaData))
                    {
                        if (certificateType == (int)UserCertificateTypes.OJT)
                        {
                            var ojtMetaData = JsonConvert.DeserializeObject<OJTMetaData>(certificateObject.moduleMetaData);
                            if (ojtMetaData.certificateDesignId != 0)
                            {
                                templateId = ojtMetaData.certificateDesignId;
                            }
                        }
                        else
                        {
                            var metaData = JsonConvert.DeserializeObject<ClassRoomMetaData>(certificateObject.moduleMetaData);
                            if (metaData.selectedCertificateDesign != 0)
                            {
                                templateId = metaData.selectedCertificateDesign;
                            }
                            else
                            {
                                templateId = spTemplate.preferredCertificateDesignIds[0];
                            }
                        }
                    }
                    else
                    {
                        if (spTemplate != null && spTemplate.preferredCertificateDesignIds.Count > 0)
                        {
                            templateId = spTemplate.preferredCertificateDesignIds[0];
                        }
                        else
                        {
                            throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "Certificate_Not_Found", $"Certificate Not found for the given request");
                        }
                    }
                }
                var certificateDesignRecord = (from certificateDesign in Db.Certificate_Designs
                                               where certificateDesign.Template_Id == templateId
                                               select new CertificateDesign
                                               {
                                                   templateId = certificateDesign.Template_Id,
                                                   designConfiguration = certificateDesign.Design_Configuration,
                                                   name = certificateDesign.Template_Name,
                                                   templateUrl = certificateDesign.Template_Url,
                                                   thumbnailImageUrl = certificateDesign.Thumbnail_Image_Url
                                               }).FirstOrDefault();

                string userFullName = $"{user.FirstName} {user.LastName}";
                if(certificateDesignRecord == null)
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "Certificate_Not_Found", $"Certificate Not found for the given request");
                }
                var responseStream = DBEntityHelper.generateModuleCertificate(Db, certificateObject, userId, certificateDesignRecord);
                var certificateName = $"Certificate-{certificateObject.moduleName}-{userFullName}";
                if (responseStream != null)
                {
                    var ioHelper = AppHelpers.getIoHelper();
                    string[] contentPaths = ioHelper.getContentFolderPath("", true, dbPointer, true);
                    var folderPath = contentPaths[0];
                    string fileName = $"{AppHelpers.Slugify(certificateName)}.pdf";
                    var savedFilePath = $"{folderPath}/Certificates/{fileName}";
                    var filePath = AppHelpers.getIoHelper().getSharedAccessUrl(ioHelper.saveFile(savedFilePath, responseStream, MimeMapping.GetMimeMapping(fileName), true));
                    var imagePath = AppHelpers.convertPdfToImage(responseStream, fileName.Substring(0, fileName.LastIndexOf(".")), dbPointer, "Certificate_images");
                    return new
                    {
                        pdfPath = filePath,
                        imagePath
                    };
                }
                else
                {
                    return null;
                }
            }
            else
            {
                return null;
            }
        }

        [HttpGet, Route("api/admin/sendCertificatesZipEmail")]

        public bool sendCertificatesZipEmail([FromUri] UserCertificateRequest userCertificate, [FromUri] bool canIncludeExternalCertificate = false)
        {
            var serviceBusQueuePayload = new FileZipDownloadRequest
            {
                dbPointer = dbPointer,
                adminUserId = userId,
                downloadEntityId = 0,
                downloadEntityName = "Certificates",
                downloadEntityType = (int)ZipDownloadTypes.CERTIFICATES,
                canIncludeExternalCertificate = canIncludeExternalCertificate,
                userCertificateRequest = userCertificate
            };
            DBEntityHelper.generatePayloadAndAddServiceQueue(serviceBusQueuePayload, "attachmentsdownloadqueue");
            return true;
        }


        #endregion

        [HttpGet, Route("api/admin/getIntelligentImageRecommedations")]
        public object getRecommendedImages(String description, String page, String itemsPerpage)
        {

            string url = string.Format("{0}?query={1}&per_page={2}&page={3}", CustomConfigurationProvider.AppSettings("PexelServiceUrl"), description, itemsPerpage, page);
            WebClient webClient = new WebClient
            {
                Headers =
                {
                    ["Authorization"] = CustomConfigurationProvider.AppSettings("PexelServiceKey")
                },
                Encoding = Encoding.UTF8
            };
            string response = "";
            try
            {
                response = webClient.DownloadString(url);
            }
            catch (WebException webEx)
            {
                LogHelper.logError($"Error when attempting to get image recommendations from url -  '{url}'", webEx);
                return new
                {
                    photos = new string[] { }
                };
            }
            var pexelResponses = JsonConvert.DeserializeObject<PexelStockImages>(response);

            return pexelResponses;
        }

        [DoesUserHasAdminContext]
        [HttpGet, Route("api/admin/getManagerTypeDefinitions")]
        public List<ManagerTypeDefinition> getManagerTypeDefinitions()
        {
            return DBEntityHelper.getManagerTypeDefinitions(Db);
        }

        [DoesUserHasAdminContext]
        [HttpGet, Route("api/admin/getReportBuilderAccessToken")]
        public String getReportBuilderAccessToken()
        {
            var systemConfiguration = DBEntityHelper.getSystemConfiguration(Db);
            if (systemConfiguration.ReportBuilderConfiguration?.IsEnabled == true)
            {
                string url = $"{ systemConfiguration.ReportBuilderConfiguration?.ApiUrl}v1/sessions/token?userId={userId}";
                WebClient webClient = new WebClient
                {
                    Headers =
                {
                    ["x-api-key"] = systemConfiguration.ReportBuilderConfiguration.ApiKey
                },
                    Encoding = Encoding.UTF8
                };
                string response = "";
                try
                {
                    response = webClient.DownloadString(url);
                }
                catch (WebException webEx)
                {
                    LogHelper.logError($"Error when attempting to get access token from url -  '{url}'", webEx, null, dbPointer);
                    return null;
                }
                return response;
            }
            return null;
        }

        [DoesUserHasAdminContext]
        [HttpGet, Route("api/admin/checkAuthenticatedAdminUser")]
        public IHttpActionResult checkAuthenticatedAdminUser()
        {
            return Ok(new { status = "success" });
        }

        [HttpGet, Route("api/admin/getModuleAudienceCopyLastUpdated")]
        public DateTime? getModuleAudienceCopyLastUpdated()
        {
            try
            {
                DateTime cachedTime = Convert.ToDateTime(RedisHelper.getItem($"{dbPointer.ToLower()}~moduleAudienceCopyLastUpdated"));
                if(cachedTime.Equals(DateTime.MinValue))
                {
                    return null;
                }
                return cachedTime;

            }
            catch(Exception e)
            {
                LogHelper.logError("Error while fetching moduleAudienceCopyLastUpdated from Redis Cache", e, null, dbPointer);
                return null;
            }
            
        }

        [DoesUserHasAdminContext]
        [HttpGet, Route("api/admin/getPaymentDueDate")]
        public async Task<string> getPaymentDueDate()
        {
            return await _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetPaymentOverdue), queries =>
            {
                return _dapperHelper.QueryAsync<string>(queries, dbPointer: dbPointer);
            });
        }
    }
}
