/**
 * Enum for email frequency view types.
 * @enum {string}
 */
export const NotificationInterval = Object.freeze({
    /**
     * Trigger email once for a specified date and time.
     */
    ONCE: "Once",

    /**
     * Trigger email repeatedly for a specified date and time.
     */
    RECURRING: "Recurring",

    /**
     * Trigger email repeatedly for a specified date and time.
     */
    INSTANT: "Instant",
});

/**
 * Enum for recurring email frequency types.
 * @enum {string}
 */
export const RecurringFrequencyType = Object.freeze({
    /**
     * Represents an email frequency of every day.
     */
    EVERY_DAY: "everyday",
    /**
     * Represents an email frequency of every weekday.
     */
    EVERY_WEEKDAY: "everyweekday",
    /**
     * Represents an email frequency of every week.
     */
    EVERY_WEEK: "everyweek",
    /**
     * Represents an email frequency of every month.
     */
    EVERY_MONTH: "everymonth"
});


/**
 * Enum for recurring email frequency types.
 * @enum {string}
 */
export const RecurringIntervalType = Object.freeze({
    MODULE_ENROLMENT:"MODULE_ENROLMENT",
    DUE_DATE:"DUE_DATE"
});

/**
 * Enum for selfpaced module notification trigger types.
 * @enum {string}
 */
export const SelfpacedNotificationTrigger = Object.freeze({
    ON_DUE_DATE: "OnDueDate",
    ON_MODULE_ENROLMENT: "OnModuleEnrolment",
    AFTER_DUE_DATE: "AfterDueDate",
    BEFORE_DUE_DATE: "BeforeDueDate",
    AFTER_MODULE_ENROLMENT: "AfterModuleEnrolment",
    INTERVAL_COUNTER:"IntervalCounter",
});

/**
 * Enum for classroom module notification trigger types
 * @enum {string}
 */
export const ClassroomNotificationTrigger = Object.freeze({
    ON_ATTENDANCE_PRESENT: "OnAttendancePresent",
    ON_ATTENDANCE_ABSENT: "OnAttendanceAbsent",
    BEFORE_BATCH_START: "BeforeBatchStart",
    BEFORE_SESSION_START: "BeforeSessionStart",
    AFTER_BATCH_COMPLETE_SURVEY_REMINDER: "AfterBatchCompletionForSurvey"
});


/**
 * Enum for notification trigger types.
 * @enum {string}
 */
export const NotificationTrigger = Object.freeze({
    ...SelfpacedNotificationTrigger,
    ...ClassroomNotificationTrigger
});


/**
 * Enum for label names
 * @enum {string}
 */
export const EmailFrequencyViewNames = Object.freeze({
    ONCE: "onceEmail",
    RECURRING: "recurringEmail"
})
