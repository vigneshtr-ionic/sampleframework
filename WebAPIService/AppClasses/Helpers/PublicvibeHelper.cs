using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Net;
using System.Text;
using System.Web;
using Newtonsoft.Json;
using RestSharp;
using WebApiService.DTOs.Corporate;

namespace WebApiService.AppClasses.Helpers
{
    public class PublicvibeHelper
    {
        public static string getAccessToken()
        {
            string accessToken = "";

            using (var webClient = new WebClient
            {
                Headers =
                {
                    ["Content-type"] = "application/json"
                },
                Encoding = Encoding.UTF8
            })
            {
                var data = webClient.UploadString("https://api.publicvibe.com/pvrest-p/restapi/partner/accesstoken",
                    JsonConvert.SerializeObject(new PVAccessTokenRequest()));
                if (!string.IsNullOrEmpty(data))
                {
                    var authResponse = JsonConvert.DeserializeObject<PVAuthResponse>(data);
                    accessToken = authResponse.acessToken;
                }
            }

            return accessToken;
        }

        public static string getMoreUrl(PVFeedType feedType)
        {
            switch (feedType)
            {
                case PVFeedType.LATEST:
                    return "https://mahindra.publicvibe.com/#/latest";
                case PVFeedType.AGRICULTURE:
                    return "https://mahindra.publicvibe.com/#/agriculture";
                case PVFeedType.FARM:
                    return "https://mahindra.publicvibe.com/#/farm";
                case PVFeedType.GEOPOLICATL:
                    return "https://mahindra.publicvibe.com/#/geo";
                case PVFeedType.TECH:
                    return "https://mahindra.publicvibe.com/#/tech";
                case PVFeedType.MAHINDRA:
                    return "https://mahindra.publicvibe.com/#/topic/mahindra";
                case PVFeedType.AUTO:
                    return "https://mahindra.publicvibe.com/#/autos";
                case PVFeedType.TRENDING:
                    return "https://mahindra.publicvibe.com/#/trending";
            }
            return "";
        }

        public static string getFeedCategoryName(PVFeedType feedType)
        {
            switch (feedType)
            {
                case PVFeedType.LATEST:
                    return "LATEST";
                case PVFeedType.AGRICULTURE:
                    return "AGRI/FARM";
                case PVFeedType.FARM:
                    return "FARM";
                case PVFeedType.GEOPOLICATL:
                    return "GEO POLITICAL";
                case PVFeedType.TECH:
                    return "TECH";
                case PVFeedType.MAHINDRA:
                    return "MAHINDRA";
                case PVFeedType.AUTO:
                    return "AUTOS";
                case PVFeedType.TRENDING:
                    return "TRENDING";
            }
            return "";
        }

        public static List<PublicVibeArticle> getFeed(PVFeedType feedType, string accessToken, string userName)
        {
            List<PublicVibeArticle> feed = new List<PublicVibeArticle>();
            string feedData = "";
            try
            {
                string url = getFeedUrl(feedType, userName, accessToken);
                var restclient = new RestClient(url);
                var restRequest = new RestRequest();
                RestResponse response = restclient.Execute(restRequest);
                feedData = response.Content;
            }
            catch (Exception ex)
            {
                Debug.WriteLine(ex.Message);
            }


            if (!string.IsNullOrEmpty(feedData))
            {
                try
                {
                    var feedResponse = JsonConvert.DeserializeObject<PVFeedResponse>(feedData);
                    if (feedResponse == null)
                    {

                        return feed;
                    }
                    {
                        int i = 0;
                        foreach (var bucket in feedResponse.buckets)
                        {
                            foreach (var post in bucket.posts)
                            {
                                i++;
                                feed.Add(new PublicVibeArticle
                                {
                                    source = post.who.name,
                                    thumbnailUrl = post.imageUrl,
                                    timestamp = Convert.ToDateTime(post.publishedDate),
                                    title = post.title,
                                    description = post.simpleDescription,
                                    postUrl = post.link,
                                    postId = post.postId,
                                });
                                if (i >= 5)
                                {
                                    return feed;
                                }
                            }
                        }
                    }
                }
                catch (Exception)
                {
                    return feed;
                }
            }
            return feed;
        }

