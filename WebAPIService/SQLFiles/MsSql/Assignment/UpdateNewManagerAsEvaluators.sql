DECLARE @submitedStatus INT = 2;  
DECLARE @AssignmentActivityType INT = 2;

DROP TABLE if exists #tmpNewEvaluators;

CREATE TABLE #tmpNewEvaluators (
    Assignment_Id INT,
    Evaluator_Id INT
);

INSERT INTO #tmpNewEvaluators (Assignment_Id, Evaluator_Id)
SELECT p.Assignment_Id, m.Manager_Id
FROM User_Managers m
JOIN Assignment_Participants p ON p.Participant_User_Id = m.User_Id
JOIN Activities a ON a.Activity_ID = p.Assignment_Id AND a.Activity_Type_Id = @AssignmentActivityType
WHERE p.Participant_Status = @submitedStatus
  AND p.Participant_User_Id = @userId
  AND isJson(a.Activity_Meta_Information) > 0 
  AND m.Manager_Type_Id = JSON_VALUE(a.Activity_Meta_Information, '$.evaluatorType')
  AND NOT EXISTS (
      SELECT 1
      FROM Assignment_Participants_Metadata apm
      WHERE apm.Assignment_Id = p.Assignment_Id
        AND apm.Participant_User_Id = p.Participant_User_Id
        AND apm.Evaluator_Id = m.Manager_Id
  );

-- Insert new evaluators into Assignment_Participants_Metadata table
INSERT INTO Assignment_Participants_Metadata (Assignment_Id, Participant_User_Id, Evaluator_Id, Is_Evaluated, Updated_On)
SELECT ne.Assignment_Id, @userId, ne.Evaluator_Id, 0, GETUTCDATE()
FROM #tmpNewEvaluators ne;

-- Update the timestamp in Assignment_Participants
UPDATE ap
SET ap.Updated_On = GETUTCDATE()
FROM Assignment_Participants ap
JOIN #tmpNewEvaluators ne ON ap.Assignment_Id = ne.Assignment_Id
WHERE ap.Participant_User_Id = @userId;

SELECT 
    Assignment_Id as AssignmentId,
    Evaluator_Id as EvaluatorId 
FROM #tmpNewEvaluators;
