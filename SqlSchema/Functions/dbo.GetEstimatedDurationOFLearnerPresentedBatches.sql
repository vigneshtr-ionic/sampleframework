CREATE OR ALTER FUNCTION dbo.GetEstimatedDurationOFLearnerPresentedBatches (
    @userId INT,
    @moduleId INT = 0,
    @fromTimePeriod DATETIME = NULL,
    @toTimePeriod DATETIME = NULL
)
RETURNS INT
AS
BEGIN
    DECLARE @totalTimeSpentInMins INT = 0;
    DECLARE @allSessionAttendanceImportant BIT = (
        SELECT CAST(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) 
        FROM Application_Settings 
        WHERE Setting_Id = 44
    );
    DECLARE @classroomModuleType INT = 4;
    DECLARE @batchCompletedStatus INT = 3;
    DECLARE @isTimePeriodFilterApplied BIT = CASE WHEN @fromTimePeriod IS NOT NULL AND @toTimePeriod IS NOT NULL THEN 1 ELSE 0 END;

    DECLARE @FilteredResults TABLE (
        sessionId INT NULL,
        batchId INT
    );

    DECLARE @batchIds TABLE (
        batchId INT
    );

    WITH FilteredBatches AS (
        SELECT mb.batch_Id
        FROM Module_batches mb
        JOIN Module_Audiences ma ON ma.module_id = mb.Module_Id AND ma.User_Id = @userId
        WHERE mb.batch_status = @batchCompletedStatus
        AND (@moduleId = 0 OR mb.Module_Id = @moduleId)
    ),
    -- Replace JSON parsing with normalized table queries
    UserAttendanceRecords AS (
        SELECT DISTINCT
            mam.Batch_Id,
            mpl.Attendance,
            ma.Module_Id
        FROM Module_Audiences ma
        INNER JOIN Module_Audience_Metadata mam ON ma.Module_Id = mam.Module_Id AND ma.User_Id = mam.User_Id
        INNER JOIN Modules m ON m.Module_ID = ma.Module_ID AND m.Module_Type = @classroomModuleType
        LEFT JOIN Module_Participation_Log mpl ON ma.User_Id = mpl.User_Id 
            AND ma.Module_Id = mpl.Module_Id 
            AND mam.Batch_Id = mpl.Batch_Id
        WHERE ma.user_id = @userId
        AND (@moduleId = 0 OR ma.Module_ID = @moduleId)
    ),
    -- Get session-level attendance from normalized table
    SessionAttendanceRecords AS (
        SELECT DISTINCT
            mspl.Session_Id as sessionId,
            mspl.Batch_Id as batchId,
            mspl.Attendance
        FROM Module_Audiences ma
        INNER JOIN Module_Audience_Metadata mam ON ma.Module_Id = mam.Module_Id AND ma.User_Id = mam.User_Id
        INNER JOIN Modules m ON m.Module_ID = ma.Module_ID AND m.Module_Type = @classroomModuleType
        INNER JOIN Module_Session_Participation_Log mspl ON ma.User_Id = mspl.User_Id 
            AND ma.Module_Id = mspl.Module_Id 
            AND mam.Batch_Id = mspl.Batch_Id
        WHERE ma.user_id = @userId
        AND (@moduleId = 0 OR ma.Module_ID = @moduleId)
        AND mspl.Attendance = 0 -- Present
    ),
    -- Users present at session level
    PresentSessions AS (
        SELECT 
            sar.sessionId,
            uar.Batch_Id as batchId
        FROM UserAttendanceRecords uar
        JOIN FilteredBatches fb ON fb.batch_Id = uar.Batch_Id
        JOIN SessionAttendanceRecords sar ON sar.batchId = uar.Batch_Id
        WHERE sar.Attendance = 0 -- Present
    ),
    -- Users present at batch level but no session-level attendance recorded
    BatchLevelAttendance AS (
        SELECT 
            NULL AS sessionId,
            uar.Batch_Id as batchId
        FROM UserAttendanceRecords uar
        JOIN FilteredBatches fb ON fb.batch_Id = uar.Batch_Id
        WHERE uar.Attendance = 0 -- Present at batch level
        AND NOT EXISTS (
            SELECT 1 
            FROM Module_Session_Participation_Log mspl 
            WHERE mspl.User_Id = @userId 
            AND mspl.Batch_Id = uar.Batch_Id
        )
    )

    -- Insert all attendance records
    INSERT INTO @FilteredResults (sessionId, batchId)
    SELECT sessionId, batchId FROM PresentSessions
    UNION
    SELECT sessionId, batchId FROM BatchLevelAttendance;

    -- Handle session attendance importance logic
    IF @allSessionAttendanceImportant = 1
    BEGIN
        WITH SessionCounts AS (
            SELECT 
                batchId,
                COUNT(sessionId) AS sessionCount
            FROM @FilteredResults
            WHERE sessionId IS NOT NULL
            GROUP BY batchId
        )
        INSERT INTO @batchIds (batchId)
        -- Batches where user attended ALL sessions
        SELECT sc.batchId
        FROM SessionCounts sc
        JOIN Batch_Sessions bs ON bs.Batch_Id = sc.batchId
        GROUP BY sc.batchId
        HAVING COUNT(bs.Module_SessionRecord_Id) = (
            SELECT sessionCount FROM SessionCounts WHERE batchId = sc.batchId
        )
        UNION ALL
        -- Batches with no session-level attendance (batch-level attendance only)
        SELECT batchId
        FROM @FilteredResults
        WHERE sessionId IS NULL
        GROUP BY batchId;
    END
    
    IF @allSessionAttendanceImportant = 0 
    BEGIN
        INSERT INTO @batchIds (batchId)
        SELECT DISTINCT batchId
        FROM @FilteredResults
    END

    SELECT @totalTimeSpentInMins = COALESCE(SUM(timeSpent), 0)
    FROM (
        -- Time for batches without sessions (use batch duration)
        SELECT 
            mb.batch_Id,
            CASE 
                WHEN COUNT(bs.Module_SessionRecord_Id) = 0 THEN
                    COALESCE(DATEDIFF(MINUTE, mb.Batch_Start_Date, mb.Batch_End_Date), 0)
                ELSE 0
            END AS timeSpent
        FROM @batchIds fr
        JOIN Module_batches mb ON fr.batchId = mb.Batch_Id
        LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id
        WHERE (@isTimePeriodFilterApplied = 0 
            OR (mb.Batch_End_Date >= @fromTimePeriod and mb.Batch_End_Date <= @toTimePeriod)
            OR (bs.Session_End_Date >= @fromTimePeriod and bs.Session_End_Date <= @toTimePeriod))
        GROUP BY mb.batch_Id, mb.Batch_Start_Date, mb.Batch_End_Date
        
        UNION ALL
        
        -- Time for batches with sessions (sum session durations)
        SELECT 
            mb.batch_Id,
            CASE 
                WHEN COUNT(bs.Module_SessionRecord_Id) > 0 THEN
                    SUM(DATEDIFF(MINUTE, bs.Session_Start_Date, bs.Session_End_Date))
                ELSE 0
            END AS timeSpent
        FROM @batchIds fr
        JOIN Module_batches mb ON fr.batchId = mb.Batch_Id
        INNER JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id
        WHERE (@isTimePeriodFilterApplied = 0 
            OR (mb.Batch_End_Date >= @fromTimePeriod and mb.Batch_End_Date <= @toTimePeriod)
            OR (bs.Session_End_Date >= @fromTimePeriod and bs.Session_End_Date <= @toTimePeriod))
        GROUP BY mb.batch_Id
    ) AS combined;

    RETURN @totalTimeSpentInMins;
END
GO
