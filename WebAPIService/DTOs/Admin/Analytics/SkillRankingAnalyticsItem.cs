using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Admin.Analytics
{
    public class SkillRankingAnalyticsItem : SkillInfo
    {
        public int countValue { get; set; }
		public DateTime moduleCreationDate { get; set; }
    }
}