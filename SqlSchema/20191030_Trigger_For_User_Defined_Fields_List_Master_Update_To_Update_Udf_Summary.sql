drop trigger IF EXISTS TrgAfterUpdate_User_Defined_Fields_List_Master

GO


CREATE TRIGGER TrgAfterUpdate_User_Defined_Fields_List_Master ON User_Defined_Fields_List_Master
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