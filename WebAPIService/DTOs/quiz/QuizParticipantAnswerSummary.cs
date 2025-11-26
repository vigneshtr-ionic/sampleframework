using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.quiz
{
    public class QuizParticipantAnswerSummary
    {
        private int[] _levelRightCounts = new int[] { 0, 0, 0 };
        private int[] _levelWrongCounts = new int[] { 0, 0, 0 };
        private int[] _questionsInLevel = new int[] { 0, 0, 0 };
        private int[] _unAnsweredQuestionsInLevel = new int[] { 0, 0, 0 };
        private double[] _difficultyLevelScore = new double[] { 0, 0, 0 };

        public string firstName { get; set; }
        public string lastName { get; set; }
        public int participantAttemptedQuestions { get; set; }
        public string userImage { get; set; }
        public int userId { get; set; }
        public int rightCount { get; set; } 
        public int totalCount { get; set; }
        public double participantScore { get; set; }
        public double accuracy { get; set; }
        public double totalScore { get; set; }
        public int[] levelRightCounts
        {
            get
            {
                return this._levelRightCounts;
            }
            set
            {
                this._levelRightCounts = value;
            }
        }
        public int[] levelWrongCounts
        {
            get
            {
                return this._levelWrongCounts;
            }
            set
            {
                this._levelWrongCounts = value;
            }
        }
        public int[] questionsInLevel
        {
            get
            {
                return this._questionsInLevel;
            }
            set
            {
                this._questionsInLevel = value;
            }
        }

        public int[] unAnsweredQuestionsInLevel
        {
            get
            {
                return this._unAnsweredQuestionsInLevel;
            }
            set
            {
                this._unAnsweredQuestionsInLevel = value;
            }
        }

        public double[] difficultyLevelScore
        {
            get
            {
                return this._difficultyLevelScore;
            }
            set
            {
                this._difficultyLevelScore = value;
            }
        }

        public QuizParticipantAnswerSummary(int userId)
        {
            this.userId = userId;

        }

        public void setParticipantAnswerSummary(List<QuizParticipantAnswerDetail> participantDetail, QuizSettings quizSettings)
        {
            foreach (QuizParticipantAnswerDetail questionDetail in participantDetail)
            {
                int levelIndex = questionDetail.difficultyLevel - 1;
                this.questionsInLevel[levelIndex]++;
                  
                if (questionDetail.isCorrect)
                {
                    this.levelRightCounts[levelIndex]++;
                    this.rightCount++;
                }
                else if(questionDetail.participantAnswer != 0)
                {
                    this.levelWrongCounts[levelIndex]++;
                }
                if (questionDetail.participantAnswer == 0)
                {
                    this.unAnsweredQuestionsInLevel[levelIndex]++;
                }
                else
                {
                    this.participantAttemptedQuestions++;
                }
            }
            this.participantScore = this.getParticipantScore(quizSettings);
            this.totalScore = this.getTotalScore(quizSettings);
            this.setDifficultyLevelScore(quizSettings);
            this.totalCount = this.getTotalCount();
            this.firstName = participantDetail.First().firstName;
            this.lastName = participantDetail.First().lastName;
            this.userImage = participantDetail.First().userImage;
            this.accuracy = this.getAccuracy();
        }

        private void setDifficultyLevelScore(QuizSettings quizSettings)
        {
            foreach (DifficultyLevelName name in Enum.GetValues(typeof(DifficultyLevelName))) { 
                double score = this.getDifficultyLevelScore((int)name - 1, quizSettings);
                this.difficultyLevelScore[(int)name -1 ] = score;
            }
        }

        public double getDifficultyLevelScore(int difficultyIndex, QuizSettings quizSettings)
        {
            DifficultyLevelName difficultyId =(DifficultyLevelName) difficultyIndex + 1;
            DifficultyLevel quizMarkingScheme = quizSettings.markingScheme.Find(markingScheme => markingScheme.difficultyLevelId == difficultyId);
            return (this.levelRightCounts[difficultyIndex] * quizMarkingScheme.positivePoints + this.levelWrongCounts[difficultyIndex] * quizMarkingScheme.negativePoints);
        }

        public double getParticipantScore(QuizSettings quizSettings)
        {
            return this.getDifficultyLevelScore(0, quizSettings) + this.getDifficultyLevelScore(1, quizSettings) + this.getDifficultyLevelScore(2, quizSettings);
        }

        public double getTotalScore(QuizSettings quizSettings)
        {
            double totalScore = 0;
           foreach(DifficultyLevelName name  in Enum.GetValues(typeof(DifficultyLevelName))) {  
                DifficultyLevel quizMarkingScheme = quizSettings.markingScheme.Find(markingScheme => markingScheme.difficultyLevelId == name);
                totalScore += this.questionsInLevel[(int)name -1] * quizMarkingScheme.positivePoints;
            }
            return totalScore;
        }

        public int getTotalCount()
        {
            return this.questionsInLevel[0] + this.questionsInLevel[1] + this.questionsInLevel[2];
        }

        public double getAccuracy()
        {
            return ((double)this.rightCount / (double)this.participantAttemptedQuestions) * 100;
        }

    }
}