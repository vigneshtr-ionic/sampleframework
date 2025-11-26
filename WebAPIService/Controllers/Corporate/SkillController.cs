using DisprzCommonLibrary.Extensions;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using Newtonsoft.Json.Serialization;
using System;
using System.Collections.Generic;
using System.Data;
using System.Data.Entity;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web.Http;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Authorization;
using WebApiService.AppClasses.Authorization.Program;
using WebApiService.AppClasses.Authorization.Skill;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Observables;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.Models;
using WebApiService.SQLFiles;
using WebApiService.Utils;
using WebApiService.Errors;
using DisprzCommonLibrary.Models.SearchService;
using WebApiService.AppClasses.Enums;

namespace WebApiService.Controllers.Corporate
{
    //[ApiExplorerSettings(IgnoreApi = true)]
    /// <summary>
    /// Controller for Skill API's
    /// </summary>
    [SkilltronAuthFilter]
    public class SkillController : AppApiController
    {
        readonly IDapperHelper _dapperHelper;
        readonly ISqlFileHelper _sqlFileHelper;
        /// <summary>
        /// Constructor that injects dependencies
        /// </summary>
        /// <param name="dapperHelper"></param>
        /// <param name="sqlFileHelper"></param>
        public SkillController(IDapperHelper dapperHelper, ISqlFileHelper sqlFileHelper)
        {
            _dapperHelper = dapperHelper;
            _sqlFileHelper = sqlFileHelper;
        }
        [HttpGet, Route("api/skill/getSkillRoles/{userContext}")]
        public List<AppLevelRole> getSkillRoles(int userContext)
        {
            var response = DBEntityHelper.getRolesForUserContext(Db, userContext, currLanguage);
            return response;
        }

        [HttpGet, Route("api/skill/deleteSkill/{skillId}")]
        public async Task<bool> deleteSkill(int skillId)
        {
            if (!AccessHelper.canCreateSkill())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }
            if (!AccessHelper.isUserAllowedtoAccessSkill(skillId, (int)SkillEngagementTypes.SKILLMASTER))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }

