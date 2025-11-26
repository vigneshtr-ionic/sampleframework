using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12
{
    [Serializable]
    public class VideoActivityViewConfiguration
    {
        public int durationThresholdPercentage { get; set; }
        public int allowedViewCount { get; set; }
    }
}