using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.quiz
{
    public class QuizParticipantDetail
    {
        public int participantStatus { get; set; }
        public int participantAnswer { get; set; } // For live Quiz
        public string participantAnswerData { get; set; }
        public int userId { get; set; }
        public bool isCorrect { get; set; }
        public int questionNo { get; set; }
        public int difficultyLevel { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string questionSerializedString { get; set; }
        public string userName { get; set; }
        public int userStatus { get; set; }
        public int timeSpent { get; set; }
        public string sectionName { get; set; }
        public Nullable<int> sectionId { set; get; }
        public DateTime completionDate { set; get; }
    }
}