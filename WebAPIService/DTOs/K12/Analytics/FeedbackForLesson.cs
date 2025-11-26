using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.K12.Analytics
{
    public class FeedbackForLesson
    {
        public int lessonId { get; set; }
        public string lessonName { get; set; }
        public decimal averageScore { get; set; }
    }

    public class StudentAnalytics
    {
        public double hoursOfLearning { get; set; }
        public List<StudentAnalyticsDetail> analyticsDetail { get; set; }
    }

    public class TeacherStudentAnalytics
    {
        public double hoursOfLearning { get; set; }
        public int userId { get; set; }
        public string userFullName { get; set; }
        public string userName { get; set; }
        public int homeActivitiesCount { get; set; }
        public int completedActivities { get; set; }
        public int liveSessionCount { get; set; }
        public int liveSessionParticipation { get; set; }

		public int batchId { get; set; }
		public string batchName { get; set; }
	}

    public class StudentAnalyticsDetail
    {
        public int batchId { get; set; }
        public string batchName { get; set; }
        public int courseId { get; set; }
        public string courseName { get; set; }
        public int homeActivitiesCount { get; set; }
        public int homeActivitiesParticipation { get; set; }
        public int liveSessionCount { get; set; } 
        public int liveSessionParticipation { get; set; }
    }

    public class HomeActivityAnalyticsDetail
    {
        public int lessonId { get; set; }
        public string lessonName { get; set; }
        public int topicId { get; set; }
        public string topicName { get; set; }
        public int activityId { get; set; }
        public string activityName { get; set; }
        public int activityTypeId { get; set; }
        public bool hasCompleted { get; set; }
        public bool hasProgressed { get; set; } 
        public DateTime? completedOn { get; set; }
    }

    public class LiveSessionAnalyticsDetail
    {
        public int lessonId { get; set; }
        public string lessonName { get; set; }
        public int classId { get; set; }
        public int topicId { get; set; }
        public string topicName { get; set; } 
        public string className { get; set; } 
        public int completionStatus { get; set; }
        public DateTime? attendedOn { get; set; }
        public int completionPercentage { get; set; }
    }

    public enum CompletionStatus
    {
        ATTENEDEDLIVE = 1,
        WATCHEDREPLAY = 2,
        ATTENEDEDLIVEANDWATCHEDREPLAY = 3,
        NOTATTENDEDBOTH = 4
    }
}