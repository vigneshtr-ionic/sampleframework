WITH tblModuleIds AS (
    SELECT
        value AS moduleId
    FROM
        string_split(@moduleIds, ',')
)
SELECT
    m.Module_ID AS entityId,
    m.Module_Name AS entityName
FROM
    Modules m
    INNER JOIN tblModuleIds ti ON m.Module_ID = ti.moduleId;