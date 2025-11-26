DECLARE @tableName NVARCHAR(100) = 'Module_Audiences'
DECLARE @columnNames NVARCHAR(MAX) 
DECLARE @Indexedcolumns NVARCHAR(MAX) 
DECLARE @objectId BIGINT
DECLARE @indexPresent BIT

SELECT @objectId =  Object_Id from sys.Tables where name=@tableName

SET @columnNames ='Is_Complete,Published_On'
SET @Indexedcolumns = ''

Select @Indexedcolumns = @Indexedcolumns +CONCAT((Select column_id from sys.columns where name=Item and object_id=@objectId),':',row_number() OVER (ORDER BY @columnNames),':','0')+'' from UTIL_SplitString(@columnNames,',')
--select  @Indexedcolumns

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
	IF NOT  EXISTS (SELECT * FROM sys.indexes 
				WHERE name='NclIndx_Module_Audiences_Is_Complete_Published_On' AND object_id = OBJECT_ID('Module_Audiences'))
	BEGIN
		Create NonClustered Index NclIndx_Module_Audiences_Is_Complete_Published_On On Module_Audiences
			(Is_Complete , Published_On)
	END
END
GO