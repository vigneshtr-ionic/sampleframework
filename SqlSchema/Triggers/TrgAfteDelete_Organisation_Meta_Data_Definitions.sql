/****** Object:  Trigger [TrgAfteDelete_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:07 PM ******/
DROP TRIGGER [dbo].[TrgAfteDelete_Organisation_Meta_Data_Definitions]
GO

/****** Object:  Trigger [dbo].[TrgAfteDelete_Organisation_Meta_Data_Definitions]    Script Date: 1/30/2020 3:16:07 PM ******/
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


