WITH is_version_enabled_setting AS (
    SELECT 
        COALESCE(
            (Setting_value::jsonb -> 'selfpacedModuleConfig' -> 'versionConfig' ->> 'isVersionEnabled')::boolean,
            false
        ) AS is_version_enabled
    FROM Application_Settings 
    WHERE Setting_Id = 44
), 
CompletedModules AS (
    SELECT 
        ma.Module_ID,
        m.Parent_Module_ID
    FROM Module_Audiences ma
    INNER JOIN Modules m ON m.Module_ID = ma.Module_ID
    WHERE ma.User_Id = :userId AND ma.Is_Complete = true
),
PrereqWithParentId AS (
    SELECT 
        m.Module_ID AS moduleId,
        m.Module_Name AS moduleName,
        CASE 
            WHEN ivs.is_version_enabled = true 
                 AND m.Module_Type = 1 
                 AND jsonb_typeof(m.Module_Metadata::jsonb) = 'object'
            THEN COALESCE(
                (m.Module_Metadata::jsonb -> 'versionSetting' ->> 'isVersionEnabled')::boolean,
                false
            )
            ELSE false
        END AS isVersionEnabled,
        m.Parent_Module_ID AS parentModuleId
    FROM Modules m
    CROSS JOIN is_version_enabled_setting ivs
    INNER JOIN jsonb_array_elements(:preRequisiteIds::jsonb) AS pr(obj)
        ON (pr.obj ->> 'moduleId')::int = m.Module_ID
)
SELECT
    p.moduleId,
    p.moduleName,
    CASE 
        WHEN p.isVersionEnabled = true AND p.parentModuleId IS NOT NULL THEN
            CASE 
                WHEN EXISTS (
                    SELECT 1 FROM CompletedModules cm WHERE cm.Parent_Module_ID = p.parentModuleId
                ) THEN 1 ELSE 0 
            END
        ELSE
            CASE 
                WHEN EXISTS (
                    SELECT 1 FROM CompletedModules cm WHERE cm.Module_ID = p.moduleId
                ) THEN 1 ELSE 0 
            END
    END AS isComplete
FROM PrereqWithParentId p;
