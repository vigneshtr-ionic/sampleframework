--Field declaration
--DECLARE @learnerIds NVARCHAR(MAX)  
--DECLARE @moduleId INT  
--DECLARE @unEnrolledBy INT  
--DECLARE @unEnrollmentContext INT  

--Temp table declarations
DECLARE @tblLearnerIds TABLE (User_Id INT)

INSERT INTO
    @tblLearnerIds
SELECT
    Item
FROM
    UTIL_SplitString(@learnerIds, ',')

INSERT INTO
    Module_UnEnrollment_Log (
        [Module_Id],
        [User_Id],
        [Unenrolled_By],
        [Unenrolment_Context],
        [Updated_On]
    )
SELECT
    @moduleId,
    User_Id,
    @unEnrolledBy,
    @unEnrollmentContext,
    GETUTCDATE()
FROM
    @tblLearnerIds