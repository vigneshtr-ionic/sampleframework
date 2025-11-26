using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class ActivityDetailsForModuleAndUserRequest
    {
        public int moduleId { get; set; }
        public int userId { get; set; }
    }
}