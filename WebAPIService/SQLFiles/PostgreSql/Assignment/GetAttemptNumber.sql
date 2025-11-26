SELECT
    Attempt_Number
FROM
    Assignment_Participants_Past_Attempts
WHERE
    Participant_User_Id = @userId
    AND Assignment_Id = @assignmentId