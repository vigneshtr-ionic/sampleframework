CREATE OR ALTER VIEW [dbo].[ClassRoom_Module_Users] AS
WITH SettingValue AS (
    SELECT CAST(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) as ConsiderAllSessions
    FROM Application_Settings 
    WHERE Setting_Id = 44
),
SessionStats AS (
    SELECT 
        mspl.Module_Id,
        mspl.User_Id,
        mspl.Batch_Id,
        COUNT(1) as TotalParticipationRecords,
        COUNT(CASE WHEN mspl.Attendance = 0 THEN 1 END) as SessionsAttended,
        COUNT(CASE WHEN mspl.Attendance != 0 THEN 1 END) as SessionsNotAttended,
        STRING_AGG(NULLIF(Comments,''),',') as AggregatedComments,
        '[' + STRING_AGG(
            '{"attendance":' + CAST(ISNULL(Attendance, 0) AS NVARCHAR) + 
            ',"comments":"' + ISNULL(Comments, '') + 
            '","sessionId":' + CAST(ISNULL(Session_Id, 0) AS NVARCHAR) + 
            ',"scannedOn":"' + ISNULL(Scanned_On, '') + 
            '","isByQrCode":' + CAST(ISNULL(Is_By_QR_Code, 0) AS NVARCHAR) + 
            ',"joinUrl":"' + ISNULL(Join_Url, '') + '"}', ','
        ) + ']' as SessionLogJson
    FROM Module_Session_Participation_Log mspl
    GROUP BY mspl.Module_Id, mspl.User_Id, mspl.Batch_Id
),
BatchSessionCounts AS (
    SELECT 
        bs.Module_Id,
        bs.Batch_Id,
        COUNT(1) as TotalSessions
    FROM Batch_Sessions bs
    GROUP BY bs.Module_Id, bs.Batch_Id
),
EvaluationInfo AS (
    SELECT DISTINCT
        e.Evaluation_Entity_Id as Module_Id,
        e.Evaluation_Id,
        1 as HasSurvey
    FROM Evaluations e
),
SurveyAttendance AS (
    SELECT DISTINCT
        ea.Evaluator_User_Id as User_Id,
        e.Evaluation_Entity_Id as Module_Id,
        er.Evaluation_Run_Entity_Id as Batch_Id,
        1 as SurveyAttended
    FROM Evaluation_Audiences ea
    JOIN Evaluation_Runs er ON ea.Evaluation_Id = er.Evaluation_Id 
        AND ea.Evaluation_Run_Id = er.Evaluation_Run_Id
    JOIN Evaluations e ON ea.Evaluation_Id = e.Evaluation_Id
    WHERE ea.Evaluation_Status = 1
)

SELECT 
    ma.Module_Id,
    ma.User_Id,
    mb.Batch_Id,
    mb.Batch_Start_Date as batchStartDate,
    mb.Batch_End_Date as batchEndDate,
    ISNULL(mam.Participant_Mode, 0) as Batch_user_status,
    
    CASE 
        WHEN ISJSON (mb.Batch_MetaData) > 0 AND CAST(JSON_VALUE(mb.Batch_MetaData, '$.isNominationBatch') AS bit) = 1 then '-' --No attendence logic is there for nomination batch so '-'
        WHEN mpl.Attendance = 0 THEN 'present'
        WHEN ss.Module_Id IS NULL THEN 'absent'  -- No session participation records
        WHEN sv.ConsiderAllSessions = 0 AND ss.SessionsAttended > 0 THEN 'present'
        WHEN sv.ConsiderAllSessions = 1 AND ss.SessionsNotAttended = 0 THEN 'present'
        ELSE 'absent'
    END as Attendance_status,
    
    CASE 
        WHEN ss.Module_Id IS NULL THEN mpl.Comments
        ELSE ss.AggregatedComments
    END as Comments,
    
    -- Pre-calculated counts
    ISNULL(bsc.TotalSessions, 0) as TotalSessions,
    ISNULL(ss.SessionsAttended, 0) as SessionsAttended,
    
    ss.SessionLogJson as SessionParticipationLog,
    
    ma.Published_On as EnrolledOn,
    ISNULL(ei.HasSurvey, 0) AS isSurveyAvailable,
    ISNULL(sa.SurveyAttended, 0) AS isSurveyAttended,
    mb.Batch_Status as batchStatus

FROM module_audiences ma
INNER JOIN Modules MODULE ON MODULE.Module_ID = ma.Module_ID AND Module_Type = 4
LEFT JOIN Module_Audience_Metadata mam ON ma.Module_ID = mam.Module_Id AND ma.User_Id = mam.User_Id
LEFT JOIN Module_Participation_Log mpl ON ma.Module_ID = mpl.Module_Id AND ma.User_Id = mpl.User_Id AND mam.Batch_Id = mpl.Batch_Id
LEFT JOIN Module_Batches mb ON mam.Batch_Id = mb.Batch_Id
CROSS JOIN SettingValue sv
LEFT JOIN SessionStats ss ON ma.Module_Id = ss.Module_Id AND ma.User_Id = ss.User_Id AND mb.Batch_Id = ss.Batch_Id
LEFT JOIN BatchSessionCounts bsc ON ma.Module_Id = bsc.Module_Id AND mb.Batch_Id = bsc.Batch_Id
LEFT JOIN EvaluationInfo ei ON ma.Module_Id = ei.Module_Id
LEFT JOIN SurveyAttendance sa ON ma.Module_Id = sa.Module_Id AND ma.User_Id = sa.User_Id AND mb.Batch_Id = sa.Batch_Id;

GO