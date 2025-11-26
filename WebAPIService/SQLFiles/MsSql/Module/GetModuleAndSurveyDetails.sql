SELECT 
    Module_ID AS moduleId, 
    Module_Author AS authorUserId, 
    Skill_Id AS skillId,
    CASE 
        WHEN (Module_Metadata IS NOT NULL AND Module_Metadata <> '' AND ISJSON(Module_Metadata) = 1)
        THEN JSON_VALUE(Module_Metadata, '$.surveyId')
        ELSE '' 
    END AS surveyId
FROM 
    Modules
WHERE 
    Module_ID = @moduleId;