UPDATE Quiz_Participants
SET 
    Meta_Data = @metaData::jsonb,
    Timespent = @timeSpent,
    updated_On = CURRENT_TIMESTAMP
WHERE 
    Quiz_ID = @quizId 
    AND Participant_User_Id = @participantUserId;