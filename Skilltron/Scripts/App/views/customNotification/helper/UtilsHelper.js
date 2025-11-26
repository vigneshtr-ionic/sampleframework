/** Enum Imports */
import { ConfigurationPanelViewType } from "../enum/ConfigurationMenuType";
import { ClassroomNotificationTrigger, NotificationInterval, NotificationTrigger, RecurringFrequencyType } from "../enum/EmailSettingsType";

/** Constant Imports */
import { MAX_EMAIL_BODY_LENGTH, MAX_EMAIL_SUBJECT_LENTGH, MIN_DURATION_DAYS, MAX_DURATION_DAYS, COUNTER_AND_DROPDOWN_EVENTS, getPlaceholderValues } from "./ConstantsHelper";

/** Helper Function Imports */
import { isNilOrEmpty, isNumber } from "../../../helpers/CommonHelper";

/**
 * Generates an array of day numbers.
 * @returns {Array} - Array of day numbers with corresponding labels.
 */
export const getDayNumbers = () => {
    var dayNumbers = [];
    for (var i = 1; i < 29; i++) {
        var dateString = `2024-01-${i}`;
        var label =
            i === 1
                ? S.getLocaleText("admin.emailCustomization.emailSettingsView.firstDayLabel")
                : moment(dateString).format("Do");
        dayNumbers.push({
            value: `${i}`,
            label: label,
        });
    }
    var lastDayOption = {
        value: "L",
        label: S.getLocaleText(
            "admin.emailCustomization.emailSettingsView.lastDayLabel"
        ),
    };
    dayNumbers.push(lastDayOption);
    return dayNumbers;
};

/**
 * Generates an array of days of the week starting from Monday.
 * @returns {Array} - Array of objects representing days of the week.
 */
export const getDays = () => {
    var days = moment.weekdays();
    var daysOptions = [];
    for (var i = 1; i <=6; i++) {
        daysOptions.push({
            value: `${i}`,
            label: days[i],
        });
    }
    daysOptions.push({
        value: `${0}`,
        label: days[0],
    });
    return daysOptions;
};

/**
 * Extracts values from options, adjusting for week-based values if specified.
 * @param {Array} options - Array of options.
 * @param {boolean} isWeek - Whether the options are week-based.
 * @returns {Array} - Array of values.
 */
export const getValuesFromOptions = (options, isWeek = false) => {
    var values = options.map(function (option) {
        return option;
    });
    return values;
};

/**
 * Formats values into a string suitable for a cron expression.
 * @param {Array} values - Array of values.
 * @returns {string} - Formatted string of values.
 */
const getFormattedValues = (values) => {
    var executingDays;
    if (values.length > 1) {
        executingDays = values.join(',');
    } else {
        executingDays = values[0];
    }
    return executingDays;
};

/**
 * Forms a cron expression based on the provided configuration.
 * @param {Object} config - Configuration object.
 * @returns {string} - Formed cron expression.
 */
export const formCronExpression = (config = {}) => {
    const { frequencyType, frequencyValue } = config;
    const baseExpression = ["*", "*", "*", "*", "*"];

    switch (frequencyType) {
        case RecurringFrequencyType.EVERY_WEEKDAY:
            baseExpression[4] = "1-5";
            break;
        case RecurringFrequencyType.EVERY_WEEK:
            baseExpression[4] = getFormattedValues(getValuesFromOptions(frequencyValue, true));
            break;
        case RecurringFrequencyType.EVERY_MONTH:
            baseExpression[2] = getFormattedValues(getValuesFromOptions(frequencyValue));
            break;
        case RecurringFrequencyType.EVERY_DAY:
        default:
            break;
    }

    return baseExpression.join(" ");
};

/**
 * Parses a cron expression into a frequency configuration object.
 * @param {string} expression - Cron expression.
 * @returns {Object} - Parsed configuration object.
 */
export const parseCronExpression = (expression) => {
    const arrayExpr = expression ? expression.split(' ') : [];
    const isEveryDay = arrayExpr.every((expr) => expr === "*");
    if (isEveryDay) {
        return {
            frequencyType: RecurringFrequencyType.EVERY_DAY,
            frequencyValue: []
        }
    } else if (arrayExpr[4] === "1-5") {
        return {
            frequencyType: RecurringFrequencyType.EVERY_WEEKDAY,
            frequencyValue: []
        }
    } else if (arrayExpr[4] !== "1-5" && arrayExpr[4] !== "*") {
        return {
            frequencyType: RecurringFrequencyType.EVERY_WEEK,
            frequencyValue: arrayExpr[4].split(',')
        }
    } else {
        return {
            frequencyType: RecurringFrequencyType.EVERY_MONTH,
            frequencyValue: arrayExpr[2].split(',')
        }
    }
};

