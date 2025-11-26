using DisprzCommonLibrary.Models.Enums;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using WebApiService.AppClasses.Enums;
using WebApiService.DbModels;
using WebApiService.DTOs.Corporate;

namespace WebApiService.DTOs.Notification
{
    public abstract class NotificationEventData
    {
        [JsonIgnore]
        public abstract NotificationEventTypes eventType { get; }

        public int programId { get; set; }

        public string skillImageUrl { get; set; }
        public int moduleCourseType { get; set; }

        public void PrepareAndInsertNotifications<T>(List<int> userIds, int entityId, string dbPointer, string accessTokenString) where T : NotificationEventData
        {
            var eventData = JsonConvert.SerializeObject(this);

            var notifications = new List<Notifications>();

            foreach (var userId in userIds)
            {
                var notification = new Notifications()
                {
                    User_Id = userId,
                    Event_Type = (int)this.eventType,
                    Event_Data = eventData,
                    Entity_Id = entityId,
                    Updated_On = DateTime.UtcNow
                };
                notifications.Add(notification);
            }

            (new NotificationService()).Insert(dbPointer, notifications, accessTokenString);
        }

    }

    public class LearnerInsertToSkillEventData : NotificationEventData
    {

        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.LEARNERADDEDTOSKILL;
            }
        }

        public string skillName { get; set; }

    }

    public class SelfpacedPublishedEventData : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.SELFPACEDPUBLISHED;
            }
        }

        public string moduleName { get; set; }

        public string skillName { get; set; }
    }

    public class LiveModuleScheduledEventData : SelfpacedPublishedEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.LIVESCHEDULED;
            }
        }

        public DateTime scheduledDate { get; set; }
    }


    public class MoocModulePublishedEventData : SelfpacedPublishedEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.MOOC_MODULE_PUBLISHED;
            }
        }
        public int moocPartnerId { get; set; }
        public bool isHostedModule { get; set; }
    }

    public class LiveModuleStartedEventData : SelfpacedPublishedEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.LIVEMODULESTARTED;
            }
        }

        public int moduleId { get; set; }
        public int lessonId { get; set; }
        public string metaData { get; set; }
        public string joinSessionBaseUrl { get; set; }
    }

    public class BuzzpostCreatedEventData : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.BUZZCREATED;
            }
        }

        public string firstName { get; set; }

        public string lastName { get; set; }

        public string skillName { get; set; }
        public string moduleName { get; set; }
        public string moduleImageUrl { get; set; }
        public string buzzPostText { get; set; }
        public int buzzpostTypeId { get; set; }
        public string buzzTypeName { get; set; }
    }

    public class TeamInviteEventData : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.INVITED_TO_TEAM;
            }
        }

        public int teamId { get; set; }

        public string teamName { get; set; }
        public string teamOwner { get; set; }
    }


    public class TeamRequestToJoinEventData : TeamInviteEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.REQUESTED_TO_JOIN_TEAM;
            }
        }

        public string memberName { set; get; }
    }

    public class MemberAcceptedToTeamEventData : TeamInviteEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.MEMBER_ACCEPTED_TO_TEAM;
            }
        }
    }
    public class MemberRejectedToTeamEventData : TeamInviteEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.MEMBER_REJECTED_TO_TEAM;
            }
        }
    }
    public class BuzzpostCommentedEventData : NotificationEventData
    {
        public BuzzpostCommentedEventData()
        {
            names = new List<BuzzUserEventData>();
        }

        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.BUZZCOMMENTED;
            }
        }

        public List<BuzzUserEventData> names { get; set; }

        public string skillName { get; set; }
        public string moduleName { get; set; }
        public string moduleUrl { get; set; }


        public int buzzPostId { get; set; }
        public int buzzpostTypeId { get; set; }
        public string buzzTypeName { get; set; }

    }

    public class BuzzpostRepliedEventData : BuzzpostCommentedEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.BUZZREPLIED;
            }
        }

    }

    public class HomeActivityLaunchedEventData : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.HOMEACTIVITYLAUNCHED;
            }
        }

        public int lessonId { get; set; }
        public string lessonName { get; set; }

        public string topicName { get; set; }

        public string activityName { get; set; }

        public int activityType { get; set; }

        public int batchId { get; set; }

        public int courseId { get; set; }
        public string teacherName { get; set; }

        public string courseName { get; set; }
    }

    public class LessonSharedEventData : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.LESSONPLAN_SHARED;
            }
        }
        public string batchName { get; set; }

        public string lessonName { get; set; }

        public int batchId { get; set; }

        public int courseId { get; set; }

        public string courseName { get; set; }
    }

    public class BuzzUserEventData
    {
        public int userId { get; set; }

        public string firstName { get; set; }

        public string lastName { get; set; }
    }

    public class ClassroomInvitedata : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_INVITED;
            }
        }
        public int moduleId { get; set; }
        public int skillId { get; set; }
        public string moduleName { get; set; }
        public string skillName { get; set; }
        public string programName { get; set; }
        public int moduleType { get; set; }
        public string status { get; set; }
    }
    public class ClassroomBatchCompletedEventData : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_BATCH_COMPLETED;
            }
        }
        public int moduleId { get; set; }
        public string moduleName { get; set; }
        public string skillName { get; set; }
    }

    public class ClassroomInstructorBatchDetailChanged : ClassroomInvitedata
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_INSTRUCTOR_BATCH_DETAIL_CHANGED;
            }
        }
    }

    public class ClassroomLearnerBatchDetailChanged : ClassroomInvitedata
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_LEARNER_BATCH_DETAIL_CHANGED;
            }
        }
    }

    public class ClassroomEnrollmentStateChange : ClassroomInvitedata
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_ENROLLMENT_CHANGED;
            }
        }
        public string fromStatus { get; set; }
        public string toStatus { get; set; }
    }

    public class QuizResultUpdatedEvantData : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get { return NotificationEventTypes.QUIZ_RESULT_UPDATED; }
        }

        public string moduleName { get; set; }
    }


    public class ClassroomInstructorInvite : ClassroomInvitedata
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_INSTRUCTOR_INVITED;
            }
        }
        public string batchDate { get; set; }
    }


    public class ClassroomInstructorBatchDeleted : ClassroomInvitedata
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_INSTRUCTOR_BATCH_DELETED;
            }
        }
    }

    public class ClassroomLearnerBatchDeleted : ClassroomInvitedata
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_LEARNER_BATCH_DELETED;
            }
        }
    }

    public class ClassroomBatchSpaceAvailable : ClassroomInvitedata
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_BATCH_SPACE_AVAILABLE;
            }
        }
    }

    public class ClassroomModuleBatchAuthor : ModuleBatch
    {
        public string moduleAuthorUserName { get; set; }
        public int moduleAuthorUserId { get; set; }
    }

    public class ClassroomPublishedInSkill : ClassroomInvitedata
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_PUBLISHED_IN_SKILL;
            }
        }

        public string moduleDescription { get; set; }
        public string moduleImageUrl { get; set; }
        public int batchId { get; set; }
        public string batchName { get; set; }
        public DateTime batchStartDate { get; set; }
        public DateTime batchEndDate { get; set; }
        public string venue { get; set; }
        public string instructors { get; set; }
    }

    public class ClassroomNominationBatchNotification : ClassroomPublishedInSkill
    {
        public string registrationClosingDate { get; set; }
        /// <summary>
        /// To convert the date into user preferred language
        /// </summary>
        public DateTime? registrationClosingDateTime { get; set; }
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.CLASSROOM_NOMINATION_PUBLISHED;
            }
        }
    }


    public class JourneySubmitted : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.JOURNEY_SUBMITTED;
            }
        }
        public int journeyId { get; set; }
        public string journeyName { get; set; }
        public int userId { get; set; }
        public string userName { get; set; }
        public string journeyStatus { get; set; }
    }


    public class JourneyStatusUpdated : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.JOURNEY_STATUS_UPDATED;
            }
        }
        public int journeyId { get; set; }
        public string journeyName { get; set; }
        public int managerId { get; set; }
        public string managerName { get; set; }
        public string journeyStatus { get; set; }
    }

    public class JourneyRevokePoints : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.JOURNEY_REVOKE_POINTS;
            }
        }
        public int journeyId { get; set; }
        public string journeyName { get; set; }
        public int userId { get; set; }
        public int enrollmentType { get; set; }
    }

    public class JourneyAssigned : JourneyStatusUpdated
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.JOURNEY_ASSIGNED;
            }
        }
    }

    public class JourneyComplete : JourneyStatusUpdated
    {
        public override NotificationEventTypes eventType
        {
            get { return NotificationEventTypes.JOURNEY_COMPLETED; }
        }
        public decimal points { get; set; }
    }

    public class JourneyUnassinedAssigned : JourneyStatusUpdated
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.JOURNEY_UNASSIGNED;
            }
        }
    }
    public class journeyOjtAssigned : JourneyStatusUpdated
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.OJT_MENTOR_ALLOCATION;
            }
        }
    }

    public class IDAPSubmitted : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.IDAP_JOURNEY_SUBMITTED;
            }
        }
        public int userId { get; set; }
        public int journeyId { get; set; }
        public string userName { get; set; }
        public string userFullName { get; set; }
        public int status { get; set; }
    }

    public class IDAPApproved : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.IDAP_JOURNEY_APPROVED;
            }
        }
        public int userId { get; set; }
        public int idapStatus { get; set; }
        public int journeyId { get; set; }
        public string userName { get; set; }
        public string userFullName { get; set; }
    }


    public class IDAPStatusUpdate : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.IDAP_JOURNEY_STATUS_UPDATED;
            }
        }
        public int userId { get; set; }
        public int receivingUserId { get; set; }
        public string userName { get; set; }
        public string userFullName { get; set; }
        public int updatedUserType { get; set; }
        public string statusText { get; set; }
        public int idapJourneyId { get; set; }
    }


    public class ModuleProgressResetEventData : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.MODULE_PROGRESS_RESET;
            }
        }
        public int moduleId { get; set; }
        public int skillId { get; set; }
        public string moduleName { get; set; }
        public string skillName { get; set; }
        public DateTime dueDate { get; set; }
    }

    public class ModuleDueDateChangeEventData : ModuleProgressResetEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.MODULE_DUEDATE_CHANGE;
            }
        }
    }

    public class ModuleUnEnrollEventData : ModuleProgressResetEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.MODULE_UNENROLL;
            }
        }
    }

    public class AssignmentSubmissionData : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.ASSIGNMENT_SUBMITTED;
            }
        }

        public AssignmentSubmissionData()
        {
            names = new List<BuzzUserEventData>();
        }
        public List<BuzzUserEventData> names { get; set; }
        public int lessonId { get; set; }
        public string lessonName { get; set; }
        public int courseId { get; set; }
        public int activityId { get; set; }
        public string activityName { get; set; }
        public string skillName { get; set; }
        public string programName { get; set; }
        public int moduleType { get; set; }
        public int contextType { get; set; }
    }

    public class JourneyUpdatedData : JourneyStatusUpdated
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.JOURNEY_UPDATED;
            }
        }
    }

    public class AssignmentReopenedData : AssignmentSubmissionData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.ASSIGNMENT_REOPENED;
            }
        }
    }

    public class AssignmentGradedData : AssignmentSubmissionData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.ASSIGNMENT_GRADED;
            }
        }
    }

    public class SelfpacedReminderEventData : SelfpacedPublishedEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.MODULE_REMINDER;
            }
        }
        public DateTime dueDate { get; set; }
    }

    public class MoocModuleReminderEventData : SelfpacedPublishedEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.MOOC_MODULE_REMINDER;
            }
        }
        public int moocPartnerId { get; set; }
        public bool isHostedModule { get; set; }
    }

    public class InteractivePPTConversionCompletedEventData : NotificationEventData
    {
        public override NotificationEventTypes eventType
        {
            get
            {
                return NotificationEventTypes.INTERACTIVE_PPT_TO_HTML_CONVERSION_COMPLETED;

            }
        }

        public int activityId { get; set; }
        public string activityName { get; set; }
        public string skillName { get; set; }
        public int skillId { get; set; }
        public int moduleId { get; set; }
        public int moduleType { get; set; }
        public string moduleName { get; set; }
        public int programId { get; set; }
        public string programName { get; set; }
        public int contextType { get; set; }
        public string imageUrl { get; set; }
        public int lessonId { get; set; }
        public int courseId { get; set; }
    }
}