using Newtonsoft.Json;
using System;
using System.Collections.Generic;

namespace WebApiService.DTOs.quiz
{
    public class ParticipantQuizRequest
    {
        public int quizId { get; set; }
        public int participantUserId { get; set; }
        public List<ParticipantQuestionAnswerObject> questionAnswers { get; set; }

        public int timeSpent { get; set; }

        public bool isLastAttempt { get; set; }

        public string metaData { get; set; } = null;

        public ParticipantQuizRequest()
        {
            this.questionAnswers = new List<ParticipantQuestionAnswerObject>();
        }
    }

    public class ParticipantQuiz : ParticipantQuizRequest
    {
        public string quizMetaData { get; set; }

        public bool isRevealed { get; set; }
        public int participantStatus { get; set; }
        public DateTime submittedOn { get; set; }
        public int attemptCount { get; set; } = 0;

        public int analyticsId { get; set; }
        public string identityResult { get; set; }
        public string modifiedResult { get; set; }
    }

    public class ParticipantQuestionAnswerObject : QuizQuestionObject
    {
        private string _participantAnswerData = null;
        public int participantAnswer { get; set; } = 0;
        public bool isCorrect { get; set; }

        /// <summary>Denotes the correctness of an question in encrypted form</summary>
        /// <value>encrypted string</value>
        public string quizResponse { get; set; }
        public string participantAnswerData {
            get
            {
                // if participantAnswer property is non - zero && participantAnswerData is empty, then assign value for the latter
                if (this.participantAnswer > 0 && String.IsNullOrEmpty(_participantAnswerData))
                {
                    var participantAnswerDataObject = new MultipleChoiceQuestionParticipantAnswerData
                    {
                        answers = new int[] { this.participantAnswer }
                    };
                    _participantAnswerData = JsonConvert.SerializeObject(participantAnswerDataObject);
                }
                return _participantAnswerData;
            }

            set
            {
                _participantAnswerData = value;
                // If participantAnswer property is zero, then assign value for it from participantAnswerData
                if (this.participantAnswer == 0 && !String.IsNullOrEmpty(_participantAnswerData))
                {
                    try
                    {
                        var participantAnswers = JsonConvert.DeserializeObject<MultipleChoiceQuestionParticipantAnswerData>(_participantAnswerData);
                        if (participantAnswers.answers != null && participantAnswers.answers.Length > 0)
                        {
                            this.participantAnswer = participantAnswers.answers[0];
                        }
                    }
                    catch (Exception e)
                    {
                        // Do nothing
                    }
                }
            }
        }
        
    }
    public class QuizParticpantAnswers
    {
        public int questionNo { get; set; }
        public bool isCorrect { get; set; }
        public MultipleChoiceQuestionParticipantAnswerData participantAnswerData { get; set; }

    }

    public class responseQuestionList
    {
        public int questionNumber { get; set; }
        public List<int> participantAnswers { get; set; } = null;
    }

    public class QuizResponseMetaData
    {
        public int? TimeLeftToComplete { get; set; }
        public int currentQuestionToView { get; set; }
        public List<responseQuestionList> responseQuestionList { get; set; }
    }
    

    public class ParticipantQuestionAnswerPastAttemptObject: ParticipantQuestionAnswerObject
    {
        public int attemptCount { get; set; } = 0;
        public int userId { get; set; }
    }

    public class MultipleChoiceQuestionParticipantAnswerData
    {
        public int[] answers { get; set; }        
    }

    public enum ParticipantStatus
    {
        NOT_STARTED = 0,
        ANSWERING = 1, // Corresponds to DB values
        SUBMITTED = 2 // Corresponds to DB values
    }
}