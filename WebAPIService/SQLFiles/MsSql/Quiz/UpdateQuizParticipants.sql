UPDATE Quiz_Participants SET 
Meta_Data = @metaData,
Timespent = @timeSpent,
updated_On = GETUTCDATE() 
WHERE Quiz_ID = @quizId 
AND Participant_User_Id = @participantUserId