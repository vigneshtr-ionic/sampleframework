using System;
using System.Collections.Generic;
using System.Linq;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.AppClasses.Enums;
using System.Data;
using System.Web.Http;
using WebApiService.DTOs;
using WebApiService.Models;
using WebApiService.DTOs.Common;
using System.Configuration;
using WebApiService.DTOs.LiveAPI;
using WebApiService.DTOs.Admin;
using Newtonsoft.Json;
using System.Data.SqlClient;
using WebApiService.DTOs.Notification;
using WebApiService.AppClasses.Observables;
using WebApiService.AppClasses.Notification;
using WebApiService.DbModels;
using WebApiService.AppClasses.Authorization;
using System.Threading.Tasks;
using Microsoft.Ajax.Utilities;
using WebApiService.DTOs.MyJourney;
using WebApiService.DTOs.Teams;
using WebApiService.DTOs.Buzz;
using System.Web;
using WebApiService.DTOs.LearnerWallet;
using Dapper;
using WebApiService.Models.TodoFilters;
using System.Net.Http;
using WebApiService.Models.UserSession;
using System.Data.Linq.SqlClient;
using System.Runtime.Remoting.Messaging;
using WebGrease.Css.Extensions;
using System.Net;
using System.Text;
using WebApiService.AppClasses.ApiAccess;
using WebApiService.AppClasses.Authorization.Skill;
using WebApiService.AppClasses.Helpers.LiveHelpers;
using WebApiService.AppClasses.Authorization.User;
using WebApiService.AppClasses.Recommendations;
using Amazon.SimpleEmail;
using Amazon;
using WebApiService.AppClasses.Notification.emailtemplatehandlers;
using WebApiService.AppClasses.Helpers.mooc;
using Newtonsoft.Json.Linq;
using System.Text.RegularExpressions;
using WebApiService.DTOs.Admin.EmailSettings;
using DisprzCommonLibrary.Models.Enums;
using WebApiService.AppClasses.Helpers.UserHelpers;
using EmailTypePreference = DisprzCommonLibrary.Models.EmailTypePreference;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using WebApiService.Utils;
using DisprzCommonLibrary.Dapper.Interface;
using WebApiService.App_Start;
using WebApiService.SQLFiles;
using WebApiService.AppClasses;
using DisprzCommonLibrary.Models.SearchService;

namespace WebApiService.Controllers.Corporate
{
    [SkilltronAuthFilter]
    public class LearningArchitectureController : AppApiController
    {

        #region Trainer-flow related
        [Obsolete]
        [DoesUserHasTrainerContext]        
        [HttpGet, Route("api/trainer/getTrainerLevelMeta")]
        public dynamic getTrainerLevelMeta()
        {
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            bool forSuperAdmin = currUser.doesUserhasAdminRights() && !DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            bool isSubAdmin = DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
            bool canAccessOtherJourneys = DBEntityHelper.canAccessOtherJourneys(userId, Db);
            var trainerJourneysCount = 0;
            var programCount = Db.Programs.Count(p => p.Program_Type == (int)ProgramTypes.WORKSPACE);
            var buzzPostsInfo = DBEntityHelper.getBuzzPostsForCorpUser(Db, userId, 0, (int)UserContexts.SKILLMASTER, 0, 1, new List<int>(), new List<int>(), dbPointer, 0, 0, 1, false);

            trainerJourneysCount = DBEntityHelper.getUserJourneysCount(Db, userId, forSuperAdmin, isSubAdmin, canAccessOtherJourneys);
            var microExperiencesCount = DBEntityHelper.getMicroExperiencesCount(Db, userId);

            return new
            {
                programCount,
                buzzCount = buzzPostsInfo.totalBuzzCount,
                trainerJourneysCount,
                microExperiencesCount
            };
        }
        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/trainer/getTrainerProgramLevelMeta")]
        public dynamic getTrainerProgramLevelMetalMeta(int programId)
        {
            //Getting Relevant Programs
            var programIdsRelevantToMe = (from skillmapping in Db.Skill_Users_Mapping
                                          where skillmapping.User_Id == userId &&
                                            skillmapping.User_Context_Id == (int)UserContexts.SKILLMASTER
                                          select skillmapping.Skills.Program_Id);
            var programMeta = (from program in Db.Programs
                               join program_category in Db.Program_Categories on program.Program_Category_Id equals program_category.Category_Id into programCategory
                               from category in programCategory.DefaultIfEmpty()
                               where program.Program_Id == programId
                               select new ProgramEntity
                               {
                                   programId = program.Program_Id,
                                   name = program.Program_Name,
                                   skillCount = Db.Skills.Count(skill => skill.Program_Id.Equals(programId)),
                                   description = program.Program_Description,
                                   imageUrl = program.Program_Image_Url,
                                   programCategoryId = program.Program_Category_Id,
                                   programCategoryName = category != null ? category.Category_Name : "",
                                   isAccessible = program.Program_Created_By == userId || programIdsRelevantToMe.Contains(program.Program_Id)
                               }).FirstOrDefault();
            if (programMeta != null && !String.IsNullOrEmpty(programMeta.imageUrl))
            {
                var ioHelper = AppHelpers.getIoHelper();
                programMeta.imageUrl = ioHelper.getAbsoluteUrl(programMeta.imageUrl, false);
            }

            var programBuzzPosts = DBEntityHelper.getBuzzPostsForCorpUser(Db, userId, programId, (int)UserContexts.SKILLMASTER, 0, 1, new List<int>(), new List<int>(), dbPointer, (int)BuzzShareTypes.PROGRAM_LEVEL, 0, 1, false);

            return new
            {
                programMeta,
                buzzCount = programBuzzPosts.totalBuzzCount
            };
        }
        /// <summary>
        /// Api for getting the skill details for the trainer 
        /// </summary>
        /// <param name="skillId"></param>
        /// <returns></returns>
        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/trainer/getTrainerSkillDetails")]
        public dynamic getTrainerSkillDetails(int skillId) 
        {
            var relevantSkillIds = (from skillsMapping in Db.Skill_Users_Mapping
                                    where skillsMapping.User_Id.Equals(userId)
                                    && skillsMapping.User_Context_Id.Equals((int)SkillEngagementTypes.SKILLMASTER)
                                    select skillsMapping.Skill_ID);

            var skill = (from skills in Db.Skills
                         join program in Db.Programs on skills.Program_Id equals program.Program_Id
                         where skills.Skill_ID == skillId
                         select new SkillEntity
                         {
                             skillId = skills.Skill_ID,
                             name = skills.Skill_Name,
                             description = skills.Skill_Description,
                             imageUrl = skills.Skill_Image_URL,
                             programName = program.Program_Name,
                             programId = program.Program_Id,
                             programCategoryId = program.Program_Category_Id,
                             disprzSkillId = skills.Disprz_Skill_Id,
                             isAccessible = skills.Skill_Created_By == userId || relevantSkillIds.Contains(skills.Skill_ID)
                         }).FirstOrDefault();

            var ioHelper = AppHelpers.getIoHelper();
            skill.imageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false);
            return new
            {
                skill = skill
            };
        }
        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/trainer/getTrainerSkillLevelMeta")]
        public async Task<dynamic> getTrainerSkillLevelMeta(int skillId)
        {
            var relevantSkillIds = (from skillsMapping in Db.Skill_Users_Mapping
                                    where skillsMapping.User_Id.Equals(userId)
                                    && skillsMapping.User_Context_Id.Equals((int)SkillEngagementTypes.SKILLMASTER)
                                    select skillsMapping.Skill_ID);

            int modulesCount;
            if (AppHelpers.IsMultiSkillTaggingEnabled(Db))
            {
                modulesCount = await DBEntityHelper.GetModuleCountForUserFromSkillMasterView(userId, skillId, dbPointer);
            }
            else
            {
                modulesCount = Db.Skill_Master_Modules_Accessibility_View.Count(s => s.Skill_Id == (int)skillId && s.User_Id == userId);
            }

            List<int> currentUserContextIds = (from skillUser in Db.Skill_Users_Mapping
                                               where skillUser.Skill_ID == skillId && skillUser.User_Id.Equals(userId)
                                                && skillUser.User_Context_Id.Equals((int)SkillEngagementTypes.SKILLMASTER)
                                               select skillUser.User_Context_Id).ToList();

            dynamic roleDetailsUnderSkill = getPermissionsAndEnrolledUsersForSkill(skillId, currentUserContextIds);
            List<UserPermission> permissions = new List<UserPermission>();
            int enrolledUsers = 0;

            if (roleDetailsUnderSkill != null)
            {
                permissions = roleDetailsUnderSkill.permissions != null ? roleDetailsUnderSkill.permissions : permissions;
                enrolledUsers = roleDetailsUnderSkill.enrolledUsersCount != null ? roleDetailsUnderSkill.enrolledUsersCount : enrolledUsers;
            }

            var skill = (from skills in Db.Skills
                         join program in Db.Programs on skills.Program_Id equals program.Program_Id
                         where skills.Skill_ID == skillId
                         select new SkillEntity
                         {
                             skillId = skills.Skill_ID,
                             name = skills.Skill_Name,
                             description = skills.Skill_Description,
                             imageUrl = skills.Skill_Image_URL,
                             programName = program.Program_Name,
                             programId = program.Program_Id,
                             programCategoryId = program.Program_Category_Id,
                             disprzSkillId = skills.Disprz_Skill_Id,
                             isAccessible = skills.Skill_Created_By == userId || relevantSkillIds.Contains(skills.Skill_ID)
                         }).FirstOrDefault();

            var ioHelper = AppHelpers.getIoHelper();
            skill.imageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false);
            var programBuzzPosts = DBEntityHelper.getBuzzPostsForCorpUser(Db, userId, skill.programId, (int)UserContexts.SKILLMASTER, 0, 1, new List<int> { skill.skillId }, new List<int>(), dbPointer, 3, 0, 1, false);

            var moduleTypeFilterForNewSearch = new FacetModel
            {
                FieldName = "type",
                Options = new List<FacetOptions> { new FacetOptions { Value = "artifacts", Label = "artifacts", Type = "normal" } }
            };

