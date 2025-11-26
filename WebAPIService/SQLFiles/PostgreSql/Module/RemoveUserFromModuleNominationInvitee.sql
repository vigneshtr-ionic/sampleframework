DELETE FROM Module_Nomination_Invitees
WHERE
    Module_Id = @moduleId
    AND Batch_Id = @batchId
    AND User_Id = ANY(@userIds)