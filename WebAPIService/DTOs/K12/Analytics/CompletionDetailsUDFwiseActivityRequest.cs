using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class CompletionDetailsUDFwiseActivityRequest
    {
        public int courseId { get; set; }
        public int udfId { get; set; }
        public string udfValue { get; set; }
        public int lessonId { get; set; }
    }
}