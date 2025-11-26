using Dapper;
using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Threading.Tasks;
using System.Web;
using System.Web.Http;
using WebApiService.AppClasses.Authentication;
using WebApiService.AppClasses.Enums;
using WebApiService.AppClasses.Helpers;
using WebApiService.AppClasses.Helpers.TypeHandler;
using WebApiService.AppClasses.Observables;
using WebApiService.Controllers.Common;
using WebApiService.DbModels;
using WebApiService.DTOs.Corporate;

namespace WebApiService.Controllers.Corporate
{
    [SkilltronAuthFilter]
    public class AzureModuleSearchController : AppApiController
    {

        // Search method taking search parameter as POST request
        [HttpPost, Route("api/module/nlpsearch")]
        public async Task<ModuleSearchAndFacetResult> nlpSearch(ModuleSearchRequest request)
        {
            var userAgent = HttpContext.Current.Request.Headers["User-Agent"]?.ToString();
            var referer = HttpContext.Current.Request.Headers["Referer"]?.ToString();
            var origin = HttpContext.Current.Request.Headers["Origin"]?.ToString();

            LogHelper.logInfo("NLP search api is called. Route - api/module/nlpsearch", new { userId, userAgent, referer, origin }, dbPointer);

            return await performAzureSearch(request.skillId,
                new List<string>() { request.stringParameter },
                request.pageSize,
                request.skipCount,
                request.filters,
                request.defaultFilters,
                request.isTrainerSearch,
                AzureSearchHelper.getNLPSetting(Db),
                request.moduleIdsToExclude,
                request.sortType,
                request.toExcludeEnrolledModules,
                request.toIncludeNonPublishedModules,
                request.toIncludeProficiecyLevelFilter,
                request.capSkillFacetOptions,
                request.includeClassRoomBatchDetails
            );
        }


        [HttpPost, Route("api/module/index/update")]
        public HttpResponseMessage updateSearchIndex(List<int> moduleIds)
        {
            if (moduleIds == null || moduleIds.Count == 0)
            {
                return new HttpResponseMessage(HttpStatusCode.BadRequest);
            }
            AzureIndexerActions.updateAzureIndexer(dbPointer, moduleIds);
            return new HttpResponseMessage(HttpStatusCode.NoContent);
        }

        [HttpGet, Route("api/module")]
        public async Task<IHttpActionResult> getModuleInformation([FromUri] List<int> moduleIds, bool isForLearner, bool filterBasedOnDiscoverability = true)
        {
            if (moduleIds == null || moduleIds.Count == 0)
            {
                throw AppHelpers.getHttpException(HttpStatusCode.BadRequest, "", "");
            }

            List<AzureSearchResult> azureSearchList = new List<AzureSearchResult>();
            foreach (int moduleId in moduleIds)
            {
                AzureSearchResult azureSearch = new AzureSearchResult
                {
                    moduleId = moduleId
                };
                azureSearchList.Add(azureSearch);
            }

            return Ok(await getModuleSearchResults(azureSearchList, 0, null, Db, isForLearner, filterBasedOnDiscoverability));
        }

