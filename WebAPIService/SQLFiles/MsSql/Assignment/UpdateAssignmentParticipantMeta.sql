-- Update the evaluation status for a specific assignment participant and evaluator
-- Parameters:
-- @assignmentId - The ID of the assignment
-- @userId - The ID of the participant user
-- @evaluatorId - The ID of the evaluator

-- Update existing record
UPDATE Assignment_Participants_Metadata
SET 
    Is_Evaluated = 1,
    Updated_On = GETDATE()
WHERE 
    Assignment_Id = @assignmentId
    AND Participant_User_Id = @userId
    AND Evaluator_Id = @evaluatorId;

-- If no record exists, insert a new one
IF @@ROWCOUNT = 0
BEGIN
    INSERT INTO Assignment_Participants_Metadata
    (
        Assignment_Id,
        Participant_User_Id,
        Evaluator_Id,
        Is_Evaluated,
        Updated_On
    )
    VALUES
    (
        @assignmentId,
        @userId,
        @evaluatorId,
        1,
        GETDATE()
    );
END
