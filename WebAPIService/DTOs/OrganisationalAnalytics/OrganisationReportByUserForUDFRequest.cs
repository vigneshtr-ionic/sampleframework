using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportByUserForUDFRequest : OrganisationReportBaseRequest
    {
        public int fieldId { get; set; }
        public int fieldValue { get; set; }
    }
}