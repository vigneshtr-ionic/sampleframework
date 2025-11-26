WITH EvaluatorCTE AS (
    SELECT CAST([value] AS INT) AS EvaluatorId
    FROM OPENJSON(@evaluatorId)
)

MERGE Assignment_Participants_Metadata AS target
USING (
    SELECT EvaluatorId FROM EvaluatorCTE
) AS source
ON target.Assignment_Id = @assignmentId
   AND target.Participant_User_Id = @participantUserId
   AND target.Evaluator_Id = source.EvaluatorId

WHEN NOT MATCHED THEN
    INSERT (
        Assignment_Id,
        Participant_User_Id,
        Evaluator_Id,
        Is_Evaluated,
        Updated_On
    )
    VALUES (
        @assignmentId,
        @participantUserId,
        source.EvaluatorId,
        0,
        @updatedOn
    );
