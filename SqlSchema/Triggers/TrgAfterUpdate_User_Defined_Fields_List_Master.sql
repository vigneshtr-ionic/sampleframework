/****** Object:  Trigger [TrgAfterUpdate_User_Defined_Fields_List_Master]    Script Date: 1/30/2020 3:17:13 PM ******/
DROP TRIGGER [dbo].[TrgAfterUpdate_User_Defined_Fields_List_Master]
GO

/****** Object:  Trigger [dbo].[TrgAfterUpdate_User_Defined_Fields_List_Master]    Script Date: 1/30/2020 3:17:14 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO



CREATE TRIGGER [dbo].[TrgAfterUpdate_User_Defined_Fields_List_Master] ON [dbo].[User_Defined_Fields_List_Master]
FOR UPDATE  
AS  


DECLARE @fieldId INT; 
DECLARE @listItemId INT; 
DECLARE @listItemValue NVARCHAR(500); 
DECLARE @Query AS NVARCHAR(MAX);

DECLARE umd_trg_cursor CURSOR LOCAL FOR 
SELECT Field_Id,List_Item_Id,List_Item_Value from INSERTED 

OPEN umd_trg_cursor  
FETCH NEXT FROM umd_trg_cursor INTO @fieldId,@listItemId,@listItemValue

SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
	  ' = ''' + @listItemValue + ''' where Field_Value_' + cast(@fieldId as varchar(10)) + ' = ' + cast(@listItemId as varchar(10))

EXEC(@Query)

CLOSE umd_trg_cursor  
DEALLOCATE umd_trg_cursor 


  
GO

ALTER TABLE [dbo].[User_Defined_Fields_List_Master] ENABLE TRIGGER [TrgAfterUpdate_User_Defined_Fields_List_Master]
GO


