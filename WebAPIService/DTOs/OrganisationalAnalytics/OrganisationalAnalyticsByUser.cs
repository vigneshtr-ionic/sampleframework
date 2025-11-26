using System;
using System.Collections.Generic;
using System.Dynamic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.OrganisationalAnalytics
{
    public class OrganisationalAnalyticsByUser : DynamicObject
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public int skillCount { get; set; }
        public int moduleCount { get; set; }
        public int participationCount { get; set; }
        public int completionCount { get; set; }
        public int assesmentCount { get; set; }
    }
}