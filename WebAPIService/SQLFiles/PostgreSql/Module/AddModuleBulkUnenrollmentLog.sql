WITH cteLearnerIds AS (
    SELECT string_split(@learnerIds, ',') AS User_Id
)
INSERT INTO Module_UnEnrollment_Log (
    Module_Id,
    User_Id,
    Unenrolled_By,
    Unenrolment_Context,
    Updated_On
)
SELECT
    @moduleId,
    User_Id,
    @unEnrolledBy,
    @unEnrollmentContext,
    CURRENT_TIMESTAMP
FROM
    cteLearnerIds;