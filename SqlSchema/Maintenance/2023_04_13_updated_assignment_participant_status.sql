DROP TABLE IF EXISTS #tblAssignmentDetails

CREATE TABLE #tblAssignmentDetails
(
	assignmentId INT,
	userId INT,
	evaluatedCount INT,
	minEvaluatorCount INT
)

INSERT INTO #tblAssignmentDetails
SELECT
	ass.Assignment_Id,ap.Participant_User_Id, COUNT(*), JSON_VALUE(a.Activity_Meta_Information,'$.minEvaluatorCount') 
FROM Activities a
JOIN Assignments ass ON a.Activity_ID=ass.Assignment_Id
JOIN Assignment_Participants ap ON ap.Assignment_Id=ass.Assignment_Id
CROSS APPLY OPENJSON(ap.Participant_Metadata)
WITH
(
	isEvaluated BIT
) evaluator
WHERE ISJSON(a.Activity_Meta_Information) =1 
AND ISJSON(ap.Participant_Metadata) = 1
AND JSON_VALUE(a.Activity_Meta_Information,'$.evaluatorType') = 0
AND evaluator.iSEvaluated = 1
GROUP BY ass.Assignment_Id,ap.Participant_User_Id,JSON_VALUE(a.Activity_Meta_Information,'$.minEvaluatorCount')

UPDATE A set A.Participant_Status = 4
FROM Assignment_Participants A 
JOIN #tblAssignmentDetails as T on A.Assignment_Id= T.assignmentId AND A.Participant_User_Id=T.userId
where T.evaluatedCount >= T.minEvaluatorCount

GO