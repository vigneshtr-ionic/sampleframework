DELETE FROM Module_Nomination_Invitees NMI
USING (
    SELECT value::int AS value
    FROM jsonb_array_elements_text(@userIds::jsonb)
) AS Users
WHERE NMI.User_Id = Users.value
  AND NMI.Module_Id = @moduleId
  AND NMI.Batch_Id = @batchId;