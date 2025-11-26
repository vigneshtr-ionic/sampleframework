using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Common
{
    public class ScheduleJobDTO
    {
        public string JobId { get; set; }
        public string JobName { get; set; }
        public string JobDescription { get; set; }
        public string Cron { get; set; }
        public string ApiUrl { get; set; }
        public string ApiAction { get; set; }
        public string Parameters { get; set; }
        public string Headers { get; set; }
        public bool IsActive { get; set; }
        public DateTime RemoveOn { get; set; }
        public string DbPointer { get; set; }
    }
    public class JobValues
    {
        public string Value { get; set; }
    }
}