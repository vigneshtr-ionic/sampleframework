using System;
using System.Collections.Generic;
using WebApiService.DbModels;

namespace WebApiService.DTOs.quiz
{
    [Serializable]
    public class Quiz
    {
        public int quizId { get; set; }
        public int status { get; set; }
        public int launchType { get; set; }
        public int quizTime { get; set; }
        public int createdBy { get; set; }
        public DateTime createdOn { get; set; }
        public DateTime? launchedOn { get; set; }
        public bool isRevealed { get; set; }
        public bool isPublished { get; set; }
        public int questionCount { get; set; }
        public string quizMetaData { get; set; }
        public List<QuizQuestionObject> questions { get; set; }
        public bool isMandatory { get; set; }
        public bool isValid { get; set; } = true;
        public bool isPersonalized { get; set; } // APPLIES ONLY FOR EDUCATION WORKFLOW

        public Quiz()
        {
            questions = new List<QuizQuestionObject>();
        }

        public Quiz(Quizzes existingQuiz) : this()
        {
            quizId = existingQuiz.Quiz_ID;
            isRevealed = existingQuiz.Is_Revealed;
            isPublished = existingQuiz.Is_Published;
            quizMetaData = existingQuiz.Quiz_Metadata;
            createdBy = existingQuiz.Quiz_Author;
            createdOn = existingQuiz.Quiz_Created_On;
            launchType = existingQuiz.Quiz_Type;
            launchedOn = existingQuiz.Quiz_Launched_On;
            quizTime = existingQuiz.Quiz_Time_Limit;
            status = existingQuiz.Quiz_Status;
        }
    }

    public class QuizSectionAnalytics
    {
        public String sectionName { get; set; }
        public int difficultyLevel { get; set; }
        public int correctCount { get; set; }
        public int totalCount { get; set; }
    }

    public class QuizParticipantScoreDistribution
    {
        public int range1 { get; set; }
        public int range2 { get; set; }
        public int range3 { get; set; }
        public int range4 { get; set; }
        public int range5 { get; set; }
        public int range6 { get; set; }
        public int totalCount { get; set; }
        public int notAttempted { get; set; } = 0;
    }

    public enum QuizType
    {
        OFFLIVE = 1,
        LIVE = 2
    }

    public class QuizSettingsRequest
    {
        public int quizId { get; set; }
        public string quizMetaData { get; set; }
        public bool isRevealed { get; set; }
        public bool isMandatory { get; set; }
    }
}