        public static int getNotificationCount(string userName, DateTime timestamp)
        {
            string accessToken = getAccessToken();
            string url =
                $"https://api.publicvibe.com/pvrest-p/restapi/mfeed/delta?watermark={timestamp:yyyyMMddHHmmss}&apikey={accessToken}&userid={userName}&origin=mahindra";

            try
            {
                var restclient = new RestClient(url);
                var restRequest = new RestRequest();
                RestResponse response = restclient.Execute(restRequest);
                var feedData = response.Content;
                if (!string.IsNullOrEmpty(feedData))
                {
                    var notification = JsonConvert.DeserializeObject<PVNotificationCount>(feedData);
                    return notification.delta;
                }
                return 0;
            }
            catch (Exception)
            {
                return 0;
            }
        }
        private static string getFeedUrl(PVFeedType feedType, string userName, string accessToken)
        {
            string feedurl = "https://api.publicvibe.com/pvrest-p/restapi/mfeed/latest/batch/0";
            switch (feedType)
            {
                case PVFeedType.LATEST:
                    break;
                case PVFeedType.AGRICULTURE:
                    feedurl = "https://api.publicvibe.com/pvrest-p/restapi/mfeed/latest/topic/agri/batch/0";
                    break;
                case PVFeedType.FARM:
                    feedurl = "https://api.publicvibe.com/pvrest-p/restapi/mfeed/latest/topic/farm/batch/0";
                    break;
                case PVFeedType.TECH:
                    feedurl = "https://api.publicvibe.com/pvrest-p/restapi/mfeed/latest/topic/farm/batch/0";
                    break;
                case PVFeedType.MAHINDRA:
                    feedurl = "https://api.publicvibe.com/pvrest-p/restapi/mfeed/latest/topic/mahindra/batch/0";
                    break;
                case PVFeedType.AUTO:
                    feedurl = "https://api.publicvibe.com/pvrest-p/restapi/mfeed/latest/topic/auto/batch/0";
                    break;
                case PVFeedType.GEOPOLICATL:
                    feedurl = "https://api.publicvibe.com/pvrest-p/restapi/mfeed/latest/topic/geopolitical/batch/0";
                    break;
                case PVFeedType.TRENDING:
                    feedurl = "https://api.publicvibe.com/pvrest-p/restapi/mfeed/trending/batch/0";
                    break;
            }
            return $"{feedurl}?apikey={HttpUtility.UrlEncode(accessToken)}&userid={HttpUtility.UrlEncode(userName)}&origin=mahindra";
        }
    }




    public class PVAccessTokenRequest
    {
        public string partnerName { get; set; } = "m&m";
        public string secretKey { get; set; } = "lotj8m588q4odqsj3aiuf25129";
    }
    public class PVAuthResponse
    {
        public string acessToken { get; set; }
        public string message { get; set; }
        public int expires { get; set; }
    }


    public class PVFeedResponse
    {
        public string etag { get; set; }
        public object latestBatchId { get; set; }
        public string nextBatchId { get; set; }
        public Bucket[] buckets { get; set; }
        public object preText { get; set; }
        public object postText { get; set; }
    }

    public class Bucket
    {
        public string bucketNum { get; set; }
        public Post[] posts { get; set; }
        public object intervalText { get; set; }
        public object intervalSeconds { get; set; }
        public int postCount { get; set; }
    }

    public class Post
    {
        public string postId { get; set; }
        public string sourceId { get; set; }
        public int languageId { get; set; }
        public int actualLanguageId { get; set; }
        public int genreId { get; set; }
        public int categoryId { get; set; }
        public string newsTypeId { get; set; }
        public string videoTypeId { get; set; }
        public string bucketNum { get; set; }
        public string title { get; set; }
        public string publishedDate { get; set; }
        public string genreName { get; set; }
        public string link { get; set; }
        public string imageUrl { get; set; }
        public string[] imageUrlSmall { get; set; }
        public string[] imageUrlMedium { get; set; }
        public string[] imageUrlLarge { get; set; }
        public object[] thumbnails { get; set; }
        public bool hot { get; set; }
        public bool hideTime { get; set; }
        public bool play { get; set; }
        public bool save { get; set; }
        public bool live { get; set; }
        public bool directLink { get; set; }
        public object label { get; set; }
        public string keywords { get; set; }
        public object description { get; set; }
        public string simpleDescription { get; set; }
        public object descriptionElements { get; set; }
        public object[] options { get; set; }
        public string masterPostId { get; set; }
        public int views { get; set; }
        public int answers { get; set; }
        public int shares { get; set; }
        public Who who { get; set; }
        public object topAnswer { get; set; }
        public object location { get; set; }
        public object you { get; set; }
        public object[] reactions { get; set; }
        public Rating rating { get; set; }
        public bool disabled { get; set; }
        public bool resolved { get; set; }
        public object resolvedBy { get; set; }
        public object distance { get; set; }
        public object startTs { get; set; }
        public object endTs { get; set; }
        public bool displayVotes { get; set; }
        public bool showDirection { get; set; }
        public string buzzRank { get; set; }
        public object duplicateofPost { get; set; }
    }

    public class Who
    {
        public string id { get; set; }
        public string name { get; set; }
        public string imageUrl { get; set; }
        public bool anonymous { get; set; }
        public object status { get; set; }
        public object role { get; set; }
        public bool verified { get; set; }
        public bool admin { get; set; }
        public string type { get; set; }
        public object phone { get; set; }
    }

    public class Rating
    {
        public object overallRating { get; set; }
        public object count { get; set; }
    }

    public class PVNotificationCount
    {
        public int delta { get; set; }
    }

    public enum PVFeedType
    {
        LATEST = 1,
        AGRICULTURE = 2,
        FARM = 3,
        MAHINDRA = 4,
        TECH = 5,
        GEOPOLICATL = 6,
        AUTO = 7, 
        TRENDING = 8
    }
}