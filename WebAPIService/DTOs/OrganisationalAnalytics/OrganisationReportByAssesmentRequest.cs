using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportByAssesmentRequest : OrganisationReportBaseRequest
    {
        public string result { get; set; }
    }
}