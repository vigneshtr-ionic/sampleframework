DECLARE @SQL nvarchar(max)
SET
    @SQl = 'SELECT Batch_Name as batchName, Module_Name as moduleName, Session_Name as sessionName
                                FROM Module_Batches as mb 
                                Join Modules as m on m.Module_ID = mb.Module_Id 
                                left join Batch_Sessions as bs on bs.Batch_id = mb.Batch_Id 
                                where mb.Module_Id = ' + @module_Id + ' and mb.Batch_Id = ' + @batch_Id 
IF @session_Id IS NOT NULL 
BEGIN
SET
    @SQl = @SQl + ' and bs.Module_SessionRecord_Id = ' + @session_Id;

END 

EXEC sp_executesql @SQL