        private async Task<ModuleSearchAndFacetResult> performAzureSearch(
            int skillId,
            List<string> searchString,
            int pageSize,
            int skipCount,
            List<FilterFacet> filters,
            List<FilterFacet> defaultFilters,
            bool isTrainerSearch,
            AzureSearchSettings searchSettings,
            List<int> moduleIdsToExclude,
            string sortType,
            bool toExcludeEnrolledModules = false,
            bool toIncludeNonPublishedModules = false,
            bool toIncludeProficiecyLevelFilter = false,
            bool capSkillFacetOptions = true,
            bool includeClassRoomBatchDetails = true
            )
        {
            var consolidatedFilters = new List<FilterFacet>();
            if (filters != null && filters.Count > 0)
            {
                consolidatedFilters.AddRange(filters);
            }
            if (defaultFilters != null && defaultFilters.Count > 0)
            {
                consolidatedFilters.AddRange(defaultFilters);
            }
            var searchResultDetail = AzureSearchHelper.getAzureSearchResultDetail(
                Db,
                userId,
                skillId,
                searchString,
                pageSize,
                skipCount,
                consolidatedFilters,
                isTrainerSearch,
                searchSettings,
                moduleIdsToExclude,
                false,
                sortType,
                toExcludeEnrolledModules,
                toIncludeNonPublishedModules,
                toIncludeProficiecyLevelFilter,
                capSkillFacetOptions
            );

            var adaptiveFacets = searchResultDetail.facets;
            if (filters != null && filters.Count > 0)
            {
                filters
                    .Select(f => f.fieldName)
                    .Distinct().ToList()
                    .ForEach(fieldName =>
                    {
                        var otherFilters = filters.Where(f => f.fieldName != fieldName).ToList();
                        if (defaultFilters != null && defaultFilters.Count > 0)
                        {
                            otherFilters.AddRange(defaultFilters);
                        }
                        var result = AzureSearchHelper.getAzureSearchResultDetail(
                            Db,
                            userId,
                            skillId,
                            searchString,
                            0,
                            0,
                            otherFilters,
                            isTrainerSearch,
                            searchSettings,
                            moduleIdsToExclude,
                            false,
                            sortType,
                            toExcludeEnrolledModules,
                            toIncludeNonPublishedModules,
                            toIncludeProficiecyLevelFilter
                        );
                        adaptiveFacets[fieldName] = result.facets[fieldName];
                    });
            }

            var searchResults = new List<AzureSearchResult>();
            if (sortType == null || sortType == SearchSortTypes.RELEVANCE)
            {
                searchResults = searchResultDetail.results.OrderByDescending(s => s.searchPriority).ThenByDescending(s => s.searchscore).ToList();
                var groupSeparator = ':';
                var groupPrefix = $"group{groupSeparator}";
                string getModuleGroup(string text)
                {
                    var terms = text.Trim().Split(' ');
                    return terms.Where(s => s.ToLower().Contains(groupPrefix))
                        .Select(s => s.ToLower().Replace(groupPrefix, "").Split(':').FirstOrDefault())
                        .FirstOrDefault();
                }

                int parseIntSafe(string value)
                {
                    if (string.IsNullOrWhiteSpace(value))
                    {
                        return 0;
                    }
                    var conversionFlag = int.TryParse(value, out int parsedValue);
                    return conversionFlag ? parsedValue : 0;
                }

                //group modules with similar text with different numbers
                var groupedModules = searchResultDetail.results
                    .Where(s => s.searchKeywords.ToLower().Contains("group:"))
                    .GroupBy(k => getModuleGroup(k.searchKeywords))
                    .ToDictionary(
                        g => g.Key,
                        g => g.OrderBy(m => parseIntSafe(m.searchKeywords.ToLower().Replace(groupPrefix, "").Split(groupSeparator).LastOrDefault()))
                            .ThenBy(m => m.moduleName)
                            .ToList()
                    );

                var orderedModuleIds = new List<int>();
                foreach (var searchResult in searchResults)
                {
                    var groupCode = getModuleGroup(searchResult.searchKeywords);
                    if (orderedModuleIds.IndexOf(searchResult.moduleId) >= 0)
                    {
                        continue;
                    }
                    else if (groupCode != null && groupedModules.ContainsKey(groupCode))
                    {
                        orderedModuleIds.AddRange(groupedModules[groupCode].Select(m => m.moduleId));
                    }
                    else
                    {
                        orderedModuleIds.Add(searchResult.moduleId);
                    }
                }
                searchResults = searchResults.OrderBy(s => orderedModuleIds.IndexOf(s.moduleId)).ToList();
            }
            else
            {
                searchResults = searchResultDetail.results;
            }
            var filterFacets = AzureSearchHelper.getFilterFacets(Db, userId, currLanguage, consolidatedFilters, searchResultDetail.facets, searchResultDetail.totalRecordsCount, isTrainerSearch);

            var results = await getModuleSearchResults(searchResults, skillId, searchString, Db, !isTrainerSearch, includeClassRoomBatchDetails: includeClassRoomBatchDetails);
            results = results.OrderBy(c => searchResults.FindIndex(s => s.moduleId == c.moduleId)).ToList();

            if (skillId > 0)
            {
                filterFacets = filterFacets.Where(a => a.fieldName != "SKILL_ID").ToList();
            }

            if (results.Count > 0)
            {
                var eventData = new SearchResultEventPayload()
                {
                    searchTerm = searchString.FirstOrDefault(),
                    learningItemType = nameof(LearningItemType.MODULE),
                    learningItemIds = results.Select(x => x.moduleId.ToString()).ToList()
                };

                await SearchHelper.PublishSearchResult(eventData, dbPointer, userId);
            }

            return new ModuleSearchAndFacetResult
            {
                facets = filterFacets,
                results = results,
                totalRecordsCount = searchResultDetail.totalRecordsCount
            };
        }


