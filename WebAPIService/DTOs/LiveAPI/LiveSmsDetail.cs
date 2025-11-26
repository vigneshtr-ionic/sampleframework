using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.LiveAPI
{
    public class LiveSmsDetail
    {
        public int userId { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string mobileNumber { get; set; }
        public string moduleName { get; set; }
        public DateTime startDate { get; set; }
        public string sessionUrl { get; set; }
        public LiveSessionEngagementTypes engagementType { get; set; }
        public bool isRemoval { get; set; }
    }
}