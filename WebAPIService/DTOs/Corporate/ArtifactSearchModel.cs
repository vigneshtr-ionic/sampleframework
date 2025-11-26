using DisprzCommonLibrary.Models.Modules;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.ComponentModel.DataAnnotations;
using WebApiService.AppClasses;
using WebApiService.AppClasses.Enums;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.SSO;

namespace WebApiService.DTOs.Corporate
{
    public class ArtifactSearchRequest : SafeHttpStringParameterWrapper
    {
        public List<FilterFacet> filters { get; set; }
        public string scrollId { get; set; }
        public string clientShortName { get; set; }
        public int pageSize { get; set; }
        public int skipCount { get; set; }
        public List<AdditionalFilter> additionalFilters { get; set; }
        public List<int> disprzSkillIdsForBoosting { get; set; } = new List<int>();
        public int skillFramework { get; set; } = 1;
        public int skillId { get; set; } = -1;
        public bool capResultsOnEmptySearch { get; set; } = false;
        public string sortBy { get; set; } = SearchSortTypes.RELEVANCE;
        public bool filterEnrolledArtifacts { get; set; } = false;
        public bool isTrainerSearch { get; set; } = false;
    }

    public class disprzSkillIdMapping
    {
        public string disprzSkillId { get; set; }
        public string skillId { get; set; }
    };

    public class ArtifactSearchResult
    {
        public List<Artifact> results { get; set; } = new List<Artifact>();
        public int count { get; set; }
        public int searchDuration { get; set; }
        public List<FilterFacet> filterFacets { get; set; } = new List<FilterFacet>();
        public Dictionary<string, string> sourceImages { get; set; }
    }

    public class Artifact
    {
        public string id { get; set; }
        public string title { get; set; }
        public string description { get; set; }

        [JsonProperty("image_url")]
        public string imageUrl { get; set; }
        public string url { get; set; }
        public string sourceUrl { get; set; }

        [JsonProperty("video_id")]
        public string videoId { get; set; }
        public string content { get; set; }

        [JsonProperty("content_raw")]
        public string contentRaw { get; set; }
        public List<string> skills { get; set; }
        public List<string> tags { get; set; }
        public string source { get; set; }
        public string sourceDisplayName { get; set; }
        public string summary { get; set; }
        public string type { get; set; }

        [JsonProperty("published_date")]
        public DateTime? publishedDate { get; set; }

        public bool isEnrolled { get; set; }
        public long timeSpent { get; set; }
        public object highlight { get; set; }
        public bool? isCompleted { get; set; }

        public decimal rating { get; set; } = -1;
        public string sourceImageUrl { get; set; }
        [JsonProperty("disprz_skill_ids")]
        public List<int> disprzSkillIds { get; set; }
        public int? clientSkillId { get; set; }
        public string shareLink { get; set; }
        public int duration { get; set; }
        public int estimatedDurationInSecs { get; set; }

        [JsonProperty("content_length")]
        public int contentLength { get; set; }

        public string playerUrl { get; set; }
        public string skillName { get; set; }
        public int enrolledUsers { get; set; }
        public int lastPlayedDuration { get; set; } = 0;
    }

    public class ArtifactRatingComments
    {
        public string artifactId { get; set; }
        [Range(1, 5,ErrorMessage = "The received value is not within the range")]
        public int? rating { get; set; }
        public long userId { get; set; }
        public string comments { get; set; }
        public string userName { get; set; }
        public string userDisplayName { get; set; }
        public string profilePic { get; set; }
        public DateTime? reviewedOn { get; set; }
    }

    public class ArtifactRecommendationRequest
    {
        public int userId { get; set; }
        public string clientShortName { get; set; }
        public List<string> skills { get; set; }
        public List<string> ignoredArtifacts { get; set; }
        public int size { get; set; }
        public List<AdditionalFilter> additionalFilters { get; set; }
        public int skillFramework { get; set; } = 1;
    }

    public class TrackArtifacts
    {
        public long analyticsId { get; set; }
        public bool? isComplete { get; set; }
    }

    public class ArtifactTagResult
    {
        public string id { get; set; }
        public string name { get; set; }
    }

    public class EnrolledArtifact : Artifact
    {
        public DateTime? enrolledOn { get; set; }
        public bool? isCompleted { get; set; }
        public DateTime? completedOn { get; set; }
    }
    public class ArtifactEnrolledResult
    {
        public List<EnrolledArtifact> results { get; set; } = new List<EnrolledArtifact>();
        public int count { get; set; }
    }
    public class ArtifactEnrolledCount
    {
        [JsonProperty("artifactId")]
        public string ArtifactId { get; set; }
        [JsonProperty("count")]
        public int Count { get; set; }
    }
}