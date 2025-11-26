cteModulePreRequisite AS (
    SELECT 
        EXISTS (
            SELECT 1
            FROM module_Prerequisites
            WHERE Prerequesite_Module_id = @moduleId
        ) AS isModulePreRequisiteAvailable
)

UPDATE Module_Prerequisites
SET Prerequesite_Module_id = @previousVersionModuleId
WHERE 
    Prerequesite_Module_id = @moduleId
    AND (SELECT isModulePreRequisiteAvailable FROM cteModulePreRequisite) = TRUE;
