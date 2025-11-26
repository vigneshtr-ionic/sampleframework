DROP TABLE IF EXISTS UDF_Summary
GO

CREATE TABLE UDF_Summary
(
User_Id INT
)
GO


DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @NonClusterIndexes AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id,'Field_Value_' + cast(Field_ID as varchar(10)) + case when Field_Type = 'String' then ' NVARCHAR(150)' else ' INT' end + ',List_Item_Value_' + cast(Field_ID as varchar(10)) +' NVARCHAR(500)' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

SET @Query = N'
			ALTER TABLE UDF_Summary
			ADD
			'
			+ @ColumnName

EXEC(@Query)

CREATE CLUSTERED INDEX Cl_Index_UDF_Summary_User_Id
    ON UDF_Summary (User_Id);  

SELECT @NonClusterIndexes= ISNULL(@NonClusterIndexes + ';','') 
       + indexName
FROM (SELECT Field_Id,'CREATE NONCLUSTERED INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(Field_ID as varchar(10)) + ' ON UDF_Summary (' + 'Field_Value_' + cast(Field_ID as varchar(10)) + ') INCLUDE(List_Item_Value_' + cast(Field_ID as varchar(10)) + ')' as indexName FROM Organisation_Meta_Data_Definitions) AS indexNames
EXEC(@NonClusterIndexes)

insert into UDF_Summary(User_Id)
select User_Id from Users


declare @fieldId INT
declare @fieldType NVARCHAR(100)

DECLARE db_cursor CURSOR FOR 
SELECT Field_Id,Field_Type from Organisation_Meta_Data_Definitions

OPEN db_cursor  
FETCH NEXT FROM db_cursor INTO @fieldId,@fieldType

WHILE @@FETCH_STATUS = 0  
BEGIN  	 

	  SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
	  ' = (
				select TOP 1 NULLIF(Field_Value,'''') from User_Meta_Data where Field_Id = ' + cast(@fieldId as varchar(10)) + 
			  ' and User_Id = cast(UDF_Summary.User_Id as varchar(10))
		  )'
	  
	  EXEC(@Query)

	  IF @fieldType = 'List'
	  BEGIN
		 SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
		  ' = (
				  select TOP 1 NULLIF(User_Defined_Fields_List_Master.List_Item_Value,'''') from User_Meta_Data inner join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300)) 
				  where User_Meta_Data.Field_Id = ' + cast(@fieldId as varchar(10)) + 
				  ' and User_Id = cast(UDF_Summary.User_Id as varchar(10))
		  )'
	  
		  EXEC(@Query)
	  END
      FETCH NEXT FROM db_cursor INTO @fieldId,@fieldType
END 

CLOSE db_cursor  
DEALLOCATE db_cursor 

GO

drop trigger IF EXISTS TrgAfterInsertAndUpdate_User_Meta_Data 

GO

CREATE TRIGGER TrgAfterInsertAndUpdate_User_Meta_Data ON User_Meta_Data
FOR INSERT,UPDATE  
AS  

DECLARE @userId INT;  
DECLARE @fieldId INT; 
DECLARE @fieldType NVARCHAR(5); 
DECLARE @fieldValue NVARCHAR(300); 
DECLARE @Query AS NVARCHAR(MAX);

DECLARE umd_trg_cursor CURSOR LOCAL FOR 
SELECT User_Id,INSERTED.Field_Id,Field_Type,Field_Value from Organisation_Meta_Data_Definitions inner join INSERTED  on Organisation_Meta_Data_Definitions.Field_ID = INSERTED.Field_Id
where Field_Value <> ''

OPEN umd_trg_cursor  
FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF NOT EXISTS (select User_Id from UDF_Summary where User_Id = @userId)
	BEGIN
	
		SET @Query = 'INSERT INTO UDF_Summary(User_Id) values (' + cast(@userId as varchar(10)) + ')'
		EXEC(@Query)
	END

	SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
		  ' = ''' + @fieldValue + ''' where User_Id = ' + cast(@userId as varchar(10)) 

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
	FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue
END

CLOSE umd_trg_cursor  
DEALLOCATE umd_trg_cursor 


  
GO 


drop trigger IF EXISTS TrgAfterInsert_Organisation_Meta_Data_Definitions

GO

CREATE TRIGGER TrgAfterInsert_Organisation_Meta_Data_Definitions ON Organisation_Meta_Data_Definitions
FOR INSERT  
AS  

DECLARE @fieldId INT;  
DECLARE @fieldType NVARCHAR(50);  
DECLARE @Query NVARCHAR(MAX);

select @fieldId = Field_ID,@fieldType = Field_Type  from INSERTED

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
  
GO 


drop trigger IF EXISTS TrgAfterUpdate_Organisation_Meta_Data_Definitions

GO

CREATE TRIGGER TrgAfterUpdate_Organisation_Meta_Data_Definitions ON Organisation_Meta_Data_Definitions
FOR UPDATE  
AS  

DECLARE @fieldId INT;  
DECLARE @fieldType NVARCHAR(50);  
DECLARE @Query NVARCHAR(MAX);

select @fieldId = Field_ID,@fieldType = Field_Type  from INSERTED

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


  
GO 

drop trigger IF EXISTS TrgAfteDelete_Organisation_Meta_Data_Definitions

GO

CREATE TRIGGER TrgAfteDelete_Organisation_Meta_Data_Definitions ON Organisation_Meta_Data_Definitions
FOR DELETE  
AS  

DECLARE @fieldId INT;  
DECLARE @Query NVARCHAR(MAX);

select @fieldId = Field_ID from DELETED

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



GO 



		