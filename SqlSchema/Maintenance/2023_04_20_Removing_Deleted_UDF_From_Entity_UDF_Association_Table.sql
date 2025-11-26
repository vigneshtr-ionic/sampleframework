IF EXISTS(select 1 from Entity_User_Defined_Field_Associations 
WHERE Field_Id in (select Field_Id from Organisation_Meta_Data_Definitions_DELETED))

BEGIN
	DECLARE @whereCondition NVARCHAR(MAX)
	SET @whereCondition = N'where Field_Id in (select Field_Id from Organisation_Meta_Data_Definitions_DELETED)'
	EXEC InsertToDeletedTable 'Entity_User_Defined_Field_Associations',@whereCondition;

	DELETE FROM Entity_User_Defined_Field_Associations 
	WHERE Field_Id in (select Field_Id from Organisation_Meta_Data_Definitions_DELETED)
END

GO
