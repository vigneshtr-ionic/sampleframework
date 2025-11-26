SELECT
    U.Display_Name AS participantDisplayName,
    U.Email AS participantEmail,
    U.user_id AS userId,
    U.user_Name AS participantUniqueName
FROM
    Users U
    INNER JOIN Module_Audiences ma ON ma.user_Id = U.user_Id
WHERE
    ma.Module_Id = @moduleId
    AND ma.Completion_Percentage = 0