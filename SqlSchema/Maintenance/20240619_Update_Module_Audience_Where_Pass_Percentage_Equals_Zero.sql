WITH FilteredModules AS (
    SELECT 
        m.module_id, 
        m.module_name, 
        m.Module_Type
    FROM 
        modules m
    JOIN 
        Module_Activities_Mapping mam 
        ON m.module_id = mam.module_id
    JOIN 
        Activities a 
        ON mam.activity_id = a.activity_id
    WHERE 
        m.Module_State > 1 
    GROUP BY 
        m.module_id, m.module_name, m.Module_Type
    HAVING 
        COUNT(CASE WHEN a.Activity_Type_ID IN (2, 3, 13) THEN 1 END) = 0
)

UPDATE 
    ma
SET 
    Pass_Percentage = NULL
FROM 
    Module_Audiences ma
JOIN 
    FilteredModules fm
    ON fm.module_id = ma.module_id
WHERE 
    ma.Pass_Percentage = 0;

GO
