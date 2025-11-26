using System;
using System.Net.Mail;
using Ical.Net;
using Ical.Net.DataTypes;
using Ical.Net.Serialization;
using Ical.Net.Serialization.iCalendar.Serializers;
using Ical.Net.Interfaces.DataTypes;
using WebApiService.AppClasses.Helpers;
using WebApiService.DTOs.Common;
using WebApiService.AppClasses.Enums;
using DisprzCommonLibrary.Models;
using DisprzCommonLibrary.Models.Enums;
using System.Collections.Generic;
using DisprzCommonLibrary.Helpers.Interfaces;

namespace WebApiService.AppClasses.Notification
{
    public class LearnerLiveSessionInvitationData : LearnerLiveSessionIntimationData
    {
        public string sessionDate { get; set; }
        public string sessionStartTime { get; set; }
        public string sessionEndTime { get; set; }
        public string sessionDuration { get; set; }
        public string clientTimeZone { get; set; }
        public DateTime calendarStartDate { get; set; }
        public DateTime calendarEndDate { get; set; }
        public string eventId { get; set; }
        public DateTime icalStartDateTime { get; set; }
        public DateTime icalEndDateTime { get; set; }
        public string organizer { get; set; }
        public string location { get; set; }
        public string attendee { get; set; }
        public string description { get; set; }
        /// <summary>
        /// To use as alternateview in the outlook optimized email
        /// </summary>
        public string alterNateViewContent { get; set; }
        public string participationMode { get; set; }
        public string moduleTerminology { get; set; }
        public string method { get; set; } = "REQUEST";
        public string invitationString { get; set; }
        public string meetingPassword { get; set; }
        public string providerMeetingId { get; set; }
        public string moduleDescription { get; set; }

        public void setEmailStatus(int emailTypeId)
        {
            if (emailTypeId == (int)EmailTemplateTypes.MODERATOR_LIVE_SESSION_DELETE || emailTypeId == (int)EmailTemplateTypes.PRESENTER_LIVE_SESSION_DELETE
                || emailTypeId == (int)EmailTemplateTypes.LEARNER_LIVE_SESSION_DELETE || emailTypeId == (int)EmailTemplateTypes.USER_REMOVED_FROM_LIVE_NOTIFICATION)
            {
                this.method = "CANCEL";
            }
        }

        // Generating ICalander Invite for Email
        public string getSessionInvitationAsCalendarInvite(string timeZoneKey, bool enableDeepLinkOption, IDynamicLinkHelper dynamicLinkHelper, string dbPointer)
        {
            var calender = new Calendar { Method = this.method, ProductId = this.eventId };
            // calender.AddTimeZone(new VTimeZone("Etc/GMT")); // this is not requrired as we sending utc time only in the ICAL File
            var attendeeRecord = new Attendee
            {
                CommonName = this.attendee,
                Rsvp = true,
                Value = new Uri("mailto:" + this.attendee),
                Type = "INDIVIDUAL",
                Role = "REQ-PARTICIPANT",
                ParticipationStatus = "NEEDS-ACTION",
            };

            var location = this.location;
            if (!string.IsNullOrEmpty(joinSessionUrl) && this.method == "REQUEST")
            {
                location = enableDeepLinkOption ? joinSessionUrl : dynamicLinkHelper.GetDeviceNeutralUrl(joinSessionUrl, "", dbPointer, useDeeplinkOption: false); //if enabled deep link options the url we get is already a short link
            }
            var reminder = new Alarm
            {
                Summary = this.liveModuleName,
                Action = AlarmAction.Display,
                Trigger = new Trigger(TimeSpan.FromMinutes(-15))
            };
            var alarmAudio = new Alarm
            {
                Summary = this.liveModuleName,
                Trigger = new Trigger(TimeSpan.FromMinutes(-15)),
                Action = AlarmAction.Audio
            };

            var e = new Event
            {

                DtStart = new CalDateTime(DateTime.SpecifyKind(this.icalStartDateTime, DateTimeKind.Utc)),
                DtEnd = new CalDateTime(DateTime.SpecifyKind(this.icalEndDateTime, DateTimeKind.Utc)),
                Description = this.description,
                Organizer = new Organizer { CommonName = this.organizer, Value = new Uri("mailto:" + this.organizer) },
                Uid = this.eventId,
                Summary = this.liveModuleName,
                Location = location,
                Status = (this.method == "REQUEST") ? EventStatus.Confirmed : EventStatus.Cancelled,
                // need to add the sender as organizer
                Attendees = new System.Collections.Generic.List<IAttendee> { attendeeRecord, new Attendee
                {
                    CommonName = this.organizer,
                    Rsvp = true,
                    Value = new Uri("mailto:" + this.organizer),
                    Type = "INDIVIDUAL",
                    Role = "REQ-PARTICIPANT",
                    ParticipationStatus = "ACCEPTED",
                } },
                Alarms = { reminder, alarmAudio }
            };
            e.Summary = this.liveModuleName;
            calender.Events.Add(e);

            var serializer = new CalendarSerializer(new SerializationContext());
            var serializedCalendar = serializer.SerializeToString(calender);

            return serializedCalendar;
        }


    }
}