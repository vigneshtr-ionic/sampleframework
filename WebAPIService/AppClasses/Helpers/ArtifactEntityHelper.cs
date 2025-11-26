using Dapper;
using DisprzCommonLibrary.Dapper.Interface;
using DisprzCommonLibrary.Helpers.Interfaces;
using DisprzLibrary.NetFramework.CustomConfigurationProvider;
using Microsoft.Ajax.Utilities;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using Newtonsoft.Json.Serialization;
using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Dynamic;
using System.IO;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Web;
using WebApiService.App_Start;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers.TypeHandler;
using WebApiService.DbModels;
using WebApiService.DTOs;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.Models;
using WebApiService.SQLFiles;
using AdditionalFilter = DisprzCommonLibrary.Models.Modules.AdditionalFilter;
using PlatformModuleConfiguration = DisprzCommonLibrary.Models.PlatformModuleConfiguration;

namespace WebApiService.AppClasses.Helpers
{
    public static class ArtifactEntityHelper
    {
        static readonly string ARTIFACT_API_URL = CustomConfigurationProvider.AppSettings("ArtifactServiceEndpoint");
        static readonly string AUTH_TOKEN = CustomConfigurationProvider.AppSettings("ArtifactServiceAuthToken");
        private const string ARTIFACT_PLAYER_PATH = "/skilltronassetspublic/ArtifactAssets/player.html?v=1.0.0";

        public static ArtifactSearchResult getRecommendations(Skilltron_ClientConnection Db, int userId, string dbPointer, int takeCount = -1)
        {
            var platformModuleConfig = AppHelpers.getPlatformModuleConfiguration(Db);
            if (!isArtifactEnabled(platformModuleConfig))
            {
                return new ArtifactSearchResult();
            }

            var userSkills = (from skillUserMapping in Db.Skill_Users_Mapping
                              where skillUserMapping.User_Id == userId
                              select skillUserMapping.Skills.Skill_Name)
                            .ToList();

            //TODO: Get list of viewed artifacts that needs to be ignored from the recommendations
            var returnEmptyResults = false;
            var reqObj = new ArtifactRecommendationRequest
            {
                clientShortName = dbPointer,
                skills = userSkills,
                userId = userId,
                size = takeCount,
                additionalFilters = getAdditionalFilters(Db, userId, out returnEmptyResults, platformModuleConfig),

                //artifactModuleConfig null check not needed here
                //it is handled in the above check for isArtifactEnabled
                skillFramework = platformModuleConfig.ArtifactModuleConfig.SkillFramework
            };
            if (returnEmptyResults)
            {
                return new ArtifactSearchResult();
            }
            var client = getWebClient();
            string response = client.UploadString($"{ARTIFACT_API_URL}getrecommendations", JsonConvert.SerializeObject(reqObj, new JsonSerializerSettings { ContractResolver = new CamelCasePropertyNamesContractResolver() }));
            return curateArtifacts(JsonConvert.DeserializeObject<ArtifactSearchResult>(response), userId, Db, true);
        }

        private static Dictionary<int, SkillInfoForUser> getClientSkills(Skilltron_ClientConnection Db, List<int> disprzSkillIds, int? userId = 0)
        {
            disprzSkillIds = disprzSkillIds.Distinct().ToList();

            var skillsQuery = Db.Skills
                              .Select(a => new
                              {
                                  skill = a,
                                  skilluser = 0
                              }).AsQueryable();
            if (userId > 0)
            {
                skillsQuery = Db.Skills
                                .GroupJoin(Db.Skill_Users_Mapping, skill => new { skillId = skill.Skill_ID, userId = (int)userId }, skilluser => new
                                {
                                    skillId = skilluser.Skill_ID,
                                    userId = skilluser.User_Id
                                }, (skill, skilluser) => new // resultSelector 
                                {
                                    skill = skill,
                                    skilluser = skilluser.Select(a => a.User_Id).FirstOrDefault()
                                })
                                .AsQueryable();


            }

            return skillsQuery
                    .Where(s => s.skill.Disprz_Skill_Id != null && disprzSkillIds.Contains(s.skill.Disprz_Skill_Id.Value))
                    .GroupBy(g => g.skill.Disprz_Skill_Id, g => new SkillInfoForUser
                    {
                        skillId = g.skill.Skill_ID,
                        name = g.skill.Skill_Name,
                        userId = g.skilluser
                    })
                    .OrderByDescending(a => a.FirstOrDefault().userId)
                    .ToDictionary(s => s.Key.Value, g => g.First());
        }

