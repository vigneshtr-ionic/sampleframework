DECLARE @activeStatus INT = 1;
DECLARE @learnerContext INT = 2;
DECLARE @assignmentType INT = 2;
DECLARE @unMarked INT = 2;
--DECLARE @managerId INT = 6547;
--DECLARE @moduleId INT = 17763;
--DECLARE @batchId INT = 6364;
--DECLARE @userIds VARCHAR(MAX) = '1,2,3';

DECLARE @Reportees TABLE(UserId INT);
DECLARE @Evaluators TABLE(UserId INT);

    
INSERT INTO @Reportees
SELECT value FROM string_split(@userIds, ',');

-- Extract evaluators from assignment metadata
WITH AssignmentMetaData AS (
    SELECT a.Activity_Meta_Information
    FROM Module_Activities_Mapping mam
    JOIN Activities a ON mam.Activity_Id = a.Activity_Id
    WHERE mam.Module_ID = @moduleId 
      AND a.Activity_Type_ID = @assignmentType
)
INSERT INTO @Evaluators
SELECT DISTINCT 
      CASE 
          WHEN meta.evaluatorType > 0 THEN manager.Manager_Id
          ELSE meta.evaluators
      END AS EvaluatorId
  FROM AssignmentMetaData am
  CROSS APPLY (
      SELECT JSON_VALUE(am.Activity_Meta_Information, '$.evaluators') AS evaluators,
             JSON_VALUE(am.Activity_Meta_Information, '$.evaluatorType') AS evaluatorType
  ) AS meta
  LEFT JOIN User_Managers manager
      ON meta.evaluatorType > 0
      AND manager.Manager_Type_Id = meta.evaluatorType
   LEFT JOIN Module_Audiences module_Audience
       ON manager.User_Id = module_Audience.User_Id
       AND module_Audience.Module_ID = @moduleId

IF @batchId > 0
BEGIN
    WITH BatchData AS (
        SELECT 
            ma.User_Id,
            -- Determine if user is enrolled in a single batch
            CASE 
                WHEN COUNT(DISTINCT mpl.Batch_Id) = 1 THEN MIN(mpl.Batch_Id)
                ELSE NULL
            END AS EnrolledBatchId,
            -- Check if user is in multiple batches
            CASE 
                WHEN COUNT(DISTINCT mpl.Batch_Id) > 1 THEN 1
                ELSE 0
            END AS IsInMultipleBatches,
            -- Check if user is enrolled in the specific batch
            CASE 
                WHEN COUNT(CASE WHEN mpl.Batch_Id = @batchId THEN 1 END) > 0 THEN 1
                ELSE 0
            END AS IsEnrolled
        FROM Module_Audiences ma
        -- Join with participation logs to get batch enrollment data
        LEFT JOIN Module_Participation_Log mpl 
            ON ma.Module_Id = mpl.Module_Id 
            AND ma.User_Id = mpl.User_Id
            AND (
                mpl.Batch_Id = @batchId 
                OR mpl.Attendance = @unMarked 
                OR mpl.Attendance IS NULL
            )
        WHERE ma.Module_Id = @moduleId
        GROUP BY ma.User_Id
    ),
    -- Get batch instructors for the module
    BatchInstructors AS (
        SELECT DISTINCT mbi.Instructor_User_Id
        FROM Module_Batch_Instructors mbi
        WHERE mbi.Module_Id = @moduleId
    )
    SELECT 
        r.UserId AS UserId,
        (
            SELECT
                CASE 
                    WHEN e.UserId IS NOT NULL THEN 'EVALUATOR'
                    WHEN bd.IsEnrolled = 1 THEN 'ENROLLED'
                    WHEN bi.Instructor_User_Id IS NOT NULL THEN 'BATCH_INSTRUCTOR'
                    WHEN bd.EnrolledBatchId IS NOT NULL THEN 'ACTIVE_IN_SINGLE_BATCH'
                WHEN bd.IsInMultipleBatches IS NOT NULL THEN 'ACTIVE_IN_MULTI_BATCH'
                    ELSE 'CAN_ENROLL'
                END AS EnrollmentStatusCode,
                CASE 
                    WHEN bd.EnrolledBatchId IS NOT NULL THEN mb.Batch_Name
                    ELSE NULL
                END AS EnrolledStatusMessage
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
        ) AS EnrollmentDetail
    FROM @Reportees r
    LEFT JOIN @Evaluators e ON e.UserId = r.UserId
    LEFT JOIN BatchData bd ON r.UserId = bd.User_Id
    LEFT JOIN BatchInstructors bi ON r.UserId = bi.Instructor_User_Id
    LEFT JOIN Module_Batches mb ON bd.EnrolledBatchId = mb.Batch_Id
    ORDER BY r.UserId;
END
ELSE
BEGIN
    -- Simplified logic when no specific batch is targeted
    SELECT 
        r.UserId AS UserId,
        (
            SELECT
                CASE 
                    WHEN e.UserId IS NOT NULL THEN 'EVALUATOR'
                WHEN ma.User_Id IS NOT NULL THEN 'ENROLLED'
                    ELSE 'CAN_ENROLL'
                END AS EnrollmentStatusCode,
                NULL AS EnrolledStatusMessage
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
        ) AS EnrollmentDetail
    FROM @Reportees r
    LEFT JOIN @Evaluators e ON e.UserId = r.UserId
    LEFT JOIN Module_Audiences ma ON r.userId = ma.User_Id AND ma.Module_ID = @moduleId
    ORDER BY r.UserId;
END
