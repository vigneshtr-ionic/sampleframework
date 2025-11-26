using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportByUDFRequest : OrganisationReportBaseRequest
    {
        public int skillId { get; set; }
        public int moduleId { get; set; }
        public int fieldId { get; set; }
    }
}