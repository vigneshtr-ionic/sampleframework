using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportCompletionDetailsForModuleRequest : OrganisationReportBaseRequest
    {
        public int moduleId { get; set; }
        public int skillId { get; set; }
        public int timezoneOffsetInMins { get; set; }
    }
}