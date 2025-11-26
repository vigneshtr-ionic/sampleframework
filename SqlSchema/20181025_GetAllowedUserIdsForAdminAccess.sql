CREATE FUNCTION [dbo].[GetAllowedUserIdsForAdminAccess](
      @adminUserId INT
)

RETURNS @Users TABLE (
      User_Id INT
)

AS
BEGIN

	INSERT INTO @Users SELECT DISTINCT User_Id FROM User_Meta_Data 
	INNER JOIN Admin_User_Data_Access_Restrictions 
	ON User_Meta_Data.Field_Id = Admin_User_Data_Access_Restrictions.Field_Id 
	AND User_Meta_Data.Field_Value = cast(Admin_User_Data_Access_Restrictions.List_Item_Id AS VARCHAR(20))
	WHERE Admin_User_Id = @adminUserId

	RETURN

END


GO


