using DisprzCommonLibrary.Models.Enums;
using Microsoft.Azure.Search;
using Microsoft.Azure.Search.Models;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using WebApiService.AppClasses.Enums;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.Models.UserSession;

namespace WebApiService.AppClasses.Helpers
{
    public static class AzureSearchHelper
    {

        private static AzureSearchSettings searchConfig;

        private static SearchIndexClient CreateSearchIndexClient()
        {
            string searchServiceName = searchConfig.searchServiceName;
            string queryApiKey = searchConfig.searchServiceQueryApiKey;

            SearchIndexClient indexClient = new SearchIndexClient(searchServiceName, searchConfig.indexName, new SearchCredentials(queryApiKey));
            return indexClient;
        }

        public static AzureSearchSettings getNLPSetting(Skilltron_ClientConnection Db)
        {
            Application_Settings nlpSetting = DBEntityHelper.getApplicationSetting((int)ApplicationSettingTypes.NLP_SEARCH_CONFIGURATION, Db);
            return JsonConvert.DeserializeObject<AzureSearchSettings>(nlpSetting.Setting_Value);
        }

        private static AzureSearchResultDetail getSearchResultWithFacets(
            List<string> searchStrings,
            AzureSearchSettings searchSettings,
            int pageSize,
            int skipCount,
            string searchFilter,
            string orderBy = "search.score() desc",
            bool toIncludeNonPublishedModules = false,
            bool toIncludeProficiecyLevelFilter = false,
            bool capSkillFacetOptions = true)
        {
            searchConfig = searchSettings;
            string searchString = String.Join(",", searchStrings);
            var searchClient = CreateSearchIndexClient();
            searchString = AppHelpers.curateSearchStringForAzureSearch(searchString).Trim();
            var output = new List<SearchResult<AzureSearchModel>>();
            Func<int, int, SearchParameters> getSearchParam = (top, skip) =>
            {
                return new SearchParameters
                {
                    Select = new[] { "MODULE_ID", "MODULE_NAME", "SKILL_ID", "SEARCH_PRIORITY", "SEARCH_KEYWORDS" },
                    OrderBy = new[] { orderBy },
                    ScoringProfile = searchSettings.scoringProfile,
                    IncludeTotalResultCount = true,
                    HighlightFields = new[] {
                        "MODULE_DESCRIPTION",
                        "PROGRAM_NAME",
                        "SKILL_NAME",
                        "PARTNER_NAME",

                    },
                    HighlightPreTag = "<span class='search-highlight'>",
                    HighlightPostTag = "</span>",
                    Facets = new[] {
                        "MODULE_AUTHOR,count:200",
                        "PARTNER_NAME,count:200",
                        "PROVIDER_ID,count:100",
                        
                        //this filter facet will be phased out
                        "MODULE_TAGS,count:200",

                        "PRIMARY_MODULE_TAGS,count:200",
                        "SECONDARY_MODULE_TAGS,count:200",
                        "MODULE_DATES,count:200",
                        "PROGRAM_ID,count:200",
                        capSkillFacetOptions ? "SKILL_ID,count:500" :  "SKILL_ID,count:5000",
                        "UDF_ASSOCIATIONS,count:200",
                        "UDF_FIELDS_WITH_RESTRICTION,count:200",
                        "LANGUAGES,count:200",
                        toIncludeProficiecyLevelFilter ? "TARGET_COMPETENCY_LEVEL,count:200" : "",
                        "ESTIMATED_DURATION,values:4|20",
                        "MODULE_TYPE,count:200",
                        toIncludeNonPublishedModules ? "MODULE_STATE,count:200" : ""
                    },
                    Filter = searchFilter,
                    Top = top == -1 ? null : (int?)top,
                    Skip = skip
                };
            };
            var searchParameter = getSearchParam(pageSize, skipCount);
            var result = searchClient.Documents.Search<AzureSearchModel>(searchString, searchParameter);
            List<AzureSearchResult> ParseResult(IList<SearchResult<AzureSearchModel>> results)
            {
                return results.Select(s =>
                {
                    var highlights = new Dictionary<string, string>();
                    if (s.Highlights != null)
                    {
                        highlights = s.Highlights.ToDictionary(h => h.Key.ToLower(), h => h.Value.First());
                    }
                    return new AzureSearchResult
                    {
                        skillId = s.Document.SKILL_ID,
                        moduleId = s.Document.Module_Id,
                        searchscore = s.Document.searchscore,
                        searchPriority = s.Document.SEARCH_PRIORITY,
                        moduleName = s.Document.Module_Name,
                        searchKeywords = s.Document.Search_Keywords,
                        highlights = highlights
                    };
                }).ToList();
            }
            var searchResult = new AzureSearchResultDetail
            {
                results = ParseResult(result.Results),
                facets = result.Facets,
                totalRecordsCount = (int)result.Count
            };
            if (pageSize == -1 && result.ContinuationToken != null)
            {
                while (result.ContinuationToken != null)
                {
                    result = searchClient.Documents.ContinueSearch<AzureSearchModel>(result.ContinuationToken);
                    searchResult.results.AddRange(ParseResult(result.Results));
                }
            }
            return searchResult;
        }

        public static bool BulkIndex(List<AzureIndexOperationModel> azureIndexOperations, AzureSearchSettings searchSettings)
        {
            try
            {
                if(searchSettings.searchServiceName == null || searchSettings.searchServiceQueryApiKey == null || searchSettings.searchServiceQueryApiKey == null)
                {
                    return false;
                }

                searchConfig = searchSettings;
                var indexClient = CreateSearchIndexClient();
                Func<AzureIndexOperationModel, IndexAction<AzureIndexModel>> getAction = m =>
                {
                    Func<AzureIndexModel, IndexAction<AzureIndexModel>> action;
                    switch (m.OpertaionType)
                    {
                        case Enums.AzureIndexOpertaionTypes.UPLOAD:
                            action = IndexAction.Upload;
                            break;
                        case Enums.AzureIndexOpertaionTypes.DELETE:
                            action = IndexAction.Delete;
                            break;
                        default:
                            action = IndexAction.MergeOrUpload;
                            break;
                    }
                    return action(m.AzureIndexDocument);
                };
                var actions = azureIndexOperations.Select(getAction).ToArray();
                var batch = IndexBatch.New(actions);
                var indexResult = indexClient.Documents.Index(batch);
                return true;
            }
            catch (Exception ex)
            {
                LogHelper.logInfo("Indexer Modification", new
                {
                    exception = ex.ToString(),
                    whichOne = "Error while updating indexer"
                });
                return false;
            }
        }