        private async Task<List<ModuleSearchingResult>> getModuleSearchResults(List<AzureSearchResult> searchResults, int skillId, List<string> searchString, Skilltron_ClientConnection Db, bool isForLearner = true, bool filterBasedOnDiscoverability = true, bool includeClassRoomBatchDetails = true)
        {
            string searchIdentifier = Guid.NewGuid().ToString();
            /*DateTime dtStartTime = DateTime.UtcNow;
            var timeTaken = (DateTime.UtcNow - dtStartTime).TotalSeconds;
            LogHelper.logInfo("Azure Search", new
            {
                searchString,
                timeTaken,
                whichOne = "Azure Search result",
                searchIdentifier
            });
            dtStartTime = DateTime.UtcNow;*/
            List<int> moduleIdstoConsider = searchResults.Select(m => m.moduleId).ToList();

            var publishedModuleStates = new List<int>
            {
                (int) ModuleStates.PUBLISHED,
                (int) ModuleStates.REPUBLISHED,
            };
            /*timeTaken = (DateTime.UtcNow - dtStartTime).TotalSeconds;
            LogHelper.logInfo("Azure Search", new
            {
                searchString,
                timeTaken,
                whichOne = "Module Ids to consider",
                searchIdentifier
            });
            dtStartTime = DateTime.UtcNow;*/
            List<ModuleSearchingResult> results = new List<ModuleSearchingResult>();

            SqlMapper.AddTypeHandler<DiscoverabilitySettings>(new CustomTypeHandler<DiscoverabilitySettings>());
            results = Db.Database.Connection.Query<ModuleSearchingResult>("EXEC GetAllModulesByIds @userId,@moduleIds,@isLearner", new
            {
                userId = userId,
                moduleIds = JsonConvert.SerializeObject(moduleIdstoConsider),
                isLearner = isForLearner,
            }).ToList();

            /*timeTaken = (DateTime.UtcNow - dtStartTime).TotalSeconds;
            LogHelper.logInfo("Azure Search", new
            {
                searchString,
                timeTaken,
                whichOne = "Module Details",
                searchIdentifier
            });*/
            var currUser = DBEntityHelper.getLoggedInUser(userId, Db);
            // Make sure the Search method also changed when the above select is changed
            List<string> filteredSearchStringList = searchString?.Where(searchItem => searchItem != null).ToList();
            if (filteredSearchStringList != null && filteredSearchStringList.Any())
            {
                await DBEntityHelper.publishSearchLogEvent(filteredSearchStringList, results.Count, currUser);
            }
            //dtStartTime = DateTime.UtcNow;

            var curatedResults = DBEntityHelper.curateSearchResults(Db, currUser, results, isForLearner && filterBasedOnDiscoverability, !isForLearner, includeClassRoomBatchDetails);
            /*timeTaken = (DateTime.UtcNow - dtStartTime).TotalSeconds;
            LogHelper.logInfo("Azure Search", new
            {
                searchString,
                timeTaken,
                whichOne = "Curating Results",
                searchIdentifier
            });*/
            //set highlights field
            curatedResults.ForEach(r =>
            {
                var module = searchResults.FirstOrDefault(s => s.moduleId == r.moduleId);
                if (module != null)
                {
                    r.highlights = module.highlights;
                }
                r.moduleDueDate = AppHelpers.getDateInUTCFormatForClient(r.moduleDueDate);
            });
            return curatedResults;
        }

    }
}