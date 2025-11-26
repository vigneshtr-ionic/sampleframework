-- Create a temporary table to store the parameters
CREATE TEMP TABLE tblParams (
    assignment_id INT,
    new_evaluators TEXT
);

-- Insert values into the temporary table
INSERT INTO tblParams (assignment_id, new_evaluators)
VALUES (@assignmentId, @newEvaluators);

DO $$
DECLARE
    submitted_and_graded INT := 2;
    assignment_id INT;
    new_evaluators TEXT;
BEGIN
    -- Select values from the temporary table into variables
    SELECT assignment_id, new_evaluators 
    INTO assignment_id, new_evaluators 
    FROM tblParams 
    LIMIT 1;

    -- Drop temporary tables if they exist
    DROP TABLE IF EXISTS tmp_evaluators;
    DROP TABLE IF EXISTS tmp_assignment_participants;
    DROP TABLE IF EXISTS tmp_new_evaluators;

    -- Create temporary tables
    CREATE TEMP TABLE tmp_evaluators (
        evaluator_id INT,
        is_evaluated BOOLEAN,
        user_id INT
    );

    CREATE TEMP TABLE tmp_assignment_participants (
        user_id INT
    );

    CREATE TEMP TABLE tmp_new_evaluators (
        evaluator_id INT,
        is_evaluated BOOLEAN,
        user_id INT
    );

    -- Insert data into tmp_evaluators
    INSERT INTO tmp_evaluators (evaluator_id, is_evaluated, user_id)
    SELECT 
        (jsonb_array_elements(participant_metadata) ->> 'evaluatorId')::INT AS evaluator_id,
        (jsonb_array_elements(participant_metadata) ->> 'isEvaluated')::BOOLEAN AS is_evaluated,
        Participant_User_Id AS user_id
    FROM 
        Assignment_Participants
    WHERE 
        jsonb_typeof(participant_metadata) = 'array'
        AND Assignment_Id = assignment_id
        AND Participant_Status = submitted_and_graded;

    -- Insert data into tmp_assignment_participants
    INSERT INTO tmp_assignment_participants (user_id)
    SELECT Participant_User_Id
    FROM Assignment_Participants
    WHERE Assignment_Id = assignment_id
      AND Participant_Status = submitted_and_graded;

    -- Insert data into tmp_new_evaluators
    INSERT INTO tmp_new_evaluators (evaluator_id, is_evaluated, user_id)
    SELECT 
        jsonb_array_elements_text(new_evaluators)::INT AS evaluator_id,
        FALSE AS is_evaluated,
        user_id
    FROM tmp_assignment_participants;

    -- Merge tmp_new_evaluators into tmp_evaluators
    INSERT INTO tmp_evaluators (evaluator_id, is_evaluated, user_id)
    SELECT 
        ne.evaluator_id,
        ne.is_evaluated,
        ne.user_id
    FROM tmp_new_evaluators ne
    LEFT JOIN tmp_evaluators e ON ne.user_id = e.user_id AND ne.evaluator_id = e.evaluator_id
    WHERE e.user_id IS NULL;

    -- Create a common table expression (CTE) for participant metadata
    WITH cte_participant_meta AS (
        SELECT 
            jsonb_agg(jsonb_build_object('evaluatorId', e.evaluator_id, 'isEvaluated', e.is_evaluated)) AS participant_meta,
            e.user_id
        FROM tmp_evaluators e
        GROUP BY e.user_id
    )
    -- Update Assignment_Participants with the new participant metadata
    UPDATE Assignment_Participants
    SET Participant_Metadata = cte_participant_meta.participant_meta
    FROM cte_participant_meta
    WHERE cte_participant_meta.user_id = Assignment_Participants.Participant_User_Id
      AND Assignment_Id = assignment_id;
END $$;

DROP TABLE IF EXISTS tblParams;