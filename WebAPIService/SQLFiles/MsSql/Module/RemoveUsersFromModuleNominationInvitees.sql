DELETE NMI
FROM
    Module_Nomination_Invitees NMI
    JOIN (
        SELECT
            value
        FROM
            OPENJSON(@userIds)
    ) AS Users ON NMI.User_Id = Users.value
WHERE
    NMI.Module_Id = @moduleId
    AND NMI.Batch_Id = @batchId