using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Policy;
using System.Web;
using WebApiService.DbModels;
using WebApiService.DTOs.K12;

namespace WebApiService.DTOs.GradeBook
{
    public class GradebookEntity
    {
        public string name { set; get; }
        public int courseId { set; get; }
        public int gradebookId { set; get; }
        public int status { set; get; }
        public DateTime? lastRunOn { set; get; }
        public List<BatchInfo> batches { set; get; }
        public List<int> activityIds { set; get; }
        public bool isCertificatePublished { get; set; }
        public DateTime? certificatePublishedOn { get; set; }

        public List<GradebookComponent> componentListing { set; get; }

    }

    public class GradebookComponent
    {

        public int gradebookId { set; get; }
        public int componentKey { set; get; }
        public int componentId { set; get; }
        public int componentType { set; get; }
        public double weightage { set; get; }
        public string name { set; get; }
        public double maxPoint { set; get; }
        public string metaData { set; get; }
        public int batchId { set; get; }
        public int parentComponentId { set; get; }
        public GradebookComponentInfo componentInfo { set; get; }

        public bool isActivity()
        {
            return this.componentType == (int)GradebookComponentTypes.HOMEACTIVITY;
        }

        public bool isLiveClass()
        {
            return this.componentType == (int)GradebookComponentTypes.LIVECLASSASSESMENT;
        }

        public bool isCustomActivity()
        {
            return this.componentType == (int)GradebookComponentTypes.CUSTOMACTIVITY ||
                this.componentType == (int)GradebookComponentTypes.CUSTOMWITHSUBCOMPONENT;
        }

    }

    public class GradebookComponentInfo
    {
        public int activityId { set; get; }

        public int activityType { set; get; }
        public string activityName { set; get; }
        public string metaData { set; get; }
        public object activityInfo { set; get; }

        public int lessonId { set; get; }
        public string lessonName { set; get; }
    }

    public class GradebookLiveClassComponentInfo
    {
        public int liveClassId { set; get; }
        public string className { set; get; }
        public string metaData { set; get; }
        public int activityId { get; set; }
        public string activityName { get; set; }
        public int lessonId { set; get; }
        public string lessonName { set; get; }
        public int moduleId { get; set; }

    }

    public class StudentGradebookRecord
    {
        public int studentId { set; get; }
        public string firstName { set; get; }
        public string lastName { get; set; }
        public string name { get; set; }
        public int batchId { set; get; }
        public string batchName { set; get; }
        public string studentUserName { get; set; }
        public int componentId { get; set; }
        public List<StudentGradebookComponentScore> studentScores { set; get; } = new List<StudentGradebookComponentScore>();
    }

    public class LiveClassQuizMaxScore
    {
        public double maxPoints { get; set; }
    }
    public class StudentGradebookComponentScore : GradebookComponent
    {
        public double? score { set; get; }
        public string scoreMetaData { set; get; }
        public string activityMetaData { get; set; }
        public bool isLiveQuiz { set; get; } = false;
    }

    public class GradeBookAssignmentDataObject
    {
        public int User_Id { get; set; }
        public string User_Response_MetaData { get; set; }
        public int Question_Context_Id { get; set; }
    }

    public class GradeBookQuizDataObject
    {
        public Quiz_Participants quizParticipants { get; set; }
        public Quiz_Participant_Answers quizParticipantsAnswer { get; set; }
        public Quiz_Question_Objects quizQuestionObject { get; set; }
    }

    public class GradeBookLiveClassQuizDataObject
    {
        public QuizParticipants quizParticipant { get; set; }
        public QuizParticipantAnswer quizParticipantAnswer { get; set; }
    }

    public class QuizParticipants
    {
        public int quizId { get; set; }
        public int participantId { get; set; }
        public int status { get; set; }
        public int timeTaken { get; set; }
        public System.DateTime updatedOn { get; set; }
        public string userName { get; set; }

    }

    public class QuizParticipantAnswer
    {
        public int quizId { get; set; }
        public int participantId { get; set; }
        public int questionNo { get; set; }
        public int answer { get; set; }
        public bool isCorrect { get; set; }
        public int status { get; set; }
        public string participantUserName { get; set; }
        public string workings { get; set; }
        public System.DateTime updatedOn { get; set; }
    }


    public class CertificatePublishRequest
    {
        public int gradeBookId { get; set; }
        public List<StudentGradeObject> studentGradeList { get; set; } = new List<StudentGradeObject>();
    }

    public class StudentGradeObject
    {
        public int studentId { get; set; }
        public string gradeValue { get; set; }
    }

    public class GradebookConfig
    {
        public int fieldIdForBatch { get; set; }
        public List<dynamic> gradeConfiguration { get; set; }
    }

    public class CertificatePublishedNotificationData
    {
        public int userId { get; set; }
        public string learnerFirstName { get; set; }
        public string learnerLastName { get; set; }
        public string courseName { get; set; }
        public string emailId { get; set; }
        public string certificateUrl { get; set; }
    }

    public enum GradebookComponentTypes
    {
        HOMEACTIVITY = 1,
        CUSTOMACTIVITY = 2,
        CLASSACTIVITY = 3,
        CUSTOMWITHSUBCOMPONENT = 4,
        LIVECLASSASSESMENT = 5
    }

    public enum GradebookStatus
    {
        DRAFT = 1,
        PUBLISHED = 2
    }
}