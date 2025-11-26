using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using Newtonsoft.Json;
using WebApiService.DbModels;
using WebApiService.DTOs.K12;
using WebApiService.Models;
using WebApiService.AppClasses;

namespace WebApiService.DTOs.Common
{
    public class AssignmentEntity
    {
        public int assignmentId { set; get; }
        public int assignmentStatus { set; get; }
        public string gradingSettings { set; get; }
        public string responseSettings { set; get; }
        public string assignmentMetaData { set; get; }
        public List<AssignmentQuestion> assignmentQuestions { set; get; } = new List<AssignmentQuestion>();
        public List<BatchWithCreatedOn> launchedBatches { get; set; }
        public ParticipantResponseEntity participantResponse { set; get; }
        public bool isPersonalized { set; get; }
        public bool isValid { set; get; }
        public List<FileAttachment.FileAttachment> assignmentAttachments { get; set; } = new List<FileAttachment.FileAttachment>();
        public List<int> evaluators { get; set; } = new List<int>(); /// TODO: Populate later from DB table
        public List<UserDetails> assignmentEvaluatorDetails { get; set; } = new List<UserDetails>();
        public decimal cumulativeTimeSpent { get; set; }
    }

    public class AssignmentMetaData
    {
        public int approxTimeToComplete { get; set; }
        public List<int> evaluators { get; set; } = new List<int>();
        public int evaluatorType { get; set; }
        public int passPercentage { get; set; }
        public bool isPassNeeded { get; set; }
        public int reattemptsAllowed { get; set; } // defualt would be 0 for int (Not allowed)
        public int minEvaluatorCount { get; set; } //minimum number of Evaluarots to evaluate the assessment
        public bool isPassCriteriaEditable { get; set; }

    }

    public class AssignmentScoreDetail
    {
        public decimal avgScore { get; set; }
        public decimal totalScore { get; set; }
    }

    public class AssignmentParticipantMetaData
    {
        public int evaluatorId { get; set; }
        public bool isEvaluated { get; set; }
    }

    public class ParticipantResponseEntity
    {
        public List<int> inProgressResponseIds { set; get; }
        public List<int> submittedResponseIds { set; get; }

    }
    public class LearnerAssignmentEntity : AssignmentEntity
    {
        public List<AssignmentQuestionResponse> assignmentQuestions { set; get; }
        public LearnerAssignmentEntity()
        {
            assignmentQuestions = new List<AssignmentQuestionResponse>();
        }
        public int timeSpent { set; get; }
        public int analyticsId { set; get; }
        public int remainingAttempts { get; set; }
        public int moduleAuthor { get; set; }
    }

    public class AssignmentQuestion : QuestionItem
    {
        public List<FileAttachment.FileAttachment> questionAttachments { get; set; }
        public List<FileAttachment.FileAttachment> responseAttachments { get; set; }
        public List<FileAttachment.FileAttachment> feedbackAttachments { get; set; }

        public AssignmentQuestion()
        {
            questionAttachments = new List<FileAttachment.FileAttachment>();
            responseAttachments = new List<FileAttachment.FileAttachment>();
            feedbackAttachments = new List<FileAttachment.FileAttachment>();
        }
    }

    public class AssignmentTextObject
    {
        public List<AssignmentText> blocks { get; set; } = new List<AssignmentText>();
    }

    public class AssignmentText
    {
        [FormulaInjectionValidtor]
        public string text { get; set; }
    }

    public class AssignmentQuestionRubric
    {
        public int rubricId { get; set; } = 0;
        public int questionId { get; set; }
        [FormulaInjectionValidtor]
        public string rubricDefinition { get; set; }
        public int createdBy { get; set; }
        public System.DateTime updatedOn { get; set; }
        public decimal targetScore { get; set; }
        public decimal weightage { get; set; }
    }

    public class AssignmentQuestionRubricsRequest
    {
        public List<AssignmentQuestionRubric> questionRubrics { get; set; }
        public int questionId { get; set; }
    }

