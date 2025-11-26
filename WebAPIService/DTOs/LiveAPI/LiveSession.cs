using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.LiveAPI
{
    public class LiveSession : SessionScheduleInfo
    {
        public int sessionId { get; set; }
        public string providerMeetingId { get; set; }
        public string prepareUrl { get; set; }
        public string sessionName { get; set; }
        public string presentUrl { get; set; }
        public string replayUrl { get; set; }
        public string registrationUrl { get; set; }
        public string guestUrl { get; set; }
        public List<DateTime> preparedDates { get; set; } = new List<DateTime>();
        public List<DateTime> deliveredDates { get; set; } = new List<DateTime>();

        public List<int> scheduleJobIds { get; set; } = new List<int>();
        public string meetingPassword { get; set; }
    }
    public class GameinarSessionInfo
    {
        public int skillId { get; set; }
        public LiveSession urlInfo { get; set; }
           
    }
    public class GuestSession
    {
        public int moduleId { get; set; }
        public int liveSessionId { get; set; }
        public int batchId { get; set; }
        public string clientIdentifier { get; set; }
        public string externalAppUrl { get; set; }
        public int entityId { get; set; }
        public int entityType { get; set; }
    }
    public class LiveSessionWithParticipants : LiveSession
    {
        public List<SessionUrlResponse> participantUrls { get; set; }
    }
    public class SessionAndReplayAnalyticsForUser
    {
        public List<SessionAnalyticsForUser> sessionAnalytics { get; set; } = new List<SessionAnalyticsForUser>();
        public RecordingAnalyticsData recordingData { get; set; }
    }
    public class SessionAnalyticsForUser : sessionDurationInfo
    {
        public int sessionNo { get; set; }
        public int startPage { get; set; }
        public int endPage { get; set; }
        public string instructorFirstName { get; set; }
        public string instructorLastName { get; set; }
        public ParticipantSessionInformation participant { get; set; } = new ParticipantSessionInformation();
    }
    public class SessionScheduleInfo
    {
        public DateTime? sessionStartDate { get; set; }
        public int sessionDuration { get; set; } // In minutes
    }

    public class LiveClassScheduleRequest : SessionScheduleInfo
    {
        public int planItemId { get; set; } // PlanItemkey of topicitem
        public int batchId { get; set; }
    }

    public class LaunchedQuizzes
    {
        public int liveSessionId { get; set; }
        public List<QuizDetails> quizDetails { get; set; }
    }
    public class QuizDetails
    {
        public int quizId { get; set; }
        public string quizTitle { get; set; }

        public int score { get; set; }
    }
}