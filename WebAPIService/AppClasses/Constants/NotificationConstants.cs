using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;

namespace WebApiService.AppClasses.Constants
{
    public class NotificationConstants
    {
        public const string ADDED_TO_SKILLNAME = "You have been added to the Competency - {0}";

        public const string MODULE_PUBLISHED = "Micro-learning Program {0} has been published";

        public const string LIVE_MODULE_SCHEDULED = "A Webinar Program {0} has been scheduled {1}";

        public const string BUZZ_FEED_NEWPOST = "You have a new posting on Buzz Feed {0} by {1} {2}";

        public const string BUZZPOST_COMMENT = "{0} {1},{2} {3} and {4} more commented on a post in your Buzz Feed.";

        public const string TWOPERSONS_BUZZPOST_COMMENT = "{0} {1} and {2} {3} commented on a post in your Buzz Feed.";

        public const string ONEPERSON_BUZZPOST_COMMENT = "{0} {1} commented on a post in your Buzz Feed.";

        public const string REPLIED_TO_BUZZPOST = "{0} {1},{2} {3} and {4} more replied on a post in your Buzz Feed.";

        public const string TWO_PERSONS_REPLIED_TO_BUZZPOST = "{0} {1} and {2} {3} replied on a post in your Buzz Feed.";

        public const string ONE_PERSON_REPLIED_TO_BUZZPOST = "{0} {1} replied on a post in your Buzz Feed.";

        public const string LESSON_SHARED_NOTIFICATION = "Lesson on {0}, under {1} has been shared with you to deliver for {2}.";

        public const string STUDENT_ACTIVITY_LAUNCH_NOTIFICATION = "A new activity '{0}' has been assigned to you under {1}.";

        public const string STUDENT_ACTIVITY_LAUNCH_NOTIFICATION_WITH_ACTIVITYTYPE = "A new {0} '{1}' has been assigned to you under {2}.";

        public const string LIVE_MODULE_STARTED = "Webinar Program on {0} has started";

        public const string CLASSROOM_INVITED_NOTIFICATION = "You have been invited to the Instructor-led Program - \"{0}\"";

        public const string CLASSROOM_COMPLETED_NOTIFICATION = "Instructor-led Program - {0} - has been completed. Please take the survey now.";

        public const string CLASSROOM_INSTRUCTOR_INVITE_NOTIFICATION = "You have been added as an instructor for the Instructor-led Program - \"{0}\"";

        public const string CLASSROOM_INSTRUCTOR_BATCH_CHANGE_NOTIFICATION = "Changes have been made to the batch, for which you are an instructor, under the Instructor-led Program - \"{0}\"";

        public const string CLASSROOM_LEARNER_BATCH_CHANGE_NOTIFICATION = "Changes have been made to your batch, under the Instructor-led Program - \"{0}\"";

        public const string CLASSROOM_INSTRUCTOR_BATCH_DELETE_NOTIFICATION = "The batch in which you are an instructor, under the Instructor-led Program - \"{0}\" - has been deleted";

        public const string CLASSROOM_LEARNER_BATCH_DELETE_NOTIFICATION = "Your batch under the Instructor-led Program - \"{0}\" - has been deleted ";

        public const string CLASSROOM_LEARNER_STATUS_CHANGE_NOTIFICATION = "Your status has changed from {0} to {1}, on your batch under the Instructor-led Program - \"{2}\"";

        public const string CLASSROOM_LEARNER_BATCH_AVAILABLE_NOTIFICATION = "There are batches available for the Instructor-led Program - \"{0}\" - you are waitlisted in.";

        public const string CLASSROOM_PUBLISHED_IN_SKILL = "AN ILT - {0} has been published under {1}";

        public const string IDAP_SUBMITTED = "{0} {1} an IDAP for your Approval";

        public const string IDAP_APPROVED = "{0} {1} your IDAP";

        public const string IDAP_STATUS_UPDATED = "Your {0}: {1} updated a status comment on IDAP: {2}";

        public const string TEAM_INVITE = "You have been invited to join {0}";

        public const string TEAM_REQUEST = "{0} has requested to join your team {0}";

        public const string TEAM_ADD = "You have been added as a member to the team {0}";

        public const string TEAM_REJECT = "You have been rejected as a member to the team {0}";

        public const string JOURNEY_SUBMITTED = "{0} has {1} a journey {2} for your approval.";

        public const string JOURNEY_STATUS_UPDATE = "{0} has {1} your journey {2}";

        public const string JOURNEY_ASSIGNED = "{0} has assigned a journey \"{1}\" to you";

        public const string ASSIGNMENT_SIBMITTED_MORE = "{0} {1},{2} {3} and {4} more submitted the Assignment.";

        public const string ASSIGNMENT_SIBMITTED_TWO = "{0} {1} and {2} {3} submitted the Assignment.";

        public const string ASSIGNMENT_SIBMITTED = "{0} {1} submitted the Assignment.";

        public const string NOMINATION_INVITE = "You are invited to nominate yourself for - {0}";

        public const string SP_DUE_DATE_CHANGE = "Due date for the Program {0} has been changed to {1}.";

        public const string SP_PROGRESS_RESET = "Your progress on {0} has been reset. Please attempt it again.";

        public const string SP_UNENROLL = "You have been un-enrolled from {0}";




        public const string SKILLAREA_URL = "/skillarea/{0}";

        public const string MODULE_URL = "/module/{0}";

        public const string INSTRUCTOR_CLASSROOM_URL = "/module/classroom/{0}/{1}";

        public const string LEARNER_SKILL_URL = "/skill/{0}/1/1";

        public const string BUZZ_URL = "/programs/{0}/buzz/{1}";

        public const string ENTITY_URL = "/course/{0}/{1}";

        public const string LESSON_URL = "/course/{0}/{1}/{2}";

        public const string IDAP_URL = "/idapjourney/{0}/{1}";

        public const string IDAP_USER_URL = "/idapjourney";

        public const string TEAM_URL = "/teams/{0}";

        public const string JOURNEY_MANAGER_URL = "/journey/{0}/{1}";

        public const string JOURNEY_STATUS_URL = "/learnerjourney/{0}/1";

        public const string JOURNEY_ASSIGNED_URL = "/l/landingpage";
        public const string JOURNEY_URL = "/l/landingpage/fullscreen/developmentPlan/{0}/{1}";

        public const string NOMINATION_URL = "/landingpage/{0}";

        public const string TRAINER_LIVE_MODULE_URL = "/module/create/{0}/{1}";


        public const string DOCUMENT = "Document";

        public const string QUIZ = "Quiz";

        public const string VIDEO = "Video";

        public const string INTERACTIVE = "Interactive";

        public const string YOUTUBEVIDEO = "Youtube Video";

        public const string WEBLINK = "Weblink";

        public const string ASSIGNMENT = "Assignment";

        public const string FLASHCARDS = "Flash Cards";

        public const string NOTIFICATIONS_COUNT_FOR_USER_API_URL = "currentuser/notifications/count";

        public const string NOTIFICATIONS_FOR_USER_API_URL = "currentuser/notifications";

        public const string NOTIFICATIONS_API_URL = "notifications";
    }
}