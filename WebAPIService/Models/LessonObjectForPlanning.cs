using System;
using System.Collections.Generic;
using DisprzCommonLibrary.Models.Enums;
using Microsoft.SqlServer.Server;
using WebApiService.AppClasses.Enums;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;
using WebApiService.DTOs.K12;
using BatchWithCreatedOn = WebApiService.DTOs.K12.BatchWithCreatedOn;

namespace WebApiService.Models
{

    public class LessonPlanningCollection
    {
        public List<TeacherBatchInfo> sharedToBatches;

        /*public List<LessonObject> lessons { set; get; } */
        public List<TeacherBatchInfo> batches { set; get; }
        public List<TeacherBatchInfo> CanShareLessonToBatches { set; get; }
    }


    public class LessonObject
    {
        public int lessonId { set; get; }
        public string lessonName { set; get; }
        public int seq { set; get; }
        public bool isMasterLesson { set; get; }
    }

    public class LessonToAdd
    {
        public int courseId { set; get; }
        public string lessonName { set; get; }
        public bool isMasterLesson { set; get; }
    }

    public class LessonTopic
    {
        public int topicId { set; get; }
        public string topicName { set; get; }
        public int topicSequence { set; get; }
        public List<TopicObjective> objectives { set; get; } = new List<TopicObjective>();
        public List<TopicResource> resources { set; get; } = new List<TopicResource>();
        public List<LessonTopicItem> topicItems { get; set; } = new List<LessonTopicItem>();
        public List<int> launchedActivityPlanIds { set; get; }
        public bool isPersonalized { set; get; }
    }

    public class TopicObjective
    {
        public int objectiveId { set; get; }
        public string objectiveDescription { set; get; }
    }
    public class TopicObject : LessonTopic
    {
        public List<ClassActivityObjectResponse> activities { set; get; }
    }

    public class TopicBatchesForLesson
    {
        public List<TopicObject> topics { set; get; }
        public List<TeacherBatchInfo> batches { set; get; }
    }

    public class TopicToAdd
    {
        public int lessonId { set; get; }
        public int courseId { set; get; }
        public string topicName { set; get; }
    }

    public class LiveClassCreationRequest
    {
        public string className { set; get; }
        public string userName { set; get; }
        public int userId { get; set; }
        public string userPreferredLanguage { get; set; }
        public int entityType { get; set; }
        public string userEmail { get; set; }
        public string displayName { set; get; }
        public string dbPointer { set; get; } 
        public bool isAVRequired { set; get; }
        public int surveyTemplateId { get; set; }
        public DateTime scheduledDate { get; set; }
        public string logoIdentifier { get; set; }
        public int durationinMinutes { get; set; } = 60;
        public bool canExtend { get; set; } = true;
        public object canRecord { get; set; } = true; 
        public object sessionId { get; set; }
        public MoocPartners liveModuleProvider { get; set; }
        public string providerMeetingId { get; set; }
        public bool isRecurring { get; set; }
    }

    public class ClassDetails : LiveClass
    {
        public int planItemId { set; get; }
        public string metaData { set; get; }
    }

    public class ActivityClassToAdd
    {
        public int lessonId { set; get; }
        public int topicId { set; get; }
        public string className { set; get; }
        public int courseId { set; get; }
        public int lesssonId { set; get; }
        public int activityType { set; get; }
        public string activityName { set; get; }
        public int itemType { set; get; }
        public string metaData { set; get; }
        public int itemId { set; get; }
        public string groupName { set; get; }
        public int sequenceNumber { set; get; }
        public List<int> succeedingTopicItemIds { set; get; }
    }

    public class ActivityDetails
    {
        public int activityId { set; get; }
        public int planItemId { set; get; }
    }

    public class ObjectiveToAdd : TopicObjective
    {
        public int topicId { set; get; }
    }

    public class ClassActivityObjectResponse
    {
        public int id { set; get; }
        public string title { set; get; }
        public int type { set; get; }
        //  for ordering
        public int seq { set; get; }

        public string metaInformation { set; get; }

        public int? activityVolume { set; get; }
        public int planItemId { set; get; }

        public int liveSessionId { set; get; }
        public bool isLaunched { set; get; }

        public int completionCount { set; get; }
        public string groupName { set; get; }
    }

    public class LaunchActivityRequest
    {
        public int batchId { set; get; }
        public int planItemId { set; get; }
        public int activityId { set; get; }
        public DateTime? dueDateForActivityLaunch { set; get; }
        public DateTime? availableFromDate { set; get; }
    }

    public class LessonLevelActivityLaunchRequest : LaunchActivityRequest
    {
        public int lessonId { set; get; }
        public List<int> selectedBatchIds { set; get; }
    }

    public class LessonLevelActivityLaunchResponse : LaunchActivityRequest
    {
        public int topicId { set; get; }
    }

    public class TeacherBatchInfo : BatchWithCreatedOn
    {
        public int size { set; get; }
        public int sharePermission { set; get; }
    }

    public class LessonDetails
    {
        public ProgramInfo program { get; set; }
        public CourseEntity courseData { set; get; }
        public List<LessonObject> lessons { set; get; } = new List<LessonObject>();
        public AppLevelRole userRoleInfo { get; set; }
        public int batchId { get; set; }
    }

    public class LessonTopicDetails
    {
        public List<TeacherBatchInfo> batches { set; get; } = new List<TeacherBatchInfo>();
        public List<LessonTopic> topics { set; get; } = new List<LessonTopic>();
        public SurveyTemplate lessonFeedback { get; set; }
    }

    public class BatchLevelExecutionData
    {
        public int batchId { get; set; }
        public List<LessonTopicItem> topicItems { get; set; } = new List<LessonTopicItem>();
    }

    public class TopicLevelExecutionData
    {
        public int topicId { set; get; }
        public List<BatchLevelExecutionData> topicExecutionData { set; get; }
    }


    class userComparartor : IEqualityComparer<User>
    {
        public bool Equals(User x, User y)
        {
            if (x.UserId == y.UserId)
                return true;

            return false;
        }

        public int GetHashCode(User obj)
        {
            return obj.UserId.GetHashCode();
        }

    }

    public class LessonAnalyticsData
    {
        public int batchId { get; set; }
        public string batchName { set; get; }
        public List<User> batchTeachers { get; set; }
        public int size { set; get; }
        public List<LessonTopicItem> topicItems { get; set; } = new List<LessonTopicItem>();
    }


    class BatchComparator : IEqualityComparer<TeacherBatchInfo>
    {
        public bool Equals(TeacherBatchInfo x, TeacherBatchInfo y)
        {
            if (x.batchId == y.batchId)
                return true;

            return false;
        }

        public int GetHashCode(TeacherBatchInfo obj)
        {
            throw new NotImplementedException();
        }
    }

    public class TopicResource
    {
        public int resourceId { get; set; }
        public int resourceType { get; set; } = 1; // Default type is WEBLINK
        public string resourceDescription { get; set; }
    }

    public class TopicResourceSaveRequest : TopicResource
    {
        public int topicId { get; set; }
    }

}