/**
 * Formats a manager type name into a key according to specified rules.
 * @param {string} managerTypeName - The manager type name to format.
 * @returns {string} - Formatted key (e.g. "hr_Manager_Name").
 */
export const formatManagerTypeKey = (managerTypeName) => {
    const words = managerTypeName.trim().split(' ');
    let formattedKey = words[0].toLowerCase();
    if (words.length > 1) {
        formattedKey = formattedKey + '_' + words.slice(1).join('_');
    }
    return formattedKey + '_Name';
};

/**
 * Transforms manager types into a formatted object.
 * @param {Array} managerTypes - Array of manager types.
 * @returns {Object} - Transformed manager types object.
 */
export const transformManagerTypes = (managerTypes)=>{
    const result = {};
    if(managerTypes?.length === 0){
        return result;
    }
    const dummyNames = [ "Jane Smith", "John Hopper", "Alex Cooper", "Dave Smith", "Jasper", "Steve John", "Idris", "Finnian Harris", "Eamon Turner", "Callahan Brooks", "Blair Foster", "Ellery Hayes", "Harper Jordan", "Indigo Taylor", "Greer Parker", "Arden Mitchell", "Darcy Carter", "Finley Reed", "Quinn Morgan", "Rowan Bennett", "Sawyer Gray", "Emerson Rivera", "Riley Clarke", "Taylor Brooks", "Reese Campbell"];
    let counter = 0;

    managerTypes?.forEach(type => {
        const formattedKey = formatManagerTypeKey(type.managerTypeName);
        result[formattedKey] = dummyNames[counter];
        counter++;
    });

    return result;
}

/**
 * Replace placeholders in the email template with provided values.
 * @param {string} emailBodyContent - The email content with placeholders.
 * @param {Object} moduleData - An object containing the user's personalized values.
 * @param {Array} managerTypes - Array of manager types.
 * @returns {string} - The email content with placeholders replaced by actual values.
 */
export const getPersonalizedEmail = (emailBodyContent = "", moduleData = {}, managerTypes = []) => {
    const values = {...transformManagerTypes(managerTypes), ...getPlaceholderValues(moduleData)};

    //replace Line Break with new line and sanitize when preview is ON
    emailBodyContent = emailBodyContent.replace(/{{(.*?)}}/g, (match, p1) => {
        const key = p1.trim();
        return values[key] || `{${key}}`;
    });
    emailBodyContent = String.newlineToLineBreak(emailBodyContent).sanitizeForXSS();

    return Skilltron.app.TerminologyHelper.curateTerms(emailBodyContent);
}

/**
 * Identify invalid placeholders in the provided text.
 * @param {string} text - The text containing placeholders.
 * @param {Array} managerTypes - Array of manager types.
 * @param {string} moduleType - Type of module.
 * @returns {string} - An array containing placeholders not present in the list.
 */
export const getInvalidPlaceholders = (text = "", managerTypes =[], moduleType) => {
    const predefinedPlaceholders = Object.keys({...transformManagerTypes(managerTypes), ...getPlaceholderValues({moduleType})});
    const invalidPlaceholders = [];

    const placeholders = text.match(/{{\s*(.*?)\s*}}/g) || [];
    placeholders.forEach(placeholder => {
        const key = placeholder.replace("{{", "").replace("}}", "");
        if (predefinedPlaceholders.indexOf(key)<0) {
            invalidPlaceholders.push(placeholder);
        }
    });

    return invalidPlaceholders.join(' ');
};

/**
 * Gets manager placeholders keys.
 * @param {Array} managerTypes - Array of manager types.
 * @returns {string} - Formatted manager placeholders keys.
 */
export const getManagerPlaceholdersKeys = (managerTypes) => {
    if (!managerTypes?.length) return "";

    const keys = managerTypes.map(type => formatManagerTypeKey(type.managerTypeName));
    const wrappedKeys = keys.map((key, index) => {
        if (index === keys.length - 1) {
            return `${S.getLocaleText("common.and")} {{${key}}}`;
        } else {
            return `{{${key}}}`;
        }
    });
    return wrappedKeys.join(', ');
}

/**
 * Formats the API request payload with the provided data.
 * @param {Object} data - The notification data.
 * @returns {Object} - Formatted API request object.
 */
export const getApiRequest = (data) => {
    const days = parseInt(data.settings.days);
    data = {...data, settings: {...data.settings, days}}
    return {
        recipient: data?.recipient,
        subject: data?.subject,
        body: String.newlineToLineBreak(data?.body),
        settings: data?.settings,
        isEnabled: data?.isEnabled,
        language: data?.language
    };
}

