using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class ContentEngagementActivityTypeRequest : ContentEngagementRequest
    {
        public int activityType { get; set; }
    }
}