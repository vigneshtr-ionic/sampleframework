DECLARE @tableName NVARCHAR(100) = 'Module_User_Defined_Field_Associations'
DECLARE @columnNames NVARCHAR(MAX) 
DECLARE @Indexedcolumns NVARCHAR(MAX) 
DECLARE @objectId BIGINT
DECLARE @indexPresent BIT

SELECT @objectId =  Object_Id from sys.Tables where name=@tableName

SET @columnNames ='Module_Id,Field_Id,List_Item_Id'
SET @Indexedcolumns = ''

Select @Indexedcolumns = @Indexedcolumns +CONCAT((Select column_id from sys.columns where name=Item and object_id=@objectId),':',row_number() OVER (ORDER BY @columnNames),':','0')+'' from UTIL_SplitString(@columnNames,',')

;WITH CTE_Index (IndexId, IndexData)
AS
(
	Select index_id as IndexId, STRING_AGG(CONCAT(column_id,':',key_ordinal,':',is_descending_key),'') as IndexData from Sys.index_columns
		where object_id = @objectId and is_included_column = 0
	group by index_id
)

SELECT @indexPresent = 1 WHERE EXISTS (Select 1 from CTE_Index WHERE IndexData = @Indexedcolumns)

IF ISNULL(@indexPresent,0) = 0
BEGIN
	IF NOT EXISTS (SELECT 1 FROM sys.indexes  WHERE name='NclIndx_Module_User_Defined_Field_Associations_Module_Id_Field_Id_List_Item_Id' 
    AND object_id = OBJECT_ID('[dbo].[Module_User_Defined_Field_Associations]'))
	BEGIN
		CREATE NONCLUSTERED INDEX [NclIndx_Module_User_Defined_Field_Associations_Module_Id_Field_Id_List_Item_Id] ON [dbo].[Module_User_Defined_Field_Associations]
		(
			[Module_Id] ASC,
			[Field_Id] ASC,
			[List_Item_Id] ASC
		)
	END
END