        public static AzureSearchResultDetail getAzureSearchResultDetail(
            Skilltron_ClientConnection Db,
            int userId,
            int skillId,
            List<string> searchString,
            int pageSize,
            int skipCount,
            List<FilterFacet> filters,
            bool isTrainerSearch,
            AzureSearchSettings searchSettings,
            List<int> moduleIdsToExclude,
            bool excludeSelfAuthored = false,
            string sortType = SearchSortTypes.RELEVANCE,
            bool toExcludeEnrolledModules = false,
            bool toIncludeNonPublishedModules = false,
            bool toIncludeProficiecyLevelFilter = false,
            bool capSkillFacetOptions = true
        )
        {
            var orderBy = "search.score() desc";
            switch (sortType)
            {
                case SearchSortTypes.POPULARITY:
                    orderBy = "SELF_ENROLLMENT_COUNT desc, search.score() desc";
                    break;
                case SearchSortTypes.RECENCY:
                    orderBy = "MODULE_PUBLISH_DATE desc, search.score() desc";
                    break;
                case SearchSortTypes.MODULE_NAME_ASC:
                    orderBy = "MODULE_NAME asc, search.score() desc";
                    break;
                case SearchSortTypes.MODULE_NAME_DESC:
                    orderBy = "MODULE_NAME desc, search.score() desc";
                    break;
                case SearchSortTypes.MODULE_STATE:
                    orderBy = "MODULE_STATE asc, search.score() desc";
                    break;
                case SearchSortTypes.MODULE_TYPE:
                    orderBy = "MODULE_TYPE asc, search.score() desc";
                    break;
                case SearchSortTypes.RECENTLY_UPDATED:
                    orderBy = "UPDATED_ON desc, search.score() desc";
                    break;
                case SearchSortTypes.RELEVANCE:
                default:
                    break;
            }

            var oDataFilters = new List<string>();
            var selectedFilteroDataStr = getAzureoDataFilters(filters, userId);
            var discoverabilityoDataStr = getDiscoverabilityAzureFilter(Db, userId, isTrainerSearch);
            var isContentRetirementEnabled = AppHelpers.IsContentRetirementEnabled(Db);

            if (!String.IsNullOrWhiteSpace(selectedFilteroDataStr))
            {
                oDataFilters.Add(selectedFilteroDataStr);
            }
            if (!String.IsNullOrWhiteSpace(discoverabilityoDataStr))
            {
                oDataFilters.Add(discoverabilityoDataStr);
            }
            if (!isTrainerSearch)
            {
                var contentProviders = DBModuleEntityHelper.getProvidersForUser(Db.Database.Connection.ConnectionString, userId, Db.DbPointer);
                if (contentProviders != null && contentProviders.moocPartnerIds.Any())
                {
                    oDataFilters.Add($"search.in(PROVIDER_ID, '{String.Join("|", contentProviders.moocPartnerIds)}', '|')");
                }
            }
            if (toIncludeNonPublishedModules)
            {
                // do nothing - Allow access to search all module type
            }
            else if (isTrainerSearch)
            {
                oDataFilters.Add("IS_TRAINER_SEARCHABLE eq 1");
            }
            else
            {

                var skillIdsToFilter = new List<int>();
                if (skillId == -1)
                {
                    skillIdsToFilter = (from skillUser in Db.Skill_Users_Mapping
                                        where skillUser.User_Id == userId &&
                                              skillUser.User_Context_Id == (int)UserContexts.LEARNER
                                        select skillUser.Skill_ID).ToList();
                }
                else if (skillId > 0)
                {
                    skillIdsToFilter.Add(skillId);
                }

                if (skillIdsToFilter.Count > 0)
                {
                    var skilloDataStr = $"search.in(SKILL_ID, '{String.Join("|", skillIdsToFilter)}', '|')";
                    oDataFilters.Add(skilloDataStr);
                }

                //remove classroom modules that have all batches completed
                oDataFilters.Add($"( BATCH_END_DATE eq null or BATCH_END_DATE ge {DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")} )");

                if (excludeSelfAuthored)
                {
                    //exclude modules created by me
                    oDataFilters.Add($"MODULE_AUTHOR ne '{userId}'");
                }

