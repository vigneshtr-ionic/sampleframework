using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.TGAAnalytics
{
    public class TGAMetricsByUserResponse
    {
        public List<TGAMetricsByUser> metricsByUser;
        public List<OrganizationMetaField> OrganizationMetaFields { get; set; }
    }
}