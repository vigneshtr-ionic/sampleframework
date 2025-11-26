/****** Object:  Trigger [TrgAfterUpdate_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:40 PM ******/
DROP TRIGGER [dbo].[TrgAfterUpdate_Organisation_Meta_Data_Definitions]
GO

/****** Object:  Trigger [dbo].[TrgAfterUpdate_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:40 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO


-- DIS-3503 When a udf name is renamed all the values are coming as empty in user dump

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


