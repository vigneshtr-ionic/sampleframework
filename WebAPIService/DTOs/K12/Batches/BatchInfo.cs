using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12
{
    public class BatchInfo
    {
        public int batchId { get; set; }

        public string batchName { get; set; }

        public DateTime? batchEndDate { set; get; }

        public int courseId { get; set; }
    }

    public class BatchDetails : BatchInfo
    {
        public List<BatchUserMapping> userMappings { get; set; }
    }

    public class BatchUserMapping
    {
        public int userId { get; set; }

        public string roleName { get; set; }
    }

    public class BatchAndCourseInfo : BatchInfo
    {
        public string courseName { get; set; }
    }

    public class BatchUserInfo : BatchInfo
    {
        public int userId { set; get; }
    }


    public class BatchWithCreatedOn
    {
        public int batchId { get; set; }

        public string batchName { get; set; }

        public DateTime createdOn { set; get; }
    }
}