/**
 * Checks if the recipient progress data is empty.
 * @param {Object} notificationData - The notification data.
 * @returns {string} - True if recipient progress is empty, otherwise false.
 */
export const getRecipientProgressEmptyText = (notificationData) => {
    return !notificationData.recipient?.to?.moduleProgress ? S.getLocaleText("customizedNotification.notificationConfigurationPopup.recipients.recipientProgressEmpty") : "";
}

/**
 * Gets the error text for email subject validation.
 * @param {Object} notificationData - The notification data.
 * @param {Array} managerTypes - Array of manager types.
 * @param {string} moduleType - Type of module.
 * @returns {string} - The error text for email subject.
 */
export const getEmailSubjectErrorText = (notificationData, managerTypes, moduleType) => {
    const emailSubject = notificationData.subject || "";
    const invalidPlaceholderString = getInvalidPlaceholders(emailSubject, managerTypes, moduleType);
    if (isNilOrEmpty(emailSubject)) {
        return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emptySubjectFieldMsg");
    } else if (emailSubject.length > MAX_EMAIL_SUBJECT_LENTGH) {
        return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.maxCharacterLimitReachedMsg");
    } else if (invalidPlaceholderString) {
        return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.invalidPlaceholderMsg").format(invalidPlaceholderString);
    }
    return "";
}

/**
 * Gets the error text for email body validation.
 * @param {Object} notificationData - The notification data.
 * @param {Array} managerTypes - Array of manager types.
 * @param {string} moduleType - Type of module.
 * @returns {string} - The error text for email body.
 */
export const getEmailBodyErrorText = (notificationData, managerTypes, moduleType) => {
    const emailBody = notificationData.body || "";
    const invalidPlaceholderString = getInvalidPlaceholders(emailBody, managerTypes, moduleType);
    if (isNilOrEmpty(emailBody)) {
        return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.emptyBodyFieldMsg");
    } else if (emailBody.length > MAX_EMAIL_BODY_LENGTH) {
        return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.maxCharacterLimitReachedMsg");
    } else if (invalidPlaceholderString) {
        return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailMessage.invalidPlaceholderMsg").format(invalidPlaceholderString);
    }
    return "";
}

/**
 * Parses and sets the frequency and value settings based on provided configuration.
 * @param {Object} settings - The settings object.
 * @returns {Object} - Parsed frequency and value settings.
 */
export const parseAndSetFrequencyAndValue = (settings) => {
    const { interval, timerConfig = null } = settings;
    if (interval === NotificationInterval.ONCE || interval === NotificationInterval.INSTANT) {
        return {};
    } else {
        const parsedConfig = parseCronExpression(timerConfig);
        return parsedConfig || {};
    }
}

/**
 * Gets the error text for frequency value validation.
 * @param {Object} notificationData - The notification data.
 * @returns {string} - The error text for frequency value.
 */
export const getFrequencyValueErrorText = (notificationData) => {
    const { frequencyValue, frequencyType } = notificationData.frequencySetting;
    const isMonth = frequencyType === RecurringFrequencyType.EVERY_MONTH;
    const isWeek = frequencyType === RecurringFrequencyType.EVERY_WEEK;
    if (isMonth || isWeek) {
        const isFrequencyValueEmpty = frequencyValue?.length === 0;
        const errorText = isMonth ? S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.dateValueErrorText") : S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.dayValueErrorText");
        return isFrequencyValueEmpty ? errorText : "";
    }

    return "";
}

/**
 * Gets the error text for interval days validation.
 * @param {Object} notificationData - The notification data.
 * @returns {string} - The error text for interval days.
 */
export const getIntervalDaysErrorText = (notificationData) => {
    const { days, startedOn } = notificationData.settings;
    if (isNilOrEmpty(startedOn) || COUNTER_AND_DROPDOWN_EVENTS.includes(startedOn)) {
        const minDays = new Set([NotificationTrigger.BEFORE_BATCH_START, NotificationTrigger.BEFORE_SESSION_START]).has(startedOn) ? 0 : MIN_DURATION_DAYS;
        const isValidNumber = isNumber(days) && (parseInt(days, 10) >= minDays && parseInt(days, 10) <= MAX_DURATION_DAYS);
        return isValidNumber ? "" : S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.daysCounterErrorText");
    } else if (new Set([NotificationTrigger.BEFORE_BATCH_START, NotificationTrigger.BEFORE_SESSION_START]).has(startedOn)) {
        const isValidNumber = isNumber(days) && (parseInt(days, 10) >= 0 && parseInt(days, 10) <= MAX_DURATION_DAYS);
        return isValidNumber ? "" : S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.daysCounterErrorText");
    }
    return "";
}

