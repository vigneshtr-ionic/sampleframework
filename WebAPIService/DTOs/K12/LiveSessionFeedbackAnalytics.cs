using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.LiveAPI;

namespace WebApiService.DTOs
{
    public class FeedbackAnalyticsByCourse
    {
        public List<LiveSessionLessonDetails> lessonDetails { get; set; } = new List<LiveSessionLessonDetails>();
        public List<SurveyQuestion> questions { get; set; } = new List<SurveyQuestion>();
    }

    public class LiveSessionLessonDetails
    {
        public int planItemId { get; set; }
        public int batchId { get; set; }

        public string batchName { get; set; }

        public int lessonId { get; set; }
        public string lessonName { get; set; }
        public int liveSessionId { get; set; }
        public string liveSessionName { get; set; }

        public string deliveredBy { get; set; }

        public int attendancePercentage { get; set; }
        public Dictionary<int, double> averageResponse { get; set; }

    }

    public class FeedbackAnalyticsByProgram
    {
        public List<LiveSessionCourseDetails> courseDetails { get; set; } = new List<LiveSessionCourseDetails>();

        public List<SurveyQuestion> questions { get; set; } = new List<SurveyQuestion>();

    }

    public class FeedbackAnalyticsByTeachers
    {
        public List<TeacherLiveClassDetails> teacherInfo { get; set; } = new List<TeacherLiveClassDetails>();

        public List<SurveyQuestion> questions { get; set; } = new List<SurveyQuestion>();

    }

    public class FeedbackAnalyticsWithTeacherDetailedInfo
    {
        public List<TeacherLiveClassDetailedInfo> teacherInfo { get; set; } = new List<TeacherLiveClassDetailedInfo>();

        public List<SurveyQuestion> questions { get; set; } = new List<SurveyQuestion>();

    }

    public class FeedbackAnalyticsAverageTrendInfo
    {
        public List<FeedbackAnalyticsTrendInfo> trendInfo { get; set; } = new List<FeedbackAnalyticsTrendInfo>();
        public List<SurveyQuestion> questions { get; set; } = new List<SurveyQuestion>();

        public List<AttendanceAnalyticsTrendInfo> attendanceTrendInfo = new List<AttendanceAnalyticsTrendInfo>();
    }

    public class FeedbackAnalyticsTrendInfo
    {
        public Dictionary<int, double> averageResponse { get; set; }
    }

    public class AttendanceAnalyticsTrendInfo
    {
        public int attendancePercentage { get; set; }
    }
    public class TeacherLiveClassDetailedInfo
    {
        public string programName { get; set; }
        public string courseName { get; set; }
        public string lessonName { get; set; }
        public string liveSessionName { get; set; }
        public int planItemId { get; set; }
        public int batchId { get; set; }
        public int attendancePercentage { get; set; }
        public Dictionary<int, double> averageResponse { get; set; }

    }

    public class TeacherLiveClassDetails
    {
        public string teacherName { get; set; }

        public int userId { get; set; }
        public int noOfLiveClasses { get; set; }

        public int attendancePercentage { get; set; }
        public Dictionary<int, double> averageResponse { get; set; }
    }

    public class LiveSessionCourseDetails
    {
        public string programName { get; set; }

        public int programId { get; set; }

        public string courseName { get; set; }

        public int courseId { get; set; }

        public int noOfLiveClasses { get; set; }

        public int batchId { get; set; }
        public bool isTeacher { get; set; }

        public string batchName { get; set; }
        public double attendancePercentage { get; set; }
        public Dictionary<int, double> averageResponse { get; set; }
    }

    public class LiveSessionAnalyticsDetail
    {
        public string programName { get; set; }

        public int programId { get; set; }

        public string courseName { get; set; }

        public int courseId { get; set; }

        public string liveClassName { get; set; }
        
        public DateTime launchDate { get; set; }
        public string deliveredBy { get; set; }

        public int numberOfParticipants { get; set; }
        public int totalHoursBilled { get; set; }
        public bool isLiveClassHappened { get; set; }
        public int liveSessionId { get; set; }
        public SessionStreamAnalytics streamAnalytics { get; set; }
        public int totalAmountBilled { get; set; }
    }

    public class SessionFeedbackAnalyticsRequest : SessionFeedbackAnalyticsBaseRequest
    {
        public int[] objectIds { get; set; }
        public SessionFeedbackAnalyticsRequest()
        {
            this.objectIds = new int[] { };
        }
    }

    public class SessionFeedbackAnalyticsById : SessionFeedbackAnalyticsBaseRequest
    {
        public int objectId { get; set; }
    }

    public class SessionFeedbackAnalyticsByBatch : SessionFeedbackAnalyticsBaseRequest
    {
        public int courseId { get; set; }
        public int batchId { get; set; }        
    }

    public class SessionFeedbackAnalyticsBaseRequest
    {
        public DateTime startDate { get; set; }

        public DateTime endDate { get; set; }
    }

    public class LiveSessionsStreamAnalytics
    {
        public int liveSessionId { get; set; }
        public bool isLiveClassHappened { get; set; }
        public SessionStreamAnalytics streamAnalytics { get; set; }
        public OverallSessionAnalytics overAllSessionAnalytics { get; set; }
    }

    public class SessionStreamAnalytics
    {
        public double instructorVideoDuration { get; set; }
        public double totalSessionDuration { get; set; }
        public double participantsVideoDuration { get; set; } 
        public long participantsReceivedDuration { get; set; }
        public int numberOfParticipants { get; set; } 
        public double billedAmount { get; set; }
        public List<ParticipantVideoStreamAnalytics> participantsVideoStreams { get; set; }
        public List<PresenterSessionInformation> sessionInformation { get; set; }
    }

    public class ParticipantVideoStreamAnalytics
    {
        public string userName { get; set; }
        public double publishingDuration { get; set; }
        public double duration { get; set; }
        public string feedType { get; set; }
        public string fullName { get; set; }
        public long receivingDuration { get; set; }
    }
}