using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DTOs.Common;

namespace WebApiService.DTOs.quiz
{
    public class QuizParticipantDetails
    {

        public QuizParticipantDetails()
        {
            participantDetails = new List<QuizParticipantDetail>();
        }
        public int totalQuestionCount { get; set; }

        public string quizMetaData { get; set; }

        public List<QuizParticipantDetail> participantDetails { get; set; }

        public List<User> moduleAudiences { get; set; } = new List<User>();

    }

    public class QuizAnalyticsByQuestions
    {
        public string question { get; set; }
        public int questionNumber { get; set; }
        public string sectionName { get; set; }
        public int deliveredToUsers { get; set; }
        public int usersAnsweredCorrectly { get; set; }
        public int usersDidNotAttempt { get; set; }
        public int attemptedUsers { get; set; }
        public int difficultyLevel { get; set; }
    }

    public class QuizAnalyticsByUDF
    {
        public string udfId { get; set; }
        public string udfName { get; set; }
        public string udfdType { get; set; }
        public List<QuizParticipantDetail> participantDetails { get; set; } = new List<QuizParticipantDetail>();
    }
    public class QuizAnalyticsByUDFSummary
    {
        public List<QuizAnalyticsByUDF> analyticsData { get; set; }
        public string quizMetaData { get; set; }
        public int totalQuestionCount { get; set; }

    }

    public class QuizAnalyticsUDFData
    {
        public List<OrganizationMetaField> organizationMetaFields { get; set; }
        public QuizAnalyticsByUDFSummary quizAnalyticsByUDF { get; set; }
    }
}