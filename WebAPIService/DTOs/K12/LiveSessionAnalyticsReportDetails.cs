using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.LiveAPI;

namespace WebApiService.DTOs.K12
{
    public class LiveClassAttendanceInformation
    {
        public int liveClassId { get; set; }
        public string classDescription { get; set; }
        public string topicName { get; set; }
        public string lessonName { get; set; }
        public string courseName { get; set; }

        public string batchName { get; set; }
        public int studentCount { get; set; }
        public int guestCount { get; set; }
        public string deliveredBy { get; set; }
        public DateTime deliveredOn { get; set; }
        public int recordingDuration { get; set; }
        public List<SessionDeliveryLog> classDurationLogs { get; set; } = new List<SessionDeliveryLog>();
        public List<SessionParticipant> sessionParticipants { get; set; } = new List<SessionParticipant>();
    }

    public class SessionDeliveryLog
    {
        public int sessionDeliveryId { get; set; }
        public SessionDurationLog durationLog { get; set; }
    }

    public class SessionDurationLog
    {
        public DateTime? startTime { get; set; }
        public DateTime? endTime { get; set; }
    }

    public class SessionParticipant : User
    {
        public bool isGuest { get; set; }
        public List<SessionParticipationLog> participationLogs { get; set; } = new List<SessionParticipationLog>();
        public List<UserSessionReplayViewMetric> recordingViews { get; set; } = new List<UserSessionReplayViewMetric>();
        public string audienceMetadata { get; set; }
    }

    public class SessionParticipationLog : SessionDeliveryLog
    {
        public List<SessionDurationLog> participationDurationLogs { get; set; } = new List<SessionDurationLog>();
    }


    public class LiveClassFeedbackInformation
    {
        public int studentCount { get; set; }
        public List<SurveyQuestion> surveyQuestions { get; set; } = new List<SurveyQuestion>();
        public List<SurveyParticipantResponse> participantResponses { get; set; } = new List<SurveyParticipantResponse>();
    }



    public class SurveyParticipantResponse : User
    {
        public List<SurveyFeedBack> responses { get; set; } = new List<SurveyFeedBack>();
    }

}