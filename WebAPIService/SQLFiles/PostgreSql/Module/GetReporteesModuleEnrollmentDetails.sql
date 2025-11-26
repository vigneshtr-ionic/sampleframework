DROP TABLE IF EXISTS tblParams;

CREATE TEMP TABLE tblParams AS
    SELECT
    @userIds AS userIds,
    @moduleId AS moduleId,
    @batchId AS batchId;

DO $$
DECLARE
    activeStatus INTEGER := 1;
    learnerContext INTEGER := 2;
    assignmentType INTEGER := 2;
    unMarked INTEGER := 2;
    v_batchId INTEGER;
    v_moduleId INTEGER;
    v_userIds TEXT;

BEGIN
    SELECT userIds, moduleId, batchId
    INTO v_userIds, v_moduleId, v_batchId
    FROM tblParams LIMIT 1;

    -- Temporary tables for Reportees and Evaluators
    CREATE TEMP TABLE Reportees(UserId INT);
    CREATE TEMP TABLE Evaluators(UserId INT);

    -- Insert reportees
    INSERT INTO Reportees
    SELECT CAST(value AS INTEGER)
    FROM unnest(string_to_array(v_userIds, ',')) AS value;

    -- Assignment metadata CTE
    WITH AssignmentMetaData AS (
        SELECT a.Activity_Meta_Information::jsonb AS Activity_Meta_Information
        FROM Module_Activities_Mapping mam
        JOIN Activities a ON mam.Activity_Id = a.Activity_Id
        WHERE mam.Module_ID = v_moduleId
          AND a.Activity_Type_ID = assignmentType
    )
    INSERT INTO Evaluators
    SELECT DISTINCT
           CASE
               WHEN (am.Activity_Meta_Information->>'evaluatorType')::INTEGER > 0 THEN manager.Manager_Id
               ELSE (am.Activity_Meta_Information->>'evaluators')::INTEGER
           END AS EvaluatorId
    FROM AssignmentMetaData am
    LEFT JOIN User_Managers manager
           ON (am.Activity_Meta_Information->>'evaluatorType')::INTEGER > 0
           AND manager.Manager_Type_Id = (am.Activity_Meta_Information->>'evaluatorType')::INTEGER
    LEFT JOIN Module_Audiences module_Audience
           ON manager.User_Id = module_Audience.User_Id
           AND module_Audience.Module_ID = v_moduleId;

    IF v_batchId > 0 THEN -- For Classroom

        WITH BatchData AS (
            SELECT ma.User_Id,
                   CASE WHEN COUNT(DISTINCT (ma.Participation_Log->>'batchId')::INTEGER) = 1
                        THEN MIN((ma.Participation_Log->>'batchId')::INTEGER)
                   ELSE NULL
                   END AS EnrolledBatchId,
                   CASE WHEN COUNT(DISTINCT (ma.Participation_Log->>'batchId')::INTEGER) > 1 THEN 1 ELSE 0 END AS IsInMultipleBatches,
                   CASE WHEN SUM(CASE WHEN (ma.Participation_Log->>'batchId')::INTEGER = v_batchId THEN 1 ELSE 0 END) > 0 THEN 1 ELSE 0 END AS IsEnrolled
            FROM Module_Audiences ma,
                 LATERAL jsonb_array_elements(ma.Participation_Log->'additionalParticipationLogs') AS additionalParticipationLogs
            WHERE ma.Module_ID = v_moduleId
              AND ma.Participation_Log IS NOT NULL
              AND (ma.Participation_Log->>'batchId')::INTEGER = v_batchId
                 OR (additionalParticipationLogs->>'batchId')::INTEGER = v_batchId
                 OR (additionalParticipationLogs->>'attendance')::INTEGER = unMarked
                 OR additionalParticipationLogs->>'attendance' IS NULL
            GROUP BY ma.User_Id
        ),
        BatchInstructors AS (
            SELECT DISTINCT mbi.Instructor_User_Id
            FROM Module_Batch_Instructors mbi
            WHERE mbi.Module_Id = v_moduleId
        )

        SELECT r.UserId AS UserId,
        jsonb_build_object(
            'EnrollmentStatusCode',
            CASE
                WHEN e.UserId IS NOT NULL THEN 'EVALUATOR'
                WHEN bd.IsEnrolled = 1 THEN 'ENROLLED'
                WHEN bi.Instructor_User_Id IS NOT NULL THEN 'BATCH_INSTRUCTOR'
                WHEN bd.EnrolledBatchId IS NOT NULL THEN 'ACTIVE_IN_SINGLE_BATCH'
                WHEN bd.IsInMultipleBatches = 1 THEN 'ACTIVE_IN_MULTI_BATCH'
                ELSE 'CAN_ENROLL'
            END,
            'EnrolledStatusMessage',
            CASE
                WHEN bd.EnrolledBatchId IS NOT NULL THEN mb.Batch_Name
                ELSE NULL
            END
        ) AS EnrollmentDetail
        FROM Reportees r
        LEFT JOIN Evaluators e ON e.UserId = r.UserId
        LEFT JOIN BatchData bd ON r.UserId = bd.User_Id
        LEFT JOIN BatchInstructors bi ON r.UserId = bi.Instructor_User_Id
        LEFT JOIN Module_Batches mb ON bd.EnrolledBatchId = mb.Batch_Id
        ORDER BY r.UserId;

    ELSE
        SELECT r.UserId AS UserId,
        jsonb_build_object(
            'EnrollmentStatusCode',
            CASE
                WHEN e.UserId IS NOT NULL THEN 'EVALUATOR'
                WHEN ma.User_Id IS NOT NULL THEN 'ENROLLED'
                ELSE 'CAN_ENROLL'
            END,
            'EnrolledStatusMessage', NULL
        ) AS EnrollmentDetail
        FROM Reportees r
        LEFT JOIN Evaluators e ON e.UserId = r.UserId
        LEFT JOIN Module_Audiences ma ON r.userId = ma.User_Id AND ma.Module_ID = moduleId
        ORDER BY r.UserId;

    END IF;

END $$;
