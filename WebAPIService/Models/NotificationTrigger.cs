using System.Text.Json.Serialization;

namespace WebApiService.Models
{
    /// <summary>
    /// Represents the trigger conditions for sending notifications.
    /// </summary>
    public enum NotificationTrigger
    {
        /// <summary>
        /// Notification triggered on the due date.
        /// </summary>
        [JsonPropertyName("OnDueDate")]
        OnDueDate = 1,

        /// <summary>
        /// Notification triggered before the due date.
        /// </summary>
        [JsonPropertyName("BeforeDueDate")]
        BeforeDueDate = 2,

        /// <summary>
        /// Notification triggered after the due date.
        /// </summary>
        [JsonPropertyName("AfterDueDate")]
        AfterDueDate = 3,

        /// <summary>
        /// Notification triggered after module enrollment.
        /// </summary>
        [JsonPropertyName("AfterModuleEnrolment")]
        AfterModuleEnrolment = 4,

        /// <summary>
        /// Notification triggered after module enrollment.
        /// </summary>
        [JsonPropertyName("OnModuleEnrolment")]
        OnModuleEnrolment = 5,

        /// <summary>
        /// Notification triggered on attendace marked as present
        /// Only for classroom module
        /// </summary>
        [JsonPropertyName("OnAttendancePresent")]
        OnAttendancePresent = 6,

        /// <summary>
        /// Notification triggered on attendace marked as absent
        /// Only for classroom module
        /// </summary>
        [JsonPropertyName("OnAttendanceAbsent")]
        OnAttendanceAbsent = 7,
    }
}