using System;
using System.Collections.Generic;

namespace WebApiService.DTOs.quiz
{
    [Serializable]
    public class SimpleMcqTemplate
    {
        public List<QuestionOption> options { get; set; }
        public Difficulty difficultyLevel { get; set; }
        public String questionText { get; set; }
        public int index { get; set; }
        public int correctAnswer { get; set; }
    }

    public class QuestionOption
    {
        public string optionText { get; set; }
        public bool IsCorrect { get; set; }
    }

    public enum Difficulty
    {
        Easy = 1,
        Medium = 2,
        Hard = 3
    }
}