            var result = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.DeleteSkill), queries =>
            {
                return _dapperHelper.QueryMultiple<string, int, int>(queries, new { skillId }, dbPointer);
            });

            var skillName = result.Item1?.FirstOrDefault();
            var skillBuzzIds = result.Item2 ?? new List<int>();
            var programType = result.Item3?.FirstOrDefault();

            if (skillBuzzIds.Any())
            {
                await TaskWithContext.Run(async () =>
                {
                    foreach (var buzzId in skillBuzzIds)
                    {
                        await DBEntityHelper.deleteBuzzPostById(Db, buzzId, dbPointer, accessTokenString);
                    }
                });
            }

            var userInfo = DBEntityHelper.getUserInfo(userId, Db, dbPointer);
            var userName = userInfo.FirstName + (!string.IsNullOrWhiteSpace(userInfo.LastName) ? $" {userInfo.LastName}" : "");
            var auditlogEvent = AuditLogEvents.SKILLDELETION;
            var terminology = DBEntityHelper.getTerminologyStrings(dbPointer);
            var auditRequest = new
            {
                auditEvent = auditlogEvent.ToString(),
                auditLogInfo = new
                {
                    skillId = skillId,
                    actionDetail = $"{terminology.skill} - {skillName} deleted by {userName}",
                    skillName = Regex.Replace(skillName.ToLower(), @"\s", "")
                },
                performedBy = userId,
                performedByName = userName,
                performedOn = DateTime.UtcNow,
                dbPointer,
                uniqueIdentifier = null as string
            };

            if (programType == (int)ProgramTypes.WORKSPACE)
            {
                IOCContainer.getAll<IContentFolderEvents>()
                           .ToList()
                           .ForEach(s => s.OnContentFolderDelete(dbPointer, skillId));
            }

            await AppHelpers.pushtoAuditLogAsync(auditRequest, dbPointer);

            return true;
        }

        [HttpPost, Route("api/skill/update")]
        public async Task<int> UpdateSkillAsync(SkillEntity skillentity)
        {
            if (!AccessHelper.canCreateSkill())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }
            if (skillentity.imageUrl.IsValidUrl())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
            }
            AppHelpers.ValidateRequestforFormulaInjection(skillentity);

            AppHelpers.ValidateDisprzSkillAtSkillCreation(Db, skillentity, true);

            var skillData = Db.Skills.Find(skillentity.skillId);
            if (!String.IsNullOrEmpty(skillData.Skill_Image_URL))
            {

                AppHelpers.getIoHelper().deleteFilesFromBlobPath(skillData.Skill_Image_URL, false, false);
                if (skillData.Skill_Image_URL.EndsWith(".png"))
                {
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(skillData.Skill_Image_URL.Replace(".png", "_Poster.png"), false, false);
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(skillData.Skill_Image_URL.Replace(".png", "_Poster_Mobile.png"), false, false);
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(skillData.Skill_Image_URL.Replace(".png", "_th.png"), false, false);
                }
                else
                {
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(skillData.Skill_Image_URL.Replace(".jpg", "_Poster.jpg"), false, false);
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(skillData.Skill_Image_URL.Replace(".jpg", "_Poster_Mobile.jpg"), false, false);
                    AppHelpers.getIoHelper().deleteFilesFromBlobPath(skillData.Skill_Image_URL.Replace(".jpg", "_th.jpg"), false, false);
                }

                skillData.Skill_Image_URL = "";
            }

            if (!String.IsNullOrEmpty(skillentity.imageUrl))
            {

                skillData.Skill_Image_URL = skillentity.imageUrl;
            }

            skillData.Skill_Name = skillentity.name?.Trim();
            skillData.Skill_Description = skillentity.description;
            skillData.Updated_On = DateTime.UtcNow;
            skillData.Disprz_Skill_Id = skillentity.disprzSkillId;
            Db.SaveChanges();

            var programType = (from program in Db.Programs where program.Program_Id == skillData.Program_Id select program.Program_Type).FirstOrDefault();

            if (programType == (int)ProgramTypes.WORKSPACE)
            {
                IOCContainer.getAll<IContentFolderEvents>()
                           .ToList()
                           .ForEach(s => s.OnContentFolderUpdate(dbPointer, skillentity.skillId));
            }

            await AddOrDeleteDefaultSkillAssessmentAsync(skillentity);

            return skillentity.skillId;
        }

        private async Task AddOrDeleteDefaultSkillAssessmentAsync(SkillEntity skillentity)
        {
            if(!AppHelpers.GetLXPConfigurations(Db).IsEnabled)
            {
                return;
            }

            var lxpSkillsServiceUrl = AppHelpers.getExternalConfigUrl(ExternalConfigs.LXPSKILLSSERVICEURL, dbPointer);
            var apiUrl = skillentity.disprzSkillId > 0
                    ? $"{lxpSkillsServiceUrl}v1/skill-assessments/configurations/default"
                    : $"{lxpSkillsServiceUrl}v1/skill-assessments/configurations";
            var httpMethod = skillentity.disprzSkillId > 0 ? HttpMethod.Post : HttpMethod.Delete;

            try
            {
                await AppHelpers.makeHttpRequestAsync(httpMethod, apiUrl, accessTokenString, JsonConvert.SerializeObject(new List<int> { skillentity.skillId }));
            }
            catch(Exception ex)
            {
                LogHelper.logError("Error occurred while calling lxpskillservice api to configure assessment ", ex);
                throw;
            }
        }

        [HttpPost, Route("api/skill/create")]
        public async Task<int> CreateSkillAsync(SkillEntity skillentity)
        {
            if (!AccessHelper.canCreateSkill())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }
            if (!AccessHelper.isUserHasAccesstoProgram(skillentity.programId))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, string.Empty, "User doesn't have access to program.");
            }
            if (skillentity.imageUrl.IsValidUrl())
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, APIResponseErrors.DIS_Common_010.ErrorCode, APIResponseErrors.DIS_Common_010.Message);
            }
            AppHelpers.ValidateRequestforFormulaInjection(skillentity);
            //Saving skill image to Blob
            if (!String.IsNullOrEmpty(skillentity.imageUrl))
            {
                skillentity.imageUrl = skillentity.imageUrl;
            }

            AppHelpers.ValidateDisprzSkillAtSkillCreation(Db, skillentity);

            var newSkill = Db.Skills.Create();
            newSkill.Skill_Name = skillentity.name?.Trim();
            newSkill.Skill_Description = skillentity.description ?? "";
            newSkill.Skill_Image_URL = skillentity.imageUrl;
            newSkill.Skill_Description = skillentity.description;
            newSkill.Skill_Created_By = userId;
            newSkill.Skill_CourseId = 0; //Not required anymore as we are moving to Live API 
            newSkill.Program_Id = skillentity.programId;
            newSkill.Updated_On = DateTime.UtcNow;
            newSkill.Disprz_Skill_Id = skillentity.disprzSkillId;
            newSkill.Proficiency_Scale_Code = DBEntityHelper.GetProficiencyScaleForLxpEssentialsClient(dbPointer);
            Db.Skills.Add(newSkill);
            Db.SaveChanges();

            var createdSkillId = newSkill.Skill_ID;
            var skillCreatorMapping = Db.Skill_Users_Mapping.Create();
            skillCreatorMapping.Skill_ID = createdSkillId;
            skillCreatorMapping.User_Id = userId;
            skillCreatorMapping.User_Context_Id = skillentity.userContext;
            skillCreatorMapping.Skill_User_Role_Name = skillentity.skillUserRoleName;
            skillCreatorMapping.Current_Competency_Level = 0; // Setting default value
            skillCreatorMapping.Updated_On = DateTime.UtcNow;
            Db.Skill_Users_Mapping.Add(skillCreatorMapping);
            Db.SaveChanges();
            TaskWithContext.Run(() =>
            {
                DBEntityHelper.addSuperAdminsToSkill(dbPointer, userId, newSkill.Skill_ID, currLanguage);
            });

            var programType = (from program in Db.Programs where program.Program_Id == newSkill.Program_Id select program.Program_Type).FirstOrDefault();

            if (programType == (int)ProgramTypes.WORKSPACE)
            {
                IOCContainer.getAll<IContentFolderEvents>()
                           .ToList()
                           .ForEach(s => s.OnContentFolderCreate(dbPointer, newSkill.Skill_ID));
            }

            skillentity.skillId = createdSkillId;
            await AddOrDeleteDefaultSkillAssessmentAsync(skillentity);

            return createdSkillId;
        }

        [HttpPost, Route("api/skill/mapSpecificSkillsToUser")]
        public bool mapSpecificSkillsToUser(UserSkillsMappingRequest request)
        {
            IEnumerable<string> userAgentValues;
            bool isDisprzApp = Request.Headers.TryGetValues("User-Agent", out userAgentValues) &&
                                userAgentValues.Any(v => v.Contains("DisprzApp"));
            if (isDisprzApp && request.enrollmentSource == EnrollmentSource.ADD_SKILL)
            {
                request.isSkillDrivenEnrolment = true;
            }

            if (request.moduleIdToMap > 0)
            {
                if (!DBEntityHelper.isModuleInJourneyUnLocked(userId, request.moduleIdToMap, Db))
                {
                    throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "MODULE_LOCKED_IN_JOURNEY", $"Module locked in journey");
                }
            }
            if (request.fieldsToUpdate != null && request.fieldsToUpdate.Any())
            {
                var fieldIdsToUpdate = request.fieldsToUpdate.Select(f => f.fieldId).ToList();
                var userMetaDataObjects = (from userFieldValueRecord in Db.User_Meta_Data
                                           where userFieldValueRecord.User_Id == userId &&
                                                 fieldIdsToUpdate.Contains(userFieldValueRecord.Field_Id)
                                           select userFieldValueRecord).ToList();

                var utcnow = DateTime.UtcNow;
                userMetaDataObjects.ForEach(userMeta =>
                {
                    var fieldValueToSet = request.fieldsToUpdate.First(f => f.fieldId == userMeta.Field_Id).fieldValue;
                    userMeta.Field_Value = fieldValueToSet;
                    userMeta.Updated_On = utcnow;
                });
                Db.SaveChanges();
            }

            var skillIds = request.skills.Select(s => s.skillId).ToList();
            List<Skill_Users_Mapping> skillUsers = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetUserForSkills), queries =>
            {
                return _dapperHelper.QueryList<Skill_Users_Mapping>(queries, new { skillIds = string.Join(",",skillIds), userId = userId, userContextId = request.userContext }, dbPointer);
            });

            if (String.IsNullOrEmpty(request.userRoleName))
            {
                request.userRoleName = (from userRoles in Db.User_Roles
                                        where userRoles.User_Role_Context_Id == request.userContext
                                        select userRoles.User_Role_Name).Distinct().FirstOrDefault();
            }

            if (request.userRoleName != null)
            {
                var skillUsersToUpdate = new List<SkillMappingUpdate>();
                foreach (var skillId in skillIds)
                {
                    var existingMapping = skillUsers.FirstOrDefault(skillUser => skillUser.User_Id == userId && skillUser.Skill_ID == skillId);
                    var skillEnrolmentRequest = request.skills.FirstOrDefault(s => s.skillId == skillId);

                    if (skillUsers.Any(skillUser => skillUser.User_Id == userId))
                    {
                        // If user is already mapped to this skill, update mapping
                        skillUsersToUpdate.Add(new SkillMappingUpdate
                        {
                            competencyLevel = skillEnrolmentRequest.competencyLevel,
                            skillId = skillId,
                            userId = userId,
                            userContext = request.userContext,
                            isSkillDrivenEnrolment = existingMapping?.Is_Skill_Driven_Enrolment == true ? true : request.isSkillDrivenEnrolment
                        });
                        continue;

                    }

                    var learnerRequest = new AddLearnerRequest
                    {
                        learnerIds = new List<int>() { userId },
                        skillId = skillId,
                        userContext = request.userContext > 0 ? request.userContext : (int)UserContexts.LEARNER,
                        userRoleName = request.userRoleName,
                        competencyLevel = skillEnrolmentRequest.competencyLevel,
                        isSelfEnrolled = request.isSelfEnrolled,
                        isSkillDrivenEnrolment = request.isSkillDrivenEnrolment,
                        moduleIdsToExclude = request.moduleIdsToExclude,
                        metaData = request.metaData,
                        usersToTargetProficiencyMap = new Dictionary<int, int?> { { userId, skillEnrolmentRequest.targetProficiencyLevel } },
                    };
                    DBEntityHelper.mapUserstoSkill(learnerRequest, Db, dbPointer, false, accessTokenString);
                }
                if (skillUsersToUpdate.Any())
                {
                    var usersToUpdateJson = JsonConvert.SerializeObject(skillUsersToUpdate);
                    _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.UpdateCompetencyLevelForSkillMapping), queries =>
                    {
                        return _dapperHelper.Execute(queries, new { usersToUpdateJson }, dbPointer);
                    });
                }
            }
            return true;
        }

        [HttpPost, Route("api/skill/getSkillAssignmentsForUDFValues")]
        public List<SkillMappingRequest> getSkillIdAssignmentsForUDFValues(List<OrganizationMetaField> fields)
        {
            int userIdToGetUdf = int.TryParse(Request.GetQueryString("userId"), out userIdToGetUdf) ? userIdToGetUdf : 0;
            // get meta data values for user if the query string has userId
            if (userIdToGetUdf != 0)
            {
                fields = (from userFieldValue in Db.User_Meta_Data
                          where userFieldValue.User_Id == userIdToGetUdf &&
                                userFieldValue.Organisation_Meta_Data_Definitions.Field_Type == "List"
                          select new OrganizationMetaField
                          {
                              fieldId = userFieldValue.Field_Id,
                              fieldValue = userFieldValue.Field_Value
                          }).ToList();
            }
            // Derive a list of values from fields, which can ve Comparable with what's in the DB. This technique was forcefully adopted
            // as other types comparing was not accepted at run-time between DBContext adn other context.
            var userMetaDataValueIdentifiers = fields.Select(field => $"{field.fieldId.ToString()}-{field.fieldValue}").ToList();

            // match with skill associations
            var skillMappingsList = (from udfsFieldAssociation in Db.UDFS_Mapping_Field_Value_Associations
                                     where userMetaDataValueIdentifiers.Contains(
                                         string.Concat(udfsFieldAssociation.Field_Id.ToString(), "-", udfsFieldAssociation.List_Item_Id))
                                     select udfsFieldAssociation.User_Defined_Fields_Skills_Mapping.UDFS_Mapping_Skill_Associations
                                         .Select(s => new SkillMappingRequest
                                         {
                                             skillId = s.Skill_Id,
                                             name = s.Skills.Skill_Name,
                                             isMandatory = s.Is_Mandatory,
                                             competencyLevel = s.Target_Competency_Level
                                         }).ToList()).ToList();

            var skillIdsToReturn = new List<SkillMappingRequest>();
            foreach (var skillMappings in skillMappingsList)
            {
                skillIdsToReturn.AddRange(skillMappings);
            }

            return skillIdsToReturn;
        }

        [HttpGet, Route("api/skill/getSkillExplorationDataForLearner/{shouldIncludeAllPrograms}")]
        public object getSkillExplorationDataForLearner(bool shouldIncludeAllPrograms)
        {
            var skillsDetails = (from skillUsers in Db.Skill_Users_Mapping
                                 where skillUsers.User_Id.Equals(userId) &&
                                       skillUsers.User_Context_Id.Equals((int)SkillEngagementTypes.LEARNER)
                                 select new
                                 {
                                     skillsProgramIds = skillUsers.Skills.Program_Id,
                                     isSelfEnrolled = skillUsers.Is_User_Self_Enrolled,
                                     skillId = skillUsers.Skill_ID
                                 });

            var allowedModuleStates = new List<int> { (int)ModuleStates.PUBLISHED, (int)ModuleStates.REPUBLISHED };
            var pureSkillIds = DBEntityHelper.getPureSkillIds(Db);
            // Get skills for learner across all programs or just within their current programs
            var skillsForUser = (from skill in Db.Skills
                                 join program in Db.Programs on skill.Program_Id equals program.Program_Id
                                 join program_Categories in Db.Program_Categories on program.Program_Category_Id equals program_Categories.Category_Id into programCategories
                                 from programCategory in programCategories.DefaultIfEmpty()
                                 where (shouldIncludeAllPrograms || (skillsDetails.Where(skillDetail => skillDetail.skillsProgramIds == program.Program_Id).Count() > 0)) && !pureSkillIds.Contains(skill.Skill_ID)
                                 select new
                                 {
                                     skillId = skill.Skill_ID,
                                     name = skill.Skill_Name,
                                     description = skill.Skill_Description,
                                     imageUrl = skill.Skill_Image_URL,
                                     programId = program.Program_Id,
                                     programImageUrl = program.Program_Image_Url,
                                     modules = skill.Modules.Where(m => m.Module_Audiences.Any(a => a.User_Id == userId)
                                        || (allowedModuleStates.Contains(m.Module_State) && m.Allow_Self_Enrollment))
                                        .Select(m => new ModuleSearchingResult
                                        {
                                            moduleId = m.Module_ID,
                                            discoverabilityData = new DiscoverabilitySettings
                                            {
                                                isSelfEnrollmentAllowed = m.Allow_Self_Enrollment,
                                                competencyLevel = m.Target_Competency_Level,
                                                searchKeyWords = m.Search_Keywords,
                                                moduleTags = m.Module_Tag_Mapping.Select(tag => new ModuleTag
                                                {
                                                    tagId = tag.Module_Tags.Tag_Id,
                                                    tagName = tag.Module_Tags.Tag_Name,
                                                    isPrimary = tag.Module_Tags.Is_Primary
                                                }).ToList()
                                            },
                                            metaInformation = m.Module_Metadata
                                        }).ToList(),
                                     artifactCount = 0,
                                     isSelfEnrolled =
                                        skillsDetails.Count(skillDetail => skillDetail.skillId == skill.Skill_ID) > 0
                                            ? skillsDetails.Where(skillDetail => skillDetail.skillId == skill.Skill_ID).Select(skillDetail => skillDetail.isSelfEnrolled).FirstOrDefault()
                                            : false,
                                     moduleCount = skill.Modules.Count(m => allowedModuleStates.Contains(m.Module_State) && m.Allow_Self_Enrollment),
                                     programName = program.Program_Name,
                                     programCategoryName = programCategory != null ? programCategory.Category_Name : "",
                                     programDescription = program.Program_Description,
                                     programCategoryId = program.Program_Category_Id,
                                     skillUserRecord = skill.Skill_Users_Mapping.Where(skillUser =>
                                        skillUser.User_Id == userId && skillUser.User_Context_Id.Equals((int)SkillEngagementTypes.LEARNER)),
                                     learnersCount = skill.Skill_Users_Mapping.Where(skillUser =>
                                         skillUser.User_Context_Id.Equals((int)SkillEngagementTypes.LEARNER)).ToList().Count
                                 }).ToList();

            // Get all competency levels for client
            var allCompetencyLevels = (from competency in Db.Competency_Levels
                                       where competency.Associated_Skill_Id == 0
                                       select competency).ToList();
            var commonCompetencyLevels = allCompetencyLevels.Where(c => c.Associated_Skill_Id == 0).ToList();
            var allProgramCategories = DBEntityHelper.getAvailableProgramCategories(Db);

            var skillExplorationData = new List<SkillEntityForLearner>();
            var ioHelper = AppHelpers.getIoHelper();
            skillsForUser.ForEach(skill =>
            {
                var modulesUnderSkill = skill.modules;
                var discoverableModules = modulesUnderSkill.Any() ?
                    DBEntityHelper.filterOutPerDiscoverabilitySettings(Db, modulesUnderSkill, userId) : new List<ModuleSearchingResult>();
                if (!discoverableModules.Any() && skill.skillUserRecord.Count() == 0)
                {
                    return;
                }

                // Find competency levels for this skill, if any
                var skillCompentencies = allCompetencyLevels.Any(c => c.Associated_Skill_Id == skill.skillId)
                    ? allCompetencyLevels.Where(c => c.Associated_Skill_Id == skill.skillId)
                    : commonCompetencyLevels;

                var explorableSkill = new SkillEntityForLearner
                {
                    skillId = skill.skillId,
                    name = skill.name,
                    description = skill.description,
                    imageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false),
                    programImageUrl = ioHelper.getAbsoluteUrl(skill.programImageUrl, false),
                    programId = skill.programId,
                    programName = skill.programName,
                    programDescription = skill.programDescription,
                    programCategoryId = skill.programCategoryId,
                    programCategoryName = skill.programCategoryName,
                    isEnrolled = skill.skillUserRecord.Any(),
                    isSelfEnrolled = skill.isSelfEnrolled,
                    learnersCount = skill.learnersCount,
                    artifactsCount = 0,
                    modulesCount = discoverableModules.Count, // skill.moduleCount,
                    competencyLevel =
                        skill.skillUserRecord.Any() ? skill.skillUserRecord.First().Current_Competency_Level : 0,
                    competencyLevels = skillCompentencies.Select(c => new CompetencyLevel
                    {
                        level = c.Competency_Level,
                        levelName = c.Competency_Level_Name,
                        levelDescription = c.Competency_Level_Description
                    }).ToList(),
                    allProgramCategories = allProgramCategories
                };
                skillExplorationData.Add(explorableSkill);
            });

            // TODO: Confirm if the last param is really true here!
            var userDefinedFields = DBEntityHelper.getUserDefinedFieldsSummary(Db, dbPointer, null, true);

            return new { skillsData = skillExplorationData, userDefinedFields };
        }

        [HttpGet, Route("api/myJourney/getAllowedSkills/{userId}")]
        public List<SkillEntityForLearner> getAllowedSkills(int userId)
        {
            var userSkills = getUserSkills(0, userId, false, 0);
            var programCategories = DBEntityHelper.getAvailableProgramCategories(Db);
            userSkills.ForEach(a =>
            {
                var programCategory = programCategories.Where(b => b.categoryId == a.programCategoryId).FirstOrDefault();
                a.programCategoryName = (programCategory != null) ? programCategory.categoryName : "";
            });
            return userSkills;
        }

        private List<SkillEntityForLearner> getUserSkills(int programId, int userId, bool includeCompetency = true, int programCategoryId = 0)
        {
            var dbToUse = getDBConnectionToUseForHomePageData();
            var parameters = new { userId, programId = programId != 0 ? (object)programId : DBNull.Value, programCategoryId = programCategoryId != 0 ? (object)programCategoryId : DBNull.Value };
            var queries = new SqlQueries
            {
                SqlQueryString = "EXEC GetSkillsForUserAndProgram @userId,@programId,@programCategoryId",
                PostgreSqlQueryString = "SELECT * FROM get_skills_for_user_and_program(@userId,@programId,@programCategoryId)"
            };

            var skillsForUser = _dapperHelper.QueryList<SkillEntityForLearner>(queries, parameters, dbPointer);

            // Below code sends back list of competency levels as part of each skill in skillsForUser. This is not optimal,
            // but needs to be changed, as API response data structure change will already impact Disprz app.
            var skillIdsForLearner = skillsForUser.Select(skill => skill.skillId).ToList();
            var skillIdsForLearnerWith0 = new List<int> { 0 };
            skillIdsForLearnerWith0.AddRange(skillIdsForLearner);

            if (includeCompetency)
            {
                var competencyLevels = DBEntityHelper.getCompetencyLevelsWithoutDescription(Db, skillIdsForLearnerWith0);
                skillsForUser.ForEach(skill => skill.competencyLevels = competencyLevels);
            }
            else
            {
                skillsForUser.ForEach(skill => skill.competencyLevels = new List<CompetencyLevel>());
            }


            // Get the percentage_complete info for all learners for under this learner's skills
            //var allLearnersSkillAnalytics = (from analytics in Db.Learner_Skill_Analytics
            //                                 where skillIdsForLearner.Contains(analytics.Skill_Id)
            //                                 select new { analytics.Skill_Id, analytics.User_Id, analytics.Completed_Activities_Percentage }).ToList();

            if (DBEntityHelper.isTrainerSkillsViewV2Enabled(Db))
            {
                var pureSkillIds = DBEntityHelper.getPureSkillIds(Db);
                skillsForUser.ForEach(skill => skill.isSkill = pureSkillIds.Contains(skill.skillId));
            }

            var moduleCompletionsByUser = (from moduleAud in dbToUse.Module_Audiences
                                           where moduleAud.User_Id == userId
                                           && ((moduleAud.Modules.Module_State == (int)ModuleStates.PUBLISHED
                                            || moduleAud.Modules.Module_State == (int)ModuleStates.REPUBLISHED)
                                            || ((moduleAud.Modules.Module_State == (int)ModuleStates.DRAFT || moduleAud.Modules.Module_State == (int)ModuleStates.PUBLISHED) && moduleAud.Modules.Module_Type == (int)ModuleTypes.LIVE))
                                           select new
                                           {
                                               skillId = moduleAud.Modules.Skill_ID,
                                               moduleId = moduleAud.Module_ID,
                                               moduleType = moduleAud.Modules.Module_Type,
                                               isCompleted = moduleAud.Is_Complete,
                                               moduleCompletionPercentage = moduleAud.Completion_Percentage
                                           }).ToList();

            var classroomModuleIds = moduleCompletionsByUser.Where(a => a.moduleType == (int)ModuleTypes.CLASSROOM).Select(a => a.moduleId).ToList();
            if (classroomModuleIds.Any())
            {
                var classroomModuleIdsWithBatch = (from classroomUser in dbToUse.Classroom_Module_Users
                                                   where classroomModuleIds.Contains(classroomUser.Module_Id)
                                                   && classroomUser.User_Id == userId
                                                    && classroomUser.batchStatus != (int)ModuleStates.DRAFT
                                                   select classroomUser.Module_Id).ToList();
                var classroomModulesToBeRemoved = classroomModuleIds.Except(classroomModuleIdsWithBatch);

                moduleCompletionsByUser = moduleCompletionsByUser.Where(a => !classroomModulesToBeRemoved.Contains(a.moduleId)).ToList();
            }

            var ioHelper = AppHelpers.getIoHelper();
            // For each skill under the collection 
            skillsForUser.ForEach(delegate (SkillEntityForLearner skill)
            {
                //Get the count of modules mapped to the learner
                //var modules = (from moduleAud in Db.Module_Audiences
                //               where moduleAud.User_Id == userId && moduleAud.Modules.Skill_ID == skill.skillId
                //               && ((moduleAud.Modules.Module_State == (int)ModuleStates.PUBLISHED
                //                || moduleAud.Modules.Module_State == (int)ModuleStates.REPUBLISHED)
                //                || ((moduleAud.Modules.Module_State == (int)ModuleStates.DRAFT || moduleAud.Modules.Module_State == (int)ModuleStates.PUBLISHED) && moduleAud.Modules.Module_Type == (int)ModuleTypes.LIVE))
                //               select new
                //               {
                //                   moduleId = moduleAud.Module_ID,
                //                   isCompleted = moduleAud.Is_Complete
                //               }).ToList();
                var completedCount = moduleCompletionsByUser.Count(s => s.skillId == skill.skillId && s.isCompleted);
                skill.imageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false);
                skill.modulesCount = moduleCompletionsByUser.Count(s => s.skillId == skill.skillId);
                // Get the current learner's percentage completion, if it exists or default it to 0
                //var currentLearnerSkill = allLearnersSkillAnalytics.FirstOrDefault(anal =>
                //    anal.Skill_Id.Equals(skill.skillId) &&
                //    anal.User_Id.Equals(userId));
                //var currentLearnerSkillPercentage = currentLearnerSkill?.Completed_Activities_Percentage ?? 0;

                // Get count of learners whose percent completion is above currentLearnerSkillPercentage
                //skill.peersAheadCount = allLearnersSkillAnalytics.Count(anal =>
                //    anal.Skill_Id.Equals(skill.skillId) &&
                //    anal.Completed_Activities_Percentage > currentLearnerSkillPercentage);

                skill.completionPercentage = skill.modulesCount == 0 ? 0 : (completedCount * 100 / skill.modulesCount);
            });

            // Customiztion for mahindra to set the skill description from a target competency level
            if (dbPointer.ToLower() == "mnm" || dbPointer.ToLower() == "mnmqa" || dbPointer.ToLower() == "bajajallianz")
            {
                var skillMappingRules = (from record in dbToUse.User_Defined_Fields_Skills_Mapping
                                         select new
                                         {
                                             skills = record.UDFS_Mapping_Skill_Associations.ToList(),
                                             fieldValueAssociations = record.UDFS_Mapping_Field_Value_Associations.ToList()
                                         }).ToList();
                var skillMappings = new List<UDFS_Mapping_Skill_Associations>();
                var currentUserMetaData = (from record in dbToUse.User_Meta_Data
                                           where record.User_Id == userId
                                           select record).ToList();
                foreach (var skillMappingRule in skillMappingRules)
                {
                    var canMapThisUser = DBEntityHelper.doesUserSatisfySkillMappingRuleUDFcriteria(Db, currentUserMetaData, skillMappingRule.fieldValueAssociations);
                    if (canMapThisUser)
                    {
                        skillMappings.AddRange(skillMappingRule.skills);
                        //break;
                    }
                }

                if (skillMappings != null && skillMappings.Count > 0)
                {
                    string skillMappingJson = JsonConvert.SerializeObject((from item in skillMappings select new { skillId = item.Skill_Id, competencylevel = item.Target_Competency_Level }).ToList());

                    var queryParameters = new { inputJson = skillMappingJson };
                    var sqlQueries = new SqlQueries
                    {
                        SqlQueryString = "EXEC GetCompetencyLevelDescriptionForSkillMapping @inputJson",
                        PostgreSqlQueryString = "SELECT * FROM get_competency_level_description_for_skill_mapping(@inputJson)"
                    };

                    var skillMappingsWithDescription = _dapperHelper.QueryList<CompetencyLevel>(sqlQueries, queryParameters, dbPointer);

                    foreach (var skillMapping in skillMappingsWithDescription)
                    {
                        var learnerSkill = skillsForUser.FirstOrDefault(s => s.skillId == skillMapping.associatedSkillId);
                        if (learnerSkill != null)
                        {
                            learnerSkill.description = skillMapping.levelDescription;
                        }

                    }
                }

            }

            // COMMENTED OUT since ordering logic should not involve completion percentage
            // Order skills by completion percentage and then by skillId (ie order of creation)
            // skillsForUser = skillsForUser.OrderBy(s => s.completionPercentage).ThenBy(s => s.skillId).ToList();

            // Order skills by skillId (ie order of creation)
            skillsForUser = skillsForUser.OrderBy(s => s.skillId).ToList();

            // To keep data going back light.
            if (includeCompetency)
            {
                skillsForUser.ForEach(s => s.competencyLevels.ForEach(c => c.levelDescription = ""));
            }

            return skillsForUser;
        }

        [IsUserHasAccessToProgram] // Checking whether the user has access to the program
        [HttpGet, Route("api/skill/getSkillsForLearner/{programId}")]
        public List<SkillEntityForLearner> getSkillsForLearner(int programId)
        {
            return getUserSkills(programId, userId, false, 0);
        }

        [IsUserHasAccessToProgram] // Checking whether the user has access to the program
        [HttpGet, Route("api/skill/getSkillsForLearner/{programId}/{programCategoryId}")]
        public List<SkillEntityForLearner> getSkillsForLearnerUnderProgramCategory(int programId, int programCategoryId)
        {
            return getUserSkills(programId, userId, false, programCategoryId);
        }


        public List<int> getUserSkillIds(int programId)
        {
            var skillIdsForUser = (from skillUsers in Db.Skill_Users_Mapping
                                   where skillUsers.User_Id.Equals(userId) &&
                                         skillUsers.User_Context_Id.Equals((int)SkillEngagementTypes.LEARNER) &&
                                         (skillUsers.Skills.Program_Id.Equals(programId) || programId == 0)
                                   select skillUsers.Skill_ID).ToList();
            return skillIdsForUser;
        }

        [HttpGet, Route("api/skill/getCompetencyLevels/{programId}")]
        public List<CompetencyLevel> getCompetencyLevels(int programId)
        {
            return DBEntityHelper.getCompetencyLevels(Db);
        }

        [IsUserHasAccessToProgram]
        [HttpGet, Route("api/skill/getFreeSkillsForLearner/{programId}")]
        public List<SkillEntityForLearner> getFreeSkillsForLearner(int programId)
        {
            SPOCConfiguration spocConfigObject = null;
            var spocSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SPOC_CONFIG, Db);

            if (spocSetting != null && !String.IsNullOrEmpty(spocSetting.Setting_Value))
            {
                spocConfigObject = JsonConvert.DeserializeObject<SPOCConfiguration>(spocSetting.Setting_Value);
            }

            var freeSkillsForLearner = new List<SkillEntityForLearner>();
            if (spocConfigObject != null && spocConfigObject.freeAndPaidSkillsInfo.Count > 0)
            {
                var allSkillsForLearner = this.getSkillsForLearner(programId);
                // Check and add ti freeSkillsForLearner
                allSkillsForLearner.ForEach(learnerSkill =>
                {
                    var isLearnerSkillFree = spocConfigObject.freeAndPaidSkillsInfo.FirstOrDefault(skillInfo => skillInfo.freeSkillId == learnerSkill.skillId);
                    if (isLearnerSkillFree != null)
                    {
                        freeSkillsForLearner.Add(learnerSkill);
                        learnerSkill.sortOrder = isLearnerSkillFree.freeSkillOrder;
                    }
                });
            }

            freeSkillsForLearner = freeSkillsForLearner.OrderBy(skill => skill.sortOrder).ToList();
            return freeSkillsForLearner;
        }

        [IsUserHasAccessToProgram]
        [HttpGet, Route("api/skill/getPaidSkillsForLearner/{programId}")]
        public List<SkillEntityForLearner> getPaidSkillsForLearner(int programId)
        {
            SPOCConfiguration spocConfigObject = null;
            var spocConfig = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.SPOC_CONFIG, Db);
            if (spocConfig != null && !String.IsNullOrEmpty(spocConfig.Setting_Value))
            {
                spocConfigObject = JsonConvert.DeserializeObject<SPOCConfiguration>(spocConfig.Setting_Value);
            }

            var paidSkillsForLearner = new List<SkillEntityForLearner>();
            if (spocConfigObject != null && spocConfigObject.freeAndPaidSkillsInfo.Count > 0)
            {
                var allSkillsForLearner = this.getSkillsForLearner(programId);
                // Check and add ti freeSkillsForLearner
                allSkillsForLearner.ForEach(learnerSkill =>
                {
                    var isLearnerSkillPaid = spocConfigObject.freeAndPaidSkillsInfo.FirstOrDefault(skillInfo => skillInfo.paidSkillId == learnerSkill.skillId);
                    if (isLearnerSkillPaid != null)
                    {
                        paidSkillsForLearner.Add(learnerSkill);
                        learnerSkill.sortOrder = isLearnerSkillPaid.paidSkillOrder;
                    }
                });
            }

            paidSkillsForLearner = paidSkillsForLearner.OrderBy(skill => skill.sortOrder).ToList();
            return paidSkillsForLearner;
        }

        [IsUserHasAccessToProgram]
        [HttpGet, Route("api/skill/getCompletedSkillsForLearner/{programId}")]
        public List<SkillEntityForLearner> getCompletedSkillsForLearner(int programId)
        {
            var completedSkillsForLearner = new List<SkillEntityForLearner>();
            var allSkillsForLearner = this.getSkillsForLearner(programId);
            // Check and add ti freeSkillsForLearner
            allSkillsForLearner.ForEach(learnerSkill =>
            {
                if (learnerSkill.completionPercentage == 100)
                {
                    completedSkillsForLearner.Add(learnerSkill);
                }
            });

            completedSkillsForLearner = completedSkillsForLearner.OrderBy(skill => skill.sortOrder).ToList();
            return completedSkillsForLearner;
        }

        [IsUserHasAccessToProgram] // Checking whether the user has access to the program
        [HttpGet, Route("api/skill/getSkillsForSkillMaster/{programId}")]
        public List<SkillEntity> getSkillsForSkillMaster(int programId)
        {
            var skillsForUser = (from skillUsers in Db.Skill_Users_Mapping
                                 join program in Db.Programs on skillUsers.Skills.Program_Id equals program.Program_Id
                                 where skillUsers.User_Id.Equals(userId) &&
                                       skillUsers.User_Context_Id.Equals((int)SkillEngagementTypes.SKILLMASTER) &&
                                       (skillUsers.Skills.Program_Id.Equals(programId) || programId == 0)
                                 select new SkillEntity
                                 {
                                     skillId = skillUsers.Skills.Skill_ID,
                                     name = skillUsers.Skills.Skill_Name,
                                     description = skillUsers.Skills.Skill_Description,
                                     imageUrl = skillUsers.Skills.Skill_Image_URL,
                                     learnersCount = skillUsers.Skills.Skill_Learners_Count,
                                     // modulesCount = skillUsers.Skills.Skill_Modules_Count,
                                     skillMastersCount = skillUsers.Skills.Skill_Masters_Count,
                                     programName = program.Program_Name,
                                     competencyLevel = skillUsers.Current_Competency_Level,
                                     authorUserId = skillUsers.Skills.Skill_Created_By,
                                     isAccessible = true,
                                     programId = program.Program_Id,
                                     modulesCount = Db.Skill_Master_Modules_Accessibility_View.Count(s => s.Skill_Id == skillUsers.Skills.Skill_ID &&
                                        s.User_Id == userId)
                                 }).Distinct().ToList();

            // Order skills by skillId (ie order of creation)
            skillsForUser = skillsForUser.OrderBy(s => s.skillId).ToList();

            var ioHelper = AppHelpers.getIoHelper();
            foreach (var skill in skillsForUser)
            {
                skill.imageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false);
            }
            return skillsForUser;

        }

        [HttpGet, Route("api/skill/getUsageSummaryForSkillMaster/{programId}")]
        public SimpleUsageSummary getUsageSummaryForSkillMaster(int programId)
        {
            var skillCount = (from skillUsers in Db.Skill_Users_Mapping
                              where skillUsers.User_Id.Equals(userId) &&
                                    skillUsers.User_Context_Id.Equals((int)SkillEngagementTypes.SKILLMASTER) &&
                                    skillUsers.Skills.Program_Id.Equals(programId)
                              select skillUsers.Skill_ID).Count();

            var buzzPost = getBuzzPostCountDetails();

            return new SimpleUsageSummary()
            {
                skillsCount = skillCount,
                buzzPostsCount = buzzPost.buzzPostsCount,
                buzzPostsUnreadCount = buzzPost.buzzPostsUnreadCount
            };
        }

        [HttpGet, Route("api/skill/getUsageSummaryForLearner/{programId}")]
        public SimpleUsageSummary getUsageSummaryForLearner(int programId)
        {
            var skillsForUser = (from skillUsers in Db.Skill_Users_Mapping
                                 join moduleItems in Db.Modules on skillUsers.Skill_ID equals moduleItems.Skill_ID into skillModules
                                 from modules in skillModules.DefaultIfEmpty()
                                 join moduleAud in Db.Module_Audiences on modules.Module_ID equals moduleAud.Module_ID into moduleAudiences
                                 from moduleAudience in moduleAudiences.DefaultIfEmpty()
                                 where skillUsers.User_Id.Equals(userId) &&
                                       skillUsers.User_Context_Id.Equals((int)SkillEngagementTypes.LEARNER) &&
                                       skillUsers.Skills.Program_Id.Equals(programId)
                                 select new
                                 {
                                     skillId = skillUsers.Skills.Skill_ID,
                                     moduleId = modules == null ? 0 : modules.Module_ID,
                                     isCompleted = moduleAudience == null ? false : moduleAudience.Is_Complete,
                                     userId = moduleAudience == null ? 0 : moduleAudience.User_Id,
                                 }).ToList();

            var skillCount = skillsForUser.Select(s => s.skillId).Distinct().Count();
            var skillsGroup = skillsForUser.GroupBy(s => s.skillId);

            int completedSkillsCount = (from skill in skillsGroup let modulesCount = skill.Where(s => s.moduleId != 0 && s.userId.Equals(userId)).Select(s => s.moduleId).Distinct().Count() let completedModulesCount = skill.Count(s => s.isCompleted && s.userId.Equals(userId)) where completedModulesCount == modulesCount && modulesCount > 0 select modulesCount).Count();

            var buzzPost = getBuzzPostCountDetails();

            return new SimpleUsageSummary()
            {
                skillsCount = skillCount,
                skillsCompletedCount = completedSkillsCount,
                buzzPostsCount = buzzPost.buzzPostsCount,
                buzzPostsUnreadCount = buzzPost.buzzPostsUnreadCount
            };
        }

        /*[IsUserMappedforSkill]*/ //Need this for Exploration. Verify later
        [HttpGet, Route("api/skill/getSkillDetailsById/{skillId}/{userContext}")]
        public SkillDetails getSkillDetailsById(int skillId, int userContext)
        {
            int modulesCount, completedCount = 0;
            if (userContext == (int)SkillEngagementTypes.SKILLMASTER)
            {
                modulesCount = Db.Skill_Master_Modules_Accessibility_View.Count(s => s.Skill_Id == skillId && s.User_Id == userId);
            }
            else
            {
                var modules = (from moduleAudience in Db.Module_Audiences
                               where moduleAudience.User_Id == userId &&
                (moduleAudience.Modules.Module_State == (int)ModuleStates.PUBLISHED || moduleAudience.Modules.Module_State == (int)ModuleStates.REPUBLISHED ||
                 (moduleAudience.Modules.Module_State == (int)ModuleStates.COMPLETED && moduleAudience.Modules.Module_Type == (int)ModuleTypes.CLASSROOM) ||
                 (moduleAudience.Modules.Module_State == (int)ModuleStates.DRAFT && moduleAudience.Modules.Module_Type == (int)ModuleTypes.LIVE)) &&
                                     moduleAudience.Modules.Skill_ID == skillId
                               select moduleAudience).Distinct();
                var classroomModuleIds = modules.Where(a => a.Modules.Module_Type == (int)ModuleTypes.CLASSROOM).Select(a => a.Module_ID).ToList();
                if (classroomModuleIds.Any())
                {
                    var classroomModuleIdsWithBatch = (from classroomUser in Db.Classroom_Module_Users
                                                       where classroomModuleIds.Contains(classroomUser.Module_Id)
                                                       && classroomUser.User_Id == userId
                                                        && classroomUser.batchStatus != (int)ModuleStates.DRAFT
                                                       select classroomUser.Module_Id).ToList();
                    var classroomModulesToBeRemoved = classroomModuleIds.Except(classroomModuleIdsWithBatch);

                    modules = modules.Where(a => !classroomModulesToBeRemoved.Contains(a.Module_ID));
                }
                modulesCount = modules.Count();
                completedCount = modules.Count(a => a.Is_Complete);
            }

            var skillDetails = this.getSkillById(skillId);
            var enrolledLearners = (from skillUser in Db.Skill_Users_Mapping
                                    where skillUser.Skill_ID == skillId &&
                                          skillUser.User_Context_Id == (int)UserContexts.LEARNER
                                    select skillUser);
            bool isSelfEnrolled = false;
            double completionPercentage = 0;
            var enrollableModulesCount = 0;
            if (userContext == (int)SkillEngagementTypes.SKILLMASTER)
            {
                // Commenting this as part of DIS-7130
                //completionPercentage = (from skillAnalytics in Db.Learner_Skill_Analytics
                //                        where skillAnalytics.Skill_Id == skillId &&
                //                              skillAnalytics.User_Id == userId
                //                        select skillAnalytics.Completed_Modules_Percentage).FirstOrDefault();
            }
            else
            {
                completionPercentage = (modulesCount == 0 || completedCount == 0) ? 0 : (completedCount * 100 / modulesCount);
                isSelfEnrolled = enrolledLearners.Any(a => a.User_Id == userId && a.Is_User_Self_Enrolled == true);

                var parameters = new { userId, skillId };
                var queries = new SqlQueries
                {
                    SqlQueryString = "EXEC GetEnrollableModuleIdsUnderSkillForLearner @userId,@skillId",
                    PostgreSqlQueryString = "SELECT * FROM get_enrollable_moduleids_under_skill_for_learner(@userId,@skillId)"
                };

                var enrollableModuleIds = _dapperHelper.QueryList<int>(queries, parameters, dbPointer);
                enrollableModulesCount = enrollableModuleIds.Count();
            }

            // Get the rolew name of this user in this skill
            var userSkillRoleName = (from skillUser in Db.Skill_Users_Mapping
                                     where skillUser.Skill_ID == skillId &&
                                        skillUser.User_Id == userId &&
                                        skillUser.User_Context_Id == userContext
                                     select skillUser.Skill_User_Role_Name).FirstOrDefault();

            return new SkillDetails()
            {
                skill = skillDetails,
                modulesCount = modulesCount,
                enrolledLearnerCount = enrolledLearners.Count(),
                completionPercentage = completionPercentage,
                isSelfEnrolled = isSelfEnrolled,
                userSkillRoleName = userSkillRoleName,
                enrollableModulesCount = enrollableModulesCount
            };
        }

        [HttpGet, Route("api/skill/getMyPermissionsUnderSkill/{skillId}/{userContext}")]
        public AppLevelRole getMyPermissionsUnderSkill(int skillId, int userContext)
        {
            if (!AccessHelper.isUserAllowedtoAccessSkill(skillId, userContext))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.NotAcceptable, "NOT_ACCESSIBLE", "You have no access to view this module");
            }
            var skillUserMapping = (from skillMapping in Db.Skill_Users_Mapping
                                    where skillMapping.Skill_ID == skillId && skillMapping.User_Id == userId && skillMapping.User_Context_Id == userContext
                                    select new
                                    {
                                        userContext = skillMapping.User_Context_Id,
                                        RoleName = skillMapping.Skill_User_Role_Name
                                    }).FirstOrDefault();
            AppLevelRole mySkillRoleInfo = null;
            if (skillUserMapping != null)
            {
                mySkillRoleInfo =
                    getSkillRoles(userContext)
                        .FirstOrDefault(skillRoleInfo => skillRoleInfo.roleName == skillUserMapping.RoleName);
            }
            return mySkillRoleInfo;
        }

        [IsUserMappedforSkill]
        [HttpGet, Route("api/skill/getUsersUnderSkill/{skillId}/{userContext}")]
        public SkillDetails getUsersUnderSkill(int skillId, int userContext)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var userDetails = (from skillUserMapping in Db.Skill_Users_Mapping
                               where skillUserMapping.Skill_ID == skillId
                               select new
                               {
                                   userId = skillUserMapping.User_Id,
                                   userContext = skillUserMapping.User_Context_Id,
                                   userInfo = new UserWithMetaData()
                                   {
                                       FirstName = skillUserMapping.Users.First_Name,
                                       LastName = skillUserMapping.Users.Last_Name,
                                       ProfilePic = skillUserMapping.Users.Profile_Pic,
                                       RoleName = skillUserMapping.Skill_User_Role_Name,
                                       Email = skillUserMapping.Users.Email,
                                       UserId = skillUserMapping.Users.User_Id,
                                       UserName = skillUserMapping.Users.User_Name,
                                       userProfileLinks = skillUserMapping.Users.User_Profile_Links,
                                       userMetaDataItems = skillUserMapping.Users.User_Meta_Data.ToList()
                                   }
                               }).ToList();
            userDetails.ForEach(u => u.userInfo.ProfilePic = ioHelper.getAbsoluteUrl(u.userInfo.ProfilePic, false));

            var allUserInfoObjects = userDetails.Select(u => u.userInfo).ToList();
            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, allUserInfoObjects, Db);

            var allSkillRoles = (from userRoles in Db.User_Roles
                                 select new UserRoleDetail()
                                 {
                                     roleName = userRoles.User_Role_Name,
                                     contextId = userRoles.User_Role_Context_Id
                                 }).Distinct().ToList();


            var mySkillUserInfoRecord = userDetails.FirstOrDefault(m => m.userId == userId && m.userContext == userContext);
            AppLevelRole mySkillRoleInfo = null;
            if (mySkillUserInfoRecord != null)
            {
                mySkillRoleInfo =
                    getSkillRoles(userContext)
                        .FirstOrDefault(skillRoleInfo => skillRoleInfo.roleName == mySkillUserInfoRecord.userInfo.RoleName);
            }
            return new SkillDetails()
            {
                users = usersList,
                userSkillRoleInfo = mySkillRoleInfo,
                allSkillRoles = allSkillRoles
            };
        }

        [HttpGet, Route("api/skill/getRoleDetailsUnderSkill/{skillId}/{userContext}")]
        public Object getRoleDetailsUnderSkill(int skillId, int userContext)
        {
            var roleDetails = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetRoleDetailsUnderSkill), queries =>
            {
                return _dapperHelper.QueryList<UserRoleDetail>(queries, new { adminUserId = userId, skillId }, dbPointer);
            });

            var roleGroup = roleDetails.GroupBy(a => a.roleName).ToList();


            var rolesAndPermissions = (from userRole in Db.User_Roles
                                       join appRolePermission in Db.Constants_Role_Permissions
                                           on userRole.User_Role_Permission_Id equals appRolePermission.User_Role_Permission_Id
                                       join contextInfo in Db.Constants_User_Contexts
                                           on userRole.User_Role_Context_Id equals contextInfo.User_Context_Id
                                       where appRolePermission.User_Role_Permission_Level != "Product" &&
                                             appRolePermission.User_Role_Permission_Segment == "Corporate"
                                       select new
                                       {
                                           roleName = userRole.User_Role_Name,
                                           roleContextId = userRole.User_Role_Context_Id,
                                           context = appRolePermission.User_Role_Permission_Context_Id,
                                           contextName = contextInfo.User_Context_Name,
                                           permissionId = appRolePermission.User_Role_Permission_Id,
                                           permissionName = appRolePermission.User_Role_Permission_Name,
                                           level = appRolePermission.User_Role_Permission_Level,
                                           localeSettings = appRolePermission.Locale_Settings
                                       }).ToList();

            // Get translations from Lokalise
            var textTranslations = AppHelpers.getTranslationsForSkilltronDBObjects("Constants_Role_Permissions", currLanguage, dbPointer);

            List<SkillUserRolesAndPermissions> allSkillRoles = new List<SkillUserRolesAndPermissions>();
            var permissionsList = new List<UserPermission>();
            foreach (var roleInfo in rolesAndPermissions)
            {
                SkillUserRolesAndPermissions skillRole = allSkillRoles.Find(s => s.roleName == roleInfo.roleName);
                if (skillRole == null)
                {
                    skillRole = new SkillUserRolesAndPermissions
                    {
                        roleName = roleInfo.roleName,
                        contextId = roleInfo.roleContextId
                    };
                    var roleCountRecord = roleGroup.Where(a => a.Key == skillRole.roleName).FirstOrDefault();
                    skillRole.userCount = roleCountRecord != null ? roleCountRecord.Count() : 0;

                    allSkillRoles.Add(skillRole);
                }
                skillRole.permissions.Add(new UserPermission
                {
                    permissionId = roleInfo.permissionId,
                    permissionName = roleInfo.permissionName,
                    localeSettings = roleInfo.localeSettings,
                    textTranslations = textTranslations
                });
                skillRole.permissions.ForEach(p => p.initLocale(currLanguage));
                permissionsList.Add(new UserPermission
                {
                    context = roleInfo.context,
                    contextName = roleInfo.contextName,
                    permissionId = roleInfo.permissionId,
                    permissionName = roleInfo.permissionName,
                    level = roleInfo.level,
                    localeSettings = roleInfo.localeSettings
                });
            }

            var enrolledUsersCount = roleDetails.Count();

            var mySkillUserMapping = roleDetails.FirstOrDefault(m => m.userId == userId && m.contextId == userContext);
            SkillUserRolesAndPermissions mySkillRoleInfo = null;
            if (mySkillUserMapping != null)
            {
                mySkillRoleInfo =
                    allSkillRoles.FirstOrDefault(skillRoleInfo => skillRoleInfo.roleName == mySkillUserMapping.roleName);
            }

            return new
            {
                userSkillRoleInfo = mySkillRoleInfo,
                allSkillRoles = allSkillRoles,
                permissionsList = permissionsList,
                enrolledUsersCount = enrolledUsersCount
            };
        }

        [IsUserMappedforSkill]
        [HttpGet, Route("api/skill/getUsersUnderRole/{skillId}/{userContext}/{roleName}")]
        public List<User> getUsersUnderRole(int skillId, int userContext, string roleName)
        {
            var userDetails = (from skillUserMapping in Db.Skill_Users_Mapping
                               where skillUserMapping.Skill_ID == skillId && skillUserMapping.Skill_User_Role_Name == roleName
                               select new User()
                               {
                                   FirstName = skillUserMapping.Users.First_Name,
                                   LastName = skillUserMapping.Users.Last_Name,
                                   ProfilePic = skillUserMapping.Users.Profile_Pic,
                                   RoleName = skillUserMapping.Skill_User_Role_Name,
                                   Email = skillUserMapping.Users.Email,
                                   UserId = skillUserMapping.Users.User_Id,
                                   UserName = skillUserMapping.Users.User_Name,
                                   userProfileLinks = skillUserMapping.Users.User_Profile_Links
                               }).ToList();
            var ioHelper = AppHelpers.getIoHelper();
            userDetails.ForEach(user => user.ProfilePic = ioHelper.getAbsoluteUrl(user.ProfilePic, false));

            return userDetails;

        }

        [IsUserSkillMasterforSkill]
        [HttpGet, Route("api/skill/getSkillById/{id}")]
        public SkillInfo getSkillById(int id)
        {
            var skillInfo = (from skill in Db.Skills
                             join program in Db.Programs on skill.Program_Id equals program.Program_Id
                             join program_category in Db.Program_Categories on program.Program_Category_Id equals program_category.Category_Id into programCategory
                             from category in programCategory.DefaultIfEmpty()
                             where skill.Skill_ID == id
                             select new SkillInfo
                             {
                                 skillId = skill.Skill_ID,
                                 name = skill.Skill_Name,
                                 description = skill.Skill_Description,
                                 imageUrl = skill.Skill_Image_URL,
                                 programId = skill.Program_Id,
                                 programName = program.Program_Name,
                                 programCategoryId = category.Category_Id,
                                 programCategoryName = category.Category_Name,
                                 disprzSkillId = skill.Disprz_Skill_Id
                             }).FirstOrDefault();

            if (skillInfo != null)
            {
                skillInfo.imageUrl = AppHelpers.getIoHelper().getAbsoluteUrl(skillInfo.imageUrl, false);
                return skillInfo;
            }
            return null;
        }

        [HttpPost, Route("api/skill/getParticipantsBySkillRole/{skillId}/{skillRoleName}")]
        public List<Dictionary<string, string>> getParticipantsBySkillRole(int skillId, string skillRoleName)
        {
            var userRoleContextIds = (from userRoles in Db.User_Roles
                                      where userRoles.User_Role_Name == skillRoleName
                                      select userRoles.User_Role_Context_Id).Distinct();

            //Assuming there is only one user role context id per skill role name
            string userRoleContextIdString = userRoleContextIds.First().ToString();

            var allLearners = (from learners in Db.Users
                               where learners.User_Contexts.Contains(userRoleContextIdString)
                                     && !Db.Skill_Users_Mapping.Any(sum => sum.Skill_ID == skillId && sum.User_Id == learners.User_Id)
                               select new UserWithMetaData
                               {
                                   UserId = learners.User_Id,
                                   // userMetaDataItems = learners.User_Meta_Data.ToList(),
                                   UserName = learners.User_Name,
                                   FirstName = learners.First_Name,
                                   LastName = learners.Last_Name,
                                   Email = learners.Email
                               }).ToList();
            allLearners.ForEach(user => user.userMetaDataItems = new List<User_Meta_Data>());
            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, allLearners, Db);
            return usersList;
        }

        [HttpPost, Route("api/skill/getParticipantsBySkillPermissionIds")]
        public List<Dictionary<string, string>> getParticipantsBySkillPermissionIds(SkillPermissionsRequest request)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var allLearners = (from skillMapping in Db.Skill_Users_Mapping
                               join userRoleInfo in Db.User_Roles
                                 on skillMapping.Skill_User_Role_Name equals userRoleInfo.User_Role_Name
                               where skillMapping.Skill_ID == request.skillId &&
                                 request.skillPermissionIds.Contains(userRoleInfo.User_Role_Permission_Id)
                               group skillMapping by skillMapping.User_Id into grp
                               select new UserWithMetaData
                               {
                                   UserId = grp.Key,
                                   userMetaDataItems = grp.FirstOrDefault().Users.User_Meta_Data.ToList(),
                                   UserName = grp.FirstOrDefault().Users.User_Name,
                                   FirstName = grp.FirstOrDefault().Users.First_Name,
                                   RoleName = grp.FirstOrDefault().Skill_User_Role_Name,
                                   LastName = grp.FirstOrDefault().Users.Last_Name,
                                   Email = grp.FirstOrDefault().Users.Email,
                                   ProfilePic = grp.FirstOrDefault().Users.Profile_Pic,
                                   userProfileLinks = grp.FirstOrDefault().Users.User_Profile_Links
                               }).ToList();


            allLearners.ForEach(u => u.ProfilePic = ioHelper.getAbsoluteUrl(u.ProfilePic, false));
            foreach (var learner in allLearners)
            {
                var profileDocumentLink = "";
                if (!string.IsNullOrEmpty(learner.userProfileLinks))
                {
                    var userProfileLink = new UserProfileUrlInfo(learner.userProfileLinks);
                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
                }
                learner.consumableProfileLink = profileDocumentLink;
            }
            List<Dictionary<string, string>> usersList = DBEntityHelper.packageAsUserList(dbPointer, allLearners, Db);
            if (DBEntityHelper.isUserNameEncoded(dbPointer))
            {
                AppHelpers.DecodeEncryptedColumns<string>(usersList, new List<string> { "userName" });
            }
            return usersList;
        }

        [HttpGet, Route("api/skill/unmapParticipantFromSkill/{skillId}/{participantId}/{userRoleName}")]
        public async Task<bool> unmapParticipantFromSkill(int skillId, int participantId, string userRoleName)
        {
            //if the  passed participantid is not the current user then he has to be a skillmaster for this skill
            if (userId != participantId && !AccessHelper.isUserAllowedtoAccessSkill(skillId, (int)SkillEngagementTypes.SKILLMASTER))
            {
                throw AppHelpers.getHttpException(HttpStatusCode.Unauthorized, "", "Unauthorized action.");
            }
            // Remove users from SkilL_Users_Mapping
            // If learner remove all activity, module and skill Analytics records
            // else if not-learner...??
            // Remove any notification for these users under this skill
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            await DBEntityHelper.unmapUserFromSkill(skillId, participantId, Db, dbPointer, userRoleName, currUser, accessTokenString);
            return true;
        }

        //        private List<Dictionary<string, string>> packageAsUserList(List<UserWithMetaData> usersWithMetaData)
        //        {
        //            List<Dictionary<string, string>> usersList = new List<Dictionary<string, string>>();
        //            if (!usersWithMetaData.Any())
        //            {
        //                return usersList;
        //            }
        //            var orgMetaDatas = DBEntityHelper.getUserDefinedFieldsSummary(Db);
        //
        //            foreach (var learner in usersWithMetaData)
        //            {
        //                var profileDocumentLink = "";
        //                if (!String.IsNullOrEmpty(learner.userProfileLinks))
        //                {
        //                    var userProfileLink = new UserProfileUrlInfo(learner.userProfileLinks);
        //                    profileDocumentLink = userProfileLink.profileDocumentLink.consumableUrl;
        //                }
        //
        //                var userInfo = new Dictionary<string, string>
        //                {
        //                    {"userId", learner.UserId.ToString()},
        //                    {"userName", learner.UserName},
        //                    {"userFullName", learner.FirstName + " " + learner.LastName},
        //                    {"userEmail", learner.Email},
        //                    {"roleName", learner.RoleName },
        //                    {"profilePic", learner.ProfilePic },
        //                    {"profileDocumentLink", profileDocumentLink }
        //                };
        //
        //                // Adding all userMetaDataItems to the learer dictionary record
        //                foreach (var metaData in learner.userMetaDataItems)
        //                {
        //                    userInfo.Add(getMetaFieldName(orgMetaDatas, metaData.Field_Id), getMetaFieldValue(orgMetaDatas, metaData.Field_Id, metaData.Field_Value));
        //                }
        //
        //                // Additionally taking top 2 items as setting with "metadata_" keys, as this is needed by UI
        //                // TODO: Change this approach
        //                var metaItems = learner.userMetaDataItems.ToList().Take(2);
        //                int i = 0;
        //                foreach (var metaData in metaItems)
        //                {
        //                    userInfo.Add($"metadata_{i}", getMetaFieldValue(orgMetaDatas, metaData.Field_Id, metaData.Field_Value));
        //                    i++;
        //                }
        //
        //                usersList.Add(userInfo);
        //            }
        //            return usersList;
        //        }

        //        private string getMetaFieldName(List<OrganizationMetaFieldWithValuesSummary> metaDetails, int fieldId)
        //        {
        //            foreach (var meta in metaDetails)
        //            {
        //                if (meta.fieldId == fieldId)
        //                    return meta.fieldName.Replace(" ", "_");
        //            }
        //            return "";
        //        }
        //
        //        private String getMetaFieldValue(List<OrganizationMetaFieldWithValuesSummary> fields, int fieldId, string fieldValue)
        //        {
        //            var field = fields.FirstOrDefault(f => f.fieldId == fieldId);
        //            var toReturn = fieldValue;
        //            if (field != null && field.isListType() && !String.IsNullOrEmpty(fieldValue))
        //            {
        //                var allowedValue = field.allowedValues.FirstOrDefault(v => v.listItemId.ToString() == fieldValue);
        //                if (allowedValue != null)
        //                {
        //                    toReturn = allowedValue.listItemValue;
        //                }
        //            }
        //            return toReturn;
        //        }

        public BuzzPostsConsumptionSummary getBuzzPostCountDetails()
        {
            var buzz = (from buzzPost in Db.BuzzPosts.Include("BuzzPost_Audience")
                        join buzzPostAudience in Db.BuzzPost_Audience on buzzPost.BuzzPost_Id equals buzzPostAudience.BuzzPost_Id into buzzPostAudiences
                        from buzzPostAudienceInfo in buzzPostAudiences.DefaultIfEmpty()
                        join skillUserMapping in Db.Skill_Users_Mapping on buzzPost.Buzz_Context_Id equals skillUserMapping.Skill_ID into skillUserMappings
                        from skUserMapping in skillUserMappings.DefaultIfEmpty()
                        join user in Db.Users on buzzPost.Created_By equals user.User_Id
                        where ((buzzPost.BuzzPost_Share_Type == 1 ||
                        (buzzPost.BuzzPost_Share_Type == 3 && skUserMapping.User_Id == userId) ||
                        (buzzPost.BuzzPost_Share_Type == 2 && buzzPostAudienceInfo.User_Id == userId)) && buzzPost.Status == 2) ||
                        buzzPost.Created_By == userId
                        select new
                        {
                            buzzPostId = buzzPost.BuzzPost_Id,
                            isViewed = buzzPost.BuzzPost_Audience.FirstOrDefault(audiences => audiences.User_Id == userId) != null,
                        }).ToList();

            var totalBuzzPostCount = buzz.Count();
            var unReadBuzzPostCount = buzz.Count(s => s.isViewed == false);
            return new BuzzPostsConsumptionSummary()
            {
                buzzPostsCount = totalBuzzPostCount,
                buzzPostsUnreadCount = unReadBuzzPostCount
            };
        }

        /*[HttpGet, Route("api/skill/mapDefaultSkillsForUser/{userId}")]
        public bool mapDefaultSkillsForUser(int userId)
        {
            return DBEntityHelper.mapDefaultSkillsForUser(userId, Db, dbPointer);
        }*/



        [HttpPost, Route("api/skill/mapUserstoSkill")]
        public object mapUserstoSkill(AddLearnerRequest request)
        {
            if (!AccessHelper.canUserManageUsersUnderSkill(request.skillId))
            {
                return Unauthorized();
            }
            DBEntityHelper.mapUserstoSkill(request, Db, dbPointer, false, accessTokenString);
            return true;
        }

        [HttpGet, Route("api/skill/triggerSkillMappingForUsers")]
        public int triggerSkillMappingForUsers(int mappingId, bool assignPushModulesToAllLearners)
        {
            return DBEntityHelper.triggerSkillMappingForUsers(mappingId, assignPushModulesToAllLearners, Db, dbPointer, accessTokenString);
        }

        [HttpGet, Route("api/skill/setSkillCompetencyLevelForUser/{skillId}/{competencyLevel}/{userId}")]
        public bool setSkillCompetencyLevelForUser(int skillId, int competencyLevel, int userId)
        {
            var userSkillObject = (from userSkillMapping in Db.Skill_Users_Mapping
                                   where userSkillMapping.User_Id == userId
                                         && userSkillMapping.Skill_ID == skillId
                                   select userSkillMapping).FirstOrDefault();

            if (userSkillObject != null)
            {
                userSkillObject.Current_Competency_Level = competencyLevel;
                userSkillObject.Updated_On = DateTime.UtcNow;
                Db.SaveChanges();
            }
            return true;
        }

        [HttpGet, Route("api/skill/checkAndUnEnrollFromSkill/{skillId}")]
        public async Task<bool> checkAndUnEnrollFromSkill(int skillId)
        {
            var modulesAssigned = (from moduleAudience in Db.Module_Audiences
                                   where moduleAudience.Modules.Skill_ID == skillId &&
                                   moduleAudience.User_Id == userId
                                   select moduleAudience).ToList();
            if (modulesAssigned.Count() > 0)
            {
                return false;
            }
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            await DBEntityHelper.unmapUserFromSkill(skillId, userId, Db, dbPointer, "", currUser, accessTokenString);
            return true;
        }

        [HttpGet, Route("api/skill/getSkillsForProgram/{programId}")]
        public List<SkillEntity> getSkillsForProgram(int programId)
        {
            var skills = (from skill in Db.Skills
                          join program in Db.Programs on skill.Program_Id equals program.Program_Id
                          where skill.Program_Id == programId
                          select new SkillEntity
                          {
                              skillId = skill.Skill_ID,
                              name = skill.Skill_Name,
                              description = skill.Skill_Description,
                              imageUrl = skill.Skill_Image_URL,
                              learnersCount = skill.Skill_Learners_Count,
                              modulesCount = skill.Skill_Modules_Count,
                              skillMastersCount = skill.Skill_Masters_Count,
                              programName = program.Program_Name,
                              programDescription = program.Program_Description
                          }).ToList();


            skills = skills.OrderBy(s => s.skillId).ToList();

            var ioHelper = AppHelpers.getIoHelper();
            foreach (var skill in skills)
            {
                skill.imageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false);
            }
            return skills;

        }

        [HttpGet, Route("api/skills/explore")]
        public List<SkillToExploreDTO> GetExplorableSkillsForLearner([FromUri] List<int> programCategoryIds = null, bool excludeNonDisprzSkills = false)
        {
            var skills = _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetExplorableSkillsForLearner), queries =>
            {
                return _dapperHelper.QueryList<SkillToExploreDTO>(queries, new { userId, allowedProgramCategories = string.Join(",", programCategoryIds), excludeNonDisprzSkills }, dbPointer);
            });

            var ioHelper = AppHelpers.getIoHelper();
            skills.ForEach(skill =>
            {
                skill.imageUrl = !string.IsNullOrEmpty(skill.imageUrl) ? ioHelper.getAbsoluteUrl(skill.imageUrl, false) : "";
            });


            var searchResult = AzureSearchHelper.getAzureSearchResultDetail(
                                Db,
                                userId,
                                0,
                                new List<String>(),
                                0,
                                0,
                                new List<FilterFacet>(),
                                false,
                                AzureSearchHelper.getNLPSetting(Db),
                                new List<int>(),
                                true,
                                SearchSortTypes.RELEVANCE,
                                true,
                                false,
                                false,
                                false
                            );
            var skillFacet = searchResult.facets.First(s => s.Key == "SKILL_ID").Value.ToList();

            var skillIdToModuleCountMap = new Dictionary<int, int>();

            skillFacet.ForEach(s =>
            {
                var skillId = Convert.ToInt32(s.Value);
                var modulesCount = Convert.ToInt32(s.Count);
                skillIdToModuleCountMap.Add(skillId, modulesCount);
            });

            skills.ForEach(skill =>
            {
                skillIdToModuleCountMap.TryGetValue(skill.skillId, out var modulesCount);
                skill.modulesCount = modulesCount;
            });

            return skills.Where(skill => skill.modulesCount > 0 || skill.disprzSkillId > 0).ToList();
        }



        #region SkillLevel analytics

        [HttpGet, Route("api/skill/getModulesBreakUpDetails")]
        public object getModulesBreakUpDetails(int skillId)
        {
            var moduleCountsByType = Db.Modules
                .Where(s => s.Skill_ID == skillId)
                .GroupBy(s => s.Module_Type)
                .Select(s => new
                {
                    ModuleType = s.Key,
                    Count = s.Count()
                }).ToList();

            var moduleTypeFilterForNewSearch = new FacetModel
            {
                FieldName = "type",
                Options = new List<FacetOptions>
                {
                    new FacetOptions { Value = "artifact", Label = "artifacts", Type = "normal" }
                }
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

            moduleCountsByType.Add(new { ModuleType = (int)ContentTypes.ARTIFACT, Count = learningItems.Total });
            return moduleCountsByType;
        }

        [HttpGet, Route("api/skill/getLearnerActivityRates/{skillId}")]
        public LearnerActivityRatesSummary getLearnerActivityRates(int skillId)
        {
            var isMultiSkillTaggingEnabled = AppHelpers.IsMultiSkillTaggingEnabled(Db);

            string disprzSkillId = Db.Skills
                .Where(s => s.Skill_ID == skillId)
                .Select(s => s.Disprz_Skill_Id.ToString())
                .FirstOrDefault();

            var moduleDetailsForLearnerActivityRates = (from module in Db.Modules
                                                       join moduleAudience in Db.Module_Audiences on module.Module_ID equals moduleAudience.Module_ID
                                                       where (!isMultiSkillTaggingEnabled && !string.IsNullOrEmpty(disprzSkillId))
                                                           ? module.Skill_ID == skillId
                                                           : (module.All_Skill_Ids).Contains(disprzSkillId)
                                                       select new 
                                                       {
                                                           User_Id = (long) moduleAudience.User_Id,
                                                           Is_Complete = (bool?) moduleAudience.Is_Complete
                                                       }).ToList();

            var artifactDetailsForLearnerActivityRates = (from artifacts in Db.Artifacts
                                                         join artifactAudience in Db.Artifact_Audiences on artifacts.Artifact_Id equals artifactAudience.Artifact_Id
                                                        where  (artifactAudience.Associated_Disprz_Skills).Contains(disprzSkillId)
                                                        select new
                                                        {
                                                            User_Id =  artifactAudience.User_Id,
                                                            Is_Complete = artifactAudience.Is_Complete
                                                        }).ToList();

            var learnersModuleGroups = moduleDetailsForLearnerActivityRates.Concat(artifactDetailsForLearnerActivityRates).GroupBy(s => s.User_Id);

            int activeLearners = 0, moderatelyActiveLearners = 0, inActiveLearners = 0;
            foreach (var learnersModuleGroup in learnersModuleGroups)
            {
                var completedModuleCount = learnersModuleGroup.Count(s => s.Is_Complete == true);
                var assignedModuleCount = learnersModuleGroup.Count();
                var completionPercentage = (completedModuleCount * 100 / assignedModuleCount);

                if (completionPercentage >= 80)
                {
                    activeLearners++;
                }
                else if (completionPercentage >= 50 && completedModuleCount < 80)
                {
                    moderatelyActiveLearners++;
                }
                else
                {
                    inActiveLearners++;
                }
            }

            return new LearnerActivityRatesSummary()
            {
                activeLearnersCount = activeLearners,
                moderatelyActiveLearnersCount = moderatelyActiveLearners,
                inActiveLearnersCount = inActiveLearners
            };
        }

        [HttpPost, Route("api/skill/importUserCompetencyForSkills")]
        public async Task<HttpResponseMessage> importUserCompetencyForSkills()
        {
            if (!Request.Content.IsMimeMultipartContent())
                throw AppHelpers.getHttpException(HttpStatusCode.UnsupportedMediaType, "", "");
            var provider = new MultipartMemoryStreamProvider();
            await Request.Content.ReadAsMultipartAsync(provider);
            var file = provider.Contents[0]; // Taking the first file
            string fileName = file.Headers.ContentDisposition.FileName.Trim('\"');
            var buffer = await file.ReadAsStreamAsync();
            var response = new List<CompetencyImportRequest>();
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
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Malicious file found");
            }
            var dataset = AppHelpers.readExcel(buffer);
            if (dataset.Tables.Count == 0 || dataset.Tables[0].Rows.Count == 0)
            {
                return Request.CreateErrorResponse(HttpStatusCode.OK, JsonConvert.SerializeObject(response));
                // The file might be corrupt or empty so return empty users list
            }
            try
            {
                var competencyImportRequests = new List<CompetencyImportRequest>();
                foreach (DataTable dt in dataset.Tables)
                {
                    foreach (DataRow dr in dt.Rows)
                    {
                        if (!string.IsNullOrEmpty(dr[1].ToString()))
                        {
                            competencyImportRequests.Add(new CompetencyImportRequest
                            {
                                name = dr[0].ToString().Trim(), // User's Full Name
                                competency = dr[6].ToString().Trim().ToLower(), // Competency Level // Index hard coded, since Mahindra only using this functionality
                                skillName = dr[4].ToString().Trim().ToLower(), // SkillName // Index hard coded, since Mahindra only using this functionality
                                userName = dr[1].ToString().Trim().ToLower(), // Username
                                programCategory = dr[2].ToString().Trim(), // This is Mahindra speicific
                                programName = dr[3].ToString().Trim()
                            });
                        }
                    }
                }
                response = competencyImportRequests;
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

        [HttpPost, Route("api/skill/updateCompetencyMappings")]
        public List<LearnerSkillCompletionDetails> updateCompetencyMappings(List<CompetencyImportRequest> competencyImportRequests)
        {
            var updatedCompetencies = new List<LearnerSkillCompletionDetails>();
            var skillNames = competencyImportRequests.Select(a => a.skillName).ToList();
            var competencyLevels = DBEntityHelper.getCompetencyLevels(Db);
            var skillMappings = (from skillUserMapping in Db.Skill_Users_Mapping
                                 where skillNames.Contains(skillUserMapping.Skills.Skill_Name)
                                 select new
                                 {
                                     skillUserMapping,
                                     Skill_Name = skillUserMapping.Skills.Skill_Name,
                                     User_Name = skillUserMapping.Users.User_Name,
                                     Program_Id = skillUserMapping.Skills.Program_Id
                                 }).ToList();
            foreach (var competencyImport in competencyImportRequests)
            {
                var mappingToUpdate = skillMappings.Where(a => a.Skill_Name.Trim().ToLower() == competencyImport.skillName && a.User_Name == competencyImport.userName).FirstOrDefault();
                var selectedCompetency = competencyLevels.Where(a => a.levelName.ToLower() == competencyImport.competency).FirstOrDefault();
                if (mappingToUpdate != null && selectedCompetency != null && (mappingToUpdate.skillUserMapping.Current_Competency_Level != selectedCompetency.level))
                {
                    mappingToUpdate.skillUserMapping.Current_Competency_Level = selectedCompetency.level;
                    mappingToUpdate.skillUserMapping.Updated_On = DateTime.UtcNow;
                    updatedCompetencies.Add(new LearnerSkillCompletionDetails
                    {
                        level = selectedCompetency.level,
                        learnerId = mappingToUpdate.skillUserMapping.User_Id,
                        skillId = mappingToUpdate.skillUserMapping.Skill_ID,
                        programId = mappingToUpdate.Program_Id
                    });

                }
            }
            Db.SaveChanges();
            return updatedCompetencies;
        }

        [HttpGet, Route("api/skill/getModulesCompletionDetails")]
        public List<LearnerModuleEngagementMetics> getModulesCompletionDetails(int skillId)
        {
            return _sqlFileHelper.ExecuteQuery(_sqlFileHelper.GetSqlFile()(SQLFileConstants.GetModuleCompletionDetailsForSkill), queries =>
            {
                return _dapperHelper.QueryList<LearnerModuleEngagementMetics>(queries, new { skillId, selfpacedModuleType = ModuleTypes.SELFPACED, liveModuleType = ModuleTypes.LIVE, classroomModuleType = ModuleTypes.CLASSROOM, moocModuleType = ModuleTypes.MOOC , artifactType = ContentTypes.ARTIFACT  }, dbPointer);
            });
        }

        [HttpGet, Route("api/skill/getModulesBreakdownDetails/{skillId}")]
        public Object getModulesBreakdownDetails(int skillId)
        {
            var modules = Db.Modules.Where(s => s.Skill_ID == skillId).Select(s =>
            new
            {
                moduleName = s.Module_Name,
                moduleType = s.Module_Type
            }).ToList();

            return modules;
        }

        [HttpGet, Route("api/skill/getBuzzAnalyticsDetails/{skillId}")]
        public BuzzAnalyticsForSkill getBuzzAnalyticsDetails(int skillId)
        {

            var result = new BuzzAnalyticsForSkill();

            var buzzPostDetails = (from buzzPost in Db.BuzzPosts.Include("BuzzPost_Comments").Include("BuzzPost_Attachments")
                                   where buzzPost.BuzzPost_Share_Type == 3 && buzzPost.Buzz_Context_Id == skillId && buzzPost.Status == 2
                                   select new
                                   {
                                       buzzPost
                                   }).ToList();

            result.totalBuzz = buzzPostDetails.Count;
            if (result.totalBuzz > 0)
            {
                result.buzzWithAttachement = buzzPostDetails.Count(s => s.buzzPost.BuzzPost_Attachments.Count() > 0);

                var totalViews = buzzPostDetails.Sum(s => s.buzzPost.View_Count);
                result.averageViews = totalViews / result.totalBuzz;

                var comments = new List<BuzzPost_Comments>();
                buzzPostDetails.ForEach(s =>
                {
                    comments.AddRange(s.buzzPost.BuzzPost_Comments.ToList());
                });

                result.averageTextResponses = comments.Count(s => !string.IsNullOrEmpty(s.Text_Comment)) / result.totalBuzz;
                result.averageAudioResponses = comments.Count(s => !string.IsNullOrEmpty(s.Audio_Comment)) / result.totalBuzz;
                result.averageVideoResponses = comments.Count(s => !string.IsNullOrEmpty(s.Video_Comment)) / result.totalBuzz;

                result.topBuzzByViews = buzzPostDetails.OrderByDescending(s => s.buzzPost.View_Count).Take(3).ToList().Select(s => new BuzzD()
                {
                    buzzId = s.buzzPost.BuzzPost_Id,
                    textContent = s.buzzPost.BuzzPost_Content,
                    viewsCount = s.buzzPost.View_Count
                }).ToList();

                result.topBuzzByEngagement = buzzPostDetails.OrderByDescending(s => s.buzzPost.BuzzPost_Comments.Count).Take(3).ToList()
                    .Select(s => new BuzzD2()
                    {
                        buzzId = s.buzzPost.BuzzPost_Id,
                        textContent = s.buzzPost.BuzzPost_Content,
                        totalResponse = s.buzzPost.BuzzPost_Comments.Count,
                        textResponse = s.buzzPost.BuzzPost_Comments.Count(k => !string.IsNullOrEmpty(k.Text_Comment)),
                        audioResponse = s.buzzPost.BuzzPost_Comments.Count(k => !string.IsNullOrEmpty(k.Audio_Comment)),
                        videoResponse = s.buzzPost.BuzzPost_Comments.Count(k => !string.IsNullOrEmpty(k.Video_Comment))
                    }).ToList();
            }

            return result;
        }


        [HttpGet, Route("api/skill/getSkillDetailsById/{skillId}")]
        public SkillInfo getSkillDetailsBySkillId(int skillId)
        {
            var skillInfo = (from skill in Db.Skills
                             join program in Db.Programs on skill.Program_Id equals program.Program_Id
                             where skill.Skill_ID == skillId
                             select new SkillInfo
                             {
                                 skillId = skill.Skill_ID,
                                 name = skill.Skill_Name,
                                 description = skill.Skill_Description,
                                 imageUrl = skill.Skill_Image_URL,
                                 programId = skill.Program_Id,
                                 programName = program.Program_Name
                             }).FirstOrDefault();

            if (skillInfo == null)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", $"No skill with skill Id = {skillId}");
            }
            var ioHelper = AppHelpers.getIoHelper();
            skillInfo.imageUrl = ioHelper.getAbsoluteUrl(skillInfo.imageUrl, false);
            return skillInfo;
        }

        [HttpGet, Route("api/skill/getAllSkills")]
        public List<SkillInfo> getAllSkills()
        {
            var skills = (from skill in Db.Skills
                          join program in Db.Programs on skill.Program_Id equals program.Program_Id
                          join program_Categories in Db.Program_Categories on program.Program_Category_Id equals program_Categories.Category_Id into programCategories
                          from programCategory in programCategories.DefaultIfEmpty()
                          select new SkillInfo
                          {
                              skillId = skill.Skill_ID,
                              name = skill.Skill_Name,
                              description = skill.Skill_Description,
                              imageUrl = skill.Skill_Image_URL,
                              programName = program.Program_Name,
                              programId = program.Program_Id,
                              programCategoryName = programCategory != null ? programCategory.Category_Name : "",
                              programCategoryId = programCategory != null ? programCategory.Category_Id : 0,
                              disprzSkillId = skill.Disprz_Skill_Id,
                              programType = program.Program_Type
                          }).ToList();


            skills = skills.OrderBy(s => s.skillId).ToList();

            var ioHelper = AppHelpers.getIoHelper();
            foreach (var skill in skills)
            {
                skill.imageUrl = ioHelper.getAbsoluteUrl(skill.imageUrl, false);
            }
            return skills;

        }
        #endregion


    }
}