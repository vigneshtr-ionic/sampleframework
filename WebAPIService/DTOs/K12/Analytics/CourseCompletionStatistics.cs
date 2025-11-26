using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class CourseCompletionStatistics
    {
        public int programId { get; set; }
        public string programName { get; set; }
        public int courseId { get; set; }
        public string courseName { get; set; }
        public int userCount { get; set; }
        public int completedUserCount { get; set; }
        public decimal completionRatio { get; set; }
        public decimal averageCoverage { get; set; }
    }
}