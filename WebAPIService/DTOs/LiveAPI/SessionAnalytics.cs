using System;
using System.Collections.Generic;
using WebApiService.DTOs.Corporate;

namespace WebApiService.DTOs.LiveAPI
{

    public class sessionDurationInfo
    {
        private DateTime _startTime;
        private DateTime _endTime;

        public DateTime startTime
        {
            get
            {
                return _startTime;

            }
            set { _startTime = DateTime.SpecifyKind(value, DateTimeKind.Utc); }
        }

        public DateTime endTime
        {
            get
            {
                return _endTime;

            }
            set { _endTime = DateTime.SpecifyKind(value, DateTimeKind.Utc); }
        }
    }
    public class PresenterSessionInformation : sessionDurationInfo
    {
        public int sessionNo { get; set; }
        public int startPage { get; set; }
        public int endPage { get; set; }

        public string instructorFirstName { get; set; }
        public string instructorLastName { get; set; }
        public List<ParticipantSessionInformation> participants { get; set; } = new List<ParticipantSessionInformation>();

    }
    public class LiveClassesRecordingAnalyticsData
    {
        public int liveSessionId { get; set; }
        public RecordingAnalyticsData recordingData { get; set; }
    }
    public class RecordingAnalyticsData
    {
        public int recordingDuration { get; set; }
        public List<UserSessionReplayViewMetric> recordingViews { get; set; }
    }
    public class UserSessionReplayViewMetric
    {
        public int recordingId { get; set; }
        public int userId { get; set; }
        public string viewedMetaData { get; set; }
        public string displayName { get; set; }
        public string uniqueName { get; set; }
        public DateTime viewDate { get; set; }
    }
    public class RecordingViewMetaData
    {
        public double start { get; set; }
        public double end { get; set; }
    }
    public class OverallSessionAnalytics
    {
        public int sessionId { get; set; }
        public List<PresenterSessionInformation> sessionInformation { get; set; }
    }
    public class LiveSessionRecordingStatus
    {
        public int liveSessionId { get; set; }
        public bool isRecordingAvailable { get; set; }
        public int moduleId { get; set; }

    }
    public class LiveSessionEndTime
    {
        public int liveSessionId { get; set; }
        public DateTime? sessionEndTime { get; set; }
        public int moduleId { get; set; }

    }
    public class ParticipantSessionInformation
    {
        public int sessionNo { get; set; }
        public string participantUniqueName { get; set; } 
        public string participantDisplayName { get; set; }
        public List<sessionDurationInfo> durationInfos = new List<sessionDurationInfo>();
        public List<sessionDurationInfo> avDurationInfos = new List<sessionDurationInfo>();
    }

    public class ParticipantDurationInformation
    {
        public double attendeeDuration { get; set; }
        public string participantUserName{ get; set; }
        public string participantDisplayName { get; set; }
        public DateTime participantStartedOn { get; set; }
    }

     
    public class ParticipantSessionAndReplayInformation
    {
        public double attendeeSessionDuration { get; set; }
        public double attendeeReplayWatchedDuration { get; set; } = 0;
        public string participantUserName { get; set; }
        public DateTime? sessionAttendedOn { get; set; }
        public DateTime? replayAttendedOn { get; set; }
        public double totalSessionDuration { get; set; }
        public double totalRecordingDuration { get; set; }
        public int userId { get; set; }
        public int moduleId { get; set; }
        public List<RecordingViewMetaData> sessionAttendedChunks { get; set; } = new List<RecordingViewMetaData>();
        public List<RecordingViewMetaData> replayAttendedChunks { get; set; } = new List<RecordingViewMetaData>();
    }
    public class LiveSessionParticipantInfo
    {
        public int sessionId { get; set; }
        public string userName { get; set; }
        public string dbPointer { get; set; }
    }
    public class ParticipationLogs
    {
        public DateTime startTime { get; set; }
        public DateTime endTime { get; set; }
        public double duration { get; set; }
        public string user_email { get; set; }
        public string callRecordId { get; set; }
    }
    public class LiveModuleAudienceMetaData : AudienceMetaInfo
    {
        public double sessionDuration { get; set; }
        public double replayDuration { get; set; }
        public double sessionAttendedDuration { get; set; }
        public double replayAttendedDuration { get; set; }
        public string joinUrl { get; set; }
        public string errorMessage { get; set; }
        public List<ParticipationLogs> patricipationLogs { get; set; }
    }
    public class ModuleAudienceDataToUpdate
    {
        public int moduleId { get; set; }
        public int userId { get; set; }
        public DateTime? completedOn { get; set; }
        public double completionPercentage { get; set; }
        public DateTime updatedOn { get; set; }
        public DateTime? startedOn { get; set; }
        public string eventIdentifier { get; set; }
       
    }    

}