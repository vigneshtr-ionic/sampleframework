using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    public class SimpleUsageSummary : BuzzPostsConsumptionSummary
    {
        public int skillsCount { get; set; }

        public int skillsCompletedCount { get; set; }


    }

    public class BuzzPostsConsumptionSummary
    {
        public int buzzPostsCount { get; set; }

        public int buzzPostsUnreadCount { get; set; }
    }
}