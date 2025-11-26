using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class FeedbackForCourseUDFWiseRequest
    {
        public int courseId { get; set; }
        public int fieldId { get; set; }
        public string fieldValue { get; set; }
    }
}