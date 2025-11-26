WITH constants AS (
    SELECT 
        1 AS selfpaced, 
        2 AS published, 
        4 AS republished,
        44 AS moduleConfig
),
version_status AS (
    SELECT
        COALESCE(
            (Setting_Value::jsonb -> 'selfpacedModuleConfig' -> 'versionConfig' ->> 'isVersionEnabled')::BOOLEAN,
            FALSE
        ) AS is_version_enabled
    FROM 
        Application_Settings, constants
    WHERE 
        Setting_Id = constants.moduleConfig
),
max_module_versions AS (
    SELECT DISTINCT 
        Latest_Version_Id AS moduleId
    FROM 
        Modules
    JOIN 
        version_status vs ON TRUE
    WHERE 
        Module_Type = (SELECT selfpaced FROM constants)
        AND Module_Metadata IS JSON
        AND Module_State IN ((SELECT published FROM constants), (SELECT republished FROM constants))
        AND vs.is_version_enabled = TRUE
)
SELECT
    m.Module_Name AS name,
    m.Module_Id AS moduleId,
    m.Skill_ID AS skillId,
    s.Skill_Name AS skillName,
    m.Module_Metadata AS metaInformation,
    mdv.Discoverability_Settings AS discoverabilityData
FROM
    Modules m
JOIN 
    Skills s ON m.Skill_ID = s.Skill_ID
JOIN 
    Modules_Discoverability_View mdv ON mdv.Module_Id = m.Module_Id
LEFT JOIN 
    version_status vs ON TRUE
LEFT JOIN 
    max_module_versions tmv ON vs.is_version_enabled AND tmv.moduleId = m.Module_Id
WHERE
    m.Module_Type = (SELECT selfpaced FROM constants)
    AND m.Module_State IN ((SELECT published FROM constants), (SELECT republished FROM constants))
    AND (
        m.Module_Metadata IS NOT NULL 
        AND m.Module_Metadata IS JSON
        AND COALESCE(
            (m.Module_Metadata->> 'isDueLockNeeded')::BOOLEAN, 
            FALSE
        ) = FALSE
    )
ORDER BY
    m.Module_Name;