using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Corporate;

namespace WebApiService.DTOs.Admin.BannerManagement
{
    public class BannerConfiguration
    {
        public int bannerId { get; set; } = 0;
        public string text { get; set; }
        public string imageUrl { get; set; }
        public string mobileImageUrl { get; set; }
        public ActionConfig actionConfig { get; set; } = new ActionConfig();
        public object textStyle { get; set; }
        public string bannerName { get; set; }
        public int bannerOrder { get; set; }

    }
    public class ActionConfig
    {
        public string url { get; set; }
        public int journeyId { get; set; }
        public int moduleId { get; set; }

        public int buzzId { get; set; }

        public int skillId { get; set; }

        public int contentCollectionId { get; set; }

        public string searchString { get; set; }

        // Dont serialize 'url' if its empty
        public bool ShouldSerializeurl()
        {
            return !string.IsNullOrEmpty(this.url);
        }

        // Dont serialize 'moduleId' if its 0
        public bool ShouldSerializemoduleId()
        {
            return moduleId != 0;
        }

        // Dont serialize 'buzzId' if its 0
        public bool ShouldSerializebuzzId()
        {
            return buzzId != 0;
        }

        // Dont serialize 'moduleId' if its 0
        public bool ShouldSerializeskillId()
        {
            return skillId != 0;
        }

        // Don't serialize 'journeyId' if its 0
        public bool ShouldSerializejourneyId()
        {
            return journeyId != 0;
        }

        // Don't serialize 'contentCollectionId' if its 0
        public bool ShouldSerializeContentCollectionId()
        {
            return contentCollectionId != 0;
        }

        // Dont serialize 'searchString' if its empty
        public bool ShouldSerializesearchString()
        {
            return !string.IsNullOrEmpty(this.searchString);
        }
    }

    public class BannerRequestDTO
    {
        public BannerConfiguration bannerData { get; set; }
        public string imageUrlToDelete { get; set; }
        public List<UserDefinedFieldListItem> udfAssociations { get; set; } = new List<UserDefinedFieldListItem>();
    }
    public class BannerOrderUpdateDTO
    {
        public int bannerId { get; set; }
        public int bannerOrder { get; set; }
    }
    public class BannerHeightUpdateDTO
    {
        public int bannerHeight { get; set; }
    }

}