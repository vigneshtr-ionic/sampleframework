DECLARE @ojtEntityType INT = 101;
SELECT
    OJT_Id AS entityId,
    OJT_Name AS entityName,
    OJT_Meta_Data AS metaData,
    @ojtEntityType AS entityType
FROM
    OJT
WHERE
    OJT_id = @entityId