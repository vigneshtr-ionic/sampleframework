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
        Is_Complete = 0 AND 
        Completion_Percentage = 0 AND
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

CTEpresentInBatch AS (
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
        AND JSON_VALUE(ISNULL(NULLIF(Participation_log, ''), '{}'), '$.attendance') = 0
),

CTEPresentInAnySession AS (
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
        AND EXISTS (
            SELECT attendance
            FROM OPENJSON(JSON_QUERY(ISNULL(NULLIF(MA.Participation_log, ''), '{}'), '$.sessionParticipationLog'))
            WITH (
                attendance INT '$.attendance'
            )
            WHERE attendance = 0
        )
),

CTEPresentInAllSessions AS (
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
        AND ( 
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

CTEAllModuleAudiences AS (
    SELECT
		User_Id,
        Module_ID,
        Batch_Id
    FROM
        CTEpresentInBatch
    UNION
    SELECT
		User_Id,
        Module_ID,
        Batch_Id
    FROM
        CTEPresentInAnySession
    UNION
    SELECT
		User_Id,
        Module_ID,
        Batch_Id
    FROM
        CTEPresentInAllSessions
),

CTEModuleAudiencesWithSurveyStatus AS (
    SELECT
	    AMA.User_Id,
        AMA.Module_Id,
        AMA.Batch_Id,
        MB.Updated_On AS Completed_On,
		CASE
			WHEN S.SurveyMandatory = 1 THEN 
				CASE
					WHEN EXISTS (
						SELECT 1
						FROM Evaluations E
						WHERE E.Evaluation_Entity_Id = AMA.Module_Id
						AND EXISTS (
							SELECT 1
							FROM Evaluation_Audiences EA
							JOIN Evaluation_Runs ER ON EA.Evaluation_Run_Id = ER.Evaluation_Run_Id
							WHERE EA.Evaluation_Id = E.Evaluation_Id
							AND ER.Evaluation_Run_Entity_Id = MB.Batch_Id
							AND EA.Evaluator_User_Id = AMA.User_Id
							AND EA.Evaluation_Status = 1
						)
					) THEN 1
					ELSE 0
				END
			ELSE 1
		END AS IncludeRow
    FROM
        CTEAllModuleAudiences AMA
		JOIN Module_Batches MB ON MB.Batch_Id = AMA.Batch_Id
		CROSS APPLY CTESettings S
),

CTEModuleAudiencesToUpdate AS (
	select * from CTEModuleAudiencesWithSurveyStatus where IncludeRow = 1
)

UPDATE MA
SET MA.Is_Complete = 1, MA.Completed_On = MAU.Completed_On, MA.Completion_Percentage = 100, MA.Updated_On = GETUTCDATE()
FROM Module_Audiences MA
JOIN CTEModuleAudiencesToUpdate MAU ON MA.Module_ID = MAU.Module_Id and MA.User_Id = MAU.User_Id
GO