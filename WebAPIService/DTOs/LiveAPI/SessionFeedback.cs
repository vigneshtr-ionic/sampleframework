using System.Collections.Generic;

namespace WebApiService.DTOs.LiveAPI
{
    public class SessionFeedback
    {
        public List<SurveyQuestion> questions { get; set; } = new List<SurveyQuestion>();
        public List<sessionFeedbackInfo> sessions { get; set; } =  new List<sessionFeedbackInfo>();

        public int liveSessionId { get; set; }
    }

    
    public class GuestSignup
    {
        public int sessionId { get; set; }
        public bool isReplay { get; set; }
        public string dbPointer { get; set; }
        public string emailId { get; set; }
        public string displayName { get; set; }
        public string uniqueId { get; set; }
        public string mobilenumber { get; set; }
        public string currentClass { get; set; }
        public bool isJoining { get; set; } = true;
    }
    public class sessionFeedbackInfo
    {
        public int sessionNo { get; set; }

        public string deliverdBy { get; set; }

        public  int deliverdById { get; set; }
        public List<ParticipantFeedBack>  ParticipantFeedBacks { get; set; } = new List<ParticipantFeedBack>();
    }
    public class ParticipantFeedBack
    {
        public string participantUniqueName { get; set; }
        public string participantDisplayName { get; set; }
        public List<SurveyFeedBack> feedbacks { get; set; } = new List<SurveyFeedBack>();
    }
    public class SurveyQuestion
    {
        public int questionId { get; set; }
        public string questionText { get; set; }
        public int questionType { get; set; }
    }
    public class SurveyFeedBack
    {
        public int questionId { get; set; }
        public string answer { get; set; }
    }
}