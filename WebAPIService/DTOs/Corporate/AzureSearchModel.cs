using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using Microsoft.Azure.Search;
using Microsoft.Azure.Search.Models;
using Newtonsoft.Json;
using WebApiService.AppClasses.Enums;

namespace WebApiService.DTOs.Corporate
{

    [SerializePropertyNamesAsCamelCase]
    public class AzureSearchModel
    {
        [System.ComponentModel.DataAnnotations.Key]
        [IsFilterable]
        [JsonProperty("@search.score")]
        public float searchscore { get; set; }
        [System.ComponentModel.DataAnnotations.Key]
        [IsFilterable]
        public int Module_Id { get; set; }
        [System.ComponentModel.DataAnnotations.Key]
        [IsFilterable]
        public string Module_Name { get; set; }
        [System.ComponentModel.DataAnnotations.Key]
        [IsFilterable]
        public string Module_Description { get; set; }
        [IsFilterable]
        public int SKILL_ID { get; set; }
        [System.ComponentModel.DataAnnotations.Key]
        [IsFilterable]
        public int SEARCH_PRIORITY { get; set; }
        [IsRetrievable(true)]
        [IsSearchable]
        [JsonProperty("SEARCH_KEYWORDS")]
        public string Search_Keywords { get; set; } = string.Empty;
    }

    public class AzureSearchResult
    {
        public int skillId { get; set; }
        public int moduleId { get; set; }
        public float searchscore { get; set; }
        public int searchPriority { get; set; }
        public string moduleName { get; set; }
        public string searchKeywords { get; set; }
        public Dictionary<string, string> highlights { get; set; }
    }

    public class AzureSearchResultDetail
    {
        public List<AzureSearchResult> results { get; set; }
        public FacetResults facets { get; set; }
        public int totalRecordsCount { get; set; }
    }


    public class AzureSearchSettings
    {
        public string searchServiceName { get; set; }
        public string indexName { get; set; }
        public string searchServiceQueryApiKey { get; set; }
        public string scoringProfile { get; set; } = "boostName";
        public bool restrictRecommendationsByLanguage { get; set; } = false;
        public string defaultSortType { get; set; } = SearchSortTypes.RELEVANCE;
    }

    public class ColumnSearchTerm
    {
        public List<string> columns { get; set; }
        public string searchTerm { get; set; }
    }

}