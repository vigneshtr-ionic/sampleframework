DECLARE @participantStatus INT = 1;

INSERT INTO Quiz_Participants (Quiz_ID,Participant_User_Id,Participant_Status,Updated_On) 
   VALUES (@quizId,@userId,@participantStatus,GETUTCDATE())
