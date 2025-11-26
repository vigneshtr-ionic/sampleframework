using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.Models;

namespace WebApiService.DTOs
{
    public class ActivityLearnerAnalyticsDetails
    {
        public int viewCount { get; set; }
        public int uniqueViewerCount { get; set; }
        public List<ActivityLearnerAnalyticsDocumentDetails> viewerExperienceDetails { get; set; }
        public int activityVolume { get; set; }
    }

    public class InteractiveVideoActivityLearnerAnalyticsDetails : ActivityLearnerAnalyticsDetails
    {
        public object learnersMetaDataGroupByQuestion { get; set; }
        public List<InteractiveVideoActivityUser> users { get; set; }
        public object learnersMetaDataGroupByStudent { get; set; }
        public List<QuestionItem> interactiveQuestions { get; set; } = new List<QuestionItem>();
        public int userCount { get; internal set; }
        public List<OrganizationMetaField> userDefinedFields { get; internal set; }

        public InteractiveVideoActivityLearnerAnalyticsDetails(ActivityLearnerAnalyticsDetails details)
        {
            this.viewCount = details.viewCount;
            this.uniqueViewerCount = details.uniqueViewerCount;
            this.viewerExperienceDetails = details.viewerExperienceDetails;
            this.activityVolume = details.activityVolume;
        }
        public InteractiveVideoActivityLearnerAnalyticsDetails()
        {

        }
    }

    public class InteractiveVideoActivityUser : User
    {
        public int viewCount { get; set; }
        public List<OrganizationMetaField> userDefinedFields { get; set; }
        public object detailedAnalytics { get; set; }
        public DateTime? lastViewedDate { get; set; }
        public Nullable<bool> hasCompleted { get; set; }
        public DateTime? completionDate { get; set; }
        public string contentLanguage { get; set; }
    }

    public class ExportVideoAnalytics : FileDetail
    {
        public int activityId { get; set; }
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }
        public List<ExcelField> excelColumns { get; set; }        
    }

    public class ContentLanguage
    {
        public string lang { get; set; }
        public string display { get; set; }
    }

    public class ExportQuizAnalytics : FileDetail
    {
        public int quizId { get; set; }
        public string searchText { get; set; }
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }
        public List<ExcelField> excelColumns { get; set; }
        public List<QuizQuestions> quizQuestions { get; set; } = new List<QuizQuestions>();
        public bool isUDFFilterToBeApplied { get; set; } = false;
        public int? metaDataId { get; set; }
        public string fieldName { get; set; }
        public string fieldId { get; set; }
        public int identityResultType { get; set; }
        public int assessmentResultType { get; set; }
        public bool isProctoredQuiz { get; set; }
    }

    public class ExportAssignmentAnalytics : FileDetail
    {
        public int assignmentId { get; set; }
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }
        public List<ExcelField> excelColumns { get; set; }
        public int participantStatus { get; set; } = 10;
        public UserSearchFilter userSearchFilter { get; set; } = new UserSearchFilter();
    }

    public class ExportIltParticipantAttendance : FileDetail
    {
        public IltParticipantAttendanceRequest requestData { get; set; }
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }

        public List<InstructorsDetailsForExport> instructorsDetails { get; set; }
    }

    public class InstructorsDetailsForExport
    {
        public int batchId { get; set; }
        public string instructors { get; set; }
        public string instructorUserNames { get; set; }
    }
    public class QuizQuestions
    {
        public int questionNo { get; set; }
        public string questionText { get; set; }
        public string sectionName { get; set; }
        public string difficultyLevel { get; set; }
        public string correctAnswers { get; set; }
        public string positivePoints { get; set; }
        public string negativePoints { get; set; }
        public List<QuizOptions> options { get; set; } = new List<QuizOptions>();
    }

    public class QuizOptions
    {
        public int optionNo { get; set; }
        public string optionText { get; set; }
    }


    public class participantAnswer
    {
        public int questionNo { get; set; }
        public bool isCorrect { get; set; }
        public List<int> participantAnswerData { get; set; } = new List<int>();
    }

        public class VideoDetailedSummary
    {
        public int activityId { get; set; }
        public int userId { get; set; }
        public string userFullName { get; set; }
        public string userName { get; set; }
        public string userStatus { get; set; }
        public string Email { get; set; }
        public int NumberofViews { get; set; }
        public DateTime? lastViewedDate { get; set; }
        public bool hasCompleted { get; set; }
        public DateTime? completionDate { get; set; }
        public object interactiveQuestions { get; set; }
        public List<IDictionary<string, Object>> userDefinedFields { get; set; }
    }

    public class userMetaData
    {
        public int answer { get; set; }
        public bool isCorrect { get; set; }
        public bool isRewatched { get; set; }
    }

    public class GroupByQuestionCollection
    {
        public int id { get; set; }
        public string userMetaData { get; set; }
        public int userId { get; set; }
    }
    public class QuestionDefinition
    {
        public string questionObject { get; set; }
    }
    public class QuestionObject
    {
        public string instructions { get; set; }
        public QuestionDetails question { get; set; }
        [JsonIgnore]
        public string options { get; set; }
    }

    public class QuestionDetails
    {
        public string itemText { get; set; }

    }

    public class groupByQuestion
    {
        public int quesionId { set; get; }
        public IEnumerable<IGrouping<int, InteractiveUserResponseData>> metadata;
    }

    public class groupByStudent
    {
        public int studentId { set; get; }
        public IEnumerable<IGrouping<int, InteractiveUserResponseData>> metadata;
    }

    public class InteractiveUserResponseData
    {
        public InteractiveUserResponseData()
        {
        }
        
        public int userId { set; get; }

        public String userMetaData { set; get; }
        public int questionId { set; get; }

    }

    public class VideoActivityViewDetails
    {
        public int activityId { get; set; }
        public int viewedCount { get; set; }
    }

    public class ExportDocumentAnalytics : FileDetail
    {
        public int activityId { get; set; }
        public string workSheetName { get; set; }
        public Dictionary<string, string> summary { get; set; } = new Dictionary<string, string>();
        public int timezoneOffsetInMins { get; set; }
        public List<ExcelField> excelColumns { get; set; }
    }

}