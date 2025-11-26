 SELECT TOP(1) 
    Assignment_Id AS AssignmentId,
    Participant_User_Id AS ParticipantUserId,
    Evaluator_Id AS EvaluatorId,
    Is_Evaluated AS IsEvaluated,
    Updated_On AS UpdatedOn
FROM Assignment_Participants_Metadata
WHERE Assignment_Id = @assignmentId
    AND Participant_User_Id = @participantUserId
    AND Evaluator_Id = @evaluatorId