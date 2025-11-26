using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Helpers;

namespace WebApiService.DTOs.Corporate
{
    public class PublicVibeContentRequest
    {
    }

    
    public class PublicVibeContentResponse
    {
        public List<PublicVibeFeed> feeds { get; set; } = new List<PublicVibeFeed>();
    }

    public class PublicVibeFeed
    {
        public  PublicVibeFeed(PVFeedType feedType,string accessToken,string userName)
        {
           // var myTi = new CultureInfo("en-US", false).TextInfo;
           // feedCategoryName = myTi.ToTitleCase(feedType.ToString());
            feedCategoryName = PublicvibeHelper.getFeedCategoryName(feedType);
            articles = PublicvibeHelper.getFeed(feedType, accessToken, userName);
            feedCategoryId = (int) feedType;
            moreUrl = PublicvibeHelper.getMoreUrl(feedType);
        }
        public string feedCategoryName { get; set; }
        public int feedCategoryId { get; set; }
        public string moreUrl { get; set; }
        public List<PublicVibeArticle> articles { get; set; } = new List<PublicVibeArticle>();
    }

    public class PublicVibeArticle
    {
        public string title { get; set; }
        public string source { get; set; }
        public string postUrl { get; set; }
        public string postId { get; set; }
        public DateTime timestamp { get; set; }
        public string thumbnailUrl { get; set; }
        public string description { get; set; }
    }

    public class PublicVibeNewArticlesRequest
    {
        public DateTime sinceTimestamp { get; set; }
    }
}