SELECT
    *
FROM
    Assignment_Participants
WHERE
    Participant_User_Id = @userId
    AND Assignment_Id = @assignmentId
LIMIT 1;