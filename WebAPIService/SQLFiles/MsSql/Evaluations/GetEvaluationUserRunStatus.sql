CREATE TABLE #runIds
(
    runId INT
)
INSERT INTO
    #runIds
SELECT
    value
FROM
    openjson(@evaluationRunIds)
SELECT
    Evaluatee_User_ID AS userId,
    Evaluation_Run_Id AS runId,
    Evaluation_Status AS isCompleted
FROM
    Evaluation_Audiences ea
    JOIN #runIds on ea.Evaluation_Run_Id = #runIds.runId
WHERE
    Evaluation_Id = @evaluationId