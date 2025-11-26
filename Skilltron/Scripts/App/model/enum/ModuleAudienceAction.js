const ModuleAudienceAction = {
    NO_ACTION: 0,
    RESET_ANALYTICS: 1,
    CHANGE_DUE_DATE: 2,
    UN_ENROLL: 3,
    SEND_EMAIL_REMAINDER: 4,
    SEND_EMAIL_REMAINDER_NEW: 5,
    SEND_APP_NOTIFICATION: 6,
    SEND_SMS_REMAINDER: 7,
    MARK_AS_COMPLETE: 8,
    UN_ENROLL_BULK: 9,
    RESET_ANALYTICS_USING_EXCEL: 10,
    SEND_WHATSAPP_REMAINDER: 11,
}

Object.freeze(ModuleAudienceAction);

export default ModuleAudienceAction;
