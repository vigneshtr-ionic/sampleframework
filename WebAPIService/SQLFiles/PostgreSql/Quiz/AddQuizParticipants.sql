-- Create a temporary table to store the parameters
CREATE TEMP TABLE tblParams (
    quizId INT,
    userId INT
);

-- Insert values into the temporary table
INSERT INTO tblParams (quizId, userId)
VALUES (@quizId, @userId);

-- Use a DO block to perform operations
DO $$
DECLARE
    participant_status INT := 1;
    quiz_id INT;
    user_id INT;
BEGIN
    -- Select values from the temporary table into variables
    SELECT quizId, userId INTO quiz_id, user_id FROM tblParams LIMIT 1; 

    -- Insert into Quiz_Participants using the variables
    INSERT INTO Quiz_Participants (Quiz_ID, Participant_User_Id, Participant_Status, Updated_On) 
    VALUES (quiz_id, user_id, participant_status, NOW() AT TIME ZONE 'UTC');
END $$;

-- Drop the temporary table
DROP TABLE IF EXISTS tblParams;