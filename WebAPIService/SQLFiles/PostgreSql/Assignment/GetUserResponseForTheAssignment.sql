-- Drop temporary tables if they exist
DROP TABLE IF EXISTS tmp_allowed_user_ids;
DROP TABLE IF EXISTS tmp_evaluators;
DROP TABLE IF EXISTS tmp_final_result;

-- Create a temporary table to store the parameters
CREATE TEMP TABLE tblParams (
    assignment_id INT,
    evaluator_id INT
);

-- Insert values into the temporary table
INSERT INTO tblParams (assignment_id, evaluator_id)
VALUES (@assignment_id, @evaluatorId);

-- Create temporary table to store allowed user IDs
CREATE TEMP TABLE tmp_allowed_user_ids (
    user_id INT
);

CREATE TEMP TABLE tmp_final_result (
    user_id INT,
    user_name TEXT,
    question_id INT,
    user_response_meta TEXT
);

-- Insert allowed user IDs into the temporary table
INSERT INTO tmp_allowed_user_ids (user_id)
SELECT User_Id 
FROM public.get_allowed_userids_for_admin_access((SELECT evaluator_id FROM tblParams LIMIT 1));

-- Create temporary table to store evaluators
CREATE TEMP TABLE tmp_evaluators (
    evaluator_id INT
);

-- Insert distinct evaluator IDs into the temporary table
INSERT INTO tmp_evaluators (evaluator_id)
SELECT DISTINCT (e.value ->> 'evaluatorId')::INT
FROM Assignment_Participants AP,
     jsonb_array_elements(AP.Participant_Metadata) AS e(value)
WHERE AP.Assignment_Id = (SELECT assignment_id FROM tblParams LIMIT 1);

-- Use a DO block for dynamic query execution
DO $$
DECLARE
    allowed_user_ids_count INT;
    score_sheet_query TEXT;
    assignment_id INT;
    evaluator_id INT;
BEGIN
    -- Select values from the temporary table into variables
    SELECT assignment_id, evaluator_id 
    INTO assignment_id, evaluator_id 
    FROM tblParams 
    LIMIT 1;

    -- Count the number of allowed user IDs
    SELECT COUNT(*) INTO allowed_user_ids_count FROM tmp_allowed_user_ids;

    -- Build the dynamic SQL query
    score_sheet_query := '
        INSERT INTO tmp_final_result
        SELECT DISTINCT 
            qu.User_Id AS user_id, 
            U.Display_Name AS user_name, 
            qu.Question_Id AS question_id,
            qu.User_Response_MetaData AS user_response_meta 
        FROM 
            Question_User_Responses qu 
        INNER JOIN 
            Question_Collection qc ON qu.Question_Id = qc.Question_Id
        INNER JOIN 
            Users U ON U.User_Id = qu.User_Id
        INNER JOIN 
            tmp_evaluators te ON te.evaluator_id = ' || evaluator_id;

    -- Append the join condition for allowed user IDs if there are any
    IF allowed_user_ids_count > 0 THEN
        score_sheet_query := score_sheet_query || '
            INNER JOIN 
                tmp_allowed_user_ids aui ON qu.User_Id = aui.user_id
        ';
    END IF;

    -- Append the WHERE clause
    score_sheet_query := score_sheet_query || '
        WHERE 
            qc.Question_Context_Id = ' || assignment_id || ';
    ';

    -- Execute the dynamic SQL query
    EXECUTE score_sheet_query;
END $$;

-- Select the results from the temporary table
SELECT * FROM tmp_final_result;

-- Drop the temporary table
DROP TABLE IF EXISTS tblParams;
