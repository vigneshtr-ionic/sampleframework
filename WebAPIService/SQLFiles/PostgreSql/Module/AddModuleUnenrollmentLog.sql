INSERT INTO Module_UnEnrollment_Log (
    Module_Id,
    User_Id,
    Unenrolled_By,
    Unenrolment_Context,
    Updated_On
) 
VALUES (
    @moduleId,
    @learnerUserId,
    @currentUserId,
    @unEnrollmentContext,
    CURRENT_TIMESTAMP
);