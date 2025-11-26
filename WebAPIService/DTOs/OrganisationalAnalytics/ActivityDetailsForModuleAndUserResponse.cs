using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class ActivityDetailsForModuleAndUserResponse
    {
        public int ActivityId { get; set; }
        public string ActivityName { get; set; }
        public int ActivityTypeId { get; set; }
        public string Status { get; set; }
    }
}