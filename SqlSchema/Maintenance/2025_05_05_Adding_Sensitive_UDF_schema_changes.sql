BEGIN TRY
    -- Start the transaction
    BEGIN TRANSACTION;

    BEGIN
        -- Check if the column 'Is_Sensitive' exists in the table
        IF NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.COLUMNS 
                       WHERE table_name = 'Organisation_Meta_Data_Definitions_Collection' 
                       AND column_name = 'Is_Sensitive')
        BEGIN
            -- Add the column 'Is_Sensitive' if it doesn't exist
            ALTER TABLE Organisation_Meta_Data_Definitions
            ADD Is_Sensitive BIT NOT NULL CONSTRAINT DF_User_Sensitive_Default_Constraint DEFAULT 0;

			Execute sp_rename 'Organisation_Meta_Data_Definitions', 'Organisation_Meta_Data_Definitions_Collection';

        END

		IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'User_Sensitive_Meta_Data')
		BEGIN
		CREATE TABLE User_Sensitive_Meta_Data (
			Global_Row_Id timestamp,
			User_Id int not null,
			Field_Id int not null,
			Field_Value nvarchar(300),
			Updated_On datetime default GETUTCDATE()
		)
		END
		
		
		-- Check if the index exists for Field_Id and Field_Value
		IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'CUS_Indx_User_Sensitive_Meta_Data_Field_Id_Field_Value' AND object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    CREATE NONCLUSTERED INDEX CUS_Indx_User_Sensitive_Meta_Data_Field_Id_Field_Value
		    ON user_sensitive_meta_data (Field_Id, Field_Value);
		END
		
		-- Check if the index exists for Field_Id and User_Id
		IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'CUS_Indx_User_Sensitive_Meta_Data_Field_Id_User_Id' AND object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    CREATE NONCLUSTERED INDEX CUS_Indx_User_Sensitive_Meta_Data_Field_Id_User_Id
		    ON user_sensitive_meta_data (Field_Id, User_Id);
		END
		
		-- Check if the index exists for Field_Id, User_Id, and Field_Value
		IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'CUS_Indx_User_Sensitive_Meta_Data_Field_Id_User_Id_Field_Value' AND object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    CREATE NONCLUSTERED INDEX CUS_Indx_User_Sensitive_Meta_Data_Field_Id_User_Id_Field_Value
		    ON user_sensitive_meta_data (Field_Id, User_Id, Field_Value);
		END
		
		-- Check if the index exists for User_Id
		IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'CUS_Indx_User_Sensitive_Meta_Data_User_Id' AND object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    CREATE NONCLUSTERED INDEX CUS_Indx_User_Sensitive_Meta_Data_User_Id
		    ON user_sensitive_meta_data (User_Id);
		END
		
		-- Check if the index exists for User_Id and Field_Id
		IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'CUS_Indx_User_Sensitive_Meta_Data_User_Id_Field_Id' AND object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    CREATE NONCLUSTERED INDEX CUS_Indx_User_Sensitive_Meta_Data_User_Id_Field_Id
		    ON user_sensitive_meta_data (User_Id, Field_Id);
		END
		
		 --Check if the primary key constraint already exists
		IF NOT EXISTS (SELECT * FROM sys.key_constraints WHERE name = 'PK_USR_User_Sensitive_Meta_Data' AND type = 'PK' AND parent_object_id = OBJECT_ID('user_sensitive_meta_data'))
		BEGIN
		    -- Add primary key constraint (clustered index)
		    ALTER TABLE user_sensitive_meta_data
		    ADD CONSTRAINT PK_USR_User_Sensitive_Meta_Data PRIMARY KEY CLUSTERED (Global_Row_Id);
		END
		
		-- Add foreign key constraint for User_Id referencing Users(User_Id)
		ALTER TABLE user_sensitive_meta_data
		ADD CONSTRAINT FK_User_Sensitive_Meta_Data_Users
		FOREIGN KEY (User_Id)
		REFERENCES Users(User_Id)
		ON DELETE NO ACTION
		ON UPDATE NO ACTION;
		
		-- Add foreign key constraint for Field_Id referencing ORG_Meta_Data_Definitions(Field_Id)
		ALTER TABLE user_sensitive_meta_data
		ADD CONSTRAINT FK_USR_User_Sensitive_Meta_Data_ORG_Meta_Data_Definitions
		FOREIGN KEY (Field_Id)
		REFERENCES Organisation_Meta_Data_Definitions_Collection(Field_ID)
		ON DELETE NO ACTION
		ON UPDATE NO ACTION;

    END

    -- Commit the transaction if everything executes successfully
    COMMIT;

END TRY
BEGIN CATCH
    -- If an error occurs, roll back the transaction to maintain consistency
    ROLLBACK;

    -- Optionally, you can re-raise the error to see what went wrong or handle it further
    THROW;
END CATCH;

GO

CREATE OR ALTER VIEW Organisation_Meta_Data_Definitions AS
SELECT *
FROM Organisation_Meta_Data_Definitions_Collection
WHERE Is_Sensitive = 0;

GO

CREATE OR ALTER VIEW Organisation_Meta_Data_Definitions_Sensitive AS
SELECT *
FROM Organisation_Meta_Data_Definitions_Collection
WHERE Is_Sensitive = 1;

GO


-- Trigger after deletion of UDF
DROP TRIGGER [dbo].[TrgAfteDelete_Organisation_Meta_Data_Definitions]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO


