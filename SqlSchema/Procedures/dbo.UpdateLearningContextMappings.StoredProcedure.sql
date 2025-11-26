CREATE OR ALTER PROCEDURE UpdateLearningContextMappings
    @contextId INT,
	@contextType INT,
	@usersToRemove VARCHAR(MAX),
	@usersToAdd VARCHAR(MAX)
AS
BEGIN

DECLARE @tblUserIdsToRemove TABLE (UserId INT);

	INSERT INTO @tblUserIdsToRemove 
	SELECT value FROM string_split(@usersToRemove, ',')  

DECLARE @tblUserIdsToAdd TABLE (UserId INT);

IF(LEN(@usersToAdd) > 0)
BEGIN
	INSERT INTO @tblUserIdsToAdd 
	SELECT value FROM string_split(@usersToAdd, ',')  
END

IF(LEN(@usersToRemove) > 0)
BEGIN

INSERT INTO Learning_Context_User_Mapping_DELETED(Context_Id,Context_Type,User_Id,Updated_On)
   Select Context_id,Context_Type,User_Id,GETUTCDATE() from Learning_Context_User_Mapping lcum
   JOIN @tblUserIdsToRemove ur on lcum.User_Id = ur.UserId
   where  lcum.Context_Id = @contextId AND lcum.Context_Type = @contextType

Delete from Learning_Context_User_Mapping WHERE User_Id IN (Select UserId from @tblUserIdsToRemove) AND Context_Type = @contextType AND Context_Id = @contextId
END

IF(EXISTS (Select UserId from @tblUserIdsToAdd))
BEGIN
-- Modified to include validation against users table
INSERT INTO Learning_Context_User_Mapping (Context_Id,Context_Type,User_Id,Updated_On)
   SELECT @contextId, @contextType, t.UserId, GETUTCDATE() 
   FROM @tblUserIdsToAdd t
   INNER JOIN users u ON t.UserId = u.user_id

END


END
GO
