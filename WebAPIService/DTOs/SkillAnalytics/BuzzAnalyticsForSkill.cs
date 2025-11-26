using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs
{
    public class BuzzAnalyticsForSkill
    {

        public BuzzAnalyticsForSkill()
        {
            topBuzzByViews = new List<BuzzD>();
            topBuzzByEngagement = new List<BuzzD2>();
        }

        public int totalBuzz { get; set; }

        public int buzzWithAttachement { get; set; }

        public int averageViews { get; set; }

        public int averageTextResponses { get; set; }

        public int averageAudioResponses { get; set; }

        public int averageVideoResponses { get; set; }

        public List<BuzzD> topBuzzByViews { get; set; }

        public List<BuzzD2> topBuzzByEngagement { get; set; }
    }

    public class BuzzD
    {
        public int buzzId { get; set; }

        public string textContent { get; set; }

        public int viewsCount { get; set; }


    }

    public class BuzzD2
    {
        public int buzzId { get; set; }

        public string textContent { get; set; }

        public int totalResponse { get; set; }

        public int textResponse { get; set; }

        public int audioResponse { get; set; }

        public int videoResponse { get; set; }

    }
}