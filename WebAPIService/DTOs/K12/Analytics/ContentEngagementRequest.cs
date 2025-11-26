using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class ContentEngagementRequest
    {
        public string filterBy { get; set; }
        public int id { get; set; }
    }
}