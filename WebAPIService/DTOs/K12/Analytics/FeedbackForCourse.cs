using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class FeedbackForCourse
    {
        public int programId { get; set; }
        public string programName { get; set; }
        public int courseId { get; set; }
        public string courseName { get; set; }
        public decimal averageScore { get; set; }
    }
}