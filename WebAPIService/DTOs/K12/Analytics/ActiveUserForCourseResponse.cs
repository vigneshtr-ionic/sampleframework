using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class ActiveUserForCourseResponse
    {
        public DateTime date { get; set; }
        public int activeUserCount { get; set; }
    }
}