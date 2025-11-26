using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.Models.TodoFilters;

namespace WebApiService.DTOs.Buzz
{
    [Serializable]
    public class BuzzPost
    {
        public int buzzPostId { get; set; }
        public int status { get; set; }
        public int createdBy { get; set; }
        public string authorName { get; set; }
        public string authorProfileImage { get; set; }
        public string buzzPostContent { get; set; }

        public int buzzPostShareType { get; set; }
        public List<int> specificUsers { get; set; }
        public int buzzPostContextType { get; set; }
        public int buzzPostContextId { get; set; }
        public string contextName { get; set; }
        public string moduleName { get; set; }
        public string contextImage { get; set; }
        public int? batchId { get; set; }
        public string batchName { get; set; }
        public int viewCount { get; set; }
        public int totalReplyCount { get; set; }
        public int audioReplyCount { get; set; }
        public int videoReplyCount { get; set; }
        public int textReplyCount { get; set; }

        public DateTime createdOn { get; set; }
        public DateTime updatedOn { get; set; }
        public bool isUnRead { get; set; }
        public string businessRoleName { get; set; } // Can be removed
        public int buzzPostType { get; set; } = 1;
        public string buzzPostMetaData { get; set; } = "";

        public string commentedText { get; set; } = "";

        public List<int> audiences { get; set; }
        public List<BuzzPostAttachement> attachments { get; set; }
        public string attachmentsJson { get; set; }
        public bool copyInMail { get; set; }
        public List<BuzzPostView> recentViewers { get; set; }
        public List<User_Meta_Data> userMetaList { get; set; }
        public Dictionary<int, string> authorMetaData { get; set; }
        public string commentedName { get; set; }
        public int? commentedType { get; set; }
        public DateTime? commentedOn { get; set; }
        public List<ConvertedPageInfo> convertedPageInfos { get; set; } = new List<ConvertedPageInfo>();

        public BuzzPost()
        {
            recentViewers = new List<BuzzPostView>();
            audiences = new List<int>();
            attachments = new List<BuzzPostAttachement>();
            authorMetaData = new Dictionary<int, string>();
            userMetaList = new List<User_Meta_Data>();
        }

    }

    public class BuzzPostApplicableFilter
    {
        
        [JsonIgnore]
        public string SkillsJson { get; set; }
        [JsonIgnore]
        public string TeamsJson { get; set; }
        [JsonIgnore]
        public string DateFiltersJson { get; set; }
        [JsonIgnore]
        public string RelevanceFiltersJson { get; set; }
        [JsonIgnore]
        public string ModuleJson { get; set; }
        public List<Dictionary<string, object>> Modules { get; set; }
        public List<Dictionary<string, object>> Skills { get; set; }
        public List<Dictionary<string, object>> Teams { get; set; }
        public List<ApplicableFilter> DateFilters { get; set; }
        public List<ApplicableFilter> RelevanceFilters { get; set; }
    }

    public class BuzzPostMeta
    {
        public int sourceBuzzPostId { get; set; }
        public int sharedBuzzId { get; set; }
    }

    public class IDAPMeta
    {
        public int journeyId { get; set; } // For IDAP purpose
    }

    public class BuzzPostViewInfo
    {
        public int buzzPostViewId { get; set; }
        public bool isViewedPreviously { get; set; } // To denote whether user has seen the buzzpost before this View record is generated
    }


    public class BuzzPostDetailResponse : BuzzPostViewInfo
    {
        public List<BuzzPostComment> buzzPostComments { get; set; }
        public List<Dictionary<string, string>> audiencesDetail { get; set; }
        public BuzzPostDetailResponse()
        {
            buzzPostComments = new List<BuzzPostComment>();
            audiencesDetail = new List<Dictionary<string, string>>();
        }
    }

    public class BuzzPostType
    {
        public int buzzPostTypeId { get; set; }
        public string typeName { get; set; }
        public string typeMeta { get; set; }
    }


    public class BuzzPostsFetchRequest
    {
        public int programId { get; set; }
        public int userContext { get; set; }
        public int skipCount { get; set; }
        public int takeCount { get; set; }
        public int contextId { get; set; }
        public int latestBuzzId { get; set; }
        public int buzzType { get; set; }

        public int shareType { get; set; }
        public List<int> contextIds { get; set; } = new List<int>();
        public List<int> relevanceFilters { get; set; } = new List<int>();
        public int sortType { get; set; } = 0;
        public int dateFilterType { get; set; } = 0;
        public string searchText { get; set; } = "";

        public bool isDraftIncluded = true;
        public bool isModuleLevel { get; set; } = false;
        public DateTime? FromTimePeriod { get; set; }
        public DateTime? ToTimePeriod { get; set; }
    }


    public class DeleteBuzzListDTO
    {
        public List<int> buzzPostIds { get; set; }
        public string dbPointer { get; set; }
    }

    public class BuzzCommonEntities
    {
        [JsonIgnore]
        public string ProgramsJson { get; set; }
        [JsonIgnore]
        public string SkillsJson { get; set; }
        [JsonIgnore]
        public string TeamsJson { get; set; }
        public List<Dictionary<string, object>> Programs { get; set; }
        public List<Dictionary<string, object>> Skills { get; set; }
        public List<Dictionary<string, object>> Teams { get; set; }
    }

	public class BuzzShareTypeCounts
	{
		public int buzzPostShareType { get; set; }
		public int count { get; set; }
	}

    public enum BuzzErrorTypes
    {
        NOT_AVAILABLE = 1,
        NOT_ACCESSIBLE = 2
    }
    public class BuzzPostDetails : BuzzPost
    {
        [JsonIgnore]
        public string audiencesJson { get; set; }
        [JsonIgnore]
        public string userMetaListJson { get; set; }
    }

    public class BuzzPostToModuleAudience
    {
        public int userId { get; set; }
        public string moduleName { get; set; }
        public string moduleImageUrl { get; set; }
    }
}