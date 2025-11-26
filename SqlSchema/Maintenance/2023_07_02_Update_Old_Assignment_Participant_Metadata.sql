--DROP TABLE IF EXISTS #tblEvalutors

CREATE TABLE #tblEvalutors
(
	evaluatorId INT,
	assignmentId INT,
	userId INT
)

INSERT INTO #tblEvalutors
    SELECT 
        um.Manager_Id,ass.Assignment_Id,ap.Participant_User_Id 
    FROM Activities a
    JOIN  Assignments ass ON a.Activity_Id = ass.Assignment_Id
    JOIN Assignment_participants ap ON ap.Assignment_Id = ass.Assignment_Id
    JOIN user_managers um ON um.User_Id = ap.Participant_User_Id
    WHERE ISJSON(a.Activity_Meta_Information) = 1
    AND JSON_VALUE(a.Activity_Meta_Information,'$.evaluatorType') = um.Manager_Type_Id

INSERT INTO #tblEvalutors
    SELECT 
        e.VALUE,ass.Assignment_Id,ap.Participant_User_Id 
    FROM Activities a
    JOIN  Assignments ass ON a.Activity_Id = ass.Assignment_Id
    JOIN Assignment_participants ap ON ap.Assignment_Id = ass.Assignment_Id
    CROSS APPLY OPENJSON(a.Activity_Meta_Information,'$.evaluators')e
    WHERE ISJSON(a.Activity_Meta_Information) = 1

INSERT INTO #tblEvalutors
    SELECT 
        m.Module_Author,ass.Assignment_Id,ap.Participant_User_Id 
    FROM Activities a
    JOIN Module_Activities_mapping mam ON mam.Activity_Id=a.Activity_Id
    JOIN Modules m ON m.Module_Id = mam.Module_id
    JOIN  Assignments ass ON a.Activity_Id = ass.Assignment_Id
    JOIN Assignment_participants ap ON ap.Assignment_Id = ass.Assignment_Id
    WHERE ISJSON(a.Activity_Meta_Information) = 1

;WITH NewParticipantMeta AS (
	SELECT
		assignmentId,
		userId,
		CONCAT( '[',REPLACE(REPLACE(ap.Participant_Metadata, '[', ''), ']', ''),
		ISNULL(
			(SELECT ',' +
			(
				SELECT evaluatorId AS evaluatorId,
					CAST(0 AS BIT) AS isEvaluated
				FROM #tblEvalutors AS tblE
				WHERE tblE.assignmentId = a.assignmentId 
				AND tblE.userId = a.userId
				AND NOT EXISTS (
					SELECT 1
					FROM OPENJSON(ap.Participant_Metadata)
					WHERE JSON_VALUE(value, '$.evaluatorId') = CAST(tblE.evaluatorId AS NVARCHAR(MAX))
				)
				FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
			)),''),']' )AS newMetadata
	FROM #tblEvalutors a
	JOIN Assignment_Participants ap ON a.assignmentId=ap.Assignment_Id  AND a.userId=ap.Participant_User_Id 
	GROUP BY a.assignmentId,a.userId,ap.Participant_Metadata
)
UPDATE ap
	SET ap.Participant_Metadata = np.newMetadata
FROM Assignment_Participants ap
JOIN NewParticipantMeta np ON ap.Assignment_Id=np.assignmentId and ap.participant_user_id=np.userId

GO