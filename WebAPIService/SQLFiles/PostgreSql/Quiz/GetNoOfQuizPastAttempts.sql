SELECT
    COUNT(1)
FROM
    Quiz_Participants_Past_Attempts
WHERE
    Quiz_ID = @quizId
    AND Participant_User_Id = @userId