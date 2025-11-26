using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class ActiveUsersForCourseRequest
    {
        public int courseId { get; set; }
        public DateTime startDate { get; set; }
        public DateTime endDate { get; set; }
    }
}