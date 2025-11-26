using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.quiz
{
    public class QuizParticipantAnalytics
    {
        public int numberofParticipants { get; set; }
        public int participantRank { get; set; }
        public int lastRank { get; set; }
        public double totalScore { get; set; }
        public int totalQuestions { get; set; }
        public ParticipantQuizScore participantDetail { get; set; }
        public List<ParticipantQuizScore> topperList { get; set; }
        public QuizParticipantOverallMetric score { get; set; }
        public QuizParticipantOverallMetric accuracy { get; set; }
        public QuizParticipantOverallMetric attemptedQuestions { get; set; }

        public QuizParticipantOverallMetric unattemptedQuestions { get; set; }

    }
}