using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using Newtonsoft.Json;
using WebApiService.AppClasses.Enums;
using WebApiService.DbModels;
using WebApiService.DTOs.Notification;
using WebApiService.Models.UserSession;
using WebApiService.AppClasses.Constants;
using WebApiService.DTOs.MyJourney;
using WebApiService.AppClasses.Helpers;
using System.Text;
using DisprzCommonLibrary.Models.Enums;

namespace WebApiService.DTOs.Admin.UserDeviceNotification
{
    public class UserDeviceNotificationBuilder
    {
        public static UserDeviceNotificationDisplay buildDeviceNotification(NotificationDTO notifitcationDTOData, string notificationEventData, Skilltron_ClientConnection clientDb)
        {
            var eventType = (NotificationEventTypes)notifitcationDTOData.eventType;
            var notificationMsg = new UserDeviceNotificationDisplay
            {
                notificationDTO = notifitcationDTOData
            };
            var terminologyJson = (from organizationInformation in clientDb.Organization_Information select organizationInformation.Terminology_Information).FirstOrDefault();
            TerminologyMaster terminologyMaster = new TerminologyMaster { terminologyJSON = terminologyJson };
            terminologyMaster.init();
            dynamic eventData = null;
            string language = "en";
            switch (eventType)
            {
                case NotificationEventTypes.LEARNERADDEDTOSKILL:
                    eventData = JsonConvert.DeserializeObject<LearnerInsertToSkillEventData>(notificationEventData);
                    notificationMsg.message =
                        string.Format(terminologyMaster.curateText("You have been added to the {term_skill_short_1} - {0}", language), eventData.skillName);
                    break;
                case NotificationEventTypes.LIVESCHEDULED:
                    // Get timezone and convert schedule date
                    eventData = JsonConvert.DeserializeObject<LiveModuleScheduledEventData>(notificationEventData);
                    notificationMsg.message =
                        string.Format(terminologyMaster.curateText("A {term_live_module_1} {0} has been scheduled on {1}", language), eventData.moduleName, getDateTimeInClientTimeZone(clientDb, eventData.scheduledDate));
                    break;
                case NotificationEventTypes.SELFPACEDPUBLISHED:
                    eventData = JsonConvert.DeserializeObject<SelfpacedPublishedEventData>(notificationEventData);
                    notificationMsg.message =
                      string.Format(terminologyMaster.curateText("A {term_selfpaced_module_1} '{0}' has been assigned to you", language), eventData.moduleName);
                    break;
                case NotificationEventTypes.BUZZCREATED:
                    eventData = JsonConvert.DeserializeObject<BuzzpostCreatedEventData>(notificationEventData);
                    if (eventData.buzzpostTypeId > 1)
                    {
                        notificationMsg.message =
                             string.Format(terminologyMaster.curateText("You have a new posting on {0} {1} by {2} {3}", language), eventData.buzzTypeName, eventData.buzzPostText, eventData.firstName, eventData.lastName);
                    }
                    else
                    {
                        notificationMsg.message =
                             string.Format(terminologyMaster.curateText("You have a new posting on {term_buzz_1} {0} by {1} {2}", language), eventData.buzzPostText, eventData.firstName, eventData.lastName);
                    }
                    break;
                case NotificationEventTypes.BUZZREPLIED:
                    eventData = JsonConvert.DeserializeObject<BuzzpostRepliedEventData>(notificationEventData);
                    var users = eventData.names;
                    if (eventData.buzzpostTypeId > 1)
                    {
                        if (users.Count > 2)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1},{2} {3} and {4} more replied on your {5} post.", language), users[0].firstName, users[0].lastName, users[1].firstName, users[1].lastName, users.Count - 2, eventData.buzzTypeName);
                        }
                        else if (users.Count == 2)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1} and {2} {3} replied on your {4} post.", language), users[0].firstName, users[0].lastName, users[1].firstName, users[1].firstName, eventData.buzzTypeName);
                        }
                        else if (users.Count == 1)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1} replied on your {2} post.", language), users[0].firstName, users[0].lastName, eventData.buzzTypeName);
                        }
                    }
                    else
                    {
                        if (users.Count > 2)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1},{2} {3} and {4} more replied on your {term_buzz_1} post.", language), users[0].firstName, users[0].lastName, users[1].firstName, users[1].lastName, users.Count - 2);
                        }
                        else if (users.Count == 2)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1} and {2} {3} replied on your {term_buzz_1} post.", language), users[0].firstName, users[0].lastName, users[1].firstName, users[1].firstName);
                        }
                        else if (users.Count == 1)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1} replied on your {term_buzz_1} post.", language), users[0].firstName, users[0].lastName);
                        }
                    }
                    break;
                case NotificationEventTypes.BUZZCOMMENTED:
                    eventData = JsonConvert.DeserializeObject<BuzzpostCommentedEventData>(notificationEventData);
                    users = eventData.names;
                    if (eventData.buzzpostTypeId > 1)
                    {
                        if (users.Count > 2)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1},{2} {3} and {4} more commented on your {5} post.", language), users[0].firstName, users[0].lastName, users[1].firstName, users[1].lastName, users.Count - 2, eventData.buzzTypeName);
                        }
                        else if (users.Count == 2)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1} and {2} {3} commented on your {4} post.", language), users[0].firstName, users[0].lastName, users[1].firstName, users[1].firstName, eventData.buzzTypeName);
                        }
                        else if (users.Count == 1)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1} commented on your {2} post.", language), users[0].firstName, users[0].lastName, eventData.buzzTypeName);
                        }
                    }
                    else
                    {
                        if (users.Count > 2)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1},{2} {3} and {4} more commented on your {term_buzz_1} post.", language), users[0].firstName, users[0].lastName, users[1].firstName, users[1].lastName, users.Count - 2);
                        }
                        else if (users.Count == 2)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1} and {2} {3} commented on your {term_buzz_1} post.", language), users[0].firstName, users[0].lastName, users[1].firstName, users[1].firstName);
                        }
                        else if (users.Count == 1)
                        {
                            notificationMsg.message = string.Format(terminologyMaster.curateText("{0} {1} commented on your {term_buzz_1} post.", language), users[0].firstName, users[0].lastName);
                        }
                    }
                    break;
                case NotificationEventTypes.LESSONPLAN_SHARED:
                    eventData = JsonConvert.DeserializeObject<LessonSharedEventData>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("{term_lesson_1} on {0}, under {1} has been shared with you to deliver for {2}.", language), eventData.lessonName, eventData.courseName, eventData.batchName);
                    break;
                case NotificationEventTypes.HOMEACTIVITYLAUNCHED:
                    eventData = JsonConvert.DeserializeObject<HomeActivityLaunchedEventData>(notificationEventData);
                    notificationMsg.message =
                        $"A new activity '{eventData.activityName}' has been assigned to you under {eventData.courseName}";
                    break;
                case NotificationEventTypes.LIVEMODULESTARTED:
                    eventData = JsonConvert.DeserializeObject<LiveModuleStartedEventData>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("{term_live_module_1} on {0} has started", language), eventData.moduleName);
                    break;
                case NotificationEventTypes.CLASSROOM_INVITED:
                    eventData = JsonConvert.DeserializeObject<ClassroomInvitedata>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("You are invited to the {term_classroom_module_1}: {0}", language), eventData.moduleName);
                    break;
                case NotificationEventTypes.CLASSROOM_BATCH_COMPLETED:
                    eventData = JsonConvert.DeserializeObject<ClassroomBatchCompletedEventData>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("{term_classroom_module_1} {0} has been completed. Please take the survey now.", language), eventData.moduleName);
                    break;
                case NotificationEventTypes.INVITED_TO_TEAM:
                    eventData = JsonConvert.DeserializeObject<TeamInviteEventData>(notificationEventData);
                    notificationMsg.message = $"You have been invited to join {eventData.teamName}";
                    break;
                case NotificationEventTypes.CLASSROOM_LEARNER_BATCH_DELETED:
                    eventData = JsonConvert.DeserializeObject<ClassroomLearnerBatchDeleted>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("The batch you were enrolled in for {term_classroom_module_1} {0}, has been deleted", language), eventData.moduleName);
                    break;
                case NotificationEventTypes.CLASSROOM_INSTRUCTOR_BATCH_DELETED:
                    eventData = JsonConvert.DeserializeObject<ClassroomInstructorBatchDeleted>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("The batch you were an instructor in {term_classroom_module_1} {0}, has been deleted", language), eventData.moduleName);
                    break;
                case NotificationEventTypes.CLASSROOM_INSTRUCTOR_INVITED:
                    eventData = JsonConvert.DeserializeObject<ClassroomInstructorInvite>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("You have been added as an Instructor to the {term_classroom_module_1} - {0}", language), eventData.moduleName);
                    break;
                case NotificationEventTypes.CLASSROOM_INSTRUCTOR_BATCH_DETAIL_CHANGED:
                    eventData = JsonConvert.DeserializeObject<ClassroomInstructorBatchDetailChanged>(notificationEventData);
                    notificationMsg.message = $"Changes have been made to the batch you are an instructor in {eventData.moduleName}";
                    break;
                case NotificationEventTypes.CLASSROOM_LEARNER_BATCH_DETAIL_CHANGED:
                    eventData = JsonConvert.DeserializeObject<ClassroomLearnerBatchDetailChanged>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("Changes have been made to the batch you are enrolled in for {term_classroom_module_1} {0}", language), eventData.moduleName);
                    break;
                case NotificationEventTypes.CLASSROOM_ENROLLMENT_CHANGED:
                    eventData = JsonConvert.DeserializeObject<ClassroomEnrollmentStateChange>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("Your status has changed from {0} to {1} to the {term_classroom_module_1} {2}", language), eventData.fromStatus, eventData.toStatus, eventData.moduleName);
                    break;
                case NotificationEventTypes.CLASSROOM_BATCH_SPACE_AVAILABLE:
                    eventData = JsonConvert.DeserializeObject<ClassroomBatchSpaceAvailable>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("There are batches available for {0} {term_classroom_module_1}, you are waitlisted in", language), eventData.moduleName);
                    break;
                case NotificationEventTypes.JOURNEY_SUBMITTED:
                    eventData = JsonConvert.DeserializeObject<JourneySubmitted>(notificationEventData);
                    notificationMsg.message = $"{eventData.userName} has {eventData.journeyStatus} a journey {eventData.journeyName} for your approval.";
                    break;
                case NotificationEventTypes.JOURNEY_STATUS_UPDATED:
                    eventData = JsonConvert.DeserializeObject<JourneyStatusUpdated>(notificationEventData);
                    notificationMsg.message = $"{eventData.managerName} has {eventData.journeyStatus} your journey {eventData.journeyName}";
                    break;
                case NotificationEventTypes.JOURNEY_ASSIGNED:
                    eventData = JsonConvert.DeserializeObject<JourneyAssigned>(notificationEventData);
                    notificationMsg.message = $"{eventData.managerName} has assigned a journey {eventData.journeyName} to you";
                    break;
                case NotificationEventTypes.CLASSROOM_PUBLISHED_IN_SKILL:
                    eventData = JsonConvert.DeserializeObject<ClassroomPublishedInSkill>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("A {term_classroom_module_1} {0} has been published under {1}", language), eventData.moduleName, eventData.skillName);
                    break;
                case NotificationEventTypes.CLASSROOM_NOMINATION_PUBLISHED:
                    eventData = JsonConvert.DeserializeObject<ClassroomNominationBatchNotification>(notificationEventData);
                    notificationMsg.message = $"You are invited to nominate yourself for {eventData.moduleName}";
                    break;
                case NotificationEventTypes.IDAP_JOURNEY_SUBMITTED:
                    var oIDAPSubmittedEventData = JsonConvert.DeserializeObject<IDAPSubmitted>(notificationEventData);
                    var statusText = (oIDAPSubmittedEventData.status == (int)MyJourneyStatus.SUBMITTED) ? "Submitted" : "Re-Submitted";
                    notificationMsg.message = string.Format(NotificationConstants.IDAP_SUBMITTED, oIDAPSubmittedEventData.userName, statusText);
                    break;
                case NotificationEventTypes.IDAP_JOURNEY_APPROVED:
                    var oIDAPApprovedEventData = JsonConvert.DeserializeObject<IDAPApproved>(notificationEventData);
                    var idapStatusText = (oIDAPApprovedEventData.idapStatus == (int)MyJourneyStatus.APPROVED) ? "Approved" : "Rejected";
                    notificationMsg.message = string.Format(NotificationConstants.IDAP_APPROVED, oIDAPApprovedEventData.userName, idapStatusText);
                    break;
                case NotificationEventTypes.IDAP_JOURNEY_STATUS_UPDATED:
                    var oIDAPStatusEventData = JsonConvert.DeserializeObject<IDAPStatusUpdate>(notificationEventData);
                    var idapUpdateStatusText = (oIDAPStatusEventData.updatedUserType == 1) ? "Reportee" : "Manager";
                    notificationMsg.message = string.Format(NotificationConstants.IDAP_STATUS_UPDATED, oIDAPStatusEventData.userFullName, idapUpdateStatusText, oIDAPStatusEventData.statusText);
                    break;
                case NotificationEventTypes.MODULE_PROGRESS_RESET:
                    eventData = JsonConvert.DeserializeObject<ModuleProgressResetEventData>(notificationEventData);
                    notificationMsg.message = string.Format("Your progress on {0} has been reset. Please attempt it again.", eventData.moduleName);
                    break;
                case NotificationEventTypes.MODULE_DUEDATE_CHANGE:
                    eventData = JsonConvert.DeserializeObject<ModuleDueDateChangeEventData>(notificationEventData);
                    notificationMsg.message = string.Format(terminologyMaster.curateText("Due date for the {term_module_1} {0} has been changed to {1}", language), eventData.moduleName, getDateTimeInClientTimeZone(clientDb, eventData.dueDate));
                    break;
                case NotificationEventTypes.MODULE_UNENROLL:
                    eventData = JsonConvert.DeserializeObject<ModuleUnEnrollEventData>(notificationEventData);
                    notificationMsg.message = string.Format("You have been un-enrolled from {0}", eventData.moduleName);
                    break;

            }
            notificationMsg.notificationDTO.eventData = eventData;
            return notificationMsg;
        }

        private static string getDateTimeInClientTimeZone(Skilltron_ClientConnection clientDb, DateTime eventDate)
        {
            string timeZoneKey = DBEntityHelper.getClientTimeZoneKey(clientDb);
            StringBuilder timeZoneAbbreviation = new StringBuilder();
            foreach (var word in timeZoneKey.Split(' '))
            {
                timeZoneAbbreviation.Append(word.ToCharArray().First());
            }
            DateTime clientEventDateTime = TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.SpecifyKind(eventDate, DateTimeKind.Utc), timeZoneKey);
            return $"{clientEventDateTime.ToString("dd MMM, yyyy hh:mm tt ")} {timeZoneAbbreviation}";
        }
    }
}