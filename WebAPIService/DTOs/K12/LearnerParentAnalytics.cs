using System;

namespace WebApiService.DTOs.K12
{
    [Serializable]
    public class LearnerParentAnalytics
    {
        public int batchId { get; set; }
        public string courseName { get; set; }
        public int courseId { get; set; }
        public int programId { get; set; }
        public string programName { get; set; }
        public int totalLiveClasses { get; set; }
        public int totalHomeActivities { get; set; }
        public int completedHomeActivities { get; set; }
        public int attendedLiveClasses { get; set; }
    }
}