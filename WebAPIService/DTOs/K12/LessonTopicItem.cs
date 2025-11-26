using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.DbModels;
using WebApiService.DTOs.Common;
using WebApiService.DTOs.Corporate;

namespace WebApiService.DTOs.K12
{
    public class LessonTopicItem
    {
        public int topicId { get; set; }
        public int topicItemId { get; set; }
        //Above two properties will be used to iterate the object

        public int planItemId { get; set; }
        public int topicItemType { get; set; }
        public int topicItemSequence { get; set; }
        public bool isLaunched { get; set; }
        public bool isCompleted { get; set; } // Pertains to in-class activity
        public string itemMetaData { get; set; }
        public int completionCount { get; set; }

        // Points to HomeActivity / LearnerHomeActivity or LiveClass based on value of itemType
        public object topicItem { get; set; }

        public int liveSessionId { set; get; }

        public DateTime launchedOn { set; get; }
        public string groupName { set; get; }
        public bool isPersonalized { set; get; }

        public DateTime? dueDate { set; get; }

        public DateTime? availableFromDate { set; get; }
    };

    public class HomeActivity : ModuleActivity
    {
        // Nothing extra here
    }

    public class LearnerHomeActivity : LearnerModuleActivity
    {
        public DateTime? dueDate { set; get; }
        public DateTime? availableFromDate { set; get; }
    }

    public class InclassActivity : LearnerModuleActivity
    {
    }

    public class LiveClass
    {
        public int classId { get; set; }
        public int liveSessionId { get; set; }
        public string classDescription { get; set; }
        public bool isMasterCopy { get; set; }
        public string prepareUrl { get; set; }
    }

    public class LiveClassJoiningDetails
    {
        public int sessionId { get; set; }
        public string programName { get; set; }
        public string courseName { get; set; }
        public string batchName { get; set; }
        public string lessonName { get; set; }
        public string topicName { get; set; }
        public string liveClassName { get; set; }
        public string liveClassUrl { get; set; }
        public List<User> batchTeachers { get; set; }
        public string teacherName { get; set; }
        public int batchId { get; set; }
        public bool canJoinLiveClass { get; set; } = true;
    }

    public class LearnerLiveClass : LiveClass
    {
        public DateTime attendedOn { get; set; }
        public DateTime commencedOn { set; get; }
        public bool didAttend { set; get; }
        public string classUrl { set; get; }
        public string scheduleMetaData { set; get; }
    }
}