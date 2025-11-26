using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.DTOs.quiz
{
    public class QuizSettings
    {
        private List<DifficultyLevel> _markingScheme = null;
        private int _allowedDuration = -1;

        public int reattemptsAllowed { get; set; } // defualt would be 0 for int
        public bool isPassNeeded { get; set; }
        public bool canEditPassCriteria { get; set; }
        public bool canHideResults { get; set; }
        public bool isReattemptToBeatScore { get; set; } = false;
        public bool shouldJumbleQuestion { set; get; }

        public List<int> selectedQuestionCollection { set; get; } // containing list of question No in case user selected to display same questions for all learners and launched only subset of questions 

        public List<QuizQuestionFilterCriteria> questionBreakdown { set; get; } // List of question selection criteria 

        public bool selectAllQuestions { set; get; }
        public bool differentQuestionForLearners { set; get; } // if true then randomly select questions which satisfy question break down criteria

        public int questionRandomisedBasedOn { set; get; } // will contains value from RandomisedState enum
        public int allowedDuration {
            get
            {
                return this._allowedDuration;
            }
            set
            {
                this._allowedDuration = value;
            }
        }
        public bool allowPartialSubmission { get; set; }
        public List<DifficultyLevel> markingScheme { set; get; } = new List<DifficultyLevel>();




        public static List<DifficultyLevel> getDefaultMarkingScheme()
        {
            //Default value  should be similar to that in client side
            DifficultyLevel easy = new DifficultyLevel();
            easy.difficultyLevelId = DifficultyLevelName.Easy;
            easy.difficultyLevelName = "Easy";
            easy.positivePoints = 1;
            easy.negativePoints = 0;

            DifficultyLevel medium = new DifficultyLevel();
            medium.difficultyLevelId = DifficultyLevelName.Medium;
            medium.difficultyLevelName = "Medium";
            medium.positivePoints = 2;
            medium.negativePoints = 0;

            DifficultyLevel difficult = new DifficultyLevel();
            difficult.difficultyLevelId = DifficultyLevelName.Difficult;
            difficult.difficultyLevelName = "Difficult";
            difficult.positivePoints = 3;
            difficult.negativePoints = 0;

            List<DifficultyLevel> markingScheme = new List<DifficultyLevel>();
            markingScheme.Add(easy);
            markingScheme.Add(medium);
            markingScheme.Add(difficult);
            return markingScheme;
        }

        public int getLaunchedQuestionSubsetCount()
        {
            var count = 0;
            switch (this.questionRandomisedBasedOn)
            {
                case (int)RandomisedState.SECTIONDIFFICULTYBOTH:
                    this.questionBreakdown.ForEach(section => {
                        section.valueCollection.ForEach(difficultyLevel => {
                            count += difficultyLevel.value;
                        });
                    });
                    break;

                case (int)RandomisedState.DIFFICULTYONLY:
                    this.questionBreakdown.ForEach(difficultyLevel => {
                        count += difficultyLevel.value;
                    });
                    break;

            }
            return count;
        }
    }

    public class PropertyType
    {
        public string Type { get; set; }
        public string Value { get; set; }
    }

    public class DifficultyLevel
    {
        public DifficultyLevelName difficultyLevelId { get; set; }
        public string difficultyLevelName { get; set; }
        public double positivePoints { get; set; }
        public double negativePoints { get; set; }

    }

    public enum DifficultyLevelName {
        Easy = 1,
        Medium =2,
        Difficult = 3
    }

    public class QuizQuestionFilterCriteria
    {
        public string id { set; get; } // contains sections names if subset based on section + difficulty or contains difficulty level if subset based only on difficulty level 
        public int value {set;get;} // contains number of questions to randomly from questions of above id
        public List<QuizQuestionFilterCriteria> valueCollection { set; get; } // contains list of selection criteria for difficulty level under section 
    }

    public class QuizScoreUpdatedNotification
    {
        public int userId { get; set; }
        public string email { get; set; }
        public string oldResult { get; set; }
        public string newResult { get; set; }
        public string userFullName { get; set; }
        public string completedOn { get; set; }
        public string moduleName { get; set; }
        public string skillName { get; set; }
        public bool isReattemptAllowed { get; set; }
        public string moduleUrl { get; set; }
        public string trainerTerminology { get; set; }
        public string moduleTerminology { get; set; }
        public string skillTerminology { get; set; }
        public bool isFailed { get; set; }
        public Nullable<decimal> newActivityScore { get; set;}
        /// <summary>
        /// Preferred language of the user, which will be used to pick the email template
        /// </summary>
        public string preferredLanguage { get; set; }
    }

    public enum RandomisedState 
    {
        SECTIONDIFFICULTYBOTH = 1, // user selected sub set of questions based on section + difficulty level breakdown
        DIFFICULTYONLY = 2 // user selected sub set of questions based on difficulty level breakdown
    }

}