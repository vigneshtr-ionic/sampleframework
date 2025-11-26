-- DECLARE @moduleId INT = 28158;
-- DECLARE @batchId INT = 24047;
-- DECLARE @userIds NVARCHAR(MAX) = '[1488,264181,264182,264183,264184,264185,264186,140,139,369241]';

DECLARE @moduleConfig INT = 44;
DECLARE @isAllSessionAttendanceImportant BIT = (
    SELECT
        CAST(
            JSON_VALUE(
                Setting_Value,
                '$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion'
            ) AS BIT
        )
    FROM
        Application_Settings
    WHERE
        Setting_Id = @moduleConfig
) 
DECLARE @batchSessionsCount INT = (
    SELECT
        COUNT(1)
    FROM
        Batch_Sessions
    WHERE
        Module_Id = @moduleId
        AND Batch_id = @batchId
)

SELECT DISTINCT
    mam.User_Id AS UserId
FROM
    Module_Audience_Metadata mam
    -- Join with Module_Participation_Log for batch-level attendance
    LEFT JOIN Module_Participation_Log mpl ON (
        mam.Module_Id = mpl.Module_Id 
        AND mam.User_Id = mpl.User_Id 
        AND mam.Batch_Id = mpl.Batch_Id
    )
    LEFT JOIN (
        -- Aggregate session participation data per user/batch
        SELECT 
            Module_Id,
            User_Id,
            Batch_Id,
            COUNT(CASE WHEN Attendance = 0 THEN 1 END) AS PresentSessionsCount,
            COUNT(*) AS TotalSessionsLogged,
            -- Create JSON array of session participation for compatibility
            CONCAT('[', 
                STRING_AGG(
                    CONCAT('{"attendance":', Attendance, ',"sessionId":', Session_Id, '}'), 
                    ','
                ), 
                ']'
            ) AS sessionParticipationLog
        FROM Module_Session_Participation_Log
        GROUP BY Module_Id, User_Id, Batch_Id
    ) mspl ON (
        mam.Module_Id = mspl.Module_Id 
        AND mam.User_Id = mspl.User_Id 
        AND mam.Batch_Id = mspl.Batch_Id
    )
WHERE
    mam.Module_Id = @moduleId
    AND mam.Batch_Id = @batchId
    AND mam.User_Id IN (
        SELECT VALUE FROM OPENJSON(@userIds)
    )
    AND (
        0 = CASE
            -- Case 1: No sessions in batch, user marked as present at batch level
            WHEN (
                @batchSessionsCount = 0
                AND (mspl.sessionParticipationLog IS NULL OR mspl.sessionParticipationLog = '[]')
                AND ISNULL(mpl.Attendance, 1) = 0  -- Present (0) or no record defaults to present
            ) THEN 0
            
            -- Case 2: Present in any session (when all session attendance not required)
            WHEN (
                @isAllSessionAttendanceImportant = 0
                AND @batchSessionsCount > 0
                AND mspl.PresentSessionsCount > 0  -- At least one session marked as present
            ) THEN 0
            
            -- Case 3: Present in all required sessions (when all session attendance required)
            WHEN (
                @isAllSessionAttendanceImportant = 1
                AND @batchSessionsCount > 0
                AND mspl.PresentSessionsCount = @batchSessionsCount  -- Present in all sessions
            ) THEN 0
            
            -- Default case: User not considered present
            ELSE 1
        END
    )