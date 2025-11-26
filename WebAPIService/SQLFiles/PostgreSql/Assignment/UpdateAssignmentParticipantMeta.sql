-- Create a temporary table to store the parameters
CREATE TEMP TABLE tblParams (
    assignmentId INT,
    userId INT,
    evaluatorId INT
);

-- Insert values into the temporary table
INSERT INTO tblParams (assignmentId, userId, evaluatorId)
VALUES (@assignmentId, @userId, @evaluatorId);

DO $$
DECLARE
    assignmentParticipantMetadata jsonb;
    jsonArrayIndex INT;
    assignment_Id INT;
    user_Id INT;
    evaluator_Id INT;
BEGIN
    -- Select values from the temporary table into variables
    SELECT assignmentId, userId, evaluatorId 
    INTO assignment_Id, user_Id, evaluator_Id 
    FROM tblParams;

    -- Retrieve the Participant_Metadata JSONB
    SELECT Participant_Metadata
    INTO assignmentParticipantMetadata
    FROM Assignment_Participants
    WHERE Assignment_Id = assignment_Id
      AND Participant_User_Id = user_Id;

    -- Determine the index of the evaluator in the JSONB array
    SELECT sub.index - 1
    INTO jsonArrayIndex
    FROM (
        SELECT elem.value, elem.index
        FROM jsonb_array_elements(assignmentParticipantMetadata) WITH ORDINALITY AS elem(value, index)
        WHERE (elem.value ->> 'evaluatorId')::INT = evaluator_Id
    ) sub;

    -- Update the Participant_Metadata JSONB
    UPDATE Assignment_Participants
    SET Participant_Metadata = jsonb_set(
        Participant_Metadata,
        array[jsonArrayIndex::text, 'isEvaluated'],
        'true'::jsonb
    )
    WHERE Assignment_Id = assignment_Id
      AND Participant_User_Id = user_Id;
END $$;

DROP TABLE IF EXISTS tblParams;
