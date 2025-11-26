using System;

namespace WebApiService.DTOs.LearntronIntegration
{
    [Serializable]
    public class JoinSessionDetails
    {
        public string courseId { get; set; }
        public string networkId { get; set; }
        public string lessonId { get; set; }
        public string userName { get; set; }
        public string clientShortName { get; set; }
        public string userFirstName { get; set; }
        public string userLastName { get; set; }
        public string userType { get; set; }
    }
}