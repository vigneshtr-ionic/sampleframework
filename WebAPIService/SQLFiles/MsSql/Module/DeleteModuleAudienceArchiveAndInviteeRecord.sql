DELETE FROM Module_Audiences_Archive
WHERE Module_Id = @moduleId AND User_Id = @userId

IF @isNominationBatch = 1
BEGIN
	DELETE FROM Module_Nomination_Invitees
	WHERE Module_Id = @moduleId AND User_Id = @userId
END