            var searchRequest = new SearchRequestModel
            {
                Term = "",
                Size = 0,
                Skip = 0,
                SortDirection = "asc",
                IncludeFacets = true,
                SortBy = "",
                Filters = new List<FacetModel>
                {
                    new FacetModel
                    {
                        FieldName = "skill_ids",
                        Options = new List<FacetOptions>
                        {
                            new FacetOptions { Value = $"cs-{skillId}", Type = "normal" }
                        },
                        IsTruncated = false
                    },
                    new FacetModel
                    {
                        FieldName = "type",
                        Options = new List<FacetOptions>
                        {
                            new FacetOptions { Value = "artifact", Label = "artifacts", Type = "normal" }
                        },
                        IsTruncated = false
                    }
                }
            };
            var learningItems = DBEntityHelper.getLearningItemTrainerSearchResult(searchRequest, dbPointer, accessTokenString);
            return new
            {
                modulesCount = modulesCount,
                enrolledUsersCount = enrolledUsers,
                skill = skill,
                permissionIds = permissions,
                buzzCount = programBuzzPosts.totalBuzzCount,
                artefactsCount = learningItems.Total
            };
        }

        private dynamic getPermissionsAndEnrolledUsersForSkill(int skillId, List<int> contextIds)
        {
            var skillRoleNames = (from skillUserMapping in Db.Skill_Users_Mapping
                                  where skillUserMapping.Skill_ID == skillId
                                  && skillUserMapping.User_Id.Equals(userId) &&
                                  skillUserMapping.User_Context_Id.Equals((int)SkillEngagementTypes.SKILLMASTER)
                                  select skillUserMapping.Skill_User_Role_Name).ToList();

            var rolesList = (from rolePermission in Db.Constants_Role_Permissions
                             join userRole in Db.User_Roles
                                 on rolePermission.User_Role_Permission_Id equals userRole.User_Role_Permission_Id
                             where contextIds.Contains(rolePermission.User_Role_Permission_Context_Id)
                                   && skillRoleNames.Contains(userRole.User_Role_Name) &&
                                   rolePermission.User_Role_Permission_Level == "Skill" &&
                                   rolePermission.User_Role_Permission_Segment == "Corporate"
                             select new
                             {
                                 //userRole.User_Role_Name,
                                 rolePermission.User_Role_Permission_Id,
                                 rolePermission.User_Role_Permission_Name,
                                 userRole.User_Role_Context_Metadata
                             }).Distinct().ToList();

            List<UserPermission> permissions = new List<UserPermission>();

            foreach (var role in rolesList)
            {
                permissions.Add(new UserPermission
                {
                    permissionId = role.User_Role_Permission_Id,
                    permissionName = role.User_Role_Permission_Name,
                    permissionMetaData = role.User_Role_Context_Metadata
                });
            }

            var enrolledUsersCount = (from skillUser in Db.getAdminRestrictedSkillUsersMappingInclusive(userId)
                                      where skillUser.Skill_ID == skillId
                                      select skillUser.User_Id).Distinct().Count();

            return new
            {
                permissions,
                enrolledUsersCount = enrolledUsersCount
            };
        }

        #endregion

        #region Program-related
        [DoesUserHasTrainerOrAdminContext]
        [HttpGet, Route("api/program/getProgramsForTrainer")]
        public dynamic getProgramsForTrainer(string programIds = "")
        {
            CommonResultSetParameters queryParams = getCommonResultSetParameters();
            var programsListForTrainer = DBEntityHelper.getprogramsListForTrainer(queryParams, userId, Db, false, programIds);
            return new
            {
                programs = programsListForTrainer.programs,
                onlyMeCount = programsListForTrainer.onlyMeCount,
                programFacets = programsListForTrainer.programFacets,
                totalCount = programsListForTrainer.totalCount,
                relevantProgramsCount = programsListForTrainer.relevantProgramsCount,
                othersCount = programsListForTrainer.othersCount,
                searchCount = programsListForTrainer.searchCount
            };
        }

        #endregion

        #region Skill-related
        [DoesUserHasTrainerOrAdminContext]
        [HttpGet, Route("api/skill/getSkillsForTrainer")]
        public dynamic getSkillsForTrainer(int programId, string programIds = "")
        {
            CommonResultSetParameters queryParams = getCommonResultSetParameters();
            var skillsListForTrainer = DBEntityHelper.getSkillsListForTrainer(queryParams, userId, Db, false, programId, programIds);
            return new
            {
                skills = skillsListForTrainer.skills,
                onlyMeCount = skillsListForTrainer.onlyMeCount,
                skillFacets = skillsListForTrainer.skillFacets,
                totalCount = skillsListForTrainer.totalCount,
                relevantSkillsCount = skillsListForTrainer.relevantSkillsCount,
                othersCount = skillsListForTrainer.othersCount,
                searchCount = skillsListForTrainer.searchCount
            };


        }

        private IQueryable<SkillEntity> getSkillsSearchQuery(List<string> searchWords, float searchScore, List<int> programIds, bool isProgramFilter)
        {
            var skillSearchQuery = (from skill in Db.Skills
                                    join program in Db.Programs on skill.Program_Id equals program.Program_Id
                                    where (searchWords.Any(s => skill.Skill_Name.ToLower().Contains(s.ToLower())))
                                    select new SkillEntity
                                    {
                                        skillId = skill.Skill_ID,
                                        name = skill.Skill_Name,
                                        programId = program.Program_Id,
                                        searchScore = searchScore
                                    });
            if (programIds.Count > 0 && !isProgramFilter)
            {
                return skillSearchQuery.Where(skill => programIds.Contains(skill.programId));
            }
            else
            {
                return skillSearchQuery;
            }

        }

        [HttpPost, Route("api/skill/mapUserstoSkillFromImport")]
        public object mapUserstoSkillFromImport(List<AddLearnerRequest> request)
        {
            if (!AccessHelper.canUserManageUsersUnderSkill(request[0].skillId))
            {
                return Unauthorized();
            }
            foreach (var obj in request)
            {
                DBEntityHelper.mapUserstoSkill(obj, Db, dbPointer, false, accessTokenString);
            }
            return null;
        }
        #endregion

        #region Module-related
        [DoesUserHasTrainerContext]
        [HttpGet, Route("api/module/getModulesForTrainer")]
        public dynamic getModulesForTrainer(int skillId)
        {
            List<OverallSessionAnalytics> liveSessionAnalytics = new List<OverallSessionAnalytics> { };
            CommonResultSetParameters queryParams = getCommonResultSetParameters();
            int searchCount = 0, onlyMeCount = 0, totalCount = 0, relevantCount = 0, othersCount = 0;
            List<string> searchCombinationList = new List<string>();

            if (!String.IsNullOrEmpty(queryParams.searchText.Trim()))
            {
                var searchCombinations = AppHelpers.curateSearchString(queryParams.searchText) ?? new List<List<string>> { new List<string> { "" } };
                searchCombinationList = searchCombinations.SelectMany(s => s).ToList();
            }

            List<SqlParameter> queryParameters = new List<SqlParameter>();
            queryParameters.Add(new SqlParameter("@skillId", skillId));
            queryParameters.Add(new SqlParameter("@userId", userId));
            queryParameters.Add(new SqlParameter("@createdBy", queryParams.createdBy));
            queryParameters.Add(new SqlParameter("@searchTextList", string.Join(",", searchCombinationList)));
            queryParameters.Add(new SqlParameter("@orderBy", queryParams.sortBy.First().ToLower()));
            queryParameters.Add(new SqlParameter("@orderByType", queryParams.order == "asc" ? "ASC" : "DESC")); //to resolve undefined
            queryParameters.Add(new SqlParameter("@offset", queryParams.offset));
            queryParameters.Add(new SqlParameter("@limit", queryParams.limit));

            List<SkillModuleEntities> allSkillModules = new List<SkillModuleEntities>();
            var cmd = Db.Database.Connection.CreateCommand();
            cmd.CommandType = CommandType.StoredProcedure;
            cmd.CommandText = "GetModulesForTrainer";

            foreach (var param in queryParameters)
                cmd.Parameters.Add(param);
            try
            {
                Db.Database.Connection.Open();
                cmd.CommandTimeout = 10 * 60;
                var reader = cmd.ExecuteReader();

                if (reader.HasRows)
                {
                    while (reader.Read())
                    {
                        totalCount = Convert.ToInt32(reader["totalCount"]);
                        onlyMeCount = Convert.ToInt32(reader["onlyMeCount"]);
                        searchCount = Convert.ToInt32(reader["searchCount"]);
                        relevantCount = Convert.ToInt32(reader["relevantCount"]);
                        othersCount = Convert.ToInt32(reader["othersCount"]);
                    }
                    reader.NextResult();
                }
                if (!reader.IsClosed && reader.HasRows)
                {
                    DataTable todoModulesDataTable = new DataTable();
                    todoModulesDataTable.Load(reader);

                    allSkillModules = AppHelpers.DataTableToList<SkillModuleEntities>(todoModulesDataTable);
                }
                reader.Close();
            }
            catch (Exception ex)
            {
                throw ex;
            }
            finally
            {
                Db.Database.Connection.Close();
            }

            foreach (var skillModule in allSkillModules)
            {
                if (skillModule != null)
                {
                    if (!string.IsNullOrEmpty(skillModule.activitiesJson))
                    {
                        skillModule.activities = JsonConvert.DeserializeObject<List<ModuleActivity>>(skillModule.activitiesJson);
                    }
                    if (!string.IsNullOrEmpty(skillModule.moduleUdfMappingJson))
                    {
                        skillModule.moduleUdfMappings = JsonConvert.DeserializeObject<List<UserDefinedFieldListItem>>(skillModule.moduleUdfMappingJson);
                    }
                    if (!string.IsNullOrEmpty(skillModule.moduleTagMappingsJson))
                    {
                        skillModule.moduleTagMappings = JsonConvert.DeserializeObject<List<ModuleTag>>(skillModule.moduleTagMappingsJson);
                    }
                    if (!string.IsNullOrEmpty(skillModule.prerequisiteToModulesList))
                    {
                        skillModule.prerequisiteToModules = skillModule.prerequisiteToModulesList.Split(',').ToList();
                    }
                    if (!string.IsNullOrEmpty(skillModule.remedialToModulesList))
                    {
                        skillModule.remedialToModules = skillModule.remedialToModulesList.Split(',').ToList();
                    }
                }
            }

            var classRoomModuleIds = allSkillModules.Where(a => a.moduleType == (int)ModuleTypes.CLASSROOM).Select(m => m.moduleId).ToList();
            var moduleUsers = new List<ModuleBatchStatus>();

            var moduleBatches1 = new List<Module_Batches>();
            var moduleBatches = new List<ModuleBatches>();
            if (classRoomModuleIds.Any())
            {
                moduleBatches = DBModuleEntityHelper.getModuleBatchesForUserByPermission(Db, classRoomModuleIds, userId).ToList();
                if (moduleBatches.Any())
                {
                    var batchIds = moduleBatches.Select(a => a.batchId).ToList();

                    using (var sqlConn = new SqlConnection(Db.Database.Connection.ConnectionString))
                    {
                        DynamicParameters parameters = new DynamicParameters();
                        parameters.Add("@inputParam", JsonConvert.SerializeObject(new { moduleIds = classRoomModuleIds, batchIds = batchIds }));
                        var moduleUsersQuery = @"select ma.Module_Id as moduleId,
                        ma.User_Id as userId,
                        mb.Batch_Id as batchId,
                        CASE When ISJSON (ma.Audience_metadata) > 0
                        THEN CAST(JSON_VALUE(ISNULL(NULLIF(ma.Audience_metadata,''),'{}'),'$.participantMode') as int) ELSE 0 END as batchUserStatus
                        from Module_Audiences ma
                        inner join (select Value from OPENJSON(JSON_QUERY(@inputParam,'$.moduleIds'))) as tempM on tempM.Value = ma.Module_ID
                        inner join (select Value from OPENJSON(JSON_QUERY(@inputParam,'$.batchIds'))) as tempB on tempB.Value = ma.Audience_Batch_Id
                        left join Module_Batches mb on  ma.Module_Id = mb.Module_Id AND ma.Audience_Batch_Id = mb.batch_id";
                        moduleUsers = (List<ModuleBatchStatus>)sqlConn.Query<ModuleBatchStatus>(moduleUsersQuery, parameters);
                    }
                }
            }
            var modulesList = new List<SkillMasterDetailedModuleInfo>();
            var liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);
            var ioHelper = AppHelpers.getIoHelper();

            var liveModuleIds = allSkillModules.Where(p => p.moduleType == (int)ModuleTypes.LIVE)
                .Select(p => p.moduleId).ToList();
            var liveModuleUsersMinimalInfo = new List<LiveModuleParticipantsMinimalInfo>();
            if (liveModuleIds.Any())
            {
                liveModuleUsersMinimalInfo = (from liveuser in Db.Users
                                              join audience in Db.Module_Audiences on liveuser.User_Id equals audience.User_Id
                                              where liveModuleIds.Contains(audience.Module_ID)
                                              select new
                                              {
                                                  audience.Module_ID,
                                                  userName = liveuser.User_Name,
                                                  isGuestUser = liveuser.User_Status == (int)UserStatus.GUEST
                                              })
                                        .GroupBy(record => record.Module_ID)
                                        .Select(entry => new LiveModuleParticipantsMinimalInfo
                                        {
                                            moduleId = entry.Key,
                                            userNames = entry.Select(e => e.userName).ToList(),
                                            guestUsersCount = entry.Count(e => e.isGuestUser)
                                        })
                                        .ToList();
            }
            var moduleIds = allSkillModules
                .Where(p => p.moduleType == (int)ModuleTypes.LIVE
                        && ((p.lessonId != null && p.lessonId > 0) || (p.providerMeetingId != ""))
                        && p.state == (int)ModuleStates.PUBLISHED
                       )
                .Select(p => (int)p.moduleId).ToList();
            var liveSessionEndTimeDetail = new List<LiveSessionEndTime>();
            var liveSessionCompletionDetails = new List<LiveSessionCompletionDetails>();
            if (moduleIds.Count > 0)
            {
                //The Livemodule End details will be fetched and stored in module meta data.
                //The LiveProvider call will only be made if the information is not present in the meta data.
                //Once the Sync has been done from LiveProvider, the retrival logic can be removed.
                try
                {
                    List<int> moduleIdsToFetch = new List<int>();
                    var livemodules = allSkillModules.Where(m => moduleIds.Contains(m.moduleId))
                       .Select(m =>
                           new
                           {
                               m.moduleId,
                               m.metaInformation,
                               m.liveSessionEndTime
                           }
                           ).ToList();
                    try
                    {
                        foreach (var livemodule in livemodules)
                        {
                            var moduleMetaInformation = JsonConvert.DeserializeObject<LiveModuleMetaData>(livemodule.metaInformation);
                            if (null != moduleMetaInformation)
                            {
                                var sessionEndTime = moduleMetaInformation.meetingEndTime;
                                if (null == sessionEndTime || DateTime.MinValue == sessionEndTime || !sessionEndTime.HasValue)
                                {
                                    var sessionscheduledDate = moduleMetaInformation.scheduledDate;
                                    var sessionDuration = moduleMetaInformation.sessionDuration;
                                    DateTime? estimatedDate = null;
                                    //Presently OnLive cases - To wait until the scheduled time is completed to fetch the details from live provider.
                                    if (sessionscheduledDate != null)
                                    {
                                        estimatedDate = sessionscheduledDate + TimeSpan.FromMinutes(sessionDuration);
                                        if (estimatedDate < DateTime.UtcNow)
                                        {
                                            moduleIdsToFetch.Add(livemodule.moduleId);
                                        }
                                    }
                                }
                                else
                                {
                                    liveSessionCompletionDetails.Add(new LiveSessionCompletionDetails
                                    {
                                        moduleId = livemodule.moduleId,
                                        liveparticipantCount = moduleMetaInformation.participantsCount,
                                        livesessionEndTime = AppHelpers.getDateInUTCFormatForClient(sessionEndTime)
                                    }
                                    );
                                }
                            }
                        }
                    }
                    catch (Exception e)
                    {
                        // Error caching live information
                    }
                    if (moduleIdsToFetch.Count > 0)
                    {
                        liveSessionEndTimeDetail = LiveMicroServiceHelper.getEndTimeForLiveSessions(moduleIds, dbPointer, accessTokenString);
                        liveSessionAnalytics = LiveMicroServiceHelper.getAllSessionAnalytics(moduleIds, dbPointer, accessTokenString);
                    }
                }
                catch (Exception e)
                {
                    // This will mostly happen if wrong LiveAPI is mapped to Skilltron in web.config or correctly mapped and LiveAPI is down or cant be reached
                }
            }
            foreach (var module in allSkillModules)
            {
                var activities = new List<ModuleActivity>();
                if (module.moduleType == (int)ModuleTypes.SELFPACED)
                {
                    if (module.activities != null)
                    {
                        activities.AddRange(module.activities);
                    }
                }

                var discoverabilitySettings = new DiscoverabilitySettings
                {
                    moduleId = module.moduleId,
                    competencyLevel = module.targetCompetencyLevel,
                    isSelfEnrollmentAllowed = module.allowSelfEnrollment,
                    moduleTags = module.moduleTagMappings,
                    udfValues = module.moduleUdfMappings
                };

                var moduleInfo = new SkillMasterDetailedModuleInfo
                {
                    moduleId = module.moduleId,
                    moduleType = module.moduleType,
                    moduleDueDate = AppHelpers.getDateInUTCFormatForClient(module.moduleDueDate),
                    estimatedTime = module.estimatedTime,
                    state = module.state,
                    author = module.author,
                    authorUserId = module.authorUserId,
                    lessonId = module.lessonId,
                    authorName = module.authorName,
                    name = module.name,
                    description = module.description,
                    activityCount = module.activityCount,
                    versionName = module.versionName,
                    versionNumber = module.versionNumber,
                    parentModuleId = module.parentModuleId,
                    metaInformation = module.metaInformation,
                    publishDate = AppHelpers.getDateInUTCFormatForClient(module.publishDate ?? module.updatedOn), // Since Module_Publish_Date is NULLABLE
                    moduleImageUrl = !String.IsNullOrEmpty(module.moduleImageUrl) ?
                        ioHelper.getAbsoluteUrl(module.moduleImageUrl, false) : "",
                    activities = activities,
                    liveClassConfig = liveClassConfig,
                    completedLearnersCount = module.completedLearnersCount,
                    allLearnersCount = module.allLearnersCount,
                    skillId = module.skillId,
                    discoverabilityData = discoverabilitySettings,
                    isAccessible = module.isAccessible || module.author == userId,
                    moduleCost = module.moduleCost
                };

                if (module.moduleType == (int)ModuleTypes.SELFPACED)
                {
                    moduleInfo.prerequisiteToModules = module.prerequisiteToModules;
                    moduleInfo.remedialToModules = module.remedialToModules;
                }

                if (module.moduleType == (int)ModuleTypes.LIVE) // TODO: Can we check if module is not in DRAFT
                {
                    var liveModuleUsersMinimalInfoObj = liveModuleUsersMinimalInfo.FirstOrDefault(m => m.moduleId == moduleInfo.moduleId);
                    if (liveModuleUsersMinimalInfoObj != null)
                    {
                        moduleInfo.guestUsersCount = liveModuleUsersMinimalInfoObj.guestUsersCount;
                    }

                    moduleInfo.isComplete = module.state == (int)ModuleStates.PUBLISHED;
                    bool bLiveDetailsCached = false;
                    if (liveSessionCompletionDetails.Any())
                    {
                        var livemoduleCompletionDetail = liveSessionCompletionDetails.FirstOrDefault(m => m.moduleId == moduleInfo.moduleId);
                        if (null != livemoduleCompletionDetail)
                        {
                            bLiveDetailsCached = true;
                            moduleInfo.liveSessionEndTime = livemoduleCompletionDetail.livesessionEndTime;
                            moduleInfo.completedLearnersCount = livemoduleCompletionDetail.liveparticipantCount;
                        }
                    }
                    if (false == bLiveDetailsCached)
                    {
                        var sessionEndTimeRecord = liveSessionEndTimeDetail.FirstOrDefault(p => (p.liveSessionId > 0 && p.liveSessionId == moduleInfo.lessonId) || p.moduleId == moduleInfo.moduleId);
                        if (null != sessionEndTimeRecord && sessionEndTimeRecord.sessionEndTime.HasValue && null != sessionEndTimeRecord.sessionEndTime && DateTime.MinValue != sessionEndTimeRecord.sessionEndTime)
                        {
                            moduleInfo.liveSessionEndTime = sessionEndTimeRecord != null ? AppHelpers.getDateInUTCFormatForClient(sessionEndTimeRecord.sessionEndTime) : null;
                            //update participants count
                            if (liveSessionAnalytics.Any())
                            {
                                var sessionInfos = liveSessionAnalytics.Where(s => s.sessionId == module.lessonId.Value).FirstOrDefault();
                                List<string> uniqueParticipants = new List<string> { };
                                if (sessionInfos != null)
                                {
                                    foreach (PresenterSessionInformation session in sessionInfos.sessionInformation)
                                    {
                                        if (session != null && liveModuleUsersMinimalInfoObj != null)
                                        {
                                            foreach (ParticipantSessionInformation participant in session.participants)
                                            {
                                                if (!uniqueParticipants.Contains(participant.participantUniqueName) && participant.durationInfos.Count() > 0)
                                                {
                                                    uniqueParticipants.Add(participant.participantUniqueName);
                                                }
                                            }
                                            int attendedParticipantsCount = uniqueParticipants.Intersect(liveModuleUsersMinimalInfoObj.userNames).Count();
                                            moduleInfo.completedLearnersCount = attendedParticipantsCount;
                                        }
                                    }
                                }
                            }
                            DBEntityHelper.updateLiveInfoToMetaData(dbPointer, module.moduleId, sessionEndTimeRecord.sessionEndTime, moduleInfo.completedLearnersCount);
                        }
                    }
                }

                if (module.moduleType == (int)ModuleTypes.CLASSROOM)
                {
                    int confirmedUsersCount = 0, waitlistedUsersCount = 0, nominatedUsersCount = 0;
                    moduleInfo.moduleBatches = (from batch in moduleBatches
                                                where batch.moduleId == moduleInfo.moduleId
                                                select new ModuleBatch
                                                {
                                                    batchEndDate = batch.batchEndDate,
                                                    batchId = batch.batchId,
                                                    batchMetaData = batch.batchMetaData,
                                                    batchName = batch.batchName,
                                                    batchStartDate = batch.batchStartDate,
                                                    batchStatus = batch.batchStatus
                                                }).ToList();
                    confirmedUsersCount = moduleUsers.Where(m => m.moduleId == moduleInfo.moduleId && m.batchUserStatus == (int)ClassroomModuleEnrolmentStatus.CONFIRMED).DistinctBy(a => a.userId).Count();
                    waitlistedUsersCount = moduleUsers.Where(m => m.moduleId == moduleInfo.moduleId && m.batchUserStatus == (int)ClassroomModuleEnrolmentStatus.WAITLISTED).DistinctBy(a => a.userId).Count();

                    moduleInfo.moduleBatches.ForEach(batch =>
                    {
                        if (!string.IsNullOrEmpty(batch.batchMetaData))
                        {
                            var batchMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(batch.batchMetaData);
                            if (batchMeta.isNominationBatch)
                            {
                                nominatedUsersCount = moduleUsers.Where(a => a.batchId == batch.batchId && a.batchUserStatus == (int)ClassroomModuleEnrolmentStatus.WAITLISTED).DistinctBy(a => a.userId).Count();
                            }
                        }
                        batch.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batch.batchStartDate);
                        batch.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batch.batchEndDate);
                    });

                    moduleInfo.waitlistedUsersCount = waitlistedUsersCount - nominatedUsersCount; //Since both nominated users and waitlisted users are saved with the same status
                    moduleInfo.confirmedUsersCount = confirmedUsersCount;
                    moduleInfo.nominatedUsersCount = nominatedUsersCount;

                }
                modulesList.Add(moduleInfo);
            }
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            modulesList = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules(modulesList, Db, currUser);

            return new
            {
                totalCount,
                onlyMeCount,
                relevantCount,
                othersCount,
                searchCount,
                modules = modulesList
            };
        }

        [HttpGet, Route("api/module/getRemedialModulesForModule")]
        public List<SkillMasterDetailedModuleInfo> getRemedialModulesForModule(int moduleId)
        {
            var modulesToSend = (from modules in Db.Modules
                                 join remedialModules in Db.Module_Remedial_Courses
                                 on modules.Module_ID equals remedialModules.Module_Id
                                 where remedialModules.Module_Id.Equals(moduleId)
                                 && modules.Module_ID.Equals(remedialModules.Remedial_Module_Id)
                                 select new SkillMasterDetailedModuleInfo
                                 {
                                     moduleId = modules.Module_ID,
                                     moduleType = modules.Module_Type,
                                     name = modules.Module_Name,
                                     programId = modules.Skills.Program_Id,
                                     skillName = modules.Skills.Skill_Name,
                                     moduleDueDate = modules.Module_Due_Date,
                                     moduleImageUrl = modules.Module_Image_URL
                                 }).Distinct().ToList();
            //Setting imageUrls
            if (modulesToSend.Any())
            {
                var ioHelper = AppHelpers.getIoHelper();
                foreach (var module in modulesToSend)
                {
                    module.moduleImageUrl = ioHelper.getAbsoluteUrl(module.moduleImageUrl, false);
                }
            }

            return modulesToSend;

        }

        [HttpGet, Route("api/module/getPrerequisiteModulesForModule")]
        public List<SkillMasterDetailedModuleInfo> getPrerequisiteModulesForModule(int moduleId)
        {
            var preRequisiteModulesToSend = (from modules in Db.Modules
                                             join preRequisiteModules in Db.Module_Prerequisites
                                             on modules.Module_ID equals preRequisiteModules.Module_Id
                                             where preRequisiteModules.Module_Id.Equals(moduleId)
                                             && modules.Module_ID.Equals(preRequisiteModules.Prerequesite_Module_Id)
                                             select new SkillMasterDetailedModuleInfo
                                             {
                                                 moduleId = modules.Module_ID,
                                                 moduleType = modules.Module_Type,
                                                 name = modules.Module_Name,
                                                 programId = modules.Skills.Program_Id,
                                                 skillName = modules.Skills.Skill_Name,
                                                 moduleDueDate = modules.Module_Due_Date
                                             }).Distinct().ToList();
            //Setting imageUrls
            if (preRequisiteModulesToSend.Any())
            {
                var ioHelper = AppHelpers.getIoHelper();
                foreach (var module in preRequisiteModulesToSend)
                {
                    module.moduleImageUrl = ioHelper.getAbsoluteUrl(module.moduleImageUrl, false);
                }
            }
            return preRequisiteModulesToSend;
        }

        [HttpPost, Route("api/module/savePublishLaterConfiguration")]
        public string savePublishLaterConfiguration(ModulePublishRequest modulePublishRequest)
        {
            var existingUsersRecord = (from mapping in Db.Learning_Context_User_Mapping
                                       where mapping.Context_Id == modulePublishRequest.moduleId
                                       && mapping.Context_Type == (int)LearningContextTypes.SCHEDULED_MODULE_PUBLISH
                                       select mapping).ToList();

            var userIdsInRequest = modulePublishRequest.additionalLearnerIds.Concat(modulePublishRequest.selectedLearnerIds);
            var recordsTobeRemoved = existingUsersRecord.Where(a => !userIdsInRequest.Contains(a.User_Id)).ToList();
            var newUserIds = userIdsInRequest.Except(existingUsersRecord.Select(a => a.User_Id)).ToList();


            if (recordsTobeRemoved.Any() || newUserIds.Any())
            {
                var activityCompletionQuery = $"UpdateLearningContextMappings @contextId, @contextType, @usersToRemove,@usersToAdd";
                List<SqlParameter> parameterList = new List<SqlParameter>();
                parameterList.Add(new SqlParameter("@contextId", modulePublishRequest.moduleId));
                parameterList.Add(new SqlParameter("@contextType", (int)LearningContextTypes.SCHEDULED_MODULE_PUBLISH));
                parameterList.Add(new SqlParameter("@usersToRemove", string.Join(",", recordsTobeRemoved.Select(a => a.User_Id))));
                parameterList.Add(new SqlParameter("@usersToAdd", string.Join(",", newUserIds)));
                SqlParameter[] parameters = parameterList.ToArray();
                Db.Database.CommandTimeout = 20 * 60;
                Db.Database.ExecuteSqlCommand(activityCompletionQuery, parameters);
            }

            var moduleRecord = (from module in Db.Modules
                                where module.Module_ID == modulePublishRequest.moduleId
                                select module).FirstOrDefault();
            var moduleMetaObject = new ClassRoomMetaData();
            var universalPublishDate = modulePublishRequest.publishDate.HasValue ? Convert.ToDateTime(modulePublishRequest.publishDate).ToUniversalTime() : DateTime.UtcNow;
            moduleRecord.Module_Publish_Date = universalPublishDate;
            if (moduleRecord != null && !string.IsNullOrEmpty(moduleRecord.Module_Metadata))
            {
                moduleMetaObject = JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleRecord.Module_Metadata);
                moduleMetaObject.isOptedPublishLater = modulePublishRequest.isOptedPublishLater;
            }
            else
            {
                moduleMetaObject = new ClassRoomMetaData { isOptedPublishLater = modulePublishRequest.isOptedPublishLater };
            }

            var apiToken = AppHelpers.getLearntronAccessToken(dbPointer);
            var hostUrl = CustomConfigurationProvider.AppSettings("ApiUrl");
            modulePublishRequest.additionalLearnerIds = new List<int>(); // These users will be fetched from mapping table
            modulePublishRequest.selectedLearnerIds = new List<int>();
            if (modulePublishRequest.publishDate.HasValue)
            {
                var publishDate = universalPublishDate.ToString("MMM dd,yyyy hh:mm tt");
                var requestHeaders = new Dictionary<string, string>();
                requestHeaders.Add("Learntron-Api-Token", apiToken);
                var metaJobId = !string.IsNullOrEmpty(moduleMetaObject.scheduleJobId) ? moduleMetaObject.scheduleJobId : Guid.NewGuid().ToString();
                AppHelpers.CreateOrUpdateScheduledJob(new ScheduleJobDTO
                {
                    JobId = metaJobId,
                    ApiUrl = $"{hostUrl}api/webhook/publishSelfpacedByJob?dbPointer={dbPointer}&trainerUserId={userId}",
                    ApiAction = "POST",
                    Cron = $"{universalPublishDate.Minute} {universalPublishDate.Hour} {universalPublishDate.Day} {universalPublishDate.Month} {universalPublishDate.DayOfWeek.ToString().Substring(0, 3)}",
                    DbPointer = dbPointer,
                    Headers = JsonConvert.SerializeObject(requestHeaders),
                    JobDescription = $"Publishing SP Module '{moduleRecord.Module_Name}' (Module ID = {moduleRecord.Module_ID}) for {dbPointer} on {publishDate}",
                    JobName = $"{modulePublishRequest.moduleId}-{dbPointer}-Publish later",
                    Parameters = JsonConvert.SerializeObject(modulePublishRequest),
                    RemoveOn = modulePublishRequest.publishDate.Value.AddMinutes(15),
                    IsActive = true
                });
                if (string.IsNullOrEmpty(moduleMetaObject.scheduleJobId))
                {
                    moduleMetaObject.scheduleJobId = metaJobId;
                }
            }
            else if (!string.IsNullOrEmpty(moduleMetaObject.scheduleJobId))
            {
                // We cannot update a specific field of a job. So, taking the job detail and updating the entire
                var jobDetail = AppHelpers.getScheduledJob(dbPointer, moduleMetaObject.scheduleJobId);
                if (jobDetail != null)
                {
                    // Deleting Job is not implemented yet, so making inactive for now.
                    jobDetail.IsActive = false;
                    AppHelpers.CreateOrUpdateScheduledJob(jobDetail);
                    moduleMetaObject.isOptedPublishLater = false;
                    moduleMetaObject.scheduleJobId = string.Empty;
                }
            }
            moduleRecord.Module_Metadata = JsonConvert.SerializeObject(moduleMetaObject);
            Db.SaveChanges();
            return moduleMetaObject.scheduleJobId;
        }


        [HttpPost, Route("api/module/publishselfpacedmodule")]
        public async Task<bool> publishselfpacedmoduleSync(ModulePublishRequest request)
        {
            return await publishSelfpacedModule(request, Db);
        }

        private async Task<bool> publishSelfpacedModule(ModulePublishRequest request, Skilltron_ClientConnection Db)
        {
            return await DBModuleEntityHelper.publishSelfpacedModule(request, dbPointer, accessTokenString);
        }


        [HttpPost, Route("api/module/updateSelfPacedmodule")]
        public async Task<List<int>> updateSelfPacedmodule(SkillModuleUpdateRequest moduleRequest)
        {
            if (moduleRequest.moduleId == 0)
            {
                return new List<int>();
            }

            var module = Db.Modules.Find(moduleRequest.moduleId);
            if (module == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No module exists with Module Id: {moduleRequest.moduleId}");
            }

            var isAutoResetSettingsChanged = false;
            var isCertificateStatusUpdated = DBEntityHelper.IsCertificateStatusUpdated(module.Module_Metadata, moduleRequest.metaInformation);

            var oldModuleMeta = (!string.IsNullOrEmpty(module.Module_Metadata)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(module.Module_Metadata) : null;
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();

            var moduleMeta = (!string.IsNullOrEmpty(moduleRequest.metaInformation)) ? JsonConvert.DeserializeObject<ClassRoomMetaData>(moduleRequest.metaInformation) : null;
            if (moduleMeta != null)
            {
                if (moduleMeta.isFixedDueDate)
                {
                    moduleRequest.moduleCompletionDays = 0;
                }
            }

            if (oldModuleMeta?.isAutoResetEnabled != moduleMeta?.isAutoResetEnabled
                || oldModuleMeta?.resetDelayInDays != moduleMeta?.resetDelayInDays
            )
            {
                isAutoResetSettingsChanged = moduleMeta?.isAutoResetEnabled ?? false;
            }

            dynamic metaJson = (!string.IsNullOrEmpty(moduleRequest.metaInformation)) ? JsonConvert.DeserializeObject<Dictionary<string, object>>(moduleRequest.metaInformation) : null;
            DateTime? resetCreatedDate = null;
            if (isAutoResetSettingsChanged)
            {
                resetCreatedDate = DateTime.UtcNow;
            }
            else
            {
                resetCreatedDate = oldModuleMeta?.resetCreatedDate ?? DateTime.UtcNow;
            }
            if (metaJson != null)
            {
                if (metaJson != null && ((IDictionary<string, object>)metaJson).ContainsKey("resetCreatedDate"))
                {
                    metaJson.resetCreatedDate = resetCreatedDate;
                }
                else
                {
                    ((IDictionary<string, object>)metaJson).Add("resetCreatedDate", resetCreatedDate);
                }
            }

            module.Module_Name = moduleRequest.name;
            module.Module_Description = moduleRequest.description;
            module.Module_Metadata = JsonConvert.SerializeObject(metaJson);
            module.Module_Auto_Publish = moduleRequest.autoPublish;
            module.Module_Cost = moduleRequest.moduleCost;
            var oldModuleDue = module.Module_Due_Date;
            var newModuleDue = module.Module_Due_Date;
            if (moduleMeta.isFixedDueDate)
            {
                newModuleDue = moduleRequest.moduleDueDate != null
                                ? Convert.ToDateTime(moduleRequest.moduleDueDate).ToUniversalTime()
                                : DateTime.UtcNow.AddDays(5); // moduleRequest.moduleDueDate will not be passed as null for fixed due date, but adding it to for safer side
            }
            else if ((moduleRequest.moduleCompletionDays >= 0 && moduleRequest.moduleCompletionDays != module.Module_Completion_Days) 
                || moduleRequest.isRepublishSave 
                || module.Module_Due_Date == null)
            {
                newModuleDue = DateTime.UtcNow.AddDays(moduleRequest.moduleCompletionDays);
            }
            module.Module_Completion_Days = moduleRequest.moduleCompletionDays;
            if (oldModuleDue != newModuleDue || (moduleMeta.isFixedDueDate && moduleRequest.isRepublishSave)) //adding this condition to address if we have fixed due date and republishing the module
            {
                sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateDueDateForModuleAudiences), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Execute(queries, new { newModuleDue, moduleId = module.Module_ID, isRepublish = moduleRequest.isRepublishSave }, dbPointer);
                });
                module.Module_Due_Date = newModuleDue;
                LogHelper.logInfo($"UserId {userId} updates Module Due Date for {module.Module_ID}", new { module.Module_ID, userId, newModuleDue, oldModuleDue }, dbPointer);
            }

            // Delete the existing prerequisites
            Db.Module_Prerequisites.RemoveRange(module.Module_Prerequisites);

            // Update Prerequisite module details
            foreach (int moduleId in moduleRequest.prerequisiteModuleIds)
            {
                var prerequisiteModule = Db.Module_Prerequisites.Create();
                prerequisiteModule.Module_Id = moduleRequest.moduleId;
                prerequisiteModule.Prerequesite_Module_Id = moduleId;
                prerequisiteModule.Updated_On = DateTime.UtcNow;
                Db.Module_Prerequisites.Add(prerequisiteModule);
            }

            // Delete the existing RemedialModules
            if (module.Module_Remedial_Courses.Any())
            {
                Db.Module_Remedial_Courses.RemoveRange(module.Module_Remedial_Courses);
            }

            //Update Remedial module details
            if (moduleRequest.moduleRemedialIds.Any())
            {
                foreach (int moduleId in moduleRequest.moduleRemedialIds)
                {
                    var remedialModule = Db.Module_Remedial_Courses.Create();
                    remedialModule.Module_Id = moduleRequest.moduleId;
                    remedialModule.Remedial_Module_Id = moduleId;
                    remedialModule.Updated_On = module.Module_Publish_Date ?? DateTime.UtcNow;
                    Db.Module_Remedial_Courses.Add(remedialModule);
                }
            }

            module.Updated_On = DateTime.UtcNow;
            Db.SaveChanges();

            // Updating Custom price to this module
            if (moduleRequest.modulePrice != null || moduleRequest.rewardPoint != null)
            {
                var modulePriceDetail = DBModuleEntityHelper.getModulePriceAndRewardPoint(Db, module.Module_ID);
                if (modulePriceDetail.modulePrice != moduleRequest.modulePrice || modulePriceDetail.rewardPoint != moduleRequest.rewardPoint)
                {
                    var authRepo = new AuthRepository();
                    var currentSessionIdentifier = authRepo.getCurrentSessionIdentifier(HttpContext.Current);
                    DBModuleEntityHelper.updateModulePrice(Db, currentSessionIdentifier, new ProviderModulePricing
                    {
                        moduleId = moduleRequest.moduleId,
                        costPerModule = moduleRequest.modulePrice,
                        completionReward = moduleRequest.rewardPoint
                    });
                }
            }
            if (moduleRequest.moduleLeaderboardPoints != null && moduleRequest.moduleLeaderboardPoints.points >= 0)
            {
                DBModuleEntityHelper.updateModuleCompletionPoint(Db, moduleRequest.moduleLeaderboardPoints);
            }
            moduleRequest.discoverabilityData.moduleId = moduleRequest.moduleId;
            DBModuleEntityHelper.saveDiscoverabilitySettings(Db, moduleRequest.discoverabilityData);

            //Below flow will be executed only if module is versioned and has more than one moduleId which is version

            int moduleIdToUpdateIndex = module.Module_ID;
            bool isVersionEnabled = AppHelpers.IsVersionEnabled(dbPointer);

            if (isVersionEnabled && moduleRequest.moduleType == (int)ModuleTypes.SELFPACED && moduleMeta.versionSetting.isVersionEnabled && moduleRequest.versionList.Count > 1)
            {
                moduleIdToUpdateIndex = await DBModuleEntityHelper.GetMaxVersionModuleIdAsync((int)moduleRequest.versionDetail.parentModuleId, dbPointer);                
            }

            IOCContainer
                .getAll<IModuleEvents>()
                .ToList()
                .ForEach(s => s.onModuleUpdate(dbPointer, moduleIdToUpdateIndex));

            var scheduledParticipants = new List<int>();
            if (moduleMeta != null && moduleMeta.isOptedPublishLater)
            {
                scheduledParticipants = (from publishMap in Db.Learning_Context_User_Mapping
                                         where publishMap.Context_Id == moduleRequest.moduleId
                                         && publishMap.Context_Type == (int)LearningContextTypes.SCHEDULED_MODULE_PUBLISH
                                         select publishMap.User_Id).ToList();
            }

            // Push certificate creation event if new isCertificateStatusUpdated is true
            if (isCertificateStatusUpdated)
            {
                DBEntityHelper.pushCertificateCreationEventToQueue(dbPointer, module.Module_ID, (int)UserCertificateTypes.INTERNAL_MODULE);
            }

            return scheduledParticipants;
        }


        [HttpPost, Route("api/module/archiveModules")]
        public bool archiveModules(ModuleArchiveRequest moduleArchiveRequest)
        {
            moduleArchiveRequest.dbPointer = dbPointer;
            moduleArchiveRequest.adminUserId = userId;
            DBEntityHelper.generatePayloadAndAddServiceQueue(moduleArchiveRequest, "modulearchival");
            return true;
        }

        [HttpPost, Route("api/module/markModuleCompletionForUsers")]
        public async Task<bool> markModuleCompletionForUsers(ModuleCompletionRequest moduleChangeRequest)
        {
            var inProgressLearners = (from activityAnalytics in Db.Learner_Activity_Analytics
                                      join moduleActivity in Db.Module_Activities_Mapping
                                      on activityAnalytics.Activity_Id equals moduleActivity.Activity_ID
                                      where moduleActivity.Module_ID == moduleChangeRequest.moduleId
                                      && moduleChangeRequest.userIds.Contains(activityAnalytics.User_Id)
                                      select activityAnalytics.User_Id).Distinct().ToList();
            if (inProgressLearners.Any())
            {
                var resetRequest = new ModuleChangeRequest { moduleId = moduleChangeRequest.moduleId, userIds = inProgressLearners };
                await DBEntityHelper.resetModuleProgress(resetRequest, dbPointer, accessTokenString);
            }
            var context = HttpContext.Current;
            TaskWithContext.Run(async() =>
            {
                using (var clientDb = new Skilltron_ClientConnection(dbPointer))
                {
                    var subscribers = IOCContainer.getAll<IApplicationEvents>();

                    foreach(var userId in moduleChangeRequest.userIds)
                    {
                        var userObject = new MinimalisticUser { UserId = userId, dbPointer = dbPointer };
                        var activityCompletionQuery = $"MarkModuleCompletionForUser @ModuleId, @UserId, @completionDate";
                        List<SqlParameter> parameterList = new List<SqlParameter>();
                        parameterList.Add(new SqlParameter("@ModuleId", moduleChangeRequest.moduleId));
                        parameterList.Add(new SqlParameter("@UserId", userId));
                        if (moduleChangeRequest.completionDate == null)
                            parameterList.Add(new SqlParameter("@completionDate", DBNull.Value));
                        else
                            parameterList.Add(new SqlParameter("@completionDate", moduleChangeRequest.completionDate));

                        SqlParameter[] parameters = parameterList.ToArray();
                        clientDb.Database.CommandTimeout = 20 * 60;
                        clientDb.Database.ExecuteSqlCommand(activityCompletionQuery, parameters);
                        // removing notification for that user.
                        try
                        {
                            await NotificationService.RemoveNotification(dbPointer, userId, moduleChangeRequest.moduleId, (int)NotificationEventTypes.SELFPACEDPUBLISHED, accessTokenString);
                        }
                        catch (Exception ex)
                        {
                            LogHelper.logError(
                                "markModuleCompletionForUsers: Error when removing user's notification for SP module",
                                ex, new { userId = userId, moduleId = moduleChangeRequest.moduleId }, dbPointer);
                        }
                        try
                        {
                            foreach(var s in subscribers)
                            {
                                await s.onSelfPacedModuleCompleted(userObject, moduleChangeRequest.moduleId, false); // Since the trainer is marking the module as completed for the user early completion is passed as false.
                            };
                        }
                        catch (Exception ex)
                        {
                            LogHelper.logError(
                                "markModuleCompletionForUsers: Error when triggering onSelfPacedModuleCompleted on this " +
                                " module completion ",
                                ex, new { userId = userId, moduleId = moduleChangeRequest.moduleId }, dbPointer);
                        }

                        CallContext.HostContext = context;
                        await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(userObject, moduleChangeRequest.moduleId);
                    }

                    DBEntityHelper.updateSkillAnalyticsForUsers(clientDb, moduleChangeRequest.skillId, moduleChangeRequest.userIds, 1);
                }
            });
            //adding audit log to module completion
            var auditlogEvent = AuditLogEvents.MODULECOMPLETIONMARKING;
            var moduleName = DBEntityHelper.getModuleName(moduleChangeRequest.moduleId, dbPointer);
            var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
            var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
            var performedByUserName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : "");
            var uniqueIdentifier = Guid.NewGuid();
            var auditRequest = new { auditEvent = auditlogEvent.ToString(),
                    auditLogInfo = new { moduleId = moduleChangeRequest.moduleId,
                        actionDetail = $"{terminology.module} - {moduleName} was marked as complete for {moduleChangeRequest.userIds.Count} {(moduleChangeRequest.userIds.Count > 1 ? "users" : "user")}",
                        moduleName = Regex.Replace(moduleName.ToLower(), @"\s", "")
                    },
                    performedBy = userId,
                    performedByName = performedByUserName,
                    performedOn = DateTime.UtcNow,
                    dbPointer,
                    uniqueIdentifier
            };
            AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
            List<List<int>> learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(moduleChangeRequest.userIds, 1000);
            foreach( var learnerIdsToLog in learnerIdChunks ) {
                var auditDetailedRequest = new { auditEvent = auditlogEvent.ToString() + "_DETAILED",
                    auditLogInfo = new {
                        userId = learnerIdsToLog
                    },
                    dbPointer,
                    uniqueIdentifier
                };
                AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);
            }
            return true;
        }


        [HttpPost, Route("api/module/markMoocModuleCompletionForUsers")]
        public bool markMoocModuleCompletionForUsers(ModuleCompletionRequest moduleChangeRequest)
        {
            using (var sqlConnection = new SqlConnection(Db.Database.Connection.ConnectionString))
            {
                string updateQuery = @"CREATE TABLE #tblUserIds ( userId INT );
                INSERT INTO #tblUserIds Select value from string_split(@userIdsString,',');
                Update ma set ma.Is_Complete = 1, ma.Completed_On = GETUTCDATE(),
                ma.Completion_Percentage = 100, ma.Cumulative_Time_Spent = m.Module_Est_Time,
                ma.Audience_Metadata = CASE WHEN ma.Audience_Metadata IS NOT NULL
                AND ma.Audience_Metadata <> '' THEN JSON_MODIFY(ma.Audience_Metadata,
                '$.isTrainerCompletion', CAST(1 AS BIT)) ELSE JSON_QUERY('{""isTrainerCompletion"":true}')
                END from Module_Audiences ma JOIN #tblUserIds on
                ma.User_Id = #tblUserIds.userId JOIN Modules m on
                ma.Module_ID = m.Module_ID where ma.Module_Id = @moduleId AND ma.Is_Complete = 0";

                var queryParams = new
                {
                    userIdsString = string.Join(",", moduleChangeRequest.userIds),
                    moduleChangeRequest.moduleId
                };
                sqlConnection.Query(updateQuery, queryParams);
                var subscribers = IOCContainer.getAll<IApplicationEvents>();
                var context = HttpContext.Current;
                TaskWithContext.Run(async() =>
                {
                    foreach(var learnerUserId in moduleChangeRequest.userIds)
                    {
                        var userObject = new MinimalisticUser { UserId = learnerUserId, dbPointer = dbPointer };
                        foreach(var s in subscribers)
                        {
                            await s.onMoocModuleCompleted(userObject, moduleChangeRequest.moduleId);
                        }
                        CallContext.HostContext = context;
                        await DBModuleEntityHelper.checkAndTriggerJourneyCompletionForUser(userObject, moduleChangeRequest.moduleId);
                    };
                    using (var Db = new Skilltron_ClientConnection(dbPointer))
                    {
                        DBEntityHelper.updateSkillAnalyticsForUsers(Db, moduleChangeRequest.skillId, moduleChangeRequest.userIds, 1);
                    }
                });
            }
            //add audit log to mooc module completion marking
            var auditlogEvent = AuditLogEvents.MODULECOMPLETIONMARKING;
            var moduleName = DBEntityHelper.getModuleName(moduleChangeRequest.moduleId, dbPointer);
            var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
            var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
            var performedByName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : "");
            var uniqueIdentifier = Guid.NewGuid();
            var auditRequest = new
            {
                auditEvent = auditlogEvent.ToString(),
                auditLogInfo = new
                {
                    moduleId = moduleChangeRequest.moduleId,
                    actionDetail = $"{terminology.module} - {moduleName} was marked as complete for {moduleChangeRequest.userIds.Count} {(moduleChangeRequest.userIds.Count > 1 ? "users" : "user")}",
                    moduleName = Regex.Replace(moduleName.ToLower(), @"\s", "")
                },
                performedBy = userId,
                performedByName,
                performedOn = DateTime.UtcNow,
                dbPointer,
                uniqueIdentifier
            };
            AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
            List<List<int>> learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(moduleChangeRequest.userIds, 1000);
            foreach(var learnerIdsToLog in learnerIdChunks) { 
                var auditDetailedRequest = new { auditEvent = auditlogEvent.ToString() + "_DETAILED",
                    auditLogInfo = new { userId = learnerIdsToLog },
                    dbPointer,
                    uniqueIdentifier
                };
            AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);   
            }
            return true;
        }

        private IQueryable<ModuleInfo> getModulesSearchQuery(List<string> searchWords, float searchScore, int skillId)
        {
            return (from module in Db.Modules
                    where (searchWords.Any(s => module.Module_Name.ToLower().Contains(s.ToLower())) && module.Skill_ID == skillId)
                    select new ModuleInfo
                    {
                        moduleId = module.Module_ID,
                        searchScore = searchScore
                    }).Distinct();
        }

        [HttpPost, Route("api/module/getModulesForAnalytics")]
        public async Task<List<ModuleBasicInfo>> getModulesForAdminAsync(ModuleAnalyticsSearchRequest searchRequest)
        {
            return await DBModuleEntityHelper.getModulesForAdminAsync(userId, dbPointer, searchRequest);
        }

        #endregion


        #region Skill-Users

        //[IsUserMappedforSkill]
        [HttpGet, Route("api/skill/getRoleDetailsUnderSkill")]
        public dynamic getRoleDetailsUnderSkill(int skillId, int userContext)
        {
            var roleDetails = (from skillUserMapping in Db.Skill_Users_Mapping
                               where skillUserMapping.Skill_ID == skillId
                               select new
                               {
                                   RoleName = skillUserMapping.Skill_User_Role_Name,
                                   userContext = skillUserMapping.User_Context_Id,
                                   UserId = skillUserMapping.Users.User_Id
                               }).Distinct().ToList();

            var roleGroup = roleDetails.GroupBy(a => a.RoleName).ToList();
            var mySkillUserMapping = roleDetails.FirstOrDefault(m => m.UserId == userId && m.userContext == userContext);
            AppLevelRole mySkillRoleInfo = null;
            if (mySkillUserMapping != null)
            {
                mySkillRoleInfo =
                    DBEntityHelper.getRolesForUserContext(Db, userContext, currLanguage)
                        .FirstOrDefault(skillRoleInfo => skillRoleInfo.roleName == mySkillUserMapping.RoleName);
            }
            var allSkillRoles = (from userRoles in Db.User_Roles
                                 select new UserRoleDetail
                                 {
                                     roleName = userRoles.User_Role_Name,
                                     contextId = userRoles.User_Role_Context_Id
                                 }).Distinct().ToList();

            allSkillRoles.ForEach(role =>
            {
                var roleCountRecord = roleGroup.Where(a => a.Key == role.roleName).FirstOrDefault();
                if (roleCountRecord != null)
                {
                    role.userCount = roleCountRecord.Count();
                }
                else
                {
                    role.userCount = 0;
                }
            });

            return new
            {
                userSkillRoleInfo = mySkillRoleInfo,
                allSkillRoles = allSkillRoles
            };
        }

        [HttpPost, Route("api/skill/unmapParticipantsFromSkill")]
        public async Task<List<Object>> unmapParticipantsFromSkillSynchronous(skillUserUnmapParam unmapUsersequest)
        {
            if (!AccessHelper.isUserAllowedtoAccessSkill(unmapUsersequest.skillId, (int)SkillEngagementTypes.SKILLMASTER))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }
            return await unmapParticipantsFromSkill(unmapUsersequest, Db, dbPointer, true, true);
        }

        [HttpPost, Route("api/skill/unmapParticipantsFromSkillAsynch")]
        public List<Object> unmapParticipantsFromSkillAsynch(skillUserUnmapParam unmapUsersequest)
        {
            if (!AccessHelper.isUserAllowedtoAccessSkill(unmapUsersequest.skillId, (int)SkillEngagementTypes.SKILLMASTER))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }
            List<Object> notDeletedUsers = new List<object>();
            int skillId = unmapUsersequest.skillId;
            var userIds = unmapUsersequest.users.Select(a => a.userId).ToList();

            var skillUserMapping = (from skillmapping in Db.Skill_Users_Mapping
                                    where userIds.Contains(skillmapping.User_Id) &&
                                          skillmapping.Skill_ID == skillId
                                    select skillmapping).ToList();

            var skillModules = (from modules in Db.Modules
                                where modules.Skill_ID == skillId && (modules.Module_Type == (int)ModuleTypes.CLASSROOM || modules.Module_Type == (int)ModuleTypes.LIVE)
                                select modules).ToList();
            var skillMastersToDelete = new List<int>();
            var learnerIdsToLogUnenrollment = new List<int>();
            var skillName = DBEntityHelper.getSkillName(skillId, dbPointer);
            skillName = (!string.IsNullOrWhiteSpace(skillName)) ? skillName : skillId.ToString();
            var userInfo = DBEntityHelper.getUserInfo(userId, Db ,dbPointer);
            var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
            foreach (var user in unmapUsersequest.users)
            {
                int participantId = user.userId;
                string userRoleName = user.userRoleName;
                int skillMappingContextId = skillUserMapping.Where(p => p.User_Id == participantId && (String.IsNullOrEmpty(userRoleName) || p.Skill_User_Role_Name == userRoleName)).Select(x => x.User_Context_Id).FirstOrDefault();

                if (skillMappingContextId == (int)SkillEngagementTypes.LEARNER)
                {

                    var classroomModuleIds = skillModules.Where(a => a.Module_Type == (int)ModuleTypes.CLASSROOM).Select(x => x.Module_ID).ToList();

                    if (DBEntityHelper.isUserPresentInClassroomModule(classroomModuleIds, participantId, Db))
                    {
                        Object exception = new
                        {
                            userId = userId,
                            errorCode = "User is marked present in a Module"
                        };
                        notDeletedUsers.Add(exception);
                    }
                    learnerIdsToLogUnenrollment.Add(participantId);
                }
                else
                {
                    skillMastersToDelete.Add(participantId);
                    var liveModulesUnderSkill = skillModules.Where(a => a.Module_Type == (int)ModuleTypes.LIVE).ToList();

                    if (liveModulesUnderSkill.Any())
                    {
                        var moduleIds = liveModulesUnderSkill.Select(a => a.Module_ID).ToList();
                        if (DBEntityHelper.isUserPresenterInLiveModule(moduleIds, new List<int> { participantId }, Db).Any())
                        {
                            Object exception = new
                            {
                                userId = userId,
                                errorCode = "PRESENTER_USER_DETECTED"
                            };
                            notDeletedUsers.Add(exception);
                        }
                    }
                }

                // skillAuthor cannot be deleted from the Skill

                var isSkillAuthor = Db.Skills.Any(s=> s.Skill_Created_By == participantId && s.Skill_ID == skillId);

                if (isSkillAuthor)
                {
                    Object exception = new
                    {
                        userId = participantId,
                        errorCode = "SKILL_AUTHOR_DETECTED"
                    };
                    notDeletedUsers.Add(exception);
                }

                if (skillMastersToDelete.Any())
                {
                    var superAdminUsers = DBEntityHelper.getSuperAdminUsers(skillId, skillMastersToDelete, dbPointer);
                    if (superAdminUsers.Any())
                    {
                        superAdminUsers.ForEach(adminUserId =>
                        {
                            Object exception = new
                            {
                                userId = adminUserId,
                                errorCode = "SUPER_ADMIN_USER_DETECTED"
                            };
                            notDeletedUsers.Add(exception);
                        });
                    }
                }
            }


            TaskWithContext.Run(async() =>
            {
                using (var Db1 = new Skilltron_ClientConnection(dbPointer))
                {
                    await unmapParticipantsFromSkill(unmapUsersequest, Db1, dbPointer, false, false);
                }
            });

            return notDeletedUsers;
        }


        public async Task<List<Object>> unmapParticipantsFromSkill(dynamic unmapUsersequest, Skilltron_ClientConnection Db1, string dbPointer, bool checkForClassroomPresent = false, bool checkForLivePresentor = true)
        {
            int skillId = unmapUsersequest.skillId;
            List<Object> notDeletedUsers = new List<object>();
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db1);
            var learners = new List<int>();
            var trainers = new List<dynamic>();
            var skillName = DBEntityHelper.getSkillName(skillId, dbPointer);
            skillName = (!string.IsNullOrWhiteSpace(skillName)) ? skillName : skillId.ToString();
            var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
            foreach (var user in unmapUsersequest.users)
            {
                int userId = user.userId;
                string userRoleName = user.userRoleName;
                try
                {
                    await DBEntityHelper.unmapUserFromSkill(skillId, userId, Db1, dbPointer, userRoleName, currUser, accessTokenString, checkForClassroomPresent, checkForLivePresentor);
                    if(userRoleName.ToLower() == "learner") {
                        learners.Add(userId);
                    } else if( userRoleName.ToLower() == "trainer" || userRoleName.ToLower() == "skill master") { 
                        trainers.Add(userId);
                    }
                }
                catch (HttpResponseException e)
                {
                    dynamic errorCode = null;
                    var errorCodeString = await e.Response.Content.ReadAsStringAsync();
                    if(!string.IsNullOrEmpty(errorCodeString))
                    {
                        errorCode = JObject.Parse(errorCodeString);

                    }
                    Object exception = new
                    {
                        userId = userId,
                        errorCode = errorCode.errorCode ?? e.Message
                    };
                    notDeletedUsers.Add(exception);

                }
            }

            if(learners.Any())
            {
                await DBEntityHelper.PublishEventOnRemovalOfSkillForUserAsync(skillId, learners, dbPointer);
            }

            //Auditlog for skill unenrollment
            var auditlogEvent = AuditLogEvents.SKILLUNENROLLMENT;
            if (learners.Count > 0) {
                var uniqueIdentifier = Guid.NewGuid();
                var auditRequest = new
                {
                    auditEvent = auditlogEvent.ToString(),
                    auditLogInfo = new
                    {
                        skillId = skillId,
                        userRoleName = "Learner",
                        actionDetail = $"{learners.Count} {(learners.Count > 1 ? "users" : "user")} unenrolled from {terminology.skill} - {skillName}",
                        skillName = Regex.Replace(skillName.ToLower(), @"\s", "")
                    },
                    performedBy = currUser.UserId,
                    performedByName = currUser.FirstName + (!(string.IsNullOrWhiteSpace(currUser.LastName)) ? $" {currUser.LastName}" : ""),
                    performedOn = DateTime.UtcNow,
                    dbPointer,
                    uniqueIdentifier
                };
                AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);
                List<List<int>> learnerIdChunks = AppHelpers.ListPartitionToChunks<int>(learners, 1000);
                foreach (var learnerIdsToLog in learnerIdChunks) {
                    var auditDetailedRequest = new { auditEvent = auditlogEvent.ToString() + "_DETAILED",
                        auditLogInfo = new { userId = learnerIdsToLog.ToList() },
                        dbPointer,
                        uniqueIdentifier
                    };
                    AppHelpers.pushtoAuditLogAsync(auditDetailedRequest, dbPointer);
                }
            }

            return notDeletedUsers;
        }

        [HttpGet, Route("api/skill/getUDFSMappingsSummaryForSKill")]
        public List<UserDefinedFieldsToSkillsMapping> getUDFSMappingsSummaryForSKill(int skillId)
        {
            var queries = new SqlQueries
            {
                SqlQueryString = "EXEC GetDefaultSkillMappingDetails @skillId",
                PostgreSqlQueryString = "SELECT * FROM get_default_skill_mapping_details(@skillId)"
            };
            List<UserDefinedFieldsToSkillsMappingInternal> udfSkillsMappingsFromDB = UnityConfig.GetService<IDapperHelper>().QueryList<UserDefinedFieldsToSkillsMappingInternal>(queries, new { skillId }, dbPointer);

            List<UserDefinedFieldsToSkillsMapping> udfSkillsMappings = new List<UserDefinedFieldsToSkillsMapping>();

            foreach (var udfSkillMappingDBObject in udfSkillsMappingsFromDB)
            {
                var returnObject = new UserDefinedFieldsToSkillsMapping();
                if (!string.IsNullOrEmpty(udfSkillMappingDBObject.qualifyingFieldsJson))
                {
                    returnObject.qualifyingFields = JsonConvert.DeserializeObject<List<OrganizationMetaFieldWithValuesSummary>>(udfSkillMappingDBObject.qualifyingFieldsJson);
                }

                if (!string.IsNullOrEmpty(udfSkillMappingDBObject.defaultSkillsJson))
                {
                    returnObject.defaultSkills = JsonConvert.DeserializeObject<List<SkillMappingRequest>>(udfSkillMappingDBObject.defaultSkillsJson);
                }
                udfSkillsMappings.Add(returnObject);
            }

            return udfSkillsMappings;
        }

        #endregion

        #region Learner Landing page

        [HttpPost, Route("api/module/getEnrollableModulesInSkills")]
        public List<ModuleSearchingResult> getEnrollableModulesInSkills(EnrollableModulesRequest enrollableModulesRequest)
        {
            var userDetails = (from user in Db.Users
                               where user.User_Id == enrollableModulesRequest.userId
                               select new MinimalisticUser
                               {
                                   UserId = user.User_Id,
                                   dbPointer = dbPointer,
                                   UserName = user.User_Name
                               }).FirstOrDefault();

            var publishedModuleStates = new List<int>
            {
                (int) ModuleStates.PUBLISHED,
                (int) ModuleStates.REPUBLISHED
            };
            var selfEnrollableSkillModules = (from module in Db.Modules
                                              join program in Db.Programs on module.Skills.Program_Id equals
                                              program.Program_Id
                                              where enrollableModulesRequest.skillIds.Contains
                                              (module.Skill_ID) && module.Module_Author != enrollableModulesRequest.userId &&
                                            module.Allow_Self_Enrollment && !module.Module_Auto_Publish
                                            && !module.Module_Audiences.Any(audience => audience.User_Id ==
                                            enrollableModulesRequest.userId) && (module.Module_Type == (int)ModuleTypes.LIVE
                                            || publishedModuleStates.Contains(module.Module_State))
                                              select new ModuleSearchingResult
                                              {
                                                  moduleId = module.Module_ID,
                                                  name = module.Module_Name,
                                                  description = module.Module_Description,
                                                  rating = module.Average_Rating,
                                                  preRequisiteCount = module.Module_Prerequisites.Count(),
                                                  isEnrolledAlready = false,
                                                  completedLearnersCount = module.Module_Audiences.Count(audience => audience.Is_Complete),
                                                  allLearnersCount = module.Module_Audiences.Count(),
                                                  isEnrolledInSkill = module.Skills.Skill_Users_Mapping.Any(m => m.User_Id == userId && m.User_Context_Id == (int)SkillEngagementTypes.LEARNER),
                                                  targetCompetencyLevel = 0,
                                                  lessonId = module.Module_LessonId,
                                                  metaInformation = module.Module_Metadata,
                                                  moduleType = module.Module_Type,
                                                  skillId = module.Skill_ID,
                                                  allowSelfEnrollment = module.Allow_Self_Enrollment,
                                                  skillName = module.Skills.Skill_Name,
                                                  programName = program.Program_Name,
                                                  programType = program.Program_Type,
                                                  publishDate = module.Module_Publish_Date,
                                                  moduleDueDate = module.Module_Due_Date,
                                                  moduleImageUrl = module.Module_Image_URL,
                                                  discoverabilityData = new DiscoverabilitySettings
                                                  {
                                                      isSelfEnrollmentAllowed = module.Allow_Self_Enrollment,
                                                      competencyLevel = module.Target_Competency_Level,
                                                      searchKeyWords = module.Search_Keywords,
                                                      moduleTags = module.Module_Tag_Mapping.Select(tag => new ModuleTag
                                                      {
                                                          tagId = tag.Module_Tags.Tag_Id,
                                                          tagName = tag.Module_Tags.Tag_Name,
                                                          isPrimary = tag.Module_Tags.Is_Primary
                                                      }).ToList()
                                                  }
                                              }).ToList();
            selfEnrollableSkillModules.ForEach(r =>
            {
                r.moduleDueDate = AppHelpers.getDateInUTCFormatForClient(r.moduleDueDate);
            });
            return DBEntityHelper.curateSearchResults(Db, userDetails, selfEnrollableSkillModules, true);
        }


        [HttpGet, Route("api/module/getPagedToDoList")]
        public dynamic getPagedToDoList()
        {
            CommonResultSetParameters queryParams = getCommonResultSetParameters();
            int timeZoneOffset = Int32.Parse(Request.GetQueryString("timeZoneOffset", "0"));
            string sortBy = queryParams.sortBy.FirstOrDefault();
            TodoFilter filter = new TodoFilter(Request);
            return getToDoListData(queryParams.offset, queryParams.limit, sortBy, filter, timeZoneOffset);
        }

        private dynamic getToDoListData(int offset, int limit, string sortBy = "", TodoFilter filter = null, int timeZoneOffset = 0)
        {
            var dbToUse = getDBConnectionToUseForHomePageData();
            int sortColumn = 0;
            int sortType = 0;
            List<TodoModuleResultSet> todoModules = new List<TodoModuleResultSet>() { };
            switch (sortBy)
            {
                case "dueDate":
                    sortColumn = 1;
                    break;
                case "enrollmentDate":
                    sortColumn = 2;
                    break;
                case "recentlyAccessed":
                    sortColumn = 3;
                    sortType = 1;
                    break;
                case "dueDateDesc":
                    sortColumn = 1;
                    sortType = 1;
                    break;
                case "enrollmentDateDesc":
                    sortColumn = 2;
                    sortType = 1;
                    break;
                default:
                    sortColumn = 0;
                    break;
            }
            List<TodoModuleSet> todoModuleSets = new List<TodoModuleSet>() { };
            var cmd = dbToUse.Database.Connection.CreateCommand();
            cmd.CommandType = CommandType.StoredProcedure;
            cmd.CommandText = "GetAccessiblePendingModuleIds";
            cmd.Parameters.Add(new SqlParameter("@userId", userId));
            cmd.Parameters.Add(new SqlParameter("@sortColumn", sortColumn));
            cmd.Parameters.Add(new SqlParameter("@sortType", sortType));
            cmd.Parameters.Add(new SqlParameter("@rowCount", limit));
            cmd.Parameters.Add(new SqlParameter("@offset", offset));
            cmd.Parameters.Add(new SqlParameter("@excludePastDueModules", AppHelpers.excludeMissedModules(Db)));
            var totalModuleCountParam = cmd.CreateParameter();
            totalModuleCountParam.ParameterName = "@totalModuleCount";
            totalModuleCountParam.Direction = ParameterDirection.Output;
            totalModuleCountParam.DbType = DbType.Int32;
            cmd.Parameters.Add(totalModuleCountParam);
            var selfPacedModuleCountParam = cmd.CreateParameter();
            selfPacedModuleCountParam.ParameterName = "@selfPacedModuleCount";
            selfPacedModuleCountParam.Direction = ParameterDirection.Output;
            selfPacedModuleCountParam.DbType = DbType.Int32;
            cmd.Parameters.Add(selfPacedModuleCountParam);
            var liveModuleCountParam = cmd.CreateParameter();
            liveModuleCountParam.ParameterName = "@liveModuleCount";
            liveModuleCountParam.Direction = ParameterDirection.Output;
            liveModuleCountParam.DbType = DbType.Int32;
            cmd.Parameters.Add(liveModuleCountParam);
            var iltModuleCountParam = cmd.CreateParameter();
            iltModuleCountParam.ParameterName = "@iltModuleCount";
            iltModuleCountParam.Direction = ParameterDirection.Output;
            iltModuleCountParam.DbType = DbType.Int32;
            cmd.Parameters.Add(iltModuleCountParam);
            var moocModuleCountParam = cmd.CreateParameter();
            moocModuleCountParam.ParameterName = "@moocModuleCount";
            moocModuleCountParam.Direction = ParameterDirection.Output;
            moocModuleCountParam.DbType = DbType.Int32;
            cmd.Parameters.Add(moocModuleCountParam);
            SqlParameter moduleTypesParam = new SqlParameter("@moduleTypes", filter != null && filter.moduleType != null ? (object)filter.moduleType : DBNull.Value);
            cmd.Parameters.Add(moduleTypesParam);
            SqlParameter moduleProvidersParam = new SqlParameter("@moduleProviders", filter != null && filter.moduleProvider != null ? (object)filter.moduleProvider : DBNull.Value);
            cmd.Parameters.Add(moduleProvidersParam);
            SqlParameter skillsParam = new SqlParameter("@skills", filter != null && filter.skillIds != null ? (object)filter.skillIds : DBNull.Value);
            cmd.Parameters.Add(skillsParam);
            SqlParameter programsParam = new SqlParameter("@programs", filter != null && filter.programIds != null ? (object)filter.programIds : DBNull.Value);
            cmd.Parameters.Add(programsParam);
            SqlParameter statusParam = new SqlParameter("@status", filter != null && filter.status != null ? (object)filter.status : DBNull.Value);
            cmd.Parameters.Add(statusParam);
            SqlParameter enrolledPeriodsParam = new SqlParameter("@enrolledPeriods", filter != null && filter.enrolledPeriods != null ? (object)filter.enrolledPeriods : DBNull.Value);
            cmd.Parameters.Add(enrolledPeriodsParam);
            SqlParameter duePeriodsParam = new SqlParameter("@duePeriods", filter != null && filter.duePeriods != null ? (object)filter.duePeriods : DBNull.Value);
            cmd.Parameters.Add(duePeriodsParam);
            var filteredModuleCountParam = cmd.CreateParameter();
            filteredModuleCountParam.ParameterName = "@filteredModulesCount";
            filteredModuleCountParam.Direction = ParameterDirection.Output;
            filteredModuleCountParam.DbType = DbType.Int32;
            cmd.Parameters.Add(filteredModuleCountParam);
            cmd.Parameters.Add(new SqlParameter("@timeZoneOffset", timeZoneOffset));
            cmd.Parameters.Add(new SqlParameter("@forSkills", filter != null && !string.IsNullOrEmpty(filter.forSkills) ? (object)filter.forSkills : DBNull.Value));
            cmd.Parameters.Add(new SqlParameter("@excludeSkills", filter != null && !string.IsNullOrEmpty(filter.excludeSkills) ? (object)filter.excludeSkills : DBNull.Value));
            cmd.Parameters.Add(new SqlParameter("@searchText", filter != null && !string.IsNullOrEmpty(filter.searchText) ? (object)filter.searchText : DBNull.Value));

            List<LearnerPendingModuleInfo> todoModuleResults = new List<LearnerPendingModuleInfo>() { };
            List<ApplicableFilter> filtersApplicable = new List<ApplicableFilter>() { };
            try
            {
                dbToUse.Database.Connection.Open();
                cmd.CommandTimeout = 300;
                var reader = cmd.ExecuteReader();
                /*
                 * Reader returns the todo modules in the first result set and applicable filters in the next result set.
                 *
                 **/
                if (reader.HasRows)
                {
                    DataTable todoModulesDataTable = new DataTable();
                    todoModulesDataTable.Load(reader);
                    todoModuleSets = AppHelpers.DataTableToList<TodoModuleSet>(todoModulesDataTable);
                    todoModuleResults = getProcessedTodoModuleResults(todoModuleSets);

                    DataTable applicableFiltersTable = new DataTable();
                    applicableFiltersTable.Load(reader);
                    filtersApplicable = AppHelpers.DataTableToList<ApplicableFilter>(applicableFiltersTable);
                }
                reader.Close();
                return new
                {
                    pendingModules = todoModuleResults,
                    totalCount = totalModuleCountParam.Value,
                    selfPacedModuleCount = selfPacedModuleCountParam.Value,
                    liveModuleCount = liveModuleCountParam.Value,
                    iltModuleCount = iltModuleCountParam.Value,
                    moocModuleCount = moocModuleCountParam.Value,
                    filtersApplicable = filtersApplicable,
                    filteredCount = filteredModuleCountParam.Value
                };

            }
            catch (Exception ex)
            {
                throw ex;
            }
            finally
            {
                dbToUse.Database.Connection.Close();
            }

        }

        private List<LearnerPendingModuleInfo> getProcessedTodoModuleResults(List<TodoModuleSet> todoModuleSets)
        {
            bool isVersionEnabled = AppHelpers.IsVersionEnabled(dbPointer);
            List<int> moduleIdList = todoModuleSets.Where(module => !string.IsNullOrEmpty(module.moduleAudienceJSON)).Select((module) =>
            {
                ModuleAudience moduleAudience = JsonConvert.DeserializeObject<ModuleAudience>(module.moduleAudienceJSON);
                return moduleAudience.moduleId;
            }).ToList();

            List<ModuleAttributeValue> moduleAttributeValues = DBEntityHelper.getModuleAttributeValues(Db, moduleIdList);
            List<TodoModuleResultSet> todoModules = new List<TodoModuleResultSet>() { };
            //Sorting the results in the fetched order from db
            todoModuleSets.ForEach(module =>
            {
                TodoModuleResultSet resultToAdd = new TodoModuleResultSet();
                List<ModuleAttributeValue> filteredModuleAttributeValues = new List<ModuleAttributeValue>();
                if (!string.IsNullOrEmpty(module.moduleAudienceJSON))
                {
                    ModuleAudience moduleAudience = JsonConvert.DeserializeObject<ModuleAudience>(module.moduleAudienceJSON);
                    resultToAdd.moduleAudience = moduleAudience;
                    filteredModuleAttributeValues = moduleAttributeValues.Where((attribute) => attribute.moduleId == moduleAudience.moduleId).ToList();
                }
                if (!string.IsNullOrEmpty(module.moduleJSON))
                {
                    LearnerSkillModule skillModule = JsonConvert.DeserializeObject<LearnerSkillModule>(module.moduleJSON);
                    resultToAdd.module = skillModule;
                    resultToAdd.module.discoverabilityData = new DiscoverabilitySettings { isSelfEnrollmentAllowed = skillModule.allowSelfEnrollment, moduleAttributeValues = filteredModuleAttributeValues };
                }
                if (module.moduleType == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(module.modulePrerequisitesJSON))
                {
                    List<ModulePrerequisites> modulePrerequisites = JsonConvert.DeserializeObject<List<ModulePrerequisites>>(module.modulePrerequisitesJSON);
                    resultToAdd.modulePrerequisites = modulePrerequisites;
                }
                else
                {
                    resultToAdd.modulePrerequisites = new List<ModulePrerequisites>();
                }
                if (!string.IsNullOrEmpty(module.activitiesJSON))
                {
                    List<ModuleActivity> moduleActivities = JsonConvert.DeserializeObject<List<ModuleActivity>>(module.activitiesJSON);
                    resultToAdd.activities = moduleActivities;
                }
                else
                {
                    resultToAdd.activities = new List<ModuleActivity>();
                }
                if (!string.IsNullOrEmpty(module.moduleSkillJSON))
                {
                    SkillInfo skillInfo = JsonConvert.DeserializeObject<SkillInfo>(module.moduleSkillJSON);
                    resultToAdd.moduleSkill = skillInfo;
                }

                resultToAdd.module.completionDueDate = AppHelpers.getDateInUTCFormatForClient(module.dueDate) ?? module.dueDate;
                todoModules.Add(resultToAdd);
            });

            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            var liveClassConfig = DBModuleEntityHelper.getLiveClassConfig(Db, dbPointer);

            // Look up  relevant MOOC course data
            var relevantMoocCourseIds = todoModules
                .Where(record => record.module.moduleType == (int)ModuleTypes.MOOC)
                .Select(record => record.module.lessonId).ToList();
            var relevantMoocCourses = (from moocCourse in Db.MOOC_Course_Catalog
                                       where relevantMoocCourseIds.Contains(moocCourse.MOOC_Course_ID)
                                       select new
                                       {
                                           moocCourse.MOOC_Course_ID,
                                           moocCourse.Course_Url,
                                           moocCourse.MOOC_Partners.Partner_Name,
                                           moocCourse.Partner_ID,
                                           moocCourse.Course_Meta_Data,
                                           moocCourse.Course_Poster_Image,
                                           moocCourse.MOOC_Partners.Meta_Data,
                                           moocCourse.Partner_Course_ID
                                       }).ToList();
            var hostName = relevantMoocCourses.Any() ? Db.Organization_Information.First().Client_Url : "";
            var moduleIds = todoModules.Select(a => a.module.moduleId).ToList();

            var liveModuleIds = todoModules.Where(p => p.module.moduleType == (int)ModuleTypes.LIVE)
                .Where(p => p.module.lessonId != null && p.module.lessonId > 0)
                .Select(p => p.module.moduleId).ToList();
            var liveSessionRecordingStatus = new List<LiveSessionRecordingStatus>();
            if (liveModuleIds.Count > 0)
            {
                liveSessionRecordingStatus = LiveMicroServiceHelper.getLiveSessionRecordingStatus(liveModuleIds, dbPointer, accessTokenString);
            }

            List<LearnerPendingModuleInfo> reportList = new List<LearnerPendingModuleInfo>();
            foreach (var module in todoModules)
            {
                var recordingAvailable = false;
                var preRequisiteModules = new List<BasicModuleInfo> ();
                

                module.modulePrerequisites.ForEach(modulerecord =>
                {
                    var isComplete = modulerecord.isComplete;

                    if (!isComplete && isVersionEnabled)
                    {
                        isComplete = DBModuleEntityHelper.IsAnyModuleVersionCompleted((int)modulerecord.PrerequesiteParentModuleId, userId, dbPointer).Result;
                    }

                    if(!isComplete)
                    {
                        preRequisiteModules.Add(new BasicModuleInfo
                        {
                            name = modulerecord.name,
                            moduleId = (int)modulerecord.ModuleId
                        });
                    }
                });

                var isInWaitlist = false;

                int moocPartnerId = 0;
                double completedActivitiesCount = module.activities.Count(a => a.isConsumed);
                string moocCourseProviderName = "", moocCourseUrl = "", partnerRedirectUrl = ""; var batchDetail = new ModuleBatch();
                switch (module.module.moduleType)
                {
                    case (int)ModuleTypes.SELFPACED:
                        break;

                    case (int)ModuleTypes.MOOC:
                        var moocCourse = relevantMoocCourses.First(c => c.MOOC_Course_ID == module.module.lessonId);
                        module.module.activityCount = 1;
                        completedActivitiesCount = module.moduleAudience.completionPercentage / 100;
                        moocCourseProviderName = moocCourse.Partner_Name;
                        moocPartnerId = moocCourse.Partner_ID;
                        module.module.imageUrl = moocCourse.Course_Poster_Image;
                        var moocUrls = SkillModule.getMoocModuleUrlForUser(hostName, currUser, moocCourse.Course_Url, (MoocPartners)moocCourse.Partner_ID, moocCourse.Course_Meta_Data, moocCourse.Meta_Data, moocCourse.Partner_Course_ID);
                        moocCourseUrl = moocUrls.redirectUrl;
                        partnerRedirectUrl = moocUrls.partnerRedirectUrl;
                        break;
                    case (int)ModuleTypes.CLASSROOM:
                        if (!string.IsNullOrEmpty(module.moduleAudience.audienceMeta))
                        {
                            var audienceMeta = JsonConvert.DeserializeObject<AudienceMetaInfo>(module.moduleAudience.audienceMeta);
                            batchDetail = (from batch in Db.Module_Batches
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
                            if (batchDetail != null)
                            {
                                batchDetail.batchStartDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchStartDate);
                                batchDetail.batchEndDate = AppHelpers.getDateInUTCFormatForClient(batchDetail.batchEndDate);
                            }


                            if (audienceMeta.participantMode == (int)AudienceEnrollmentMode.WAITING)
                            {
                                isInWaitlist = true;
                            }

                        }

                        break;
                }

                var reportRecord = new LearnerPendingModuleInfo
                {
                    moduleId = module.moduleAudience.moduleId,
                    skillId = module.module.skillId,
                    enrollmentType = module.moduleAudience.enrollmentType,
                    audienceMeta = module.moduleAudience.audienceMeta,
                    activityCount = module.module.activityCount,
                    moduleType = module.module.moduleType,
                    description = module.module.description,
                    name = module.module.name,
                    activities = module.activities.ToList(),
                    completedActivitiesCount = completedActivitiesCount,
                    state = module.module.state,
                    programId = module.moduleSkill.programId,
                    skillName = module.moduleSkill.name,
                    participationLog = module.moduleAudience.participationLog,
                    completionPercentage = module.moduleAudience.completionPercentage,
                    lessonId = module.module.lessonId,
                    batchInfo = batchDetail,
                    metaInformation = module.module.metaInformation,
                    liveClassConfig = liveClassConfig,
                    isInWaitlist = isInWaitlist,
                    moocCourseProviderName = moocCourseProviderName,
                    discoverabilityData = module.module.discoverabilityData,
                    enrollmentUrl = moocCourseUrl,
                    partnerRedirectUrl = partnerRedirectUrl,
                    preRequisiteModules = preRequisiteModules,
                    moocPartnerId = moocPartnerId,
                    isRecordingAvailable = recordingAvailable,
                    isComplete = module.moduleAudience.isCompleted,
                    moduleDueDate = AppHelpers.getDateInUTCFormatForClient(module.moduleAudience.completionDueDate),
                    publishDate = module.moduleAudience.publishedDate,
                    isMandatory = module.module.autoPublish,
                    moduleImageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(module.module.imageUrl, false),
                    completionDueDate = module.module.completionDueDate,
                    startedOn = module.moduleAudience.startedOn,
                    isEnrolledAlready = (module.moduleAudience != null),
                    moduleCost = module.module.moduleCost,
                    isRetired = module.module.isRetired ,
                    removedOn = module.module.removedOn,
                    versionNumber = module.module.versionNumber,
                    versionName = module.module.versionName,
                    parentModuleId = module.module.parentModuleId,
                    isMappedUnderJourney = DBEntityHelper.isLearnerAndModuleMappedToJourney(userId, module.moduleAudience.moduleId, Db)
                };
                var isAccessible = true;
                if (reportRecord.moduleType == (int)ModuleTypes.SELFPACED && !string.IsNullOrEmpty(reportRecord.metaInformation))
                {
                    var moduleMeta = JsonConvert.DeserializeObject<ClassRoomMetaData>(reportRecord.metaInformation);
                    isAccessible = (!moduleMeta.isDueLockNeeded || (moduleMeta.isDueLockNeeded && DateTime.UtcNow < reportRecord.moduleDueDate) || reportRecord.isComplete);
                }
                reportRecord.isAccessible = isAccessible;
                reportList.Add(reportRecord);
            }
            reportList = DBEntityHelper.updateCourseTypeAndMoocDetailsOnModules(reportList, Db, currUser);
            return reportList;
        }

        #endregion

        [HttpGet, Route("api/buzz/getUserSkillInfo")]
        public dynamic getUserSkillInfo(int programId, int userContext, int contextId)
        {
            return new
            {
                userSkillRoleInfo = DBEntityHelper.getUserSkillInfo(programId, userContext, contextId, userId, Db)
            };
        }


        [HttpGet, Route("api/module/isProcessInProgress")]
        public bool getIsProcessInProgress(string processKey)
        {
            String cacheString = RedisHelper.getItem($"{processKey}-{dbPointer}");

            if (!string.IsNullOrEmpty(cacheString) && (cacheString == ((int)ConvertionStatus.COMPLETED).ToString() || cacheString == ((int)ConvertionStatus.ERROR).ToString()))
            {
                RedisHelper.removeItem($"{processKey}-{dbPointer}");
                return false;
            }

            return !string.IsNullOrEmpty(cacheString);

        }

        [HttpGet, Route("api/learner/getRecommendationBasedOnTopicsLiked")]
        public dynamic getRecommendationBasedOnTopicsLiked(bool isUserOnNewSearch = true)
        {
            var result = DBEntityHelper.getModulesForExploration(Db, userId, -1, 20, dbPointer, true, true, isUserOnNewSearch, accessTokenString);
            var learningItems = new List<LearningItem>();
            var r = 1;
            result.recommendedModules.ForEach(m => learningItems.Add(new LearningItem
            {
                id = m.moduleId.ToString(),
                learningItemType = LearningItemType.MODULE,
                rank = r++
            }));
            var filteredModules = result.recommendedModules;
            filteredModules = DBEntityHelper.filterLockedModules(result.recommendedModules, Db);

            result.recommendedArtifactResult.results.ForEach(a => learningItems.Add(new LearningItem
            {
                id = a.id.ToString(),
                learningItemType = LearningItemType.ARTIFACT,
                rank = r++
            }));
            return new RecommendationSearchResult
            {
                learningItems = learningItems,
                modules = filteredModules,
                artefacts = result.recommendedArtifactResult.results
            };
        }

        [HttpGet, Route("api/learner/getRecommendationBasedOnUDFForLearner")]
        public dynamic getRecommendationBasedOnUDFForLearner(int udfId)
        {
            var learningItemsBasedOnRank = RecommendationsProfileBuilder.getRecommendationBasedOnUDFForLearner(udfId, userId, dbPointer);
            return getLearningItemDetails(learningItemsBasedOnRank);
        }

        [HttpGet, Route("api/learner/getRecommendationBasedOnUserSkills")]
        public dynamic getRecommendationBasedOnUserSkills(SkillEnrollmentTypes? enrollmentType = null)
        {
            var learningItemsBasedOnRank = RecommendationsProfileBuilder.getRecommendationBasedOnUserSkills(userId, enrollmentType, dbPointer);
            var learningItemDetails = getLearningItemDetails(learningItemsBasedOnRank);
            GetArtifactsWithSkillNameRelatedToUser(learningItemDetails.artefacts, enrollmentType);
            return learningItemDetails;
        }

        [HttpGet, Route("api/learner/recommendations/skill-gap")]
        public dynamic getRecommendationsBasedOnSkillGap()
        {
            bool isSkillAssessmentTaken = false;
            var learningItems = RecommendationsProfileBuilder.getRecommendationBasedOnSkillgap(userId, dbPointer,out isSkillAssessmentTaken,accessTokenString);
            var responseLearningItems = getLearningItemDetails(learningItems);
            GetArtifactsWithSkillNameRelatedToUser(responseLearningItems.artefacts, SkillEnrollmentTypes.ROLE_BASED);
            var returnEmptyResults = !responseLearningItems.artefacts.Any() && !responseLearningItems.modules.Any();
            return new
            {
                artefacts = responseLearningItems.artefacts,
                modules = responseLearningItems.modules,
                learningItems = returnEmptyResults ? new List<LearningItem>() : responseLearningItems.learningItems,
                isSkillAssessmentTaken = isSkillAssessmentTaken
            };
        }

        

        [HttpGet, Route("api/learner/getRecommendationBasedOnNewlyAddedToSkills")]
        public dynamic getRecommendationBasedOnNewlyAddedToSkills()
        {
            var learningItemsBasedOnRank = RecommendationsProfileBuilder.getRecommendationBasedOnNewlyAddedToSkills(userId, dbPointer);
            var resp = getLearningItemDetails(learningItemsBasedOnRank);
            var recommendedArtefacts = new List<Artifact>();
            if (ArtifactEntityHelper.isArtifactEnabled(Db))
            {
                recommendedArtefacts = ArtifactEntityHelper.getNewlyAddedArtefactsOnUserSkill(userId, dbPointer);
                resp.learningItems.AddRange(recommendedArtefacts.Select(x => new LearningItem { id = x.id, learningItemType = LearningItemType.ARTIFACT }));
            }
            resp.artefacts = recommendedArtefacts;
            GetArtifactsWithSkillNameRelatedToUser(resp.artefacts);
            return resp;
        }

        [HttpGet, Route("api/learner/getRecommendationBasedOnManagerContent")]
        public dynamic getRecommendationBasedOnManagerContent()
        {
            var learningItemsBasedOnRank = RecommendationsProfileBuilder.getRecommendationBasedOnManagerContent(userId, dbPointer);

            return getLearningItemDetails(learningItemsBasedOnRank);

        }

        [HttpGet, Route("api/learner/getRecommendationBasedOnRecentSearch")]
        public dynamic getRecommendationBasedOnRecentSearch()
        {
            var moduleRecommendations = RecommendationsProfileBuilder.getRecommendationBasedOnRecentSearch(userId, (int)LearningItemType.MODULE, dbPointer);
            var artefactRecommendations = RecommendationsProfileBuilder.getRecommendationBasedOnRecentSearch(userId, (int)LearningItemType.ARTIFACT, dbPointer);

            var learningItemsBasedOnRank = moduleRecommendations.Concat(artefactRecommendations).ToList();

            return getLearningItemDetails(learningItemsBasedOnRank);

        }

        //Above individual methods will be phased out once Web consumes this one
        [HttpGet, Route("api/learner/getRecommendationsByCategory")]
        public dynamic getRecommendationBasedOnRecentSearch(int categoryId, int? today)
        {
            int recommendationDay = today == null ? DateTime.Today.Day : (int)today;
            return RecommendationsProfileBuilder.getRecommendationData(categoryId, userId, dbPointer, null, recommendationDay);
        }

        [HttpGet, Route("api/learner/checkIfManagerHasLearnerContext")]
        public bool checkIfManagerHasLearnerContext()
        {
            return RecommendationsProfileBuilder.checkIfManagerHasLearnerContext(dbPointer, userId);
        }

        [HttpGet, Route("api/learner/recommendations/skills/rolebased/exist")]
        public bool CheckIfUserHasRolebasedSkillContentInRecommendation()
        {
            return RecommendationsProfileBuilder.CheckIfUserHasRolebasedSkillContentInRecommendation(userId, dbPointer);
        }

        [HttpHead, Route("api/learner/recommendations/skills/rolebased")]
        public HttpResponseMessage CheckIfUserHasRolebasedSkillsInRecommendation()
        {
            bool hasRoleBasedSkills = RecommendationsProfileBuilder.HasRoleBasedSkills(userId, dbPointer);
            if (hasRoleBasedSkills)
            {
                return new HttpResponseMessage(HttpStatusCode.OK);
            }
            else
            {
                throw new HttpResponseException(HttpStatusCode.NotFound);
            }
        }

        [HttpPost, Route("api/module/sendMoocModuleCompletionReminder")]
        public bool sendMoocModuleCompletionReminder(ModuleChangeRequest moduleChangeRequest)
        {
            TaskWithContext.Run(() =>
            {
                Skilltron_ClientConnection taskDbContext = new Skilltron_ClientConnection(dbPointer);
                var unCompletedLearners = DBModuleEntityHelper.GetUnCompletedLearners(taskDbContext, moduleChangeRequest, (int)NotificationMediums.EMAIL);
                var ioHelper = AppHelpers.getIoHelper();
                MOOCPartnerActionsManager moocPartnerActionsManager = new MOOCPartnerActionsManager(moduleChangeRequest.moduleId.ToString(), dbPointer, userId, accessTokenString);
                var hostedModuleDetails = moocPartnerActionsManager.getHostedModuleDetails();
                var isHostedModule = hostedModuleDetails != null && hostedModuleDetails.IsHostedModule;
                if (unCompletedLearners.Count > 0)
                {
                    var moocPartnerDetail = (from module in taskDbContext.Modules
                                             join moocCourse in taskDbContext.MOOC_Course_Catalog
                                             on module.Module_LessonId equals moocCourse.MOOC_Course_ID
                                             where module.Module_ID == moduleChangeRequest.moduleId
                                             select new
                                             {
                                                 providerName = moocCourse.MOOC_Partners.Partner_Name,
                                                 moocCourse.Course_Url,
                                                 moocCourse.Partner_ID,
                                                 moocCourse.Course_Meta_Data,
                                                 moocCourse.MOOC_Partners.Meta_Data,
                                                 moocCourse.Partner_Course_ID,
                                                 courseImage = moocCourse.Course_Poster_Image
                                             }).FirstOrDefault();

                    var orgInfo = (from dbOrgInfo in taskDbContext.Organization_Information
                                   select new
                                   {
                                       dbOrgInfo.Email_Title,
                                       dbOrgInfo.Client_Url,
                                       dbOrgInfo.Email_From_Address
                                   }).First();

                    unCompletedLearners.ForEach(learner =>
                    {
                        learner.skillImageUrl = moocPartnerDetail.courseImage;
                    });
                    var timeZoneKey = DBEntityHelper.getClientTimeZoneKey(taskDbContext);
                    var terminologyMaster = DBEntityHelper.initTerminology(taskDbContext);
                    var emailTypePrefs = DBEntityHelper.getEmailTypePreferenceVariants((int)EmailTemplateTypes.MOOC_COMPLETION_REMINDER, taskDbContext);

                    Parallel.ForEach(unCompletedLearners, user =>
                    {
                        var moduleUrl = DBEntityHelper.GetClientUrlForModule(isHostedModule, moduleChangeRequest.moduleId, orgInfo.Client_Url, dbPointer);
                        var emailTypePref = JsonConvert.DeserializeObject<EmailTypePreference>(JsonConvert.SerializeObject(emailTypePrefs.FirstOrDefault()));
                        var userLangVariant = emailTypePrefs.Where(a => a.LanguageCode == user.userPreferredLanguage).FirstOrDefault();

                        if (userLangVariant != null)
                        {
                            emailTypePref.TemplateFilePath = userLangVariant.TemplateFilePath;
                            emailTypePref.EmailHeaderText = userLangVariant.EmailHeaderText;
                            emailTypePref.EmailSubject = userLangVariant.EmailSubject;
                            emailTypePref.EmailFooterText = userLangVariant.EmailFooterText;
                        }
                        var moduleChangeEmailNotificationData = new SelfPacedModuleChangesNotificationEmail
                        {
                            userId = user.userId,
                            emailId = user.email,
                            learnerFirstName = user.firstName,
                            learnerLastName = user.lastName,
                            moduleName = user.moduleName,
                            moduleImageUrl = user.skillImageUrl,
                            skillImageUrl = user.skillImageUrl,
                            providerName = moocPartnerDetail.providerName,
                            moduleUrl = moduleUrl,
                            moduleTypeName = terminologyMaster.curateText("{term_mooc_module_1}", user.userPreferredLanguage),
                            skillName = user.skillName
                        };

                        EmailHelper emailHelper = new EmailHelper(emailTypePref, orgInfo.Email_Title, orgInfo.Email_From_Address);
                        emailHelper.sendEmail(
                            new List<EmailRecipients>() {
                                    new EmailRecipients
                                    {
                                        displayName = $"{moduleChangeEmailNotificationData.learnerFirstName} {moduleChangeEmailNotificationData.learnerLastName}",
                                        emailAddress = moduleChangeEmailNotificationData.emailId
                                    }
                            }, moduleChangeEmailNotificationData, dbPointer, null, null);
                    });

                }
            });

            return true;
        }

        [HttpPost, Route("api/module/logModuleAction")]
        public bool logModuleAction(ModuleActionLoggerRequest moduleActionLoggerRequest)
        {
            AppHelpers.LogRecommendationDetails(dbPointer, userId, moduleActionLoggerRequest);
            if (moduleActionLoggerRequest.action == UserEventLoggerActionTypes.ENROLL && moduleActionLoggerRequest.itemType == UserEventLoggerItemType.MODULE)
            {
                DBModuleEntityHelper.updateViewSourceForModule(int.Parse(moduleActionLoggerRequest.itemId), dbPointer, userId, moduleActionLoggerRequest.viewSource, moduleActionLoggerRequest.category);
            }
            return true;
        }


        [HttpGet, Route("api/journey/getModuleTerminologiesForSearch")]
        public dynamic getModuleTerminologiesForSearch()
        {

            return DBEntityHelper.getModuleTerminologiesForSearch(Db);
        }

        [HttpGet, Route("api/module/canTrainerAccessThisModule")]
        public bool canTrainerAccessThisModule()
        {
            int moduleId = Int32.Parse(Request.GetQueryString("moduleId", "0"));
            int skillId = Int32.Parse(Request.GetQueryString("skillId", "0"));
            var canTrainerAccess = false;
            if (skillId > 0 && moduleId > 0)
            {
                canTrainerAccess = (from module in Db.Skill_Master_Modules_Accessibility_View
                                    where module.User_Id == userId
                                    && module.Module_Id == moduleId
                                    && module.Skill_Id == skillId
                                    select module.Module_Id).Any();
            }
            return canTrainerAccess;
        }

        public RecommendationSearchResult getLearningItemDetails(List<LearningItem> learningItemsBasedOnRank)
        {
            var rand = new Random(DateTime.UtcNow.DayOfYear + 1);
            var randomRecommendations = learningItemsBasedOnRank.OrderBy(s => rand.Next(15)).Take(15).ToList();

            var artifactCfg = AppHelpers.getPlatformModuleConfiguration(Db);
            var moduleIds = randomRecommendations.Where(a => a.learningItemType == LearningItemType.MODULE).Select(b => Int32.Parse(b.id)).ToList();
            var artifactIds = randomRecommendations.Where(a => a.learningItemType == LearningItemType.ARTIFACT).Select(b => b.id).ToList();
            var moduleRecommendations = DBModuleEntityHelper.getModuleDetails(moduleIds, dbPointer, userId);
            var allowedModuleTypes = new List<int> { (int)ModuleTypes.SELFPACED, (int)ModuleTypes.MOOC };
            moduleRecommendations = moduleRecommendations.Where(moduleRec => allowedModuleTypes.Contains(moduleRec.moduleType)).ToList();
            randomRecommendations = randomRecommendations.Where(randomReco => (randomReco.learningItemType == LearningItemType.MODULE && moduleRecommendations.Any(x => x.moduleId == Convert.ToInt32(randomReco.id))) || (randomReco.learningItemType == LearningItemType.ARTIFACT)).ToList();
            moduleRecommendations = DBEntityHelper.filterOutPerDiscoverabilitySettings(Db, moduleRecommendations, userId);
            moduleRecommendations = DBEntityHelper.filterLockedModules(moduleRecommendations, Db);

            var artifactRecommendations = new List<Artifact>();
            if (ArtifactEntityHelper.isArtifactEnabled(Db))
            {
                var additionalFilters = ArtifactEntityHelper.getAdditionalFilters(Db, userId, out bool returnEmptyResuls, artifactCfg);
                if (!returnEmptyResuls)
                    artifactRecommendations = ArtifactEntityHelper.getRestrictedArtifactsByIds(Db, artifactIds, additionalFilters, false, userId);
            }

            return new RecommendationSearchResult
            {
                learningItems = randomRecommendations,
                modules = moduleRecommendations,
                artefacts = artifactRecommendations
            };
        }

        private void GetArtifactsWithSkillNameRelatedToUser(List<Artifact> artifactRecommendations, SkillEnrollmentTypes? enrollmentType = null)
        {
            var enrolledSkills = DBEntityHelper.GetEnrolledSkillsList(Db, userId, enrollmentType);
            artifactRecommendations.ForEach(artifact =>
            {
                var disprzSkillIds = artifact.disprzSkillIds;
                var enrolledSkillNamesForDisprzSkill = disprzSkillIds.Join(enrolledSkills, x => x, y => y.disprzSkillId, (x, y) =>
                {
                    return y.name;
                }).ToList();
                var skillName = enrolledSkillNamesForDisprzSkill.Where(x => artifact.skills.Contains(x)).FirstOrDefault();
                if (!string.IsNullOrEmpty(skillName))
                {
                    artifact.skills.Remove(skillName);
                    artifact.skills.Insert(0, skillName);
                }
            });
        }

        [HttpPost, Route("api/skill/moveSkill")]
        public async Task<bool> moveSkill(int programId, int skillId)
        {
            return await DBEntityHelper.moveSkillAsync(Db, programId, skillId);
        }

    }
}
