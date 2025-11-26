using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class CompletionDetailsUDFwiseLessonRequest
    {
        public int courseId { get; set; }
        public int udfId { get; set; }
        public string udfValue { get; set; }
       
    }
}