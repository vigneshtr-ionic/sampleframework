using DisprzCommonLibrary.Models.Enums;
using System;
using System.Collections.Generic;

namespace WebApiService.DTOs.Corporate
{
    public class ModuleMetaData
    {
        public DateTime scheduledDate { get; set; }
        public int sessionDuration { get; set; }
        public int learnerCount { get; set; }
        public int sessionPresenterId { get; set; }
        public string sessionPresenterUserName { get; set; }
        public string sessionPresenterName { get; set; }
        public object[] moderators { get; set; }
        public int moderatorCount { get; set; }
        public bool isModuleVisibleToNewLearners { get; set; }
        public bool isReplayAccessible { get; set; }
        public string guestUrl { get; set; } = "";
        public string registrationUrl { get; set; }
        public int copiedFromModuleId { get; set; }
        public bool allowGuest { get; set; }
        public DateTime? terminateSessionAt { get; set; }
        public bool recordSession { get; set; } = true;
        public string surveyId { get; set; }
        public string previewUrl { get; set; }
        public bool isRecordingAvailable { get; set; } = false;
        public bool isCertificateAvailable { get; set; }
        public bool avEnabled { get; set; } = true;
        public int selectedCertificateDesign { get; set; }
        public string presentUrl { get; set; }
        public string meetingPassword { get; set; }
        public string jobId { get; set; }
        public MoocPartners moduleCourseType { get; set; }
        public GameinarDetails gameinarDetails { get; set; } = new GameinarDetails();
        public DateTime? meetingEndTime { get; set; }
        public string teamsGroupId { get; set; }
        public string teamsJoinUrl { get; set; }
        public bool syncedToEvaluations { get; set; }
        public bool isSurveyEnabled { get; set; }

        public DateTime? sessionPresenterStartTime { get; set; }
       // public DateTime? sessionPresenterEndTime { get; set; }
        public string teamsCallRecordId { get; set; }
        public string replayVideoId { get; set; }
        public int targetAudienceFor { get; set; }
        public double? actualSessionDuration { get; set; } = null;
        public DateTime? actualStartDate { get; set; }
        public double replayVideoDuration { get; set; }
        public List<TeamsPresenterSession> teamsPresenterSessions { get; set; }
        public int participantsCount { get; set; }  
        public bool isExternalProvider()
        {
            return (this.moduleCourseType != MoocPartners.DISPRZ_LIVE && this.moduleCourseType != MoocPartners.DISPRZ_LIVE_V2);
        }
        public bool isLiveV2()
        {
            return this.moduleCourseType == MoocPartners.DISPRZ_LIVE_V2;
        }
    }    

    public class TeamsPresenterSession
    {
        public string callRecordId { get; set; }
        public DateTime startTime { get; set; }
        public DateTime endTime { get; set; }
    }
    public class DisprzLiveV2BasicModuleInfo
    {
        public ModuleMetaData moduleMeta { get; set; }
        public int moduleState { get; set; }
        public int skillId { get; set; }
        public bool isSurveyAnswered { get; set; }
        public string providerMeetingId { get; set; }
    }
    public class GmeinarBasicBatchInfo
    {
        public ClassRoomMetaData moduleMeta { get; set; }

    }
    public class SelfPacedModuleMetaData
    {
        public int moduleCourseType { get; set; }
    }

    public class ModuleCourseTypeMetaData
    {
        public string imageUrl { get; set; }
    }

    public class GameinarDetails
    { 
        public string gameinarSessionId { get; set; }
        public string joinUrl { get; set; }
        public string sessionPresenterUserName { get; set; }
        public int sessionPresenterUserId { get; set; }
        public bool isDelivered { get; set; } = false;
    }
    public class LiveModuleMetaData : ModuleMetaData
    {
        public int targetAudienceFor { get; set; }
    } 

}