        public static bool isArtifactEnabled(Skilltron_ClientConnection Db)
        {
            return isArtifactEnabled(AppHelpers.getPlatformModuleConfiguration(Db));
        }

        private static bool isArtifactEnabled(PlatformModuleConfiguration platformModuleConfiguration)
        {
            return platformModuleConfiguration != null
                && platformModuleConfiguration.ArtifactModuleConfig != null
                && platformModuleConfiguration.ArtifactModuleConfig.Enabled == true;
        }

        public static List<AdditionalFilter> getAdditionalFilters(Skilltron_ClientConnection Db, int userId, out bool returnEmptyResults, PlatformModuleConfiguration platformModuleConfiguration = null, List<AdditionalFilter> filters = null, bool isTrainerSearch = false)
        {
            var artifactCfg = platformModuleConfiguration ?? AppHelpers.getPlatformModuleConfiguration(Db);
            var additionalFilters = new List<AdditionalFilter>();
            if (artifactCfg != null && artifactCfg.ArtifactModuleConfig != null &&
                artifactCfg.ArtifactModuleConfig.AdditionalFilters.Count > 0)
            {
                additionalFilters = artifactCfg.ArtifactModuleConfig.AdditionalFilters;
            }

            // add additional filter to filter out only mapped disprz skills
            // if the flag is true and no entry of disprz skill filter is there in additional filters
            if (artifactCfg != null && artifactCfg.ArtifactModuleConfig != null
                && artifactCfg.ArtifactModuleConfig.ApplySkillRestriction
                && !artifactCfg.ArtifactModuleConfig.AdditionalFilters.Any(f => f.FieldName.ToLower() == "disprz_skill_ids")
                && (filters == null || !filters.Any(f => f.FieldName.ToLower() == "disprz_skill_ids")))
            {
                var disprzSkillIds = (
                                        from skill in Db.Skills
                                        where skill.Disprz_Skill_Id != null && skill.Disprz_Skill_Id > 0
                                        select skill.Disprz_Skill_Id
                                      )
                                      .Distinct()
                                      .Cast<string>()
                                      .ToList();
                if (disprzSkillIds.Count > 0)
                {
                    additionalFilters.Add(new AdditionalFilter
                    {
                        FieldName = "disprz_skill_ids",
                        Values = disprzSkillIds
                    });
                }
            }

            if (filters != null && filters.Count > 0)
            {
                filters.ForEach(filter =>
                {
                    var existingFilter = additionalFilters.Where(a => a.FieldName == filter.FieldName).FirstOrDefault();
                    if (existingFilter != null)
                    {
                        var newValues = filter.Values;
                        var notExistingValues = existingFilter.Values.Where(a => !newValues.Contains(a)).ToList();
                        existingFilter.Values = existingFilter.Values.Concat(notExistingValues).ToList();
                    }
                    else
                    {
                        additionalFilters.Add(filter);
                    }
                });

            }
            returnEmptyResults = false;

            if (!isTrainerSearch)
                AddContentProviderFilter(additionalFilters, userId, Db, out returnEmptyResults);

            return additionalFilters;
        }

