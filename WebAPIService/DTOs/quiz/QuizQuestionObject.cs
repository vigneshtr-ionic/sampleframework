using System;
using WebApiService.DbModels;

namespace WebApiService.DTOs.quiz
{
    [Serializable]
    public class QuizQuestionObject
    {
        public int questionNo { get; set; }
        public string serializedString { get; set; }
        public int questionType { get; set; }
        public int difficultyLevel { get; set; }
        public string sectionName { set; get; }
        public string questionExplanationText { set; get; }
        public string quizQuestionMetadata { get; set; }
        public Nullable<int> sectionId { set; get; }
        public QuizQuestionObject()
        {            
        }

        public QuizQuestionObject(Quiz_Question_Objects questionObject) : this()
        {
           difficultyLevel = questionObject.Difficulty_Level;
           questionNo = questionObject.Question_No;
           questionType = questionObject.Question_Type;
           serializedString = questionObject.Question_Ser_String;
           sectionName = questionObject.Section_Name;
           questionExplanationText = questionObject.Answer_Explanation;
           quizQuestionMetadata = questionObject.Quiz_Question_Metadata;
           sectionId = questionObject.Section_Id;
        }
    }
}