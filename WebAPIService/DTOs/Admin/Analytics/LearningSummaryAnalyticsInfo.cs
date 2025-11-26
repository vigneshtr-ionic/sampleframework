using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.Admin.Analytics
{
    public class LearningSummaryAnalyticsInfo
    {
        public LearningSummaryAnalyticsInfo()
        {
            items = new List<LearningSummaryDetail>();
        }

        public List<LearningSummaryDetail> items { get; set; }

        public int selectedBreakdownFieldId { get; set; }
        public List<OrganizationMetaField> userDefinedFields { get; set; } = new List<OrganizationMetaField>();
    }

}