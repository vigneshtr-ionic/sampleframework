using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs
{
    public class QuizExcelImportModel
    {
        public QuizExcelImportModel()
        {
            answerOptions = new List<string>();
        }

        public string questionText { get; set; }

        public List<string> answerOptions { get; set; }

        public int correctAnswer { get; set; }

        public int difficultyLevel { get; set; }

        public string sectionName { set; get; }

        public string questionExplanation { set; get; }

        public List<int> z_correctAnswers { get; set; }
    }
}