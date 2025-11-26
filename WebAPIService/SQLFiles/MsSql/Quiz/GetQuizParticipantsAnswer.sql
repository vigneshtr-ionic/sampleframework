SELECT 
    Quiz_Id AS quizId, 
    Question_No AS questionId, 
    Participant_User_Id AS userId, 
    Participant_Answer_Data AS answers
FROM 
    Quiz_Participant_Answers 
WHERE 
    Quiz_Id = @quizId 
    AND Participant_User_Id = @participantUserId;
