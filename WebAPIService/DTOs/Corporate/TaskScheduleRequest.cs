using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Corporate
{
    public class TaskScheduleRequest
    {
        //UTC datetime in iso format yyyy-MM-ddTHH:mm:ss.fffffffzzz
        public string scheduleDatetime { get; set; }

        public string region { get; set; }
        public string clientShortName { get; set; }
        public string entityId { get; set; }
        //name of the action to be performed by the task
        public string action { get; set; }
        public object requestData { get; set; }
        public Dictionary<string, string> headers { get; set; }
    }
}