                //remove modules with fixed due date which has expired
                oDataFilters.Add($" ( FIXED_DUE_DATE eq null or FIXED_DUE_DATE ge {DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")} ) ");
                if (toIncludeNonPublishedModules)
                {
                    // do nothing - Allow access to search all module type
                }
                else if (toExcludeEnrolledModules)
                {
                    oDataFilters.Add($"( IS_LEARNER_SEARCHABLE eq 1 and ENROLLED_USER_IDS/all(t: not search.in(t, '{userId}'))) ");
                }
                else
                {
                    oDataFilters.Add($"( IS_LEARNER_SEARCHABLE eq 1 or ENROLLED_USER_IDS/any(t: search.in(t, '{userId}'))) ");
                }

                if (isContentRetirementEnabled)
                {
                    oDataFilters.Add($" ( REMOVED_ON eq null or REMOVED_ON ge {DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")} ) ");
                }
            }

            if (moduleIdsToExclude.Count > 0)
            {

                var filterOptionsStr = String.Join("|", moduleIdsToExclude);
                var moduleFilterStr = String.Format("not search.in({0}, '{1}', '|')", "MODULE_ID", filterOptionsStr);
                oDataFilters.Add(moduleFilterStr);
            }

            //look up for any column specific search
            var columnSearchTerms = getTargetedColumnSearch(ref searchString);
            columnSearchTerms.ForEach(c => {
                var columnFilters = String.Join(" or ", c.columns.Aggregate(new List<string>(), (res, col) =>
                {
                    if (col == "PRIMARY_MODULE_TAGS" || col == "SECONDARY_MODULE_TAGS")
                    {
                        res.Add($"{col}/any(t: t eq '{c.searchTerm.Trim()}')");
                    }
                    else if (col == "MODULE_TYPE")
                    {
                        res.Add($"search.in({col}, '{c.searchTerm.Trim()}', '|')");
                    }
                    else if (col == "PROVIDER_ID")
                    {
                        var providerId = DBModuleEntityHelper.GetProviderIdForProviderName(Db.Database.Connection.ConnectionString, c.searchTerm, Db.DbPointer);
                        res.Add($"search.in({col}, '{providerId}', '|')");
                    }
                    else
                    {
                        res.Add($"search.ismatch('{c.searchTerm.Trim()}', '{col}', 'simple', 'all')");
                    }
                    return res;
                }));
                oDataFilters.Add($" ( {columnFilters} ) ");
            });

            return getSearchResultWithFacets(searchString, searchSettings, pageSize, skipCount, String.Join(" and ", oDataFilters), orderBy, toIncludeNonPublishedModules, toIncludeProficiecyLevelFilter, capSkillFacetOptions);
        }

        private static List<ColumnSearchTerm> getTargetedColumnSearch(ref List<string> searchString)
        {
            var searchOperatorColumnMap = new Dictionary<string, List<string>>
            {
                ["tag"] = new List<string> { "PRIMARY_MODULE_TAGS", "SECONDARY_MODULE_TAGS" },
                ["program"] = new List<string> { "PROGRAM_NAME" },
                ["module"] = new List<string> { "MODULE_NAME" },
                ["type"] = new List<string> { "MODULE_TYPE" },
                ["partner"] = new List<string> { "PARTNER_NAME" },
                ["skill"] = new List<string> { "SKILL_NAME" },
                ["moocIdentifier"] = new List<string> { "PROVIDER_ID" }
            };

            var newSearchString = new List<string>();

            //look up for any prefixes with the search operator
            List<ColumnSearchTerm> columnSearchTerms = new List<ColumnSearchTerm>();
            searchString.ForEach(s =>
            {
                searchOperatorColumnMap.Keys.ToList().ForEach(optr =>
                {
                    var matches = Regex.Matches(s, $@"{optr}:(.*?)(?:\w+:|\z)", RegexOptions.IgnoreCase);
                    if (matches.Count > 0)
                    {
                        columnSearchTerms.AddRange(
                            matches.Cast<System.Text.RegularExpressions.Match>()
                                .Select(m => new ColumnSearchTerm
                                {
                                    columns = searchOperatorColumnMap[optr],
                                    searchTerm = m.Groups[1].Value
                                })
                        );
                    }
                });
                if (columnSearchTerms.Count > 0)
                {
                    var searchStringMatch = Regex.Matches(s, @"^(.*?)(?:\w+:|\z)", RegexOptions.IgnoreCase);
                    if (searchStringMatch.Count > 0)
                    {
                        newSearchString.Add(String.Join(" ", searchStringMatch.Cast<System.Text.RegularExpressions.Match>().Select(m => m.Groups[1].Value)));
                    }
                }
                else
                {
                    newSearchString.Add(s);
                }
            });

            searchString = newSearchString;
            return columnSearchTerms;
        }

        private static string getDiscoverabilityAzureFilter(Skilltron_ClientConnection Db, int userId, bool isTrainerSearch)
        {

            var userDefinedFields = (from field in Db.Organisation_Meta_Data_Definitions
                                     where field.Field_Type.ToLower() == "list"
                                     select field).ToList();

            List<OrganizationMetaFieldBase> userOrgFieldValues = new List<OrganizationMetaFieldBase>();

            if (isTrainerSearch)
            {
                var isUserSubAdmin = DBModuleEntityHelper.hasRestrictedAdmin(userId, Db);
                if (isUserSubAdmin)
                {
                    userOrgFieldValues = (from adminContextData in Db.Admin_User_Data_Access_Restrictions
                                          where adminContextData.Admin_User_Id == userId
                                          select new OrganizationMetaFieldBase
                                          {
                                              fieldId = adminContextData.Field_Id,
                                              fieldValue = adminContextData.List_Item_Id.ToString()
                                          }).ToList();
                }
            }
            else
            {
                userOrgFieldValues = (from userMetaData in Db.User_Meta_Data
                                      where userMetaData.User_Id == userId && !String.IsNullOrEmpty(userMetaData.Field_Value) &&
                                            userMetaData.Organisation_Meta_Data_Definitions.Field_Type.ToLower() == "list"
                                      select new OrganizationMetaFieldBase { fieldId = userMetaData.Field_Id, fieldValue = userMetaData.Field_Value }).ToList();
            }

            var userUdfGroup = userDefinedFields.GroupJoin(
                    userOrgFieldValues,
                    udf => udf.Field_ID,
                    uf => uf.fieldId,
                    (udf, uf) => new { udf, uf }
                );

            var udfFilters = userUdfGroup.Aggregate(new List<string>(), (filters, udf) =>
            {
                if (isTrainerSearch && udf.uf.Count() == 0)
                {
                    return filters;
                }

                var r = new StringBuilder();
                r.Append("(");
                r.Append(String.Format("UDF_FIELDS_WITH_RESTRICTION/all(t: not search.in(t, '{0}'))", udf.udf.Field_ID));
                var fieldValue = udf.uf.Aggregate(new StringBuilder(), (v, uf) =>
                {
                    v.Append(" or ");
                    if (udf.uf.Count() > 1) { v.Append("("); }
                    v.Append(String.Format("UDF_ASSOCIATIONS/any(t: search.in(t, '{0}:{1}'))", uf.fieldId, uf.fieldValue));
                    if (udf.uf.Count() > 1) { v.Append(")"); }
                    return v;
                }).ToString();
                if (!String.IsNullOrEmpty(fieldValue))
                {
                    r.Append(fieldValue);
                }
                r.Append(")");
                filters.Add(r.ToString());
                return filters;
            });

            var oDataStr = udfFilters.Count > 0 ?  String.Join(" and ", udfFilters) : "";
            oDataStr = !isTrainerSearch && udfFilters.Count > 0 ? $" ((CHECK_LEARNER_DISCOVERABILITY eq 0) or ({ oDataStr})) " : oDataStr;

            return oDataStr;
        }

        private static string getAzureoDataFilters(List<FilterFacet> filters, int userId)
        {
            if (filters == null) { return String.Empty; }
            var oDataStrings = new List<String>();
            foreach (var filter in filters)
            {
                var oDataStr = "";
                if (filter.options.Count == 0)
                {
                    continue;
                }
                switch (filter.fieldName)
                {
                    case "PARTNER_NAME":
                    case "SKILL_ID":
                    case "PROGRAM_ID":
                    case "TARGET_COMPETENCY_LEVEL":
                    case "MODULE_STATE":
                    case "PROVIDER_ID":
                        oDataStr = getFieldoDataString(filter);
                        break;

                    //this filter will be phased out
                    case "MODULE_TAGS":
                        oDataStr = getModuleTagsoDataString(filter);
                        break;
                    case "PRIMARY_MODULE_TAGS":
                    case "SECONDARY_MODULE_TAGS":
                        oDataStr = getFieldWithNoneoDataString(filter);
                        break;
                    case "MODULE_DATES":
                        oDataStr = getCollectionoDataString(filter);
                        break;
                    case "UDF_ASSOCIATIONS":
                        oDataStr = getUDFoDataString(filter);
                        break;
                    case "MODULE_AUTHOR":
                        oDataStr = getFieldCreatedByMeoDataString(filter, userId);
                        break;
                    case "LANGUAGES":
                        oDataStr = getLanguagesoDataString(filter);
                        break;
                    case "ESTIMATED_DURATION":
                        oDataStr = getDurationoDataString(filter);
                        break;
                    case "MODULE_TYPE":
                        if (filter.options.Count > 0)
                        {
                            filter.options.ForEach(opt =>
                            {
                                opt.value = opt.value.ToLower();
                            });
                        }
                        oDataStr = getFieldoDataString(filter);
                        break;
                    default:
                        break;
                }
                if (!String.IsNullOrWhiteSpace(oDataStr))
                {
                    oDataStrings.Add(oDataStr);
                }
            }
            return String.Join(" and ", oDataStrings);

        }

        private static string getUDFoDataString(FilterFacet filter)
        {
            if (filter.options.Count == 0)
            {
                return String.Empty;
            }
            var oDataStr = String.Empty;
            var udfFieldsToSkip = filter.options
                .Where(o => o.value.Contains("-1"))
                .Select(o => o.value.Split(':').First());
            if (udfFieldsToSkip.Count() > 0)
            {
                oDataStr = String.Join(" or ", udfFieldsToSkip.Select(u => $"UDF_FIELDS_WITH_RESTRICTION/all(t: t ne '{u}')"));
            }
            var udfFieldValues = filter.options
                .Where(o => !o.value.Contains("-1"))
                .Select(o => o.value);
            var udfFieldValueoData = String.Empty;
            if (udfFieldValues.Count() > 0)
            {
                var filterOptionsStr = String.Join("|", udfFieldValues);
                udfFieldValueoData = String.Format("{0}/any(t: search.in(t, '{1}', '|'))", filter.fieldName, filterOptionsStr);
            }

            if (!String.IsNullOrWhiteSpace(oDataStr) && !String.IsNullOrWhiteSpace(udfFieldValueoData))
            {
                oDataStr = $"({oDataStr} or {udfFieldValueoData})";
            }
            else if (!String.IsNullOrWhiteSpace(udfFieldValueoData))
            {
                oDataStr = udfFieldValueoData;
            }
            else if (!String.IsNullOrWhiteSpace(oDataStr))
            {
                oDataStr = $"({oDataStr})";
            }
            return oDataStr;
        }

        private static string getLanguagesoDataString(FilterFacet filter)
        {
            if (filter.options.Count == 0)
            {
                return String.Empty;
            }
            var oDataFilters = new List<String>();
            var noneFilters = filter.options.Where(o => o.value.Contains("-1"));
            if (noneFilters.Count() > 0)
            {
                oDataFilters.AddRange(noneFilters.Select(f =>
                {
                    return $"{filter.fieldName}/all(t: not search.in(t, '{f.value.Split(':')[1]}', '|'))";
                }));
            }
            var tagFilters = filter.options.Where(o => !o.value.Contains("-1"));
            if (tagFilters.Count() > 0)
            {
                var filterOptionsStr = String.Join("|", filter.options.Select(o => o.value));
                oDataFilters.Add($"{filter.fieldName}/any(t: search.in(t, '{filterOptionsStr}', '|'))");
            }
            if (oDataFilters.Count > 1)
            {
                return $"({String.Join(" or ", oDataFilters)})";
            }
            else
            {
                return oDataFilters.FirstOrDefault();
            }
        }

        private static string getFieldoDataString(FilterFacet filter)
        {
            if (filter.options.Count == 0)
            {
                return String.Empty;
            }
            var filterOptionsStr = String.Join("|", filter.options.Select(o => o.value));
            return String.Format("search.in({0}, '{1}', '|')", filter.fieldName, filterOptionsStr);
        }

        private static string getModuleTagsoDataString(FilterFacet filter)
        {
            if (filter.options.Count == 0)
            {
                return String.Empty;
            }
            var oDataFilters = new List<String>();
            var noneFilters = filter.options.Where(o => o.value.Contains("-1"));
            if (noneFilters.Count() > 0)
            {
                oDataFilters.AddRange(noneFilters.Select(f =>
                {
                    return $"{filter.fieldName}/all(t: not search.in(t, '{f.value.Split(':')[1]}', '|'))";
                }));
            }
            var tagFilters = filter.options.Where(o => !o.value.Contains("-1"));
            if (tagFilters.Count() > 0)
            {
                var filterOptionsStr = String.Join("|", filter.options.Select(o => o.value));
                oDataFilters.Add($"{filter.fieldName}/any(t: search.in(t, '{filterOptionsStr}', '|'))");
            }
            if (oDataFilters.Count > 1)
            {
                return $"({String.Join(" or ", oDataFilters)})";
            }
            else
            {
                return oDataFilters.FirstOrDefault();
            }
        }
        
        private static string getDurationoDataString(FilterFacet filter)
        {
            if (filter.options.Count == 0)
            {
                return String.Empty;
            }
            var oDataFilters = new List<string>();
            filter.options.ForEach(opt =>
            {
                switch (opt.value)
                {
                    case "S":
                        oDataFilters.Add($"{filter.fieldName} ge 0 and {filter.fieldName} lt 4");
                        break;
                    case "M":
                        oDataFilters.Add($"{filter.fieldName} ge 4 and {filter.fieldName} lt 20");
                        break;
                    case "L":
                        oDataFilters.Add($"{filter.fieldName} ge 20");
                        break;
                    default:
                        break;
                }
            });
            return oDataFilters.Count > 0 ? $"({string.Join(" or ", oDataFilters)})" : "";
        }


        private static string getFieldWithNoneoDataString(FilterFacet filter)
        {
            if (filter.options.Count == 0)
            {
                return String.Empty;
            }
            var oDataString = string.Empty;
            var noneFilterOption = filter.options.Where(o => String.IsNullOrWhiteSpace(o.value));
            var tagFilterOptions = filter.options.Where(o => !String.IsNullOrWhiteSpace(o.value));
            if(tagFilterOptions.Count() > 0)
            {
                var filterOptionsStr = String.Join("|", tagFilterOptions.Select(o => o.value));
                oDataString = $"{filter.fieldName}/any(t: search.in(t, '{filterOptionsStr}', '|'))";
            }
            if (noneFilterOption.Count() > 0)
            {
                var noneoDataString = $"not {filter.fieldName}/any()";
                oDataString = tagFilterOptions.Count() > 0 ? $"( {oDataString} or  {noneoDataString})" : noneoDataString;
            }
            return oDataString;
        }

        private static string getFieldCreatedByMeoDataString(FilterFacet filter, int userId)
        {
            if (filter.options.Count == 0 || filter.options.Count == 2) // Created by me filters will have only 2 options
            {
                return String.Empty;
            }
            var isCreatedByMeSelected = filter.options.First().value == userId.ToString();
            return String.Format("MODULE_AUTHOR {0} '{1}'", isCreatedByMeSelected ? "eq" : "ne", userId);
        }

        private static string getCollectionoDataString(FilterFacet filter)
        {
            if (filter.options.Count == 0)
            {
                return String.Empty;
            }
            var filterOptionsStr = String.Join("|", filter.options.Select(o => o.value));
            return String.Format("{0}/any(t: search.in(t, '{1}', '|'))", filter.fieldName, filterOptionsStr);
        }
        
        public static List<FilterFacet> getFilterFacets(
            Skilltron_ClientConnection Db, 
            int userId, 
            string currlanguage,
            List<FilterFacet> appliedFilters, 
            FacetResults azureFacetResults, 
            int totalRecordsCount, 
            bool isTrainerSearch )
        {
            var filterFields = azureFacetResults.Keys;
            var filterFacets = new List<FilterFacet>();
            foreach (var filterField in filterFields)
            {
                var azureFacet = azureFacetResults[filterField];
                if (azureFacet.Count == 0) { continue; }
                switch (filterField)
                {
                    case "PARTNER_NAME":
                        var partnerFacet = getPartnerFilterFacets(azureFacet, filterField);
                        if (partnerFacet != null)
                        {
                            filterFacets.Add(partnerFacet);
                        }
                        break;
                    case "TARGET_COMPETENCY_LEVEL":
                        var competencyFacet = getCompetencyFilterFacets(Db, azureFacet, filterField);
                        if (competencyFacet != null)
                        {
                            filterFacets.Add(competencyFacet);
                        }
                        break;
                    case "MODULE_STATE":
                        var moduleStateFacet = getModuleStateFacets(azureFacet, filterField);
                        if (moduleStateFacet != null)
                        {
                            filterFacets.Add(moduleStateFacet);
                        }
                        break;

                    //this filter facet will be phased out
                    case "MODULE_TAGS":
                        var tagFacets = getModuleTagFilterFacets(Db, azureFacet, filterField, totalRecordsCount);
                        if (tagFacets != null && tagFacets.Count > 0)
                        {
                            filterFacets.AddRange(tagFacets);
                        }
                        break;
                    case "PRIMARY_MODULE_TAGS":
                    case "SECONDARY_MODULE_TAGS":
                        var primarySecondaryTagFacets = getPrimarySecondaryTagFilterFacet(Db, azureFacet, filterField, totalRecordsCount, appliedFilters);
                        if (primarySecondaryTagFacets != null)
                        {
                            filterFacets.Add(primarySecondaryTagFacets);
                        }
                        break;
                    case "UDF_ASSOCIATIONS":
                        var udfFacets = getUDFFilterFacets(Db, azureFacet, filterField, azureFacetResults["UDF_FIELDS_WITH_RESTRICTION"], totalRecordsCount);
                        if (udfFacets != null && udfFacets.Count > 0)
                        {
                            filterFacets.AddRange(udfFacets);
                        }
                        break;
                    case "SKILL_ID":
                        var skillFacets = getSkillFacets(Db, userId, azureFacet, filterField);
                        if (skillFacets != null && skillFacets.Count > 0)
                        {
                            filterFacets.AddRange(skillFacets);
                        }
                        break;
                    case "PROGRAM_ID":
                        var programFacets = getProgramFacets(Db, azureFacet, filterField);
                        if (programFacets != null && programFacets.Count > 0)
                        {
                            filterFacets.AddRange(programFacets);
                        }
                        break;
                    case "MODULE_DATES":
                        var moduleDateFacet = getModuleDateFacets(azureFacet, filterField);
                        if (moduleDateFacet != null && moduleDateFacet.options.Count > 0)
                        {
                            filterFacets.Add(moduleDateFacet);
                        }
                        break;
                    case "MODULE_AUTHOR":
                        var relevanceFilterFacet = getRelevanceFilterFacets(Db,azureFacet, filterField, totalRecordsCount, isTrainerSearch, userId, currlanguage);
                        if (relevanceFilterFacet != null)
                        {
                            filterFacets.Add(relevanceFilterFacet);
                        }
                        break;
                    case "LANGUAGES":
                        var langFacets = getLanguageFilterFacets(Db, azureFacet, filterField, totalRecordsCount);
                        if (langFacets != null && langFacets.Count > 0)
                        {
                            filterFacets.AddRange(langFacets);
                        }
                        break;
                    case "ESTIMATED_DURATION":
                        var durFacets = getDurationFilterFacets(azureFacet, filterField);
                        if (durFacets != null && durFacets.options.Count > 0)
                        {
                            filterFacets.Add(durFacets);
                        }
                        break;
                    case "MODULE_TYPE":
                        var moduleTypeFacets = getModuleTypeFacets(azureFacet, filterField);
                        if (moduleTypeFacets != null && moduleTypeFacets.options.Count > 0)
                        {
                            filterFacets.Add(moduleTypeFacets);
                        }
                        break;
                    default:
                        break;
                }

            }
            return filterFacets;
        }

        private static FilterFacet getModuleDateFacets(IList<FacetResult> azureFacet, string filterField)
        {
            if (azureFacet.Count == 0) return null;

            return new FilterFacet
            {
                fieldName = filterField,
                titleKey = "moduleDatesHeading",
                options = azureFacet.Select(a => new FacetOption
                {
                    count = (int)a.Count,
                    value = a.Value.ToString(),
                    label = String.Format("{0} {1}",
                        DateTimeFormatInfo.CurrentInfo.GetAbbreviatedMonthName(int.Parse(a.Value.ToString()) % 100),
                        int.Parse(a.Value.ToString()) / 100)
                }).ToList()
            };
        }

        private static FilterFacet getModuleTypeFacets(IList<FacetResult> azureFacet, string filterField)
        {
            if (azureFacet.Count == 0) return null;

            return new FilterFacet
            {
                fieldName = filterField,
                titleKey = "moduleTypesHeading",
                options = azureFacet.Select(a => new FacetOption
                {
                    count = (int)a.Count,
                    value = a.Value.ToString(),
                    label = a.Value.ToString()
                }).ToList()
            };
        }

        private static FilterFacet getModuleStateFacets(IList<FacetResult> azureFacet, string filterField)
        {
            if (azureFacet.Count == 0) return null;

            return new FilterFacet
            {
                fieldName = filterField,
                titleKey = "moduleStatesHeading",
                options = azureFacet.Select(a => new FacetOption
                {
                    count = (int)a.Count,
                    value = a.Value.ToString(),
                    label = a.Value.ToString()
                }).ToList()
            };
        }

        private static FilterFacet getDurationFilterFacets(IList<FacetResult> azureFacet, string filterField)
        {
            if (azureFacet.Count == 0) return null;

            var facet = new FilterFacet
            {
                fieldName = filterField,
                titleKey = "moduleDurationHeading",
                options = azureFacet.Where(a => (int)a.Count > 0).Select(a => new FacetOption
                {
                    count = (int)a.Count,
                    value = a.From == null || int.Parse(a.From.ToString()) == 0 ? "S" : (
                        a.To != null ? "M" : "L"
                    ),
                    label = a.From == null || int.Parse(a.From.ToString()) == 0 ? $"Short 0-4mins" : (
                        a.To != null ? $"Medium 4-20mins" : $"Long 20+ mins"
                    )
                }).ToList()
            };
            if(facet.options.Count == 0)
            {
                return null;
            }
            return facet;
        }

        private static List<FilterFacet> getSkillFacets(Skilltron_ClientConnection Db, int userId, IList<FacetResult> azureFacet, string filterField)
        {
            if (azureFacet.Count == 0) return null;
            var filterFacets = new List<FilterFacet>();
            var skillIds = azureFacet.Select(a => int.Parse(a.Value.ToString()));
            var competencySkillGroup = (from skill in Db.Skills
                                        where skillIds.Contains(skill.Skill_ID)
                                        select new
                                        {
                                            CompetencyLevey = skill.Skill_Users_Mapping.Any(m => m.User_Id == userId) ?
                                                 skill.Skill_Users_Mapping.FirstOrDefault(m => m.User_Id == userId).Current_Competency_Level : 0,
                                            Skill = skill
                                        })
                                       .GroupBy(s => s.CompetencyLevey)
                                       .Select(s => new
                                       {
                                           CompetencyLevel = s.Key,
                                           Skills = s.Select(k => k.Skill).ToList()
                                       }).ToList();

            var competencyLevelIds = competencySkillGroup.Select(c => c.CompetencyLevel);
            var competencyLevels = (from competencyLevel in Db.Competency_Levels
                                    where competencyLevelIds.Contains(competencyLevel.Competency_Level) && competencyLevel.Associated_Skill_Id == 0
                                    select competencyLevel);

            foreach (var competencySkill in competencySkillGroup)
            {
                var titleKey = "";
                var competencyLevel = competencyLevels.FirstOrDefault(c => c.Competency_Level == competencySkill.CompetencyLevel);
                var competencyLevelId = competencySkill.CompetencyLevel;
                if (competencySkill.CompetencyLevel != 0 && competencyLevel != null)
                {
                    titleKey = competencyLevel.Competency_Level_Name;
                }
                if (competencySkill.Skills.Count > 0)
                {
                    filterFacets.Add(new FilterFacet
                    {
                        fieldName = filterField,
                        titleKey = titleKey,
                        options = competencySkill
                            .Skills
                            .Select(s => new FacetOption
                            {
                                label = s.Skill_Name,
                                value = s.Skill_ID.ToString(),
                                count = (int)azureFacet
                                    .Where(a => a.Value.ToString() == s.Skill_ID.ToString())
                                    .FirstOrDefault()
                                    .Count
                            }).ToList()
                    });
                }
            }

            return filterFacets;
        }

        private static List<FilterFacet> getProgramFacets(Skilltron_ClientConnection Db, IList<FacetResult> azureFacet, string filterField)
        {
            if (azureFacet.Count == 0) return null;
            var filterFacets = new List<FilterFacet>();
            var programIds = azureFacet.Select(a => int.Parse(a.Value.ToString()));
            var categoryProgramGroup = (from program in Db.Programs
                                        where programIds.Contains(program.Program_Id)
                                        group program by program.Program_Category_Id into g
                                        select new
                                        {
                                            CategoryId = g.Key,
                                            Programs = g.ToList()
                                        }).ToList();

            var categoryIds = categoryProgramGroup.Select(c => c.CategoryId);
            var categories = (from category in Db.Program_Categories
                              where categoryIds.Contains(category.Category_Id)
                              select category);

            foreach (var catProgram in categoryProgramGroup)
            {
                var titleKey = "";
                var category = categories.FirstOrDefault(c => c.Category_Id == catProgram.CategoryId);
                var categoryId = catProgram.CategoryId;
                if (catProgram.CategoryId != 0 && category != null)
                {
                    titleKey = category.Category_Name;
                }
                if (catProgram.Programs.Count > 0)
                {
                    filterFacets.Add(new FilterFacet
                    {
                        fieldName = filterField,
                        titleKey = titleKey,
                        options = catProgram
                        .Programs
                        .Select(p => new FacetOption
                        {
                            label = p.Program_Name,
                            value = p.Program_Id.ToString(),
                            count = (int)azureFacet
                                .Where(a => a.Value.ToString() == p.Program_Id.ToString())
                                .FirstOrDefault()
                                .Count
                        }).ToList()
                    });
                }
            }

            return filterFacets;
        }

        private static List<FilterFacet> getUDFFilterFacets(Skilltron_ClientConnection Db, IList<FacetResult> azureFacet, string filterField, IList<FacetResult> udfFieldAzureFacets, int totalRecordsCount)
        {
            if (azureFacet.Count == 0) return null;
            var filterFacets = new List<FilterFacet>();
            //stores the UDF field as dictionary Key
            //and value as <udf value, count>
            var fieldValueMap = new Dictionary<int, List<KeyValuePair<int, int>>>();
            foreach (var azureFacetOpt in azureFacet)
            {
                var udfmap = azureFacetOpt.Value.ToString().Split(':');
                var udfFieldId = int.Parse(udfmap[0]);
                var udfListItemId = int.Parse(udfmap[1]);
                if (!fieldValueMap.ContainsKey(udfFieldId))
                {
                    fieldValueMap[udfFieldId] = new List<KeyValuePair<int, int>>();
                }
                fieldValueMap[udfFieldId].Add(new KeyValuePair<int, int>(udfListItemId, (int)azureFacetOpt.Count));
            }
            var udfFieldIds = fieldValueMap.Keys;
            var udfFields = (from meta in Db.Organisation_Meta_Data_Definitions
                             where udfFieldIds.Contains(meta.Field_ID)
                             select meta);

            foreach (var field in udfFields)
            {
                var listItemIds = fieldValueMap[field.Field_ID].Select(m => m.Key).ToList();
                var fieldListValues = (from udfListValue in Db.User_Defined_Fields_List_Master
                                       where udfListValue.Field_Id == field.Field_ID && listItemIds.Contains(udfListValue.List_Item_Id)
                                       select udfListValue).ToList();
                var options = new List<FacetOption>();
                var filterFacet = new FilterFacet
                {
                    fieldName = filterField,
                    titleKey = field.Field_Name,
                    options = fieldListValues.Select(listValue => new FacetOption
                    {
                        count = fieldValueMap[field.Field_ID].Find(k => k.Key == listValue.List_Item_Id).Value,
                        label = listValue.List_Item_Value,
                        value = String.Format("{0}:{1}", field.Field_ID, listValue.List_Item_Id)
                    }).ToList()
                };

                //add "All" option
                var udfAzureFacet = udfFieldAzureFacets.Where(f => f.Value.ToString() == field.Field_ID.ToString()).FirstOrDefault();
                if (udfAzureFacet != null)
                {
                    filterFacet.options.Add(new FacetOption
                    {
                        count = totalRecordsCount - (int)udfAzureFacet.Count,
                        label = "All",
                        value = String.Format("{0}:-1", field.Field_ID)
                    });
                }
                filterFacets.Add(filterFacet);
            }

            return filterFacets;
        }

        private static FilterFacet getPrimarySecondaryTagFilterFacet(
            Skilltron_ClientConnection Db, 
            IList<FacetResult> azureFacet, 
            string filterField, 
            int totalRecordsCount,
            List<FilterFacet> appliedFilters )
        {
            if (azureFacet.Count == 0) return null;
            var filterFacet = new FilterFacet
            {
                fieldName = filterField,
                titleKey = filterField == "PRIMARY_MODULE_TAGS" ? "tag1Heading" : "tag2Heading",
                options = azureFacet.Select(f => new FacetOption
                {
                    count = (int)f.Count,
                    label = f.Value.ToString(),
                    value = f.Value.ToString()
                }).ToList()
            };

            var appliedFilterOptions = appliedFilters?.Where(f => f.fieldName == filterField).SelectMany(f => f.options).Select(o => o.value);
            var noneFilterCount = totalRecordsCount - filterFacet.options.Sum(o => o.count);
            if (appliedFilterOptions != null && appliedFilterOptions.Count() > 0)
            {
                noneFilterCount = totalRecordsCount - filterFacet.options.Where(o => appliedFilterOptions.Contains(o.value)).Sum(o => o.count);
            }
            //create none filter
            if(noneFilterCount > 0)
            {
                filterFacet.options.Add(new FacetOption
                {
                    label = "None",
                    count = noneFilterCount,
                    value = $""
                });
            }

            return filterFacet;
        }

        private static List<FilterFacet> getModuleTagFilterFacets(Skilltron_ClientConnection Db, IList<FacetResult> azureFacet, string filterField, int totalRecordsCount)
        {
            if (azureFacet.Count == 0) return null;
            var filterFacets = new List<FilterFacet>();
            var moduleTagIds = azureFacet.Select(a => int.Parse(a.Value.ToString()));
            var moduleTags = (from tag in Db.Module_Tags
                              where moduleTagIds.Contains(tag.Tag_Id)
                              select tag);
            var primaryTagsFacet = new FilterFacet
            {
                fieldName = filterField,
                titleKey = "tag1Heading",
                options = new List<FacetOption>()
            };
            var secondaryTagsFacet = new FilterFacet
            {
                fieldName = filterField,
                titleKey = "tag2Heading",
                options = new List<FacetOption>()
            };

            //primary tag options
            foreach (var mtag in moduleTags)
            {
                var azureFacetOpt = azureFacet.Where(a => int.Parse(a.Value.ToString()) == mtag.Tag_Id).FirstOrDefault();
                if (azureFacetOpt == null) continue;
                var facetOpt = new FacetOption
                {
                    count = (int)azureFacetOpt.Count,
                    label = mtag.Tag_Name,
                    value = mtag.Tag_Id.ToString()
                };
                if (mtag.Is_Primary)
                {
                    primaryTagsFacet.options.Add(facetOpt);
                }
                else
                {
                    secondaryTagsFacet.options.Add(facetOpt);
                }
            }

            if (primaryTagsFacet.options.Count > 0)
            {
                filterFacets.Add(primaryTagsFacet);
            }
            if (secondaryTagsFacet.options.Count > 0)
            {
                filterFacets.Add(secondaryTagsFacet);
            }

            //create none filter
            filterFacets.Where(f => (totalRecordsCount - f.options.Sum(o => o.count)) > 0).ToList()
                .ForEach(f =>
                {
                    f.options.Add(new FacetOption
                    {
                        label = "None",
                        count = totalRecordsCount - f.options.Sum(o => o.count),
                        value = $"-1:{String.Join("|", f.options.Select(o => o.value))}"
                    });
                });

            return filterFacets;

        }

        private static List<FilterFacet> getLanguageFilterFacets(Skilltron_ClientConnection Db, IList<FacetResult> azureFacet, string filterField, int totalRecordsCount)
        {
            if (azureFacet.Count == 0) return null;
            var languageMap = (from lang in Db.Constants_Language
                              select lang).ToDictionary(l => l.Disprz_Language_Code, l => l.Language_Name);
            var filterFacets = new List<FilterFacet>();
            filterFacets.Add(new FilterFacet
            {
                fieldName = filterField,
                label = "Language",
                titleKey = "moduleLanguageHeading",
                options = azureFacet.Select(f => new FacetOption {
                    count = (int)f.Count,
                    label = languageMap.ContainsKey(f.Value.ToString()) ? languageMap[f.Value.ToString()] : f.Value.ToString(),
                    value = f.Value.ToString()
                }).ToList()
            });

            return filterFacets;

        }

        private static FilterFacet getPartnerFilterFacets(IList<FacetResult> azureFacet, string filterField)
        {
            if (azureFacet.Count == 0) return null;
            return new FilterFacet
            {
                fieldName = filterField,
                titleKey = "moduleSegmentHeading",
                options = azureFacet.Select(f => new FacetOption
                {
                    count = (int)f.Count,
                    label = f.Value.ToString(),
                    value = f.Value.ToString()
                }).ToList()
            };
        }

        private static FilterFacet getCompetencyFilterFacets(Skilltron_ClientConnection Db, IList<FacetResult> azureFacet, string filterField)
        {
            if (azureFacet.Count == 0) return null;
            var competencyLevelMap = (from competencyLevel in Db.Competency_Levels
                                      where competencyLevel.Associated_Skill_Id == 0
                                      select competencyLevel).ToDictionary(c => c.Competency_Level, c => c.Competency_Level_Name);
            if (competencyLevelMap.Count == 0) return null;
            return new FilterFacet
            {
                fieldName = filterField,
                label = "Competency Level",
                titleKey = "targetCompetencyHeading",
                options = azureFacet.Select(f => new FacetOption
                {
                    count = (int)f.Count,
                    label = int.Parse(f.Value.ToString()) == 0 ? "None" : competencyLevelMap[int.Parse(f.Value.ToString())],
                    value = f.Value.ToString()
                }).ToList()
            };
        }

        private static FilterFacet getRelevanceFilterFacets(Skilltron_ClientConnection Db, IList<FacetResult> azureFacet, string filterField, int totalRecordsCount, bool isTrainerSearch, int userId, string currLanguage)
        {
            if (azureFacet.Count == 0) return null;

            FilterFacet relevanceFilter = null;

            if (isTrainerSearch)
            {
                currLanguage = currLanguage ?? "en";
                var localizeTextMaster = LocalizeTextHelper.GetLocalizedJsonDataAsync(currLanguage, Db.DbPointer).Result;
                var createdByMeFacet = azureFacet.Where(f => f.Value.ToString() == userId.ToString()).FirstOrDefault();
                var createdByMeCount = 0;
                if (createdByMeFacet != null)
                {
                    createdByMeCount = (int)createdByMeFacet.Count;
                }
                var options = new List<FacetOption>(); if (createdByMeCount > 0)
                {
                    options.Add(new FacetOption
                    {
                        count = createdByMeCount,
                        label = localizeTextMaster.GetLocaleText("exploreView.resultsFilter.relevant.createdByMeLbl"),
                        value = userId.ToString()
                    });
                }
                if ((totalRecordsCount - createdByMeCount) > 0)
                {
                    options.Add(new FacetOption
                    {
                        count = totalRecordsCount - createdByMeCount,
                        label = localizeTextMaster.GetLocaleText("exploreView.resultsFilter.relevant.createdByOthersLbl"),
                        value = "-1"
                    });
                }
                relevanceFilter = new FilterFacet
                {
                    fieldName = "MODULE_AUTHOR",
                    label = "Relevance",
                    titleKey = "filterKey",
                    options = options
                };
            }
            return relevanceFilter;
        }
    }


}