    public class AssignmentQuestionResponse : AssignmentQuestion
    {
        public string responseObject { set; get; }
        public string gradeReceived { set; get; }

    }

    public class AssignmentGradeRequest
    {
        public List<AssignmentGradeObject> gradeValue;
        public int userId { set; get; }
        public int assignmentId { get; set; }
        public bool isTotalAchieved { get; set; }
        public int gradedQuestionCount { get; set; }
    }

    public class AssignmentGradeObject
    {
        public string gradeInfo { set; get; }
        public int questionId { set; get; }
    }

    public class AssignmentGradeSettings
    {
        public bool allowGrading { set; get; }
        public float maxPoints { set; get; }
    }

    public class AssignmentGradeDetail
    {
        public float? grade { set; get; }
        [FormulaInjectionValidtor]
        public string comment { set; get; }
        public int? gradedByUserId { set; get; }
    }

    #region ManagerBuddy
    public class AssessmentFeedback
    {
        public int assessmentId { get; set; }
        public string assessmentName { get; set; }
        public string moduleName { get; set; }
        public int reporteesAttempted { get; set; }
        public int reporteesEvaluated { get; set; }
    }
    public class AssessmentFeedbackWithCount
    {
        public int totalCount { get; set; }
        public List<AssessmentFeedback> assessmentFeedback { get; set; }
    }

    public class FeedbackHistory
    {
        public int assessmentId { get; set; }
        public string assessmentName { get; set; }
        public string moduleName { get; set; }
        public int reporteesAttempted { get; set; }
        public DateTime lastEvaluatedOn { get; set; }
    }
    public class FeebackHistoryWithCount
    {
        public int totalCount { get; set; }
        public List<FeedbackHistory> feedbackHistory { get; set; }
    }

