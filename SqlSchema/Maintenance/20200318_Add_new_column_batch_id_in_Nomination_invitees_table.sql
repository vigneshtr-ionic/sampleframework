IF COL_LENGTH('Module_Nomination_Invitees', 'Batch_Id') IS NULL
BEGIN
   Alter Table Module_Nomination_Invitees
   Add Batch_Id INT 
END
GO

IF COL_LENGTH('Module_Nomination_Invitees_Deleted', 'Batch_Id') IS NULL
BEGIN
   Alter Table Module_Nomination_Invitees_Deleted
   Add Batch_Id INT 
END
GO


Update Module_Nomination_Invitees 
set Module_Nomination_Invitees.Batch_Id = B.Batch_Id
From Module_Nomination_Invitees M
INNER JOIN Module_Batches B ON M.Module_Id = B.Module_Id
where Batch_metadata IS NOT NULL 
AND LEN(Batch_metadata) > 0 
AND ISJSON(Batch_metadata) = 1
AND CAST(JSON_VALUE(Batch_Metadata,'$.isNominationBatch') AS BIT) = 1
GO