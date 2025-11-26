CREATE TABLE #tblUserIds
(
    userId INT
)
INSERT INTO
    #tblUserIds
SELECT
    value
FROM
    OPENJSON(@userIds)
SELECT
    Evaluatee_User_ID AS userId,
    ER.Evaluation_Run_Id AS runId,
    Evaluation_Status AS isCompleted,
    ER.Evaluation_Run_Entity_Id AS runEntityId
FROM
	Evaluations E
    JOIN Evaluation_Audiences EA ON EA.Evaluation_Id = E.Evaluation_Id
    JOIN Evaluation_Runs ER ON EA.Evaluation_Run_Id = ER.Evaluation_Run_Id
    JOIN #tblUserIds ON Evaluatee_User_ID = #tblUserIds.userId 
WHERE
    E.Evaluation_Entity_Id = @entityId
    AND (
        @runEntityId = 0
        OR ER.Evaluation_Run_Entity_Id = @runEntityId
    )