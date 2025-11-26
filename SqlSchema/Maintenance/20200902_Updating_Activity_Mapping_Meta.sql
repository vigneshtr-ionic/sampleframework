DECLARE @id INT
DECLARE @type INT
DECLARE @moduleId INT
DECLARE @randomNumber INT
DECLARE @getid CURSOR

SET @getid = CURSOR FOR
SELECT Module_Activities_Mapping.Activity_Id,Activity_Type_ID,Module_ID
FROM   Module_Activities_Mapping
JOIN Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID
Where Mapping_Meta_Data IS NULL 

OPEN @getid
FETCH NEXT
FROM @getid INTO @id,@type,@moduleId
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @randomNumber = floor(rand()*1000000-1)
    Update Module_Activities_Mapping set Mapping_Meta_Data = '{"contentLanguage":"en","groupId":"'+CAST(@moduleId AS VARCHAR(20))+'-'+CAST(@type AS VARCHAR(20))+'-'+CAST(CAST((DATEDIFF(S, '19700101', GETDATE()) + @randomNumber) AS bigint) AS nvarchar(20))+'"}' where Activity_ID = @id AND Module_ID = @moduleId 
    FETCH NEXT
    FROM @getid INTO @id,@type,@moduleId
END

CLOSE @getid
DEALLOCATE @getid
GO