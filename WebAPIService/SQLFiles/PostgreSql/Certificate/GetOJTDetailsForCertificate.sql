WITH cteVariables AS (
    SELECT 101 AS journeyEntityType
)
SELECT
    OJT_Id AS entityId,
    OJT_Name AS entityName,
    OJT_Meta_Data AS metaData,
    cteVariables.ojtEntityType AS entityType
FROM
    OJT
JOIN 
    cteVariables ON 1=1
WHERE
    OJT_id = @entityId