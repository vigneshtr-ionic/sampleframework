using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Models;
using DisprzCommonLibrary.Models.DisprzIntegration;
using DisprzCommonLibrary.Models.Enums;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.WindowsAzure.ServiceRuntime;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.Entity;
using System.Data.SqlClient;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Reflection;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http.Results;
using WebApiService.App_Start;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.Controllers.Corporate;
using WebApiService.DbModels;
using WebApiService.DTOs.Corporate;
using WebApiService.SQLFiles;
using WebApiService.Utils;

namespace WebApiService.AppClasses.Recommendations
{
    public class RecommendationsProfileBuilder
    {
        public static List<LearningItem> getRecommendationBasedOnUDFForLearner(int udfId, int userId, string dbPointer)
        {
            // Changed this to dapper query since we saw lot of entity changed and connection related exceptions during load test.
            DateTime currentTime = DateTime.UtcNow;

            var contentProviders = DBModuleEntityHelper.getProvidersForUser(connectionString:"", userId, dbPointer);

            try
            {
                LogHelper.logInfo($"Getting recommendations based on the UDF - {udfId} for User - {userId}", new { udfId, userId }, dbPointer);
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                return  sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetRecommendationBasedOnUDFForLearner), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<LearningItem>(queries, new
                    {
                        userId,
                        udfId,
                        moocPartnerIds = (contentProviders != null ? contentProviders.moocPartnerIds : null),
                        artifactTypes = (contentProviders != null ? contentProviders.artifactTypes : null)
                    }, dbPointer);
                });
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error on Getting recommendations based on the UDF - {udfId} for User - {userId}", ex, dbPointer);
                throw ex;
            }
            
        }

        public static List<LearningItem> getRecommendationBasedOnUserSkills(int userId, SkillEnrollmentTypes? enrollmentType, string dbPointer)
        {
            // Changed this to dapper query since we saw lot of entity changed and connection related exceptions during load test.
            DateTime currentTime = DateTime.UtcNow;
            using (var dbContext = new Skilltron_ClientConnection(dbPointer))
            {
                var contentProviders = DBModuleEntityHelper.getProvidersForUser(dbContext.Database.Connection.ConnectionString, userId, dbPointer);
                using (var sqlConnection = new SqlConnection(dbContext.Database.Connection.ConnectionString))
                {
                    try
                    {
                        
                        LogHelper.logInfo($"Getting recommendations based on the Skills for User - {userId}", new { userId }, dbPointer);

                        var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                        return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetRecommendationBasedOnUserSkills), queries =>
                        {
                            return UnityConfig.GetService<IDapperHelper>().QueryList<LearningItem>(queries, new
                            {
                                userId,
                                moocPartnerIds = (contentProviders != null ? contentProviders.moocPartnerIds : null),
                                artifactTypes = (contentProviders != null ? contentProviders.artifactTypes : null),
                                enrollmentType
                            }, dbPointer);
                        });
                    }
                    catch (Exception ex)
                    {
                        LogHelper.logError($"Error on Getting recommendations based on Skills for User - {userId}", ex, dbPointer);
                        throw ex;
                    }
                }
            }
        }

        public static List<SkillGapLearningItem> getSkillGapLearningItems(Skilltron_ClientConnection db, int userId)
        {
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetSkillGapLearningItems), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<SkillGapLearningItem>(queries, new { userId }, db.DbPointer);
            });

        }

        public static SkillGapLearningRequest getSkillGapRecommendationRequest(int userId, string dbPointer, bool isArtifactEnabled)
        {
            var request = new SkillGapLearningRequest();
            DateTime currentTime = DateTime.UtcNow;
            using (var dbContext = new Skilltron_ClientConnection(dbPointer))
            {
                var skillGapLearningItems = getSkillGapLearningItems(dbContext, userId);

                request.skills = skillGapLearningItems.Select(item => new SkillGapLearningItem
                {
                    skillId = item.skillId,
                    disprzSkillId = item.disprzSkillId,
                    skillFeedbackScore = item.skillFeedbackScore,
                    targetProficiencyLevel = item.targetProficiencyLevel,
                    currentProficiencyLevel = item.currentProficiencyLevel
                }).ToList();

                return request;

            }

        }

        public static List<LearningItem> filterEnrolledModules(int userId, List<LearningItem> learningItems, string dbPointer)
        {
            var enrolledModules = new List<LearningItem>();



            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            enrolledModules = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.FilterEnrolledModules), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<LearningItem>(queries, new { learningItems = JsonConvert.SerializeObject(learningItems), userId }, dbPointer);
            });
            return learningItems.Except(enrolledModules).ToList();
        }

        public static List<LearningItem> getRecommendationBasedOnSkillgap(int userId, string dbPointer, out bool isSkillAssessmentTaken, string accessToken)
        {
            isSkillAssessmentTaken = false;
            var clientDb = new Skilltron_ClientConnection(dbPointer);
            var isArtifactEnabled = ArtifactEntityHelper.isArtifactEnabled(clientDb);
            var request = getSkillGapRecommendationRequest(userId, dbPointer, isArtifactEnabled);
            var response = new List<LearningItem>();
            try
            {
                if (request.skills.Any())
                {
                    var isUserProficient = request.skills.All(s => s.currentProficiencyLevel >= s.targetProficiencyLevel);
                    if (isUserProficient)
                    {
                        isSkillAssessmentTaken = true;
                    }
                    else
                    {
                        HttpClient client = new HttpClient();
                        Dictionary<string, string> headers = new Dictionary<string, string>();
                        headers.Add("Access-Token", accessToken);
                        var skillGapresponse = ApiHelper.makeAPIPostCall<List<SkillGapLearningResponse>, List<SkillGapLearningItem>>($"{AppHelpers.getExternalConfigUrl(ExternalConfigs.SKILLORIENTEDLEARNINGSERVICE, dbPointer)}/api/recommendations/skill-gap?userId={userId}", headers, request.skills, client);
                        var rank = 1;
                        response = skillGapresponse.Select(item => new LearningItem
                        {
                            id = item.contentId,
                            learningItemType = item.contentType.ToLower() == "course" ? LearningItemType.MODULE : LearningItemType.ARTIFACT,
                        }).ToList();
                        response = filterEnrolledModules(userId, response, dbPointer).Select(item => new LearningItem
                        {
                            id = item.id,
                            learningItemType = item.learningItemType,
                            rank = rank++
                        }).ToList();

                    }

                }
            }
            catch (Exception ex)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "Could not fetch Recommendations");

            }

            return response;
        }

        public static bool CheckIfUserHasRolebasedSkillContentInRecommendation(int userId, string dbPointer)
        {
            var contentProviders = DBModuleEntityHelper.getProvidersForUser(connectionString: "", userId, dbPointer);
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckIfUserHasRolebasedSkillContentInRecommendation), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool?>(queries, new
                {
                    userId,
                    moocPartnerIds = (contentProviders != null ? contentProviders.moocPartnerIds : null),
                    artifactTypes = (contentProviders != null ? contentProviders.artifactTypes : null)
                }, dbPointer) ?? false;
            });
        }

        public static bool HasRoleBasedSkills(int userId, string dbPointer)
        {

            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();

            return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckUserHasRoleBasedSkills), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().Query<bool>(queries, new
                {
                    userId
                }, dbPointer);
            });
        }

        public static List<LearningItem> getRecommendationBasedOnNewlyAddedToSkills(int userId, string dbPointer)
        {
            // Changed this to dapper query since we saw lot of entity changed and connection related exceptions during load test.
            DateTime currentTime = DateTime.UtcNow;
                var contentProviders = DBModuleEntityHelper.getProvidersForUser(connectionString:"", userId, dbPointer);
            try
            {
                LogHelper.logInfo($"Getting recommendations based on trending modules for User - {userId}", new { userId }, dbPointer);

                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetRecommendationBasedOnNewlyAddedToSkills), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<LearningItem>(queries, new
                    {
                        userId,
                        moocPartnerIds = (contentProviders != null ? contentProviders.moocPartnerIds : null)
                    }, dbPointer);
                });
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error on Getting recommendations based on trending modules for User - {userId}", ex, dbPointer);
                throw ex;
            }
        }

        public static List<LearningItem> getRecommendationBasedOnManagerContent(int userId, string dbPointer)
        {
            // Changed this to dapper query since we saw lot of entity changed and connection related exceptions during load test.
            DateTime currentTime = DateTime.UtcNow;
            var contentProviders = DBModuleEntityHelper.getProvidersForUser(connectionString:"", userId, dbPointer);
            try
            {
                LogHelper.logInfo($"Getting recommendations based on Manager content for User - {userId}", new { userId }, dbPointer);
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                return sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetRecommendationBasedOnManagerContent), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<LearningItem>(queries, new
                    {
                        userId,
                        moocPartnerIds = (contentProviders != null ? contentProviders.moocPartnerIds : null),
                        artifactTypes = (contentProviders != null ? contentProviders.artifactTypes : null)
                    }, dbPointer);
                });
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error on Getting recommendations based on Manager content for User - {userId}", ex, dbPointer);
                throw ex;
            }       
        }

        public static List<LearningItem> getRecommendationBasedOnRecentSearch(int userId, int searchType, string dbPointer)
        {
            var ioHelper = AppHelpers.getIoHelper();
            var filepath = getRecommendationFilePath(searchType, dbPointer, userId);

            var currentUserRecommendations = new List<LearningItem>();
            try
            {
                if (ioHelper.getBlobExist(filepath, false))
                {
                    var fileStream = ioHelper.getFileAsStream(filepath, dbPointer, false);
                    var fileContents = new StreamReader(fileStream).ReadToEnd();

                    if (!string.IsNullOrEmpty(fileContents))
                    {
                        currentUserRecommendations = JsonConvert.DeserializeObject<List<LearningItem>>(fileContents);
                        currentUserRecommendations = currentUserRecommendations != null ? currentUserRecommendations : new List<LearningItem>();
                    }
                }
            }
            catch (Exception ex)
            {
                LogHelper.logError("Error happened while writing recommendation content", ex, null, dbPointer);
            }
            return currentUserRecommendations;
        }

        public static bool checkIfManagerHasLearnerContext(string dbPointer, int userId)
        {

            try
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var mangerListWIthLearnerContext = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckIfManagerHasLearnerContext), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<int>(queries, new
                    {
                        userId
                    }, dbPointer);
                });
                return mangerListWIthLearnerContext.Count > 0;
            }
            catch (Exception ex)
            {
                LogHelper.logError($"Error while checking Manager has learner context for user - {userId}", ex, dbPointer);
                throw ex;
            }
        }

        private static string getRecommendationFilePath(int learningItemType, string dbPointer, int userId)
        {
            string searchType = learningItemType == (int)LearningItemType.ARTIFACT ? "Artifact" : "Module";
            return $"{CustomConfigurationProvider.AppSettings("blobURL")}/{CustomConfigurationProvider.AppSettings("publicContainer")}/Recommendations/search/{dbPointer.ToLower()}/{searchType}/{userId}.json";
        }

        private static List<LearningItem> checkAndInsertRecordsForRecommendation(List<LearningItem> currentRecord, List<LearningItem> recordToBeInserted, int countToInsert)
        {
            if (countToInsert == 0)
            {
                countToInsert = 5;
                currentRecord = currentRecord.Take(currentRecord.Count - countToInsert).ToList();
            }

            recordToBeInserted = recordToBeInserted.Take(countToInsert).ToList();

            var itemIdsTobeInserted = recordToBeInserted.Select(a => a.id).ToList();
            var finalDataSet = new List<LearningItem>();

            var existingNonDuplicateRecords = currentRecord.Where(a => !itemIdsTobeInserted.Contains(a.id)).ToList();
            finalDataSet = recordToBeInserted.Concat(existingNonDuplicateRecords).ToList();

            return finalDataSet;
        }

        public static List<LearningItem> getRecommendationBasedOnUDFForLearnerData(int udfId, int userId, string dbPointer, int day)
        {
            return getRecommendationBasedOnUDFForLearner(udfId, userId, dbPointer);
        }

        public static List<LearningItem> getRecommendationBasedOnUserSkillsData(int userId, string dbPointer, int day)
        {
            return getRecommendationBasedOnUserSkills(userId, null, dbPointer);
        }

        public static RecommendationSearchResult getRecommendationBasedOnNewlyAddedToSkillsData(int userId, string dbPointer, int day)
        {
            var learningItemsBasedOnRank = getRecommendationBasedOnNewlyAddedToSkills(userId, dbPointer);

            var resp = getLearningItemDetails(learningItemsBasedOnRank, userId, dbPointer, day);
            var recommendedArtefacts = ArtifactEntityHelper.getNewlyAddedArtefactsOnUserSkill(userId, dbPointer);
            recommendedArtefacts = recommendedArtefacts.Where(a => a.clientSkillId != null).ToList();
            resp.artefacts = recommendedArtefacts;
            return resp;

        }

        public static List<LearningItem> getRecommendationBasedOnManagerContentData(int userId, string dbPointer, int day)
        {
            var learningItemsBasedOnRank = getRecommendationBasedOnManagerContent(userId, dbPointer);

            return learningItemsBasedOnRank;

        }

        public static List<LearningItem> getRecommendationBasedOnRecentSearchData(int userId, string dbPointer, int day)
        {
            var moduleRecommendations = getRecommendationBasedOnRecentSearch(userId, (int)LearningItemType.MODULE, dbPointer);
            var artefactRecommendations = getRecommendationBasedOnRecentSearch(userId, (int)LearningItemType.ARTIFACT, dbPointer);

            List<LearningItem> learningItemsBasedOnRank = moduleRecommendations.Concat(artefactRecommendations).ToList();

            return learningItemsBasedOnRank;

        }

        public static RecommendationSearchResult getLearningItemDetails(List<LearningItem> learningItemsBasedOnRank, int userId, string dbPointer, int currentDate)
        {
            var rand = new Random(currentDate + 1);
            var randomRecommendations = learningItemsBasedOnRank.OrderBy(s => rand.Next(15)).Take(15).ToList();

            using (var Db = new Skilltron_ClientConnection(dbPointer))
            {

                var artifactCfg = AppHelpers.getPlatformModuleConfiguration(Db);
                var moduleIds = randomRecommendations.Where(a => a.learningItemType == LearningItemType.MODULE).Select(b => Int32.Parse(b.id)).ToList();
                var artifactIds = randomRecommendations.Where(a => a.learningItemType == LearningItemType.ARTIFACT).Select(b => b.id).ToList();
                var moduleRecommendations = DBModuleEntityHelper.getModuleDetails(moduleIds, dbPointer, userId);
                moduleRecommendations = DBEntityHelper.filterOutPerDiscoverabilitySettings(Db, moduleRecommendations, userId);
                var artifactRecommendations = new List<Artifact>();
                var additionalFilters = ArtifactEntityHelper.getAdditionalFilters(Db, userId, out bool returnEmptyResults, artifactCfg);
                if (!returnEmptyResults)
                    artifactRecommendations = ArtifactEntityHelper.getRestrictedArtifactsByIds(Db, artifactIds, additionalFilters);

                List<int> nonEnrolledClassroomModuleIds = moduleRecommendations.Where(a => a.moduleType == (int)ModuleTypes.CLASSROOM).Select(a => a.moduleId).ToList();

                return new RecommendationSearchResult
                {
                    learningItems = randomRecommendations,
                    modules = moduleRecommendations,
                    artefacts = artifactRecommendations
                };
            }
        }

        public static RecommendationSearchResult getRecommendationData(int categoryId, int userId, string dbPointer, RecommendationCategories category, int day)
        {
            var data = new RecommendationSearchResult();
            List<LearningItem> learningItemsBasedOnRank = new List<LearningItem>();
            switch (categoryId)
            {
                case (int)RecommendationCategory.BASED_ON_YOUR_SEARCH:
                    learningItemsBasedOnRank = getRecommendationBasedOnRecentSearchData(userId, dbPointer, day);
                    break;
                case (int)RecommendationCategory.BASED_ON_MANAGER_LIKES:
                    var IfManagerHasLearnerContext = checkIfManagerHasLearnerContext(dbPointer, userId);
                    if (IfManagerHasLearnerContext)
                    {
                        learningItemsBasedOnRank = getRecommendationBasedOnManagerContentData(userId, dbPointer, day);
                    }
                    break;
                case (int)RecommendationCategory.BASED_ON_NEWLY_ADDED_TO_SKILLS:
                    data = getRecommendationBasedOnNewlyAddedToSkillsData(userId, dbPointer, day);
                    break;
                case (int)RecommendationCategory.BASED_ON_SKILLS:
                    learningItemsBasedOnRank = getRecommendationBasedOnUserSkillsData(userId, dbPointer, day);
                    break;
                case (int)RecommendationCategory.BASED_ON_UDF:
                    if (category == null)
                    {
                        var recommendationCategoryList = AppHelpers.getLearnerRecommendationCategories(dbPointer);
                        category = recommendationCategoryList.Where(a => a.id == categoryId).FirstOrDefault();
                    }

                    MatchCollection col = Regex.Matches(category.value, @"(?<!\w)udf_\w+");
                    if (col.Count > 0)
                    {
                        var udfId = col[0].Value.Split('_')[1];
                        learningItemsBasedOnRank = getRecommendationBasedOnUDFForLearnerData(int.Parse(udfId), userId, dbPointer, day);
                    }
                    break;
                default:
                    learningItemsBasedOnRank = getRecommendationBasedOnUserSkillsData(userId, dbPointer, day);
                    break;
            }

            if (categoryId != (int)RecommendationCategory.BASED_ON_NEWLY_ADDED_TO_SKILLS)
            {
                data = getLearningItemDetails(learningItemsBasedOnRank, userId, dbPointer, day);
            }

            return data;
        }

        public static void checkAndLogModuleRecommendationData(int moduleId, int userId, string dbPointer)
        {

            TaskWithContext.Run(() =>
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var userData = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetViewSourceForModuleUser), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<LoggerViewSource>(queries, new { moduleId, userId }, dbPointer);
                });

            });
        }

        public static void checkAndLogArtefactRecommendationData(string artefactId, int userId, string dbPointer)
        {
            TaskWithContext.Run(() =>
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var userData = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.CheckAndLogArtefactRecommendationData), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<LoggerViewSource>(queries, new { artefactId, userId }, dbPointer);
                });
                if (userData != null && (userData.viewSource == UserEventLoggerViewSource.RECOMMENDATION || userData.viewSource == UserEventLoggerViewSource.EMAIL))
                {
                    var logData = new ModuleActionLoggerRequest
                    {
                        action = UserEventLoggerActionTypes.COMPLETE,
                        viewSource = UserEventLoggerViewSource.RECOMMENDATION,
                        category = userData.category,
                        itemType = UserEventLoggerItemType.ARTIFACT,
                        itemId = artefactId,
                        sessionDuration = userData.timeSpent
                    };
                    AppHelpers.LogRecommendationDetails(dbPointer, userId, logData);

                }
            });
        }

        public static List<string> getSubHeaderImagesForEmail()
        {
            return new List<string>
            {
                    "https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/Recommendation/RecommendationHeader/Group60.png",
                    "https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/Recommendation/RecommendationHeader/Group68.png",
                    "https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/Recommendation/RecommendationHeader/Group69.png",
                    "https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/Recommendation/RecommendationHeader/Group70.png",
                    "https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/Recommendation/RecommendationHeader/Group71.png",
                    "https://disprzblobindia.blob.core.windows.net/clientcontents/EmailAssets/skilltron/Recommendation/RecommendationHeader/Group72.png"
            };
        }
    }
}