/**
 * Gets the error text for starts on event validation.
 * @param {Object} notificationData - The notification data.
 * @returns {string} - The error text for starts on event.
 */
export const getStartedOnEventErrorText = (notificationData) => {
    const { startedOn } = notificationData.settings;
    if (isNilOrEmpty(startedOn)) {
        return S.getLocaleText("customizedNotification.notificationConfigurationPopup.emailSettings.eventsEmptyErrorText");
    }
    return "";
}

/**
 * Checks if mandatory fields are filled based on the provided view type and notification data.
 * @param {number} viewType - The current view type.
 * @param {Object} notificationData - The notification data.
 * @param {Array} managerTypes - Array of manager types.
 * @param {string} moduleType - Type of module.
 * @returns {Object} - Status of mandatory fields.
 */
export const getMandatoryFieldsStatus = (viewType = 0, notificationData, managerTypes, moduleType) => {
    const result = {
        isEmpty: false,
        mandatoryFields: {}
    };

    switch (viewType) {
        case ConfigurationPanelViewType.RECIPIENTS:
            result.mandatoryFields.isRecipientProgressEmpty = !!getRecipientProgressEmptyText(notificationData);
            result.isEmpty = result.mandatoryFields.isRecipientProgressEmpty;
            break;
        case ConfigurationPanelViewType.EMAIL_MESSAGE:
            result.mandatoryFields.isEmailSubjectEmpty = !!getEmailSubjectErrorText(notificationData, managerTypes, moduleType);
            result.mandatoryFields.isEmailBodyEmpty = !!getEmailBodyErrorText(notificationData, managerTypes, moduleType);
            result.isEmpty = result.mandatoryFields.isEmailSubjectEmpty || result.mandatoryFields.isEmailBodyEmpty;
            break;
        case ConfigurationPanelViewType.SETTINGS:
            switch (moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                    result.mandatoryFields.isEventEmpty = !notificationData.settings?.startedOn;
                    result.mandatoryFields.isDaysEmpty = !!getIntervalDaysErrorText(notificationData);
                    result.isEmpty = result.mandatoryFields.isEventEmpty || result.mandatoryFields.isDaysEmpty;
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                default:
                    result.mandatoryFields.isDaysEmpty = !!getIntervalDaysErrorText(notificationData);
                    result.mandatoryFields.isStartedOnEmpty = !!getStartedOnEventErrorText(notificationData);
                    result.mandatoryFields.isFrequencyValueEmpty = !!getFrequencyValueErrorText(notificationData);
                    result.isEmpty = result.mandatoryFields.isDaysEmpty || result.mandatoryFields.isStartedOnEmpty || result.mandatoryFields.isFrequencyValueEmpty;
                    break;
            }
            break;
    }

    return result;
}

/**
 * Gets all placeholder mappings including template strings and manager types.
 * @param {Array} managerTypes - Array of manager types.
 * @returns {Array} - Array of [key, displayName] pairs for all placeholders.
 */
export const getAllPlaceholderMappings = (managerTypes = [], trigger = null) => {
    const templateMappings = [
        ["firstName", "First Name"],
        ["lastName", "Last Name"],
        ["programName", "{term_program_1} Name"],
        ["skillName", "{term_skill_short_1} Name"],
        ["moduleName", "{term_module_1} Name"],
        ["moduleTypeName", "{term_module_1} Type"],
        ["batchName", "{term_batch_1} Name"],
        ["batchStartDate", "{term_batch_1} Start Date"],
        ["batchEndDate", "{term_batch_1} End Date"]
    ];
    const isBatchLevel = trigger === ClassroomNotificationTrigger.BEFORE_BATCH_START;
    const isSurveyReminder = trigger === ClassroomNotificationTrigger.AFTER_BATCH_COMPLETE_SURVEY_REMINDER;
    if (!(isBatchLevel || isSurveyReminder)) {
        templateMappings.push(["sessionName", "Session Name"]);
        templateMappings.push(["sessionStartDate", "Session Start Date"]);
        templateMappings.push(["sessionEndDate", "Session End Date"]);
        templateMappings.push(["attendanceStatus", "Attendance Status"]);
    }
    if(isSurveyReminder){
        templateMappings.push(["surveyName", "Survey Name"]);
    }
    const managerMappings = managerTypes.map((type) => [
        formatManagerTypeKey(type.managerTypeName),
        type.managerTypeName
    ]);

    return [...templateMappings, ...managerMappings];
};
