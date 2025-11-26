/****** Object:  Trigger [TrgAfterInsert_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:24 PM ******/
DROP TRIGGER [dbo].[TrgAfterInsert_Organisation_Meta_Data_Definitions]
GO

/****** Object:  Trigger [dbo].[TrgAfterInsert_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:24 PM ******/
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


