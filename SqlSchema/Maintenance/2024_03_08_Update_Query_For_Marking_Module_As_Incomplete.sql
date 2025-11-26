WITH CTEModuleAudiences AS (
    SELECT
        User_Id,
        Module_ID,
        Audience_Batch_Id,
        Participation_log,
        Is_Complete,
        Completion_Percentage
    FROM
        Module_Audiences
    WHERE
        Is_Complete = 1 AND 
        Completion_Percentage = 100 AND
        ISJSON(Participation_log) > 0
),

CTESettings AS (
    SELECT
        CAST(JSON_VALUE(Setting_Value, '$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) AS ConsiderAllSessionAttendance,
		CAST(JSON_VALUE(Setting_Value, '$.classroomModuleConfig.completionOnlyOnSurveySubmission') AS BIT) AS SurveyMandatory
    FROM
        Application_Settings
    WHERE
        Setting_Id = 44
),

CTEAbsentInBatch AS (
    SELECT
        User_Id,
        Module_ID,
        Audience_Batch_Id AS Batch_Id
    FROM
        CTEModuleAudiences
    WHERE
        ISJSON(Participation_log) > 0
        AND (
            JSON_QUERY(Participation_log, '$.sessionParticipationLog') IS NULL
            OR JSON_QUERY(ISNULL(NULLIF(Participation_log, ''), '{}'), '$.sessionParticipationLog') = '[]'
        )
        AND JSON_VALUE(ISNULL(NULLIF(Participation_log, ''), '{}'), '$.attendance') IN (1,2)
),

CTEAbsentInAllSession AS(
	SELECT
        MA.User_Id,
        MA.Module_ID,
        MA.Audience_Batch_Id AS Batch_Id
    FROM
        CTEModuleAudiences MA
    JOIN CTESettings S ON S.ConsiderAllSessionAttendance = 0
    WHERE
        ISJSON(MA.Participation_log) > 0
        AND JSON_QUERY(MA.Participation_log, '$.sessionParticipationLog') IS NOT NULL
        AND JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog') <> '[]'
        AND NOT EXISTS
		(
	            SELECT attendance
				FROM OPENJSON(JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog'))
				WITH (
						attendance INT '$.attendance'
					)
				WHERE attendance = 0
		)
),

CTEAbsentInAnySessions AS (
    SELECT
		MA.User_Id,
        MA.Module_ID,
        MA.Audience_Batch_Id AS Batch_Id
    FROM
        CTEModuleAudiences MA
    JOIN CTESettings S ON S.ConsiderAllSessionAttendance = 1
    WHERE
        ISJSON(MA.Participation_log) > 0
        AND JSON_QUERY(MA.Participation_log, '$.sessionParticipationLog') IS NOT NULL
        AND JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog') <> '[]'
        AND NOT ( 
				0
				=
				ALL
				(
					SELECT attendance
					FROM OPENJSON(JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog'))
					WITH (
						attendance INT '$.attendance'
					)
				)
			)
),

CTEAllAbsentModuleAudiences AS (
    SELECT
		User_Id,
        Module_ID,
        Batch_Id
    FROM
        CTEAbsentInBatch
    UNION
    SELECT
		User_Id,
        Module_ID,
        Batch_Id
    FROM
        CTEAbsentInAnySessions
	UNION
	SELECT
		User_Id,
        Module_ID,
        Batch_Id
	FROM
		CTEAbsentInAllSession
)

Update MA
SET MA.Is_Complete = 0 , MA.Completed_On = null, MA.Completion_Percentage = 0, MA.Updated_On = GETUTCDATE()
FROM  Module_Audiences MA
JOIN CTEAllAbsentModuleAudiences AAM ON AAM.Module_Id = MA.Module_ID and MA.User_Id = AAM.User_Id
GO