using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.K12
{
    [Serializable]
    public class CourseEntity
    {
        public int courseId { get; set; }

        public int programId { get; set; }
        public string programName { get; set; }
        public string name { get; set; }
        public string courseUrl { get; set; }
        public string imageUrl { get; set; }
    }

    public class CourseDetail : CourseEntity
    {
        public int batchesCount { get; set; }
        public int learnersCount { get; set; }
        public int lessonsCount { get; set; }
        public bool canEnrolUsers { get; set; } = false;
        public DateTime? batchEndDate { set;get; }
        public DateTime? userEndDate { set; get; }
        public string batchName { get; set; }
    }

    public class CourseEnrollEntity : CourseEntity
    {
        public string programName { get; set; }
        public bool isEnrolled { get; set; }
    }

    public class CourseCreationRequest : CourseEntity
    {
        public int programId { get; set; }
        public string courseUserRoleName { get; set; }
        public int userContext { get; set; }

    }

    public class CourseDetailsViewModel
    {
        public CourseEntity course { get; set; }

        public List<BatchInfo> batches { get; set; }

        public List<Dictionary<string, string>> users { get; set; }

        public int lessonsCount { get; set; }

        public object allCourseRoles { get; set; }

        public object allBatchRoles { get; set; }

        public AppLevelRole userCourseRoleInfo { get; set; }
    }
}