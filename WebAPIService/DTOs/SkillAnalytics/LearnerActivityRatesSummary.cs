using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs
{
    public class LearnerActivityRatesSummary
    {

        public int activeLearnersCount { get; set; }

        public int moderatelyActiveLearnersCount { get; set; }

        public int inActiveLearnersCount { get; set; }
    }
}