using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.Admin.Analytics
{
    public class UserCountsMetric
    {
        public int totalUsersCount { get; set; }

        public int activeUsersCount { get; set; }

        public string roleName { get; set; }

        public int contextId { get; set; }
    }


}