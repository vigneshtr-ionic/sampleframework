--DROP TABLE IF EXISTS #tblGradedIds
--DROP TABLE IF EXISTS #tblGradedIdWithCount
--DROP TABLE IF EXISTS #tblEvalutors

CREATE TABLE #tblGradedIds
(
	gradedIds NVARCHAR(MAX),
	questionCount INT,
	userId INT,
	assignmentId INT
)
CREATE TABLE #tblGradedIdWithCount
(
	gradedId INT,
	gradedCount INT,
	questionCount INT,
	userId INT,
	assignmentId INT
)
CREATE TABLE #tblEvalutors
(
	evaluatorId INT,
	assignmentId INT,
	userId INT
)
INSERT INTO #tblGradedIds
	SELECT 
		STRING_AGG(gradedByUserId,',') AS gradedIds, 
		COUNT(DISTINCT qc.question_Id) AS questionCount,
		qur.User_Id,
		qc.question_Context_Id 
	FROM Assignments a
	JOIN Question_Collection qc ON qc.Question_Context_Id=a.Assignment_Id AND qc.Question_Context_Type = 2 
	JOIN Question_User_Responses qur ON qur.Question_Id=qc.Question_id
	OUTER APPLY 
	(
		SELECT 
			gradedByUserId 
		FROM OPENJSON(IIF(ISNULL(qur.User_Response_MetaData, '') = '','{}',IIF(ISJSON(qur.User_Response_MetaData) = 1,qur.User_Response_MetaData,'{}' )),N'$.additionalEvaluations')
		WITH(gradedByUserId int) 
		UNION
		SELECT JSON_VALUE(IIF(ISJSON(qur.User_Response_MetaData) = 1,qur.User_Response_MetaData,'{}'),'$.gradedByUserId')
	)AS additionalEvaluations
	GROUP BY qc.question_context_Id,qur.User_id

INSERT INTO #tblGradedIdWithCount
	SELECT 
		VALUE,
		COUNT(VALUE),
		questionCount,
		userId,
		assignmentId
	FROM #tblGradedIds
	CROSS APPLY STRING_SPLIT(gradedIds,',')
	GROUP BY VALUE,questionCount,userId,assignmentId

UPDATE Assignment_Participants
    SET Participant_Metadata = (
        SELECT 
            gradedId AS evaluatorId,
            CASE 
                WHEN gradedCount = questionCount 
                THEN CAST(1 as BIT)
                ELSE CAST(0 as BIT)
            END AS isEvaluated
        FROM #tblGradedIdWithCount AS t
        WHERE t.assignmentId=assignment_Id and t.userId=participant_User_id
        FOR JSON PATH
    )
FROM #tblGradedIdWithCount
WHERE userId = participant_user_id 
AND assignmentId = assignment_Id

INSERT INTO #tblEvalutors
    SELECT 
        um.Manager_Id,ass.Assignment_Id,ap.Participant_User_Id 
    FROM Activities a
    JOIN  Assignments ass ON a.Activity_Id = ass.Assignment_Id
    JOIN Assignment_participants ap ON ap.Assignment_Id = ass.Assignment_Id
    JOIN user_managers um ON um.User_Id = ap.Participant_User_Id
    WHERE ap.Participant_metadata is NULL 
    AND ISJSON(a.Activity_Meta_Information) = 1
    AND JSON_VALUE(a.Activity_Meta_Information,'$.evaluatorType') = um.Manager_Type_Id

INSERT INTO #tblEvalutors
    SELECT 
        e.VALUE,ass.Assignment_Id,ap.Participant_User_Id 
    FROM Activities a
    JOIN  Assignments ass ON a.Activity_Id = ass.Assignment_Id
    JOIN Assignment_participants ap ON ap.Assignment_Id = ass.Assignment_Id
    CROSS APPLY OPENJSON(a.Activity_Meta_Information,'$.evaluators')e
    WHERE ap.Participant_metadata is NULL
    AND ISJSON(a.Activity_Meta_Information) = 1

INSERT INTO #tblEvalutors
    SELECT 
        m.Module_Author,ass.Assignment_Id,ap.Participant_User_Id 
    FROM Activities a
    JOIN Module_Activities_mapping mam ON mam.Activity_Id=a.Activity_Id
    JOIN Modules m ON m.Module_Id = mam.Module_id
    JOIN  Assignments ass ON a.Activity_Id = ass.Assignment_Id
    JOIN Assignment_participants ap ON ap.Assignment_Id = ass.Assignment_Id
    WHERE ap.Participant_metadata is NULL
    AND  ISJSON(a.Activity_Meta_Information) = 1


UPDATE Assignment_Participants
    SET Participant_Metadata = (
        SELECT 
            evaluatorId AS evaluatorId,
            CAST (0 AS BIT) AS isEvaluated
        FROM #tblEvalutors AS t
        WHERE t.assignmentId=assignment_Id and t.userId=participant_User_id
        FOR JSON PATH
    )
FROM #tblEvalutors
WHERE userId = participant_user_id 
AND assignmentId = assignment_Id

GO

