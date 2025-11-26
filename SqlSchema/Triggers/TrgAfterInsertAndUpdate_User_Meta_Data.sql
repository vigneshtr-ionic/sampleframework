CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsertAndUpdate_User_Meta_Data] ON [dbo].[User_Meta_Data]
FOR INSERT,UPDATE  
AS  

DECLARE @userId INT;  
DECLARE @fieldId INT; 
DECLARE @fieldType NVARCHAR(5); 
DECLARE @fieldValue NVARCHAR(300); 
DECLARE @Query AS NVARCHAR(MAX);
--The [User_Meta_Data] Trigger is not be triggered for the insertion of new User. So added the context_info to avoid performance issue of triggering for all users.
DECLARE @cntx VARCHAR(14)
SET @cntx = CAST(CONTEXT_INFO() AS  VARCHAR(14))
IF  @cntx = 'ExcludeTrigger'
BEGIN 
 SET CONTEXT_INFO 0x0; 
 RETURN
END

DECLARE umd_trg_cursor CURSOR LOCAL FOR 
SELECT User_Id,INSERTED.Field_Id,Field_Type,Field_Value from Organisation_Meta_Data_Definitions_Collection inner join INSERTED  on Organisation_Meta_Data_Definitions_Collection.Field_ID = INSERTED.Field_Id

OPEN umd_trg_cursor  
FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF NOT EXISTS (select User_Id from UDF_Summary where User_Id = @userId)
	BEGIN
	
		SET @Query = 'INSERT INTO UDF_Summary(User_Id) values (' + cast(@userId as varchar(10)) + ')'
		EXEC(@Query)
	END

	IF @fieldValue <> ''
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = N''' + REPLACE(@fieldValue,'''','''''') + ''' where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = (
					select NULLIF(User_Defined_Fields_List_Master.List_Item_Value,'''') from User_Defined_Fields_List_Master
					where Field_Id = ' + cast(@fieldId as varchar(10)) + 
					' and List_Item_Id = ' + @fieldValue + '
				) where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END
	ELSE
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = null where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = null where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END

	FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue
END

CLOSE umd_trg_cursor  
DEALLOCATE umd_trg_cursor 

GO

ALTER TABLE [dbo].[User_Meta_Data] ENABLE TRIGGER [TrgAfterInsertAndUpdate_User_Meta_Data]
GO


