using System;
using System.Collections.Generic;
using System.Linq;
using System.Net.Http;
using System.Web;
using System.Web.Http;

namespace WebApiService.Models.TodoFilters
{
    public class TodoFilter
    {
        public TodoFilter(HttpRequestMessage request)
        {
            this.moduleType = request.GetQueryString("moduleType", "");
            this.moduleProvider = request.GetQueryString("moduleProvider", "");
            this.skillIds = request.GetQueryString("skills", "");
            this.programIds = request.GetQueryString("programs", "");
            this.status = request.GetQueryString("status", "");
            this.enrolledPeriods = request.GetQueryString("enrolledDate", "");
            this.duePeriods = request.GetQueryString("dueDate", "");
            this.forSkills = request.GetQueryString("forSkills", "");
            this.excludeSkills = request.GetQueryString("excludeSkills", "");
            this.searchText = request.GetQueryString("searchText", "");
        }
        public string moduleType { get; set; }
        public string moduleProvider { get; set; }
        public string skillIds { get; set; }
        public string programIds { get; set; }
        public string status { get; set; }
        public string enrolledPeriods { get; set; }
        public string duePeriods { get; set; }
        public string forSkills { get; set; }
        public string excludeSkills { get; set; }
        public string searchText { get; set; }
    }

    public class ApplicableFilter
    {
        public string FilterSection { get; set; }
        public string FilterName { get; set; }
        public int FilterValueId { get; set; }
        public string FilterValueString { get; set; }
        public int FilterCount { get; set; }
    }
}