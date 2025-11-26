WITH runIds AS (
    SELECT value::INT AS runId
    FROM jsonb_array_elements_text(@evaluationRunIds::jsonb) AS value
)

SELECT
    ea.Evaluatee_User_ID AS userId,
    ea.Evaluation_Run_Id AS runId,
    ea.Evaluation_Status AS isCompleted
FROM
    Evaluation_Audiences ea
    JOIN runIds ON ea.Evaluation_Run_Id = runIds.runId
WHERE
    ea.Evaluation_Id = @evaluationId;