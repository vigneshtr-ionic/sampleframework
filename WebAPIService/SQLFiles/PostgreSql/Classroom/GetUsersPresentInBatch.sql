WITH module_config AS (
    SELECT 44 AS moduleConfig
),
is_all_session_attendance_important AS (
    SELECT 
        (Setting_Value::jsonb -> 'classroomModuleConfig' ->> 'considerAllSessionAttendanceForBatchCompletion')::boolean AS isAllSessionAttendanceImportant
    FROM 
        Application_Settings
    WHERE 
        Setting_Id = (SELECT moduleConfig FROM module_config)
),
batch_sessions_count AS (
    SELECT 
        COUNT(1) AS batchSessionsCount
    FROM 
        Batch_Sessions
    WHERE 
        Module_Id = @moduleId
        AND Batch_id = @batchId
),
participation_logs AS (
    SELECT 
        User_Id AS UserId,
        pl.value AS sessionParticipationLog,
        (pl.value::jsonb ->> 'attendance')::int AS attendance
    FROM 
        Module_Audiences,
        jsonb_array_elements(Participation_log) AS pl(value)
    WHERE 
        Module_ID = @moduleId
        AND (pl.value ->> 'batchId')::int = @batchId

    UNION ALL

    SELECT 
        User_Id AS UserId,
        apl.value AS sessionParticipationLog,
        (apl.value::jsonb ->> 'attendance')::int AS attendance
    FROM 
        Module_Audiences,
        jsonb_array_elements(Participation_log -> 'additionalParticipationLogs') AS apl(value)
    WHERE 
        Module_ID = @moduleId
        AND (apl.value ->> 'batchId')::int = @batchId
),
filtered_users AS (
    SELECT 
        UserId
    FROM 
        participation_logs,
        is_all_session_attendance_important,
        batch_sessions_count
    WHERE 
        UserId IN (
            SELECT 
                jsonb_array_elements_text(@userIds::jsonb)::int
        )
        AND (
            CASE
                WHEN 
                    batch_sessions_count.batchSessionsCount = 0
                    AND (sessionParticipationLog = '[]' OR sessionParticipationLog IS NULL)
                    AND attendance = 0
                THEN 0
                WHEN 
                    is_all_session_attendance_important.isAllSessionAttendanceImportant = FALSE
                    AND batch_sessions_count.batchSessionsCount > 0
                    AND (sessionParticipationLog <> '[]' AND sessionParticipationLog IS NOT NULL)
                    AND (
                        SELECT 
                            COUNT(1)
                        FROM 
                            jsonb_array_elements(sessionParticipationLog::jsonb) AS sp(attendance)
                        WHERE 
                            (sp.attendance ->> 'attendance')::int = 0
                    ) > 0
                THEN 0
                WHEN 
                    is_all_session_attendance_important.isAllSessionAttendanceImportant = TRUE
                    AND batch_sessions_count.batchSessionsCount > 0
                    AND (sessionParticipationLog <> '[]' AND sessionParticipationLog IS NOT NULL)
                    AND batch_sessions_count.batchSessionsCount = (
                        SELECT 
                            COUNT(1)
                        FROM 
                            jsonb_array_elements(sessionParticipationLog::jsonb) AS sp(attendance)
                        WHERE 
                            (sp.attendance ->> 'attendance')::int = 0
                    )
                THEN 0
                ELSE 1
            END = 0
        )
)
SELECT 
    UserId
FROM 
    filtered_users;