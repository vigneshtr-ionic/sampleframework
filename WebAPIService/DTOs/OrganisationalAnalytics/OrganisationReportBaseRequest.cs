using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationReportBaseRequest
    {
        public int managerId { get; set; }
        public int managerTypeId { get; set; }
        public int reporteeType { get; set; }
        public int skillId { get; set; }
        public int moduleId { get; set; }
    }
}