CREATE TRIGGER [dbo].[TrgAfteDelete_Organisation_Meta_Data_Definitions] ON [dbo].[Organisation_Meta_Data_Definitions_Collection]
FOR DELETE  
AS  

DECLARE @fieldId INT;  
DECLARE @Query NVARCHAR(MAX);
DECLARE @isSensitive BIT;

select @fieldId = Field_ID, @isSensitive = Is_Sensitive from DELETED

If @isSensitive = 0
BEGIN
	DECLARE @ColumnName VARCHAR(MAX)

	SET @Query = 'DROP INDEX IF EXISTS NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary'
	EXEC(@Query)
	
	SET @ColumnName = 'Field_Value_' + cast(@fieldId as varchar(10)) + ',List_Item_Value_' + cast(@fieldId as varchar(10)) 
	
	SET @Query = N'
				ALTER TABLE UDF_Summary
				DROP COLUMN
				'
				+ @ColumnName
	
	EXEC(@Query)
END
GO

ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_Collection] ENABLE TRIGGER [TrgAfteDelete_Organisation_Meta_Data_Definitions]
GO

-- Trigger after insertion of Organisation meta data definition (UDF)
DROP TRIGGER [dbo].[TrgAfterInsert_Organisation_Meta_Data_Definitions]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER OFF
GO

CREATE TRIGGER [dbo].[TrgAfterInsert_Organisation_Meta_Data_Definitions] ON [dbo].[Organisation_Meta_Data_Definitions_Collection]
FOR INSERT  
AS  

DECLARE @fieldId INT;  
DECLARE @fieldType NVARCHAR(50);  
DECLARE @Query NVARCHAR(MAX);
DECLARE @isSensitive BIT;

select @fieldId = Field_ID,@fieldType = Field_Type,@isSensitive = Is_Sensitive  from INSERTED

If @isSensitive = 0
BEGIN
	DECLARE @ColumnName VARCHAR(MAX)

	SET @ColumnName = 'Field_Value_' + cast(@fieldId as varchar(10)) + case when @fieldType = 'String' then ' NVARCHAR(150)' else ' INT' end + ',List_Item_Value_' + cast(@fieldId as varchar(10)) +' NVARCHAR(500)' 
	
	SET @Query = N'
				ALTER TABLE UDF_Summary
				ADD
				'
				+ @ColumnName
	
	EXEC(@Query)
	
	SET @Query = 'CREATE NONCLUSTERED INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary (' + 'Field_Value_' + cast(@fieldId as varchar(10)) + ') INCLUDE(List_Item_Value_' + cast(@fieldId as varchar(10)) + ')'
	EXEC(@Query)
END
  
GO

ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_Collection] ENABLE TRIGGER [TrgAfterInsert_Organisation_Meta_Data_Definitions]
GO


-- Trigger after updation of UDF
DROP TRIGGER [dbo].[TrgAfterUpdate_Organisation_Meta_Data_Definitions]
GO

SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TRIGGER [dbo].[TrgAfterUpdate_Organisation_Meta_Data_Definitions] ON [dbo].[Organisation_Meta_Data_Definitions_Collection]
FOR UPDATE  
AS  

DECLARE @fieldId INT;  
DECLARE @fieldType NVARCHAR(50);  
DECLARE @oldFieldId INT;  
DECLARE @oldFieldType NVARCHAR(50);  
DECLARE @Query NVARCHAR(MAX);
DECLARE @isSensitive BIT;

select @fieldId = Field_ID,@fieldType = Field_Type, @isSensitive = Is_Sensitive  from INSERTED
select @oldFieldId = Field_ID,@oldFieldType = Field_Type  from DELETED

IF @isSensitive = 0 AND @fieldType <> @oldFieldType
BEGIN

	SET @Query = 'DROP INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary'
	EXEC(@Query)

	SET @Query = 'ALTER TABLE UDF_Summary DROP COLUMN Field_Value_' + cast(@fieldId as varchar(10)) + ',List_Item_Value_' + cast(@fieldId as varchar(10))
	EXEC(@Query)

	DECLARE @ColumnName VARCHAR(MAX)

	SET @ColumnName = 'Field_Value_' + cast(@fieldId as varchar(10)) + case when @fieldType = 'String' then ' NVARCHAR(150)' else ' INT' end + ',List_Item_Value_' + cast(@fieldId as varchar(10)) +' NVARCHAR(500)' 

	SET @Query = N'
				ALTER TABLE UDF_Summary
				ADD
				'
				+ @ColumnName

	EXEC(@Query)

	SET @Query = 'CREATE NONCLUSTERED INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary (' + 'Field_Value_' + cast(@fieldId as varchar(10)) + ') INCLUDE(List_Item_Value_' + cast(@fieldId as varchar(10)) + ')'
	EXEC(@Query)

END

GO

ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_Collection] ENABLE TRIGGER [TrgAfterUpdate_Organisation_Meta_Data_Definitions]
GO


-- Trigger after insertion or updation of User Meta Data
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


GO


BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                   WHERE User_Role_Permission_Id=152)
    BEGIN
    SET IDENTITY_INSERT Constants_Role_Permissions ON

        INSERT INTO Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            152,
            'Manage Sensitive Fields',
            'Corporate',
            'Product',
            3
        )

    SET IDENTITY_INSERT Constants_Role_Permissions OFF
   END
END
GO


