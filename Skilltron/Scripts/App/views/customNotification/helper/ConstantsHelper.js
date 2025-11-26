/** Enum Import */
import { ConfigurationPanelViewType } from "../enum/ConfigurationMenuType";
import { RecipientProgressType } from "../enum/RecipientsType";
import {
    ClassroomNotificationTrigger,
    EmailFrequencyViewNames,
    NotificationInterval,
    NotificationTrigger,
    RecurringFrequencyType,
    RecurringIntervalType,
} from "../enum/EmailSettingsType";
import NotificationModalViewType from "../enum/NotificationModalViewType";

/** Utils Import */
import { getDayNumbers, getDays } from "./UtilsHelper";

/**
 * Reminder card options for the notification system.
 */
export const REMINDER_CARD_OPTIONS = [
    {
        id: 1715328028735,
        label: S.getLocaleText("common.delete"),
        value: NotificationModalViewType.DELETE_NOTIFICATION,
    },
    {
        id: 1715328245631,
        label: S.getLocaleText("common.edit"),
        value: NotificationModalViewType.EDIT_NOTIFICATION,
    },
];

export const MIN_DURATION_DAYS = 1;
export const MAX_DURATION_DAYS = 90;
export const MAX_EMAIL_SUBJECT_LENTGH = 650;
export const MAX_EMAIL_BODY_LENGTH = 5000;

export const RECURRING_MODULE_ENROLMENT_EVENTS = [
    NotificationTrigger.AFTER_MODULE_ENROLMENT,
    NotificationTrigger.ON_MODULE_ENROLMENT,
];

export const COUNTER_AND_DROPDOWN_EVENTS = [
    NotificationTrigger.AFTER_MODULE_ENROLMENT,
    NotificationTrigger.AFTER_DUE_DATE,
    NotificationTrigger.BEFORE_DUE_DATE,
];

/**
 * Returns menu options for configuring notification settings.
 * @param {number} moduleType - The type of module.
 * @returns {Array<{configId: number, configIcon: string, configLabel: string, isDisabled: boolean}>} - Array of configuration options.
 */
export const getNotificationConfigOptions = (moduleType) => {
    const recipientsItem = {
        configId: ConfigurationPanelViewType.RECIPIENTS,
        configIcon: "people-icon",
        configLabel: S.getLocaleText("customizedNotification.notificationConfigurationPopup.recipientsLabel"),
        isDisabled: false,
    };
    const emailMessageItem = {
        configId: ConfigurationPanelViewType.EMAIL_MESSAGE,
        configIcon: "message-icon",
        configLabel: S.getLocaleText("customizedNotification.notificationConfigurationPopup.messageLabel"),
        isDisabled: false,
    };
    const settingsItem = {
        configId: ConfigurationPanelViewType.SETTINGS,
        configIcon: "settings-icon",
        configLabel: S.getLocaleText("customizedNotification.notificationConfigurationPopup.settingsLabel"),
        isDisabled: false,
    };

    switch (moduleType) {
        case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
            return [
                settingsItem,
                emailMessageItem,
                recipientsItem,
            ].map((item, index) => ({...item, stepNo: index + 1}));
        case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
        default:
            return [
                recipientsItem,
                emailMessageItem,
                settingsItem,
            ].map((item, index) => ({...item, stepNo: index + 1}));
    }
};

/**
 * Returns progress states for recipients in notification settings.
 * @param {string} recipientProgress - The current recipient progress.
 * @returns {Array<{progressId: number, progressIcon: string, progressLabel: string, isChecked: boolean, requiredCtrCls: string}>} - Array of progress options.
 */
export const getRecipientProgressOptions = (recipientProgress = "") => {
    return [
        {
            progressId: RecipientProgressType.NOT_STARTED,
            progressIcon: "close-icon-new",
            progressLabel: S.getLocaleText("customizedNotification.notificationConfigurationPopup.recipients.notStartedLabel"),
            isChecked: recipientProgress === RecipientProgressType.NOT_STARTED || recipientProgress === RecipientProgressType.BOTH,
            requiredCtrCls: "not-filled",
        },
        {
            progressId: RecipientProgressType.IN_PROGRESS,
            progressIcon: "half-progress-icon",
            progressLabel: S.getLocaleText("customizedNotification.notificationConfigurationPopup.recipients.inProgressLabel"),
            isChecked: recipientProgress === RecipientProgressType.IN_PROGRESS || recipientProgress === RecipientProgressType.BOTH,
            requiredCtrCls: "not-filled",
        },
    ];
};

/**
 * Returns manager CC options for notification settings.
 * @param {Array} managerTypes - Array of manager types.
 * @param {Array} recipientManagers - Array of recipient managers.
 * @returns {Array<{managerId: number, managerLabel: string, isChecked: boolean}>} - Array of manager CC options.
 */
