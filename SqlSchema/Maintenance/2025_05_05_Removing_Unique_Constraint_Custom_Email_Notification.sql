DECLARE @constraintName NVARCHAR(128), @sql NVARCHAR(MAX);

SELECT @constraintName = kc.name
FROM sys.key_constraints kc
JOIN sys.index_columns ic ON kc.unique_index_id = ic.index_id AND kc.parent_object_id = ic.object_id
JOIN sys.columns c ON ic.object_id = c.object_id AND ic.column_id = c.column_id
WHERE kc.parent_object_id = OBJECT_ID('dbo.Custom_Email_Notification')
  AND kc.type = 'UQ' -- UNIQUE constraint
  AND c.name = 'Module_Id';

IF @constraintName IS NOT NULL
BEGIN
    SET @sql = 'ALTER TABLE dbo.Custom_Email_Notification DROP CONSTRAINT [' + @constraintName + ']';
    EXEC sp_executesql @sql;
    SELECT @constraintName+' constraint dropped from Custom_Email_Notification table';
END
