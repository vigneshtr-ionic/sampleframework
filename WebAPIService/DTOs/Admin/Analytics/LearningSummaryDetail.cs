using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Admin.Analytics
{
    public class LearningSummaryDetail
    {
        public int identifier { get; set; }

        public string fieldName { get; set; }

        public int learnersCount { get; set; }

        public int modulesCount { get; set; }

        public decimal completionPercentage { get; set; }
    }
}