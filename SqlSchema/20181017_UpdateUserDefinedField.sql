CREATE OR ALTER PROCEDURE UpdateUserDefinedField
	@fieldId INT,
	@fieldType NVARCHAR(100),
	@fieldName NVARCHAR(300),
	@isMandatory BIT
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION

		DECLARE @currentFieldType NVARCHAR(100)
		DECLARE @insertedListItems TABLE(listItemId INT,listItemValue NVARCHAR(1000));
		SET @currentFieldType = (SELECT Field_Type FROM Organisation_Meta_Data_Definitions WHERE Field_Id = @fieldId)

		UPDATE Organisation_Meta_Data_Definitions SET 
		Field_Name = @fieldName,
		Field_Type = @fieldType,
		Is_Mandatory = @isMandatory,
		Updated_On = GETUTCDATE() 
		WHERE Field_Id = @fieldId

		IF @currentFieldType != @fieldType
		BEGIN
			IF @fieldType = 'String'
			BEGIN
				UPDATE User_Meta_Data set Field_Value = 
				(SELECT List_Item_Value FROM User_Defined_Fields_List_Master WHERE Field_Id = @fieldId and List_Item_Id = User_Meta_Data.Field_Value)
				WHERE Field_Id = @fieldId and Field_Value != ''

				DECLARE @whereCondition NVARCHAR(MAX)
				SET @whereCondition = 'Where Field_Id = ' + CAST(@fieldId AS VARCHAR(20))

				EXEC InsertToDeletedTable 'Module_User_Defined_Field_Associations',@whereCondition
				DELETE FROM Module_User_Defined_Field_Associations Where Field_Id = @fieldId

				EXEC InsertToDeletedTable 'UDFS_Mapping_Field_Value_Associations',@whereCondition
				DELETE FROM UDFS_Mapping_Field_Value_Associations Where Field_Id = @fieldId

				EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereCondition
				DELETE FROM Admin_User_Data_Access_Restrictions Where Field_Id = @fieldId

				EXEC InsertToDeletedTable 'User_Defined_Fields_List_Master',@whereCondition
				DELETE FROM User_Defined_Fields_List_Master where Field_Id = @fieldId 
			END
			ELSE IF @fieldType = 'List'
			BEGIN
				INSERT INTO User_Defined_Fields_List_Master(Field_ID,List_Item_Value,List_Item_Condition,Updated_On)
				OUTPUT INSERTED.List_Item_Id,INSERTED.List_Item_Value INTO @insertedListItems(listItemId,listItemValue)
				SELECT DISTINCT @fieldId,Field_Value,'',GETUTCDATE() FROM User_Meta_Data WHERE Field_Id = @fieldId and Field_Value != ''

				UPDATE User_Meta_Data SET Field_Value =
				(SELECT List_Item_Id FROM User_Defined_Fields_List_Master WHERE Field_Id = @fieldId and List_Item_Value = User_Meta_Data.Field_Value)
				where Field_Id = @fieldId and Field_Value != ''

				SELECT listItemId,listItemValue FROM @insertedListItems 
			END
		END;

	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO


