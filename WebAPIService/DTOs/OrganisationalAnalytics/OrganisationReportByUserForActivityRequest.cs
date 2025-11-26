using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportByUserForActivityRequest : OrganisationReportBaseRequest
    {
        public int activityId { get; set; }
    }
}