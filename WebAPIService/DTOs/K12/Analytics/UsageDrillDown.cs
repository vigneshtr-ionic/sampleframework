using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class UsageDrillDown
    {
        public int id { get; set; }
        public string name { get; set; }
        public int userCount { get; set; }
        public int activeUserCount { get; set; }
    }
}