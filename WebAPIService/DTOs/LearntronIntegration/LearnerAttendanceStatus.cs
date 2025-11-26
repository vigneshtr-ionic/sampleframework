namespace WebApiService.DTOs.LearntronIntegration
{
    public class LearnerAttendanceStatus
    {
        public int moduleId { get; set; }
        public int lessonId { get; set; }
        public bool isAttended { get; set; }
        public bool isLiveNow { get; set; }
        public double duration { get; set; }
    }
}