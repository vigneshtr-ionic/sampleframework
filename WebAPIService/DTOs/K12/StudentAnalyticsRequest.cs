using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.K12
{
    [Serializable]
    public class StudentAnalyticsRequest
    {
        public int userId { get; set; } 
        public DateTime startDate { get; set; }
        public DateTime endDate { get; set; } 
    }
 
}