-- Create a temporary table to store the parameters
CREATE TEMP TABLE tblParams (
    attempt_number INT,
    assignment_id INT,
    user_id INT,
    db_pointer TEXT
);

-- Insert values into the temporary table
INSERT INTO tblParams (attempt_number, assignment_id, user_id, db_pointer)
VALUES (@attemptNumber, @assignmentId, @userId, @dbPointer);

DO $$
DECLARE
    rows_count INT;
    attempt_number INT;
    assignment_id INT;
    user_id INT;
    db_pointer TEXT;
BEGIN
    -- Select values from the temporary table into variables
    SELECT attempt_number, assignment_id, user_id, db_pointer 
    INTO attempt_number, assignment_id, user_id, db_pointer 
    FROM tblParams 
    LIMIT 1;

    -- Insert into Assignment_Participants_Past_Attempts
    INSERT INTO Assignment_Participants_Past_Attempts (
        Assignment_Id,
        Participant_User_Id,
        Participant_Status,
        Submitted_On,
        Timespent,
        Attempt_Number,
        Updated_On,
        Tenant_Id
    )
    SELECT
        Assignment_Id,
        Participant_User_Id,
        Participant_Status,
        Submitted_On,
        Timespent,
        attempt_number AS Attempt_Number,
        Updated_On,
        db_pointer
    FROM
        Assignment_Participants
    WHERE
        Assignment_Id = assignment_id
        AND Participant_User_Id = user_id;

    -- Get the number of rows inserted
    GET DIAGNOSTICS rows_count = ROW_COUNT;

    -- Delete from Assignment_Participants if rows were inserted
    IF rows_count = 1 THEN
        DELETE FROM Assignment_Participants
        WHERE Assignment_Id = assignment_id
          AND Participant_User_Id = user_id;
    END IF;

    -- Delete from Learner_Activity_Completion
    DELETE FROM Learner_Activity_Completion
    WHERE Activity_Id = assignment_id
      AND User_Id = user_id;

    -- Insert into Question_User_Responses_Past_Attempts
    INSERT INTO Question_User_Responses_Past_Attempts (
        Question_Id,
        User_Id,
        User_Response,
        User_Response_MetaData,
        Attempt_Number,
        Updated_On,
        Tenant_Id
    )
    SELECT
        qur.Question_Id,
        User_Id,
        User_Response,
        User_Response_MetaData,
        attempt_number AS Attempt_Number,
        qur.Updated_On,
        db_pointer
    FROM
        Question_User_Responses qur
        JOIN Question_Collection qc ON qur.Question_Id = qc.Question_Id
    WHERE
        User_Id = user_id
        AND qc.Question_Context_Id = assignment_id;

    -- Get the number of rows inserted
    GET DIAGNOSTICS rows_count = ROW_COUNT;

    -- Delete from Question_User_Responses if rows were inserted
    IF rows_count > 0 THEN
        DELETE FROM Question_User_Responses
        WHERE User_Id = user_id
          AND Question_Id IN (
              SELECT Question_Id
              FROM Question_Collection
              WHERE Question_Context_Id = assignment_id
          );
    END IF;
END $$;

DROP TABLE IF EXISTS tblParams;