SELECT
    TOP 1 
    a.Activity_Meta_Information AS activityMetaInfo,
    mam.Activity_ID AS activityId,
    a.Activity_Name AS activityName,
    m.Skill_ID AS skillId,
    mam.Module_ID AS moduleId,
    m.Module_Type AS moduleType,
    m.Module_Author AS moduleAuthor,
    m.Module_Name AS moduleName,
    s.Skill_Name AS skillName,
    m.Version_Number AS versionNumber,
    m.Module_Metadata AS moduleMetadata,
    m.Module_State AS moduleStatus
FROM
    Module_Activities_Mapping mam
    JOIN Activities a ON mam.Activity_ID = a.Activity_ID
    JOIN Modules m ON mam.Module_ID = m.Module_ID
    JOIN Skills s ON m.Skill_ID = s.Skill_ID
WHERE
    mam.Activity_ID = @activityId