        public static ArtifactSearchResult searchArtifacts(Skilltron_ClientConnection Db, ArtifactSearchRequest searchRequest, string dbPointer, int userId)
        {
            var platformModuleCfg = AppHelpers.getPlatformModuleConfiguration(Db);
            searchRequest.additionalFilters = getAdditionalFilters(Db, userId, out bool returnEmptyResults, platformModuleCfg, searchRequest.additionalFilters, searchRequest.isTrainerSearch);
            if (returnEmptyResults)
            {
                return new ArtifactSearchResult();
            }

            // If search string passed is empty string, then boost the artifacts revelant to user disprz skill IDs
            if (searchRequest.stringParameter != null && searchRequest.stringParameter.Length == 0 && searchRequest.skillId <= 0)
            {

                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var disprzSkillIdsForUser = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetDisprzSkillIdFromSkillUser), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<int>(queries, new { userId }, dbPointer: dbPointer);
                });
                if (disprzSkillIdsForUser.Any())
                {
                    searchRequest.disprzSkillIdsForBoosting = disprzSkillIdsForUser;
                }
            }

            if (searchRequest.skillId > 0)
            {
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var disprzSkillIdForUser = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetDisprzSkillIdBySkillId), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().Query<int>(queries, new { skillId = searchRequest.skillId }, dbPointer: dbPointer);
                });
                if (disprzSkillIdForUser > 0)
                {
                    var existingFilters = searchRequest.additionalFilters.Where(a => a.FieldName == "disprz_skill_ids").FirstOrDefault();
                    if (existingFilters != null)
                    {
                        existingFilters.Values = new List<string> { disprzSkillIdForUser.ToString() };
                    }
                    else
                    {
                        searchRequest.additionalFilters.Add(new AdditionalFilter
                        {
                            FieldName = "disprz_skill_ids",
                            Values = new List<string> { disprzSkillIdForUser.ToString() }
                        });
                    }
                    searchRequest.capResultsOnEmptySearch = true;
                }
                else
                {
                    return new ArtifactSearchResult();
                }

            }

            if (platformModuleCfg != null && platformModuleCfg.ArtifactModuleConfig != null)
            {
                searchRequest.skillFramework = platformModuleCfg.ArtifactModuleConfig.SkillFramework;
            }
            var client = getWebClient();
            string response = client.UploadString($"{ARTIFACT_API_URL}search", JsonConvert.SerializeObject(searchRequest, new JsonSerializerSettings { ContractResolver = new CamelCasePropertyNamesContractResolver() }));
            var result = JsonConvert.DeserializeObject<ArtifactSearchResult>(response);
            if (searchRequest.skillId > 0)
            {
                result.filterFacets = result.filterFacets.Where(a => a.fieldName != "disprz_skill_ids").ToList();
            }
            return result;
        }

        public static Artifact getArtifactById(Skilltron_ClientConnection Db, string artifactId)
        {
            return getArtifactsByIds(Db, new List<string> { artifactId }, true).FirstOrDefault();
        }

        public static List<Artifact> getArtifactsByIds(Skilltron_ClientConnection Db, List<string> artifactIds, bool includeHTMLContent = false)
        {
            var platformModuleCfg = AppHelpers.getPlatformModuleConfiguration(Db);
            var client = getWebClient();
            client.QueryString.Add("artifactIds", String.Join(",", artifactIds));
            client.QueryString.Add("details", JsonConvert.SerializeObject(includeHTMLContent));
            if (platformModuleCfg != null && platformModuleCfg.ArtifactModuleConfig != null)
            {
                client.QueryString.Add("skillFramework", platformModuleCfg.ArtifactModuleConfig.SkillFramework.ToString());
            }
            string response = client.DownloadString($"{ARTIFACT_API_URL}getById");
            var artifactResponse = JsonConvert.DeserializeObject<ArtifactSearchResult>(response);

            var artifactPlayerUrl = CustomConfigurationProvider.AppSettings("blobURL") + ARTIFACT_PLAYER_PATH;
            artifactResponse.results.ForEach(x => x.playerUrl = artifactPlayerUrl);

            return mapClientSkills(Db, artifactResponse).results;
        }

        //POST Method to get artifact by Ids with additional filters applied
        public static List<Artifact> getRestrictedArtifactsByIds(Skilltron_ClientConnection Db, List<string> artifactIds, List<AdditionalFilter> additionalFilters, bool includeHTMLContent = false, int? userId = null)
        {
            var platformModuleCfg = AppHelpers.getPlatformModuleConfiguration(Db);
            dynamic payload = new ExpandoObject();
            payload.additionalFilters = additionalFilters;
            payload.ids = artifactIds;
            payload.details = includeHTMLContent;
            if (platformModuleCfg != null && platformModuleCfg.ArtifactModuleConfig != null)
            {
                payload.skillFramework = platformModuleCfg.ArtifactModuleConfig.SkillFramework;
            }
            var client = getWebClient();
            string response = client.UploadString($"{ARTIFACT_API_URL}getById", JsonConvert.SerializeObject(payload, new JsonSerializerSettings { ContractResolver = new CamelCasePropertyNamesContractResolver() }));

            var ArtifactSearchResponse = JsonConvert.DeserializeObject<ArtifactSearchResult>(response);
            var blobBaseUrl = CustomConfigurationProvider.AppSettings("blobURL");

            var artifactResponse = updateRestrictedArtifactsEnrolledUsers(Db, ArtifactSearchResponse);

            return mapClientSkills(Db, artifactResponse, userId).results;
        }

        public static ArtifactSearchResult updateRestrictedArtifactsEnrolledUsers(Skilltron_ClientConnection Db, ArtifactSearchResult artifactResponse)
        {
            var artifactIds = artifactResponse.results.Select(item => item.id).ToList();

            if (artifactIds != null && artifactIds.Any())
            {
                SqlMapper.AddTypeHandler<List<string>>(new CustomTypeHandler<List<string>>());
                var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                var artifactsEnrolledCount = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetArtifactIdFromAudiencesFileName), queries =>
                {
                    return UnityConfig.GetService<IDapperHelper>().QueryList<ArtifactEnrolledCount>(queries, new { artifactIds = JsonConvert.SerializeObject(artifactIds) }, dbPointer: Db.DbPointer);
                });
                if (artifactResponse.results != null && artifactResponse.results.Any())
                {
                    foreach (var item in artifactResponse.results)
                    {
                        var enrolledUsersCount = artifactsEnrolledCount.Find(x => x.ArtifactId == item.id)?.Count ?? 0;
                        item.enrolledUsers = enrolledUsersCount;
                    }
                }
            }
            return artifactResponse;
        }

        public static ArtifactSearchResult getSimilarArtifacts(string artifactId, int userId, IEnumerable<KeyValuePair<string, string>> queryParams, Skilltron_ClientConnection Db)
        {
            var client = getWebClient();
            var artifactCfg = AppHelpers.getPlatformModuleConfiguration(Db);
            dynamic payload = new ExpandoObject();
            payload.additionalFilters = getAdditionalFilters(Db, userId, out bool returnEmptyResults, artifactCfg);
            if (returnEmptyResults)
                return new ArtifactSearchResult();

            if (artifactCfg != null && artifactCfg.ArtifactModuleConfig != null)
            {
                payload.skillFramework = artifactCfg.ArtifactModuleConfig.SkillFramework;
            }
            foreach (var qParam in queryParams)
            {
                client.QueryString.Add(qParam.Key, qParam.Value);
            }
            client.QueryString.Add("artifactId", artifactId);
            string response = client.UploadString($"{ARTIFACT_API_URL}getSimilarArtifacts", JsonConvert.SerializeObject(payload, new JsonSerializerSettings { ContractResolver = new CamelCasePropertyNamesContractResolver() }));
            var result = JsonConvert.DeserializeObject<ArtifactSearchResult>(response);
            var enrolledArtifactResult = curateArtifacts(result, userId, Db);
            return enrolledArtifactResult;
        }

        public static int getPendingArtifactsCount(Skilltron_ClientConnection Db, int userId)
        {
            if (!isArtifactEnabled(Db))
            {
                return 0;
            }
            return Db.Artifact_Audiences.Where(a => a.User_Id == userId && a.Is_Complete == false).Count();
        }

        public static ArtifactSearchResult curateArtifacts(ArtifactSearchResult result, int userId, Skilltron_ClientConnection Db, bool excludeEnrolled = false)
        {
            var artifactIds = result.results.Select(a => a.id).ToList();
            var enrolledArtifactIds = (from aud in Db.Artifact_Audiences
                                       join artifact in Db.Artifacts
                                        on aud.Artifact_Id equals artifact.Artifact_Id
                                       where artifactIds.Contains(aud.Artifact_Id) && aud.User_Id == userId
                                       select new
                                       {
                                           artifactId = aud.Artifact_Id,
                                           rating = artifact.Rating,
                                           isComplete = aud.Is_Complete
                                       }).ToDictionary(a => a.artifactId);

            if (enrolledArtifactIds.Keys.Count > 0)
            {
                result.results.ForEach(artifact =>
                {
                    artifact.isCompleted = false;
                    var isEnrolled = enrolledArtifactIds.TryGetValue(artifact.id, out var viewedArtifact);
                    artifact.isEnrolled = isEnrolled;
                    if (isEnrolled)
                    {
                        artifact.rating = viewedArtifact.rating ?? -1;
                        artifact.isCompleted = viewedArtifact.isComplete;
                    }
                });
            }

            if (excludeEnrolled)
            {
                result.results = result.results.Where(a => !enrolledArtifactIds.ContainsKey(a.id)).ToList();
            }

            return mapClientSkills(Db, result);
        }

        private static ArtifactSearchResult mapClientSkills(Skilltron_ClientConnection Db, ArtifactSearchResult result, int? userId = null)
        {

            FilterFacet disprzSkillFacet = null;
            if (result.filterFacets != null)
            {
                disprzSkillFacet = result.filterFacets.Where(f => f.fieldName == "disprz_skill_ids").FirstOrDefault();
            }
            var disprzSkillIds = new List<int>();
            if (disprzSkillFacet != null)
            {
                disprzSkillIds.AddRange(disprzSkillFacet.options.Select(o => int.Parse(o.value)));
            }
            result.results.ForEach(r =>
            {
                if (r.disprzSkillIds != null && r.disprzSkillIds.Count > 0)
                {
                    disprzSkillIds.AddRange(r.disprzSkillIds);
                }
            });
            if (result.filterFacets != null)
            {
                result.filterFacets.RemoveAll(f => f.fieldName == "disprz_skill_ids" || f.fieldName == "skills");
            }
            var disprzClientSkillMap = new Dictionary<string, SkillInfoForUser>();
            if (disprzSkillIds.Count > 0)
            {
                disprzClientSkillMap = getClientSkills(Db, disprzSkillIds, userId).ToDictionary(k => k.Key.ToString(), k => k.Value);
                if (disprzSkillFacet != null)
                {
                    result.filterFacets.Add(new FilterFacet
                    {
                        fieldName = disprzSkillFacet.fieldName,
                        titleKey = "skills",
                        label = disprzSkillFacet.label,
                        options = disprzSkillFacet.options
                            .Where(o => disprzClientSkillMap.ContainsKey(o.value))
                            .Select(o => new FacetOption
                            {
                                count = o.count,
                                value = o.value,
                                label = disprzClientSkillMap[o.value].name
                            })
                            .ToList()
                    });
                }
            }

            //TODO: add additional facet options if not returned by search
            //but exists in the results

            result.results.ForEach(r =>
            {
                r.skills = null;
                if (r.disprzSkillIds != null && r.disprzSkillIds.Count > 0)
                {

                    var disprzClientSkills = disprzClientSkillMap.Where(a => r.disprzSkillIds.Contains(Int32.Parse(a.Key)))
                                             .OrderByDescending(a => a.Value.userId)
                                             .Select(b => Int32.Parse(b.Key))
                                             .ToList();

                    r.skills = disprzClientSkills
                        .Select(id => disprzClientSkillMap[id.ToString()].name)
                        .ToList();
                    r.clientSkillId = disprzClientSkills.Count() > 0 ? (int?)disprzClientSkillMap[disprzClientSkills.First().ToString()].skillId : null;
                    r.skillName = r.skills.FirstOrDefault();
                }
            });
            return result;
        }

        public static TrackArtifacts recordArtifactView(string artifactId, int analyticsId, int timeSpent, int userId, Skilltron_ClientConnection dbContext, int lastPlayedDuration)
        {
            DateTime currentTime = DateTime.UtcNow;
            var trackArtifacts = new TrackArtifacts();
            var artifactAnalytics = dbContext.Learner_Artifact_Analytics.Create();
            var artifactAudience = (from learnerArtifactAudience in dbContext.Artifact_Audiences
                                    where learnerArtifactAudience.Artifact_Id == artifactId && learnerArtifactAudience.User_Id == userId
                                    select learnerArtifactAudience).FirstOrDefault();

            dynamic existingMetaData = JsonConvert.DeserializeObject(artifactAudience.Meta_Data ?? "{}");
            if (analyticsId == 0)
            {
                artifactAnalytics.Artifact_Id = artifactId;
                artifactAnalytics.User_Id = userId;
                artifactAnalytics.Viewed_On = currentTime;
                artifactAnalytics.User_Id = userId;
                artifactAnalytics.Time_Spent = timeSpent;
                artifactAnalytics.Updated_On = currentTime;
                dbContext.Learner_Artifact_Analytics.Add(artifactAnalytics);
                dbContext.SaveChanges();
            }
            else
            {
                var artifactAnalyticsQuery = (from learnerArtifactAnalytics in dbContext.Learner_Artifact_Analytics
                                              where learnerArtifactAnalytics.Artifact_Id == artifactId && learnerArtifactAnalytics.User_Id == userId
                                              select learnerArtifactAnalytics);
                var artifactAnalyticsData = artifactAnalyticsQuery.Where(a => a.Artifact_Analytics_Id == analyticsId).FirstOrDefault();
                artifactAnalyticsData.Time_Spent = timeSpent;
                artifactAnalyticsData.Updated_On = currentTime;
                dbContext.SaveChanges();
                artifactAudience.Cumulative_Time_Spent = artifactAnalyticsQuery.Select(a => a.Time_Spent).Sum();
                artifactAudience.Updated_On = currentTime;
                existingMetaData.lastPlayedDuration = lastPlayedDuration;
                artifactAudience.Meta_Data = JsonConvert.SerializeObject(existingMetaData);
                dbContext.SaveChanges();
            }

            trackArtifacts.analyticsId = analyticsId == 0 ? artifactAnalytics.Artifact_Analytics_Id : analyticsId;
            trackArtifacts.isComplete = artifactAudience.Is_Complete;

            return trackArtifacts;
        }

        public static void updateArtifactStats(string artifactId, Skilltron_ClientConnection Db, Artifact artifactMeta = null)
        {
            var artifact = Db.Artifacts.FirstOrDefault(a => a.Artifact_Id == artifactId);
            if (artifact == null)
            {
                artifactMeta = artifactMeta ?? getArtifactById(Db, artifactId);
                artifact = Db.Artifacts.Create();
                artifact.Artifact_Id = artifactId;
                artifact.Views = 1;
                artifact.Unique_Views = 1;
                artifact.Total_Time_Spent = 0;
                artifact.Update_On = DateTime.UtcNow;
                artifact.Estimated_Duration_Seconds = artifactMeta?.estimatedDurationInSecs ?? 0;
                artifact.Artifact_Provider = artifactMeta?.source;
                artifact.Artifact_Provider_Type = artifactMeta?.type;
                artifact.Artifact_Name = artifactMeta?.title;
                Db.Artifacts.Add(artifact);
            }
            else
            {
                var stats = (from aud in Db.Artifact_Audiences
                             where aud.Artifact_Id == artifactId
                             group aud by aud.Artifact_Id
                                     into g
                             select new
                             {
                                 artifactId = g.Key,
                                 views = Db.Learner_Artifact_Analytics.Where(l => l.Artifact_Id == artifactId).Count(),
                                 uniqueViews = g.Count(),
                                 totalTimeSpent = g.Sum(a => a.Cumulative_Time_Spent),
                                 ratingSum = g.Sum(a => a.Rating),
                                 ratedCount = g.Count(a => a.Rating != null && a.Rating > 0)
                             })
                                     .FirstOrDefault();
                if (stats != null)
                {
                    artifact.Views = stats.views;
                    artifact.Unique_Views = stats.uniqueViews;
                    artifact.Total_Time_Spent = stats.totalTimeSpent;
                    artifact.Rating = stats.ratingSum != null ? Math.Round(Decimal.Divide(stats.ratingSum.Value, Math.Max(stats.ratedCount, 1)), 1) : default(decimal?);
                    artifact.Update_On = DateTime.UtcNow;
                }
            }
            Db.SaveChanges();
        }

        public static dynamic getTrendingArtifacts(Skilltron_ClientConnection Db, int userId, bool getCount = false)
        {
            var artifactCfg = AppHelpers.getPlatformModuleConfiguration(Db);
            if (!isArtifactEnabled(artifactCfg))
            {
                return getCount ? (dynamic)0 : (dynamic)new List<Artifact>();
            }
            var sortedArtifactsQuery = (from artifact in Db.Artifacts
                                        where !Db.Artifact_Audiences.Any(aud => aud.Artifact_Id == artifact.Artifact_Id && aud.User_Id == userId)
                                        select new
                                        {
                                            artifact.Artifact_Id,
                                            artifact.Views,
                                            artifact.Unique_Views,
                                            artifact.Total_Time_Spent,
                                            artifact.Rating
                                        })
                                   .OrderByDescending(a => a.Unique_Views)
                                   .ThenByDescending(a => a.Rating)
                                   .Take(30);

            var sortedArtifacts = sortedArtifactsQuery.ToList();
            var artifactRatingMap = sortedArtifacts.ToDictionary(a => a.Artifact_Id);
            var sortedArtifactIds = sortedArtifacts.Select(a => a.Artifact_Id).ToList();
            var additionalFilters = getAdditionalFilters(Db, userId, out bool returnEmptyResults, artifactCfg);
            var artifacts = new List<Artifact>();
            if (!returnEmptyResults)
                artifacts = getRestrictedArtifactsByIds(Db, sortedArtifactIds, additionalFilters);


            //assumption: Only show top 30 artifacts
            if (getCount)
            {
                return Math.Min(artifacts.Count(), 30);
            }

            artifacts.ForEach(artifact =>
            {
                if (artifactRatingMap.ContainsKey(artifact.id))
                {
                    artifact.rating = Math.Round(artifactRatingMap[artifact.id].Rating ?? -1, 1);
                }
            });

            return artifacts.OrderBy(a => sortedArtifactIds.IndexOf(a.id)).ToList();
        }

        private static WebClient getWebClient()
        {
            return new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json",
                    ["auth-token"] = AUTH_TOKEN
                },
                Encoding = Encoding.UTF8
            };
        }

        public static string getArtifactShareLink(Skilltron_ClientConnection Db, string artifactId, string artifactType, string artifactName, IDynamicLinkHelper dynamicLinkHelper, string viewSource = "link", int? categoryId = null)
        {
            var clientUrl = Db.Organization_Information.FirstOrDefault().Client_Url;

            dynamic metaData = new ExpandoObject();
            metaData.moduleId = artifactId;
            metaData.artifactType = artifactType;
            metaData.artifactName = artifactName;
            var sharableUrl = $@"{clientUrl}/#!/l/artifact/{AppHelpers.EncodeTo64(HttpUtility.UrlEncode(JsonConvert.SerializeObject(metaData)))}/{viewSource}";
            if (viewSource == UserEventLoggerViewSource.EMAIL && categoryId != null)
            {
                string categoryUrl = $"?categoryId={categoryId}";
                sharableUrl += categoryUrl;
                return dynamicLinkHelper.GetDeviceNeutralUrl(sharableUrl, "", Db.DbPointer);
            }
            return dynamicLinkHelper.GetShareableLinkForArtifact(artifactId, artifactType, artifactName, viewSource, Db.DbPointer);
        }

        public static List<Artifact> getNewlyAddedArtefactsOnUserSkill(int userId, string dbPointer)
        {
            var results = new List<Artifact>();
            using (var dbContext = new Skilltron_ClientConnection(dbPointer))
            {
                try
                {

                    var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
                    var disprzSkillIds = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetDisprzSkillIdFromSkillMapping), queries =>
                    {
                        return UnityConfig.GetService<IDapperHelper>().QueryList<int>(queries, new { userId }, dbPointer: dbPointer);
                    });

                    var searchRequest = new ArtifactSearchRequest();
                    searchRequest.sortBy = SearchSortTypes.RECENCY;
                    searchRequest.pageSize = 10;
                    searchRequest.skipCount = 0;
                    var skillFilter = new AdditionalFilter();
                    skillFilter.FieldName = "disprz_skill_ids";
                    skillFilter.Values = disprzSkillIds.Select(a => a.ToString()).ToList();
                    var allAdditionalFilters = new List<AdditionalFilter>();
                    allAdditionalFilters.Add(skillFilter);
                    searchRequest.additionalFilters = allAdditionalFilters;
                    var result = ArtifactEntityHelper.searchArtifacts(dbContext, searchRequest, dbPointer, userId);
                    var filterEnrolledResult = ArtifactEntityHelper.curateArtifacts(result, userId, dbContext);
                    results = filterEnrolledResult.results;
                }
                catch (Exception ex)
                {
                    LogHelper.logError($"Error on Getting recommendations based on Newly Added Artefacts on Skill for User - {userId}", ex, dbPointer);
                    throw ex;
                }
            }
            return results;
        }

        public static ArtifactSearchRequest getSearchRequestForRestrictedSearch(ArtifactSearchRequest searchRequest, string dbPointer, Skilltron_ClientConnection Db, int userId)
        {
            var matches = Regex.Matches(searchRequest.stringParameter, $@"tag:(.*?)(?:\w+:|\z)", RegexOptions.IgnoreCase);
            if (matches.Count > 0)
            {
                var searchTag = matches.Cast<System.Text.RegularExpressions.Match>().Select(m => m.Groups[1].Value).FirstOrDefault();
                var filePath = $"{CustomConfigurationProvider.AppSettings("blobURL")}/clientcontents/CourseCollection/Artifact/{dbPointer.ToLower()}.json";
                try
                {
                    var webClient = new WebClient
                    {
                        Headers =
                    {
                        ["Content-type"] = "application/json"
                    },
                        Encoding = Encoding.UTF8
                    };

                    string response = webClient.DownloadString(filePath);
                    var primaryTagDetails = JsonConvert.DeserializeObject<Dictionary<string, object>>(response);
                    if (primaryTagDetails != null)
                    {
                        searchRequest.stringParameter = "";
                        var artifactIdFilter = new AdditionalFilter();
                        artifactIdFilter.FieldName = "id";
                        var ids = JsonConvert.DeserializeObject<List<ArtifactTagResult>>(primaryTagDetails[searchTag].ToString());
                        if (ids != null && ids.Count > 0)
                        {
                            artifactIdFilter.Values = ids.Select(a => a.id).ToList();
                            if (searchRequest.additionalFilters != null)
                            {
                                searchRequest.additionalFilters.Add(artifactIdFilter);
                            }
                            else
                            {
                                searchRequest.additionalFilters = new List<AdditionalFilter>();
                                searchRequest.additionalFilters.Add(artifactIdFilter);
                            }
                        }
                        else
                        {
                            searchRequest = null;
                        }
                    }

                }
                catch (Exception ex)
                {
                    searchRequest = null;
                }
            }

            if (searchRequest != null && searchRequest.filterEnrolledArtifacts == true)
            {
                var enrolledArtifactIds = Db.Artifact_Audiences.Where(aud => aud.User_Id == userId).Select(aud => aud.Artifact_Id).ToList();
                if (searchRequest.additionalFilters == null)
                {
                    searchRequest.additionalFilters = new List<AdditionalFilter>();
                }
                var additionalFilterToExcludeIds = searchRequest.additionalFilters.Where(filter => filter.FieldName == "id" && filter.FilterMode == "excludes").FirstOrDefault();
                if (additionalFilterToExcludeIds == null)
                {
                    var enrolledArtifactsFilter = new AdditionalFilter
                    {
                        FieldName = "id",
                        Values = enrolledArtifactIds,
                        FilterMode = "excludes"
                    };
                    searchRequest.additionalFilters.Add(enrolledArtifactsFilter);
                }
                else
                {
                    additionalFilterToExcludeIds.Values.AddRange(enrolledArtifactIds);
                }

            }
            return searchRequest;
        }

        public static void AddContentProviderFilter(List<AdditionalFilter> additionalFilters, int userId, Skilltron_ClientConnection Db, out bool returnEmptyResults)
        {
            returnEmptyResults = false;
            var contentProviders = DBModuleEntityHelper.getProvidersForUser(Db.Database.Connection.ConnectionString, userId, Db.DbPointer);
            if (contentProviders != null)
            {
                if (contentProviders.artifactTypes.Any())
                {
                    var exsistingFilter = additionalFilters.Find(w => w.FieldName == "type");
                    if (exsistingFilter is null)
                    {
                        additionalFilters.Add(new AdditionalFilter
                        {
                            FieldName = "type",
                            Values = contentProviders.artifactTypes
                        });
                    }
                    else
                    {
                        exsistingFilter.Values = contentProviders.artifactTypes;
                    }
                }
                else
                {
                    returnEmptyResults = true;
                }
            }
        }
        public static List<EnrolledArtifact> GetArtifactAudienceForReclassifiedSkill(Skilltron_ClientConnection Db,int userId ,int skillId)
        {
            SqlMapper.AddTypeHandler<List<string>>(new CustomTypeHandler<List<string>>());
            var sqlFileHelper = UnityConfig.GetService<ISqlFileHelper>();
            var artifactsEnrolledCount = sqlFileHelper.ExecuteQuery(sqlFileHelper.GetSqlFile()(SQLFileConstants.GetArtifactAudienceForReclassifiedSkill), queries =>
            {
                return UnityConfig.GetService<IDapperHelper>().QueryList<EnrolledArtifact>(queries, new { userId = userId , skillId  = skillId }, dbPointer: Db.DbPointer);
            });
            return artifactsEnrolledCount;
        }
    }
}