    public class ByUserEvaluation
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public string profilePic { get; set; }
        public int reattemptCount { get; set; }
        public DateTime enrolledOn { get; set; }
        public int CompletionStatus { get; set; }
    }

    public class ByUserEvaluationWithCount
    {
        public int totalCount { get; set; }
        public List<ByUserEvaluation> userEvaluations { get; set; }
    }
    public class ByQuestionEvaluation
    {
        public int questionId { get; set; }
        public string questionName { get; set; }
        public int learnerAttempted { get; set; }
        public int reporteesEvaluated { get; set; }
    }

    public class ByQuestionEvaluationWithCount
    {
        public int totalCount { get; set; }
        public List<ByQuestionEvaluation> questionEvaluations { get; set; }
    }

    public class UserScores
    {
        public string userName { get; set; }
        public int userId { get; set; }
        public int questionId { get; set; }
        public string questionName { get; set; }
        public float? score { get; set; }
    }

    public class QuestionScore
    {
        public QuestionScore(int questionId, string questionName, float? score)
        {
            this.questionId = questionId;
            this.questionName = questionName;
            this.score = score;
        }

        public int questionId { get; set; }
        public string questionName { get; set; }
        public float? score { get; set; }
    }

    public class QuestionResponse
    {
        public int userId { get; set; }
        public string userName { get; set; }
        public int questionId { get; set; }
        public string userResponseMeta { get; set; }
    }


    public class ScoreSheet
    {
        public string userName { get; set; }
        public int userId { get; set; }
        public List<QuestionScore> questions { get; set; }
    }

    public class ScoreSheetWithCount
    {
        public int totalCount { get; set; }
        public List<ScoreSheet> scoreSheets { get; set; }
    }
    #endregion

    public class AssignmentGradeDetailsObject : AssignmentGradeDetail
    {
        public float? averageGrade { set; get; }
        public List<AssignmentGradeDetail> additionalEvaluations { set; get; } = new List<AssignmentGradeDetail>();

        public bool isGradedByAllTrainers(List<int> allEvaluators)
        {
            var isQuestionGradedByAll = true;
            if (gradedByUserId != null)
            {
                foreach (var evaluator in allEvaluators)
                {
                    if (!additionalEvaluations.Any(a => a.gradedByUserId == evaluator))
                    {
                        isQuestionGradedByAll = false;
                    }
                }
            } else
            {
                isQuestionGradedByAll = false;
            }
            return isQuestionGradedByAll;
        }
        public bool isGradedByMinimumTrainers(List<int> allEvaluators, int minEvaluators)
        {
            var isQuestionGradedByMin = true;
            int evaluatedByCount = 0;
            if (gradedByUserId != null)
            {
                evaluatedByCount++;
            }
            foreach (var evaluator in allEvaluators)
            {
                if (additionalEvaluations.Any(a => a.gradedByUserId == evaluator))
                {
                    evaluatedByCount++;
                }
            }
            if (evaluatedByCount >= minEvaluators)
            {
                isQuestionGradedByMin = true;
            }
            else
            {
                isQuestionGradedByMin = false;
            }
            return isQuestionGradedByMin;
        }

    }



    public class AssignmentGradedUser : UserWithMetaData
    {
        public bool isGradeCommentReceived { set; get; }

        public int userManagerId { set; get; }

        public List<QuestionGradeResponse> assignmentGrade { set; get; } = new List<QuestionGradeResponse>();

        public override void addProps(Dictionary<string, string> obj)
        {
            base.addProps(obj);
            obj["isGradeCommentReceived"] = this.isGradeCommentReceived.ToString();
            obj["assignmentGrade"] = JsonConvert.SerializeObject(this.assignmentGrade);
            obj["userManagerId"] = this.userManagerId.ToString();
        }
}

    public class QuestionGradeResponse
    {
        public int questionId { set; get; }
        public string gradeInfo { set; get; }
    }

	public class AssignmentParticipantCounts
	{
		public int participantStatus { get; set; }
		public int statusCount { get; set; }
        public int attachmentCount { get; set; }
    }

    public class AssignmentResponseAttachmentDetails
    {
        public int userId { get; set; }
        public int questionId { get; set; }
        public string userFullName { get; set; }
        public string userName { get; set; }
        public string attachments { get; set; }
    }

    public class AttachmentJson
    {
        public int questionId { get; set; }
        public string fileUrl { get; set; }
    }

    public enum ParticipantAssignmentQuestionStatus
    {
        NOTSTARTED = 0,
        INPROGRESS = 1,
        SUBMITTED = 2,
        SUBMITTED_AND_NOT_GRADED = 3,
        SUBMITTED_AND_GRADED = 4,
        SUBMITTED_AND_NOT_VIEWED = 5,
        SUBMITTED_AND_VIEWED = 6,
        SUBMITTED_AND_GRADED_BY_MANAGER =7
    }

    public class SaveEvaluatorsRequest {
        public int assignmentId { set; get; }
        public int moduleId { get; set; }
        public List<int> evaluators { get; set; } = new List<int>();
        public string trainerModuleUrl { get; set; }
    }

    public class AssignmentUserAnalyticsRequest
    {
        public int? offset { get; set; }
        public int? rowCount { get; set; }
        public int?[] fieldId { get; set; }
        public string[] fieldValue { get; set; }
        public string firstName { get; set; }
        public string lastName { get; set; }
        public string userName { get; set; }
        public string email { get; set; }
        public int? assignmentId { get; set; }
        public int timezoneOffsetInMins { get; set; }
        public string searchText { get; set; }
        public int participantStatus { get; set; } = 10;
    }

    public class QuestionUserResponses {
        public int Question_Id { get; set; }
        public string User_Response { get; set; }
        public string User_Response_MetaData { get; set; }
        public DateTime Updated_On { get; set; }
    }

   public class AssignmentManagers
{
    /// <summary>
    /// Gets or sets the ID of the assignment.
    /// </summary>
    public int AssignmentId { get; set; }

    /// <summary>
    /// Gets or sets the userID of the new manager to be added as evaluator.
    /// </summary>
    public int EvaluatorId { get; set; }
}
}
