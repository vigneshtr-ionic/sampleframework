Utils.namespace("Skilltron.model.FileProcessing");

Skilltron.model.FileProcessing.FileContextTypes = {
    ACTIVITY: 1,
    BUZZ: 2,
    ASSIGNMENT_QUESTION: 3,
    ASSIGNMENT_RESPONSE: 4,
    BUZZ_COMMENT_ATTACHMENT: 5,
    ASSIGNMENT_ATTACHMENT: 6,
    BATCH_ATTACHMENT:7,
    MODULE_ATTACHMENT:8,
    PROGRAM_CREATION:9,
    SKILL_CREATION:10,
    MODULE_CREATION:11,
    USER_PROFILE:12,
    USER_PROFILE_DOC:13,
    FILE_ATTACHEMENT:14,
    ASSIGNMENT_RESPONSE_FEEDBACK: 15,
    EMAIL_SETTINGS: 16,
    OJT_QUESTION_REFERENCE: 18,
    OJT_RESPONSE_PROOF: 19,
    OJT_PROOF: 20,
    EVALUATION_RESPONSE_ATTACHMENT: 22,
    OJT_CREATION: 23,
    BULK_CERTIFICATE_CREATION: 24,
    CERTIFICATE_CREATION: 25,
    SESSION_ATTENDANCE_PROOF: 26
};

Skilltron.model.FileProcessing.SupportedDocumentFileExtensions = [
    "ppt", "pptx", "pdf", "doc", "docx"
];

Skilltron.model.FileProcessing.SupportedParserFileExtension = [
    "pdf", "mp4", "webm", "mp3", "aac"
];

Skilltron.model.FileProcessing.VideoLimitForParserInMts = 120 * 60; // 120 minutes

Skilltron.model.FileProcessing.DocumentLimitForParserInCount = 150; // 150 pages

Skilltron.model.FileProcessing.SupportedVideoFileExtensions = [
    "mp4", "webm", "mov" // Video formats
];

Skilltron.model.FileProcessing.SupportedAudioFileExtensions = [
    "mp3","aac" // Audio formats
];

Skilltron.model.FileProcessing.SupportedImageExtensions = [
    "png", "jpg", "gif", "jpeg","heic","HEIC"
];

Skilltron.model.FileProcessing.SupportedInteractiveFileExtensions = [
    "zip", "ppt", "pptx"
];

Skilltron.model.FileProcessing.SupportedExcelImportFileExtensions = [
    "xls", "xlsx"
];

Skilltron.model.FileProcessing.SupportedCompressedImportFileExtensions = [
    "zip"
];
