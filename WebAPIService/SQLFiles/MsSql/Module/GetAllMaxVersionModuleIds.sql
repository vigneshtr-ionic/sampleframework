WITH maxVersionedModules AS (
    SELECT
        Module_Id,
        ISNULL(Parent_Module_Id, Module_Id) AS effective_parent_module_Id,
        Version_Number,
        Version_Name,
        Module_State ROW_NUMBER() OVER (
            PARTITION BY ISNULL(Parent_Module_Id, Module_Id)
            ORDER BY
                Version_Number DESC
        ) AS RowNum
    FROM
        Modules
)
SELECT
    Module_Id
FROM
    maxVersionedModules
WHERE
    RowNum = 1