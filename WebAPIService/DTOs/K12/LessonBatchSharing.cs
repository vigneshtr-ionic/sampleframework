using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12
{
    public class LessonBatchSharingEntry
    {
        public int batchId { get; set; }
        public string batchName { get; set; }
        public bool isShared { get; set; }

        public int batchPermission { set; get; }
        public List<string> deliveredBy { get; set; }
    }

    public class LessonBatchShareRequest
    {
        public int lessonId { get; set; }
        public List<LessonBatchSharingEntry> allBatches { get; set; }
    }
}