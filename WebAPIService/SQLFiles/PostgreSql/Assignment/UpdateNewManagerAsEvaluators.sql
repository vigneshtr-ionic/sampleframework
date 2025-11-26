DROP TABLE IF EXISTS tmp_newEvaluators;

CREATE TEMP TABLE tblParams (
  userId INT
);

INSERT INTO tblParams (userId)
VALUES (@userId);

DO $$
DECLARE
  submitedStatus INT = 2;
  AssignmentActivityType INT = 2;
  v_userId INT;
BEGIN

  SELECT userId INTO v_userId FROM tblParams;

  CREATE TEMP TABLE tmp_newEvaluators (
    Assignment_Id INT,
    Evaluator_Id INT
  );

  INSERT INTO tmp_newEvaluators (Assignment_Id, Evaluator_Id)
  SELECT p.Assignment_Id, m.Manager_Id
  FROM User_Managers m
  JOIN Assignment_Participants p ON p.Participant_User_Id = m.User_Id
  JOIN Activities a ON a.Activity_ID = p.Assignment_Id AND a.Activity_Type_Id = AssignmentActivityType
  WHERE p.Participant_Status = submitedStatus
    AND p.Participant_User_Id = v_userId
    AND a.Activity_Meta_Information IS NOT NULL 
    AND m.Manager_Type_Id = (a.Activity_Meta_Information -> 'evaluatorType')::INT
    AND NOT EXISTS (
      SELECT 1
      FROM jsonb_array_elements(p.Participant_Metadata) AS elem
      WHERE (elem->>'evaluatorId')::INT = m.Manager_Id
    );

    UPDATE Assignment_Participants ap
     SET Participant_Metadata = jsonb_set(
      ap.Participant_Metadata,
      '{}',
      (
        SELECT jsonb_agg(
          jsonb_build_object('evaluatorId', ne.Evaluator_Id, 'isEvaluated', false)
        )
        FROM tmp_newEvaluators ne
        WHERE ap.Assignment_Id = ne.Assignment_Id 
      ) || ap.Participant_Metadata,
      true
    ),
    Updated_On = CURRENT_TIMESTAMP
    FROM tmp_newEvaluators ne
    WHERE ap.Assignment_Id = ne.Assignment_Id
      AND ap.Participant_User_Id = v_userId
      AND ap.Participant_Metadata IS NOT NULL;

END $$;

SELECT 
    Assignment_Id as AssignmentId,
    Evaluator_Id as EvaluatorId 
FROM tmp_newEvaluators;
