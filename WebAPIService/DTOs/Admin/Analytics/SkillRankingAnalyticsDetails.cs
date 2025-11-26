using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Admin.Analytics
{
    public class SkillRankingAnalyticsDetails
    {
        public SkillRankingAnalyticsDetails()
        {
            byContent = new List<SkillRankingAnalyticsItem>();
            byAudience = new List<SkillRankingAnalyticsItem>();
            byEngagement = new List<SkillRankingAnalyticsItem>();
        }

        public List<SkillRankingAnalyticsItem> byContent { get; set; }

        public List<SkillRankingAnalyticsItem> byAudience { get; set; }

        public List<SkillRankingAnalyticsItem> byEngagement { get; set; }
    }
}