export const getManagerCCOptions = (managerTypes = [], recipientManagers = []) => {
    return managerTypes?.map((item) => {
        const { managerTypeId = 0, managerTypeName = "" } = item;
        return {
            managerId: managerTypeId,
            managerLabel: managerTypeName,
            isChecked: recipientManagers.includes(managerTypeId),
        };
    });
};

/**
 * Returns email frequency options for configuring notification settings.
 * @returns {Array<{label: string, name: string, id: number}>} - Array of email frequency options.
 */
export const getEmailFrequencyOptions = () => [
    {
        label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.emailFrequencyOnceLabel"),
        name: EmailFrequencyViewNames.ONCE,
        id: NotificationInterval.ONCE,
    },
    {
        label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.emailFrequencyRecurringLabel"),
        name: EmailFrequencyViewNames.RECURRING,
        id: NotificationInterval.RECURRING,
    },
];

/**
 * Returns options for recurring frequency settings.
 * @returns {Array<{label: string, name: string, value: number}>} - Array of recurring frequency options.
 */
export const getOptionsForRecurringFrequencySetting = () => [
    {
        value: RecurringFrequencyType.EVERY_DAY,
        label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.everyDayLabel"),
    },
    {
        value: RecurringFrequencyType.EVERY_WEEK,
        label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.everyWeekLabel"),
    },
    {
        value: RecurringFrequencyType.EVERY_MONTH,
        label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.everyMonthLabel"),
    },
];

/**
 * Returns options for frequency settings based on recurring frequency type.
 * @returns {Object} - Object containing options for different frequency types.
 */
export const getOptionValuesForFrequencySetting = () => ({
    [RecurringFrequencyType.EVERY_WEEK]: {
        options: getDays(),
        placeholder: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.selectDaysLabel"),
    },
    [RecurringFrequencyType.EVERY_MONTH]: {
        options: getDayNumbers(),
        placeholder: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.selectDatesLabel"),
    },
});

/**
 * Returns radio options for recurring interval setting.
 * @returns {Array<{label: string, name: string, id: number}>} - Array of radio options for recurring interval.
 */
export const getRadioOptionsForRecurringIntervalSetting = () => [
    {
        label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.dueDateLabel"),
        name: "onDueDateRecurring",
        id: RecurringIntervalType.DUE_DATE,
    },
    {
        label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.moduleEnrolmentLabel"),
        name: "onModuleEnrolmentRecurring",
        id: RecurringIntervalType.MODULE_ENROLMENT,
    },
];

/**
 * Returns radio options for interval setting based on frequency and recurring interval.
 * @param {string} frequency - The frequency type.
 * @param {string} selectedStartedOn - The selected start type.
 * @param {string} recurringInterval - The recurring interval type.
 * @returns {Object} - Radio options for interval setting.
 */
export const getRadioOptionsForIntervalSetting = (frequency, selectedStartedOn, recurringInterval) => {
    let startedOn = NotificationTrigger.ON_DUE_DATE;
    let label = S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyOnce.onDueDateLabel");
    let name = "onDueDateInterval";

    if (frequency === NotificationInterval.RECURRING) {
        label = S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyRecurring.onTheDayLabel");
        name = "onTheDayInterval";
        startedOn = recurringInterval === RecurringIntervalType.DUE_DATE
            ? NotificationTrigger.ON_DUE_DATE
            : NotificationTrigger.ON_MODULE_ENROLMENT;
    }

    const options = {
        uniqueId: 1717061719730,
        groups: [
            {
                label: label,
                name: name,
                id: startedOn,
                startedOn: startedOn,
                days: "0",
                isCounter: false,
            },
        ],
        ctrCls: "email-interval-radio-button",
        selectedGroupId: selectedStartedOn,
    };
    return options;
};

/**
 * Returns counter radio options for interval setting.
 * @param {boolean} isCounterSelected - Whether the counter is selected.
 * @param {boolean} hideDropdown - Whether to hide the dropdown.
 * @returns {Object} - Counter radio options for interval setting.
 */
export const getCounterRadioOptionForIntervalSetting = (isCounterSelected, hideDropdown) => {
    let startedOn = NotificationTrigger.INTERVAL_COUNTER;
    if (hideDropdown) {
        startedOn = NotificationTrigger.AFTER_MODULE_ENROLMENT;
    }
    return {
        uniqueId: 1712396571373,
        groups: [
            {
                label: "",
                name: "dueDateCounter",
                id: startedOn,
                startedOn: hideDropdown ? startedOn : "",
                days: "1",
                isCounter: true,
            },
        ],
        ctrCls: "email-interval-radio-button",
        selectedGroupId: isCounterSelected ? startedOn : "",
    };
};

/**
 * Returns dropdown options for interval setting.
 * @param {string} settingType - The type of setting.
 * @returns {Array<Object>} - Array of dropdown options for interval setting.
 */
export const getDropdownOptionsForIntervalSetting = (settingType) => {
    let options = [
        {
            label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyOnce.afterModuleEnrolmentLabel"),
            value: NotificationTrigger.AFTER_MODULE_ENROLMENT,
        },
        {
            label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyOnce.beforeDueDateLabel"),
            value: NotificationTrigger.BEFORE_DUE_DATE,
        },
        {
            label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.frequencyOnce.afterDueDateLabel"),
            value: NotificationTrigger.AFTER_DUE_DATE,
        },
    ];
    if (settingType === NotificationInterval.RECURRING) {
        options = [options[2], options[1]];
    }

    return options;
};

/**
 * Determines the recurring interval setting based on provided settings.
 * @param {Object} settings - The settings object.
 * @returns {string} - The recurring interval type.
 */
export const getRecurringIntervalSetting = (settings = {}) => {
    const { interval, startedOn } = settings;
    if (interval === NotificationInterval.RECURRING) {
        if (RECURRING_MODULE_ENROLMENT_EVENTS.includes(startedOn)) {
            return RecurringIntervalType.MODULE_ENROLMENT;
        }
        return RecurringIntervalType.DUE_DATE;
    }
};

/**
 * Gets the counter value for the interval setting.
 * @param {Object} settings - The settings object.
 * @returns {boolean} - Whether the counter is selected.
 */
export const getIntervalCounterValue = (settings) => {
    const { startedOn } = settings;
    if (COUNTER_AND_DROPDOWN_EVENTS.includes(startedOn)) {
        return true;
    }
    return false;
};

/**
 * Gets placeholder values from the user object with default fallback.
 * @param {Object} moduleData - An object containing the user's personalized values.
 * @returns {Object} - An object with placeholder keys and their corresponding values.
 */
export const getPlaceholderValues = (moduleData = {}) => {
    const isClassroom = moduleData.moduleType == Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
    let values = {
        firstName: "John",
        lastName: "Doe",
        programName: moduleData?.programName || "Leadership Development",
        skillName: moduleData?.skillName || "Advanced Communication",
        moduleName: moduleData?.moduleName || "Module 1: Foundations",
    };
    const start = moment().format("DD MMM, YYYY, hh:mm A");
    const end = moment().add(5, "days").format("DD MMM, YYYY, hh:mm A");
    if (isClassroom) {
        values = {
            ...values,
            moduleTypeName: "{term_classroom_module_1}",
            batchName: "Batch 1: Leadership Development",
            sessionName: "Session 1: Introduction to Communication",
            attendanceStatus: "Present",
            batchStartDate: start,
            batchEndDate: end,
            sessionStartDate: start,
            sessionEndDate: end,
            surveyName: "Post-Training Feedback Survey",
        }
    } else {
        values = {
            ...values,
            moduleTypeName: "{term_selfpaced_module_1}",
            moduleEnrollmentDate: moment().format("DD MMM, YYYY"),
            moduleCompletionDueDate: moment().add(5, "days").format("DD MMM, YYYY"),
        }
    }
    return values;
};

/**
 * Gets the default email subject based on module type.
 * @param {string} moduleType - The type of module.
 * @returns {string} - The default email subject.
 */
export const getDefaultSubject = (moduleType, trigger) => {
    switch (moduleType) {
        case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
            switch(trigger) {
                case ClassroomNotificationTrigger.BEFORE_BATCH_START:
                    return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailDefaultSubjectILTBatchReminder");
                case ClassroomNotificationTrigger.BEFORE_SESSION_START:
                    return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailDefaultSubjectILTSessionReminder");
                case ClassroomNotificationTrigger.AFTER_BATCH_COMPLETE_SURVEY_REMINDER:
                    return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailDefaultSubjectILTSurveyReminder")
                default:
                    return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailDefaultSubjectILT");
            }
        case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
        default:
            return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailDefaultSubject");
    }
};

/**
 * Gets the default email body based on module type.
 * @param {string} moduleType - The type of module.
 * @returns {string} - The default email body.
 */
export const getDefaultBody = (moduleType, trigger) => {
    switch (moduleType) {
        case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
            switch(trigger) {
                case ClassroomNotificationTrigger.BEFORE_BATCH_START:
                    return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailDefaultBodyILTBatchReminder");
                case ClassroomNotificationTrigger.BEFORE_SESSION_START:
                    return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailDefaultBodyILTSessionReminder");
                case ClassroomNotificationTrigger.AFTER_BATCH_COMPLETE_SURVEY_REMINDER:
                    return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailDefaultBodyILTSurveyReminder");
                default:
                    return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailDefaultBodyILT");
            }
        case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
        default:
            return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emailDefaultBody");
    }
};

/**
 * Gets the default recipient object.
 * @returns {Object} - The default recipient object.
 */
export const getDefaultRecipient = () => {
    return {
        to: {
            moduleProgress: RecipientProgressType.BOTH,
        },
        cc: {
            manager: [],
        },
    };
};

/**
 * Gets the default settings object based on setting type and module type.
 * @param {string} settingType - The type of setting.
 * @param {string} moduleType - The type of module.
 * @param {string} startedOn - The type of start on.
 * @returns {Object} - The default settings object.
 */
export const getDefaultSettings = (settingType = null, moduleType = null, startedOn = null) => {
    const isClassroom = moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
    if(!settingType) {
        settingType = isClassroom ? NotificationInterval.INSTANT : NotificationInterval.ONCE;
    }
    if (isClassroom) {
        switch(settingType){
            case NotificationInterval.ONCE:
                return {
                    interval: NotificationInterval.ONCE,
                    startedOn: startedOn,
                    days: "1",
                    timerConfig: null,
                    settings: {
                        startedOn: startedOn,
                    }
                };
            case NotificationInterval.RECURRING:
                return {
                    interval: NotificationInterval.RECURRING,
                    startedOn: startedOn,
                    days: "1",
                    timerConfig: null,
                    intervalDays: 1,
                    settings: {
                        startedOn: startedOn,
                    }
                };
            case NotificationInterval.INSTANT:
            default:
                return {
                    interval: NotificationInterval.INSTANT,
                    startedOn: null,
                    days: "0",
                    timerConfig: null,
                    settings: {
                        startedOn: null,
                    },
                }
        }
    }
    const settings = {
        [NotificationInterval.ONCE]: {
            interval: NotificationInterval.ONCE,
            startedOn: NotificationTrigger.ON_DUE_DATE,
            days: "0",
            timerConfig: null,
            settings: {
                startedOn: NotificationTrigger.ON_DUE_DATE,
            },
        },
        [NotificationInterval.RECURRING]: {
            interval: NotificationInterval.RECURRING,
            startedOn: NotificationTrigger.ON_DUE_DATE,
            days: "0",
            timerConfig: "* * * * 1-5",
            settings: {
                startedOn: NotificationTrigger.ON_DUE_DATE,
            },
        },
    };

    return settings[settingType];
};

/**
 * Gets ILT event options.
 * @returns {Array<{value: string, label: string}>} - Array of ILT event options.
 */
export const getILTEventOptions = () => {
    return [
        {
            value: NotificationTrigger.ON_ATTENDANCE_PRESENT,
            label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.iltEvents.onAttendancePresent"),
        },
        {
            value: NotificationTrigger.ON_ATTENDANCE_ABSENT,
            label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.iltEvents.onAttendanceAbsent"),
        },
        {
            value: NotificationTrigger.BEFORE_BATCH_START,
            label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.iltEvents.beforeBatchStart"),
        },
        {
            value: NotificationTrigger.BEFORE_SESSION_START,
            label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.iltEvents.beforeSessionStart"),
        },
        {
            value: NotificationTrigger.AFTER_BATCH_COMPLETE_SURVEY_REMINDER,
            label: S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.iltEvents.surveyReminder"),
        },
    ];
};

export const getNotificationTitle = (notification, moduleType) => {
    const isClassroom = moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
    let title = "customizedNotification.moduleSettings.moduleReminderCardText";
    if(isClassroom && notification?.settings?.startedOn) {
        switch(notification?.settings?.startedOn) {
            case NotificationTrigger.ON_ATTENDANCE_PRESENT:
                title = "customizedNotification.notificationConfigurationPopup.emailSettings.iltEvents.onAttendancePresent";
                break;
            case NotificationTrigger.ON_ATTENDANCE_ABSENT:
                title = "customizedNotification.notificationConfigurationPopup.emailSettings.iltEvents.onAttendanceAbsent";
                break;
            case NotificationTrigger.BEFORE_BATCH_START:
                title = "customizedNotification.notificationConfigurationPopup.emailSettings.iltEvents.beforeBatchStart";
                break;
            case NotificationTrigger.BEFORE_SESSION_START:
                title = "customizedNotification.notificationConfigurationPopup.emailSettings.iltEvents.beforeSessionStart";
                break;
            case NotificationTrigger.AFTER_BATCH_COMPLETE_SURVEY_REMINDER:
                title = "customizedNotification.notificationConfigurationPopup.emailSettings.iltEvents.surveyReminder";
            default:
                break;
        }
    }
    return S.getLocaleText(title);
};

