ALTER   PROCEDURE [dbo].[InsertToDeletedTable]
	 @tableName NVARCHAR(200),
	 @whereCondition NVARCHAR(MAX)
AS

BEGIN

BEGIN TRY
	BEGIN TRANSACTION
		
		DECLARE @columns NVARCHAR(MAX)
		DECLARE @query NVARCHAR(MAX)

		SET @columns = STUFF((SELECT  ',' + Name
							FROM syscolumns
							WHERE Id = OBJECT_ID(@tableName) AND Name != 'Global_Row_Id' AND Name != 'Updated_On' and iscomputed <> 1
						FOR XML PATH('')), 1, 1, '')

		SET @query = 'INSERT INTO ' + @tableName + '_Deleted (' + @columns + ',Updated_On) SELECT ' + @columns + ',GETUTCDATE() FROM ' + @tableName + ' ' + @whereCondition + ';'



		EXEC(@query)

	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF(@@TRANCOUNT > 0)
		ROLLBACK TRANSACTION;
	THROW
END CATCH

END

GO

