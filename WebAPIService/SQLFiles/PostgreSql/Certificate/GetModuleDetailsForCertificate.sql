SELECT
    Module_ID AS entityId,
    Module_Name AS entityName,
    Module_Metadata AS metaData,
    Module_Type AS entityType
FROM
    Modules
WHERE
    Module_ID = @entityId