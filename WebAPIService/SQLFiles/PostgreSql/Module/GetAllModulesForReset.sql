WITH params AS (
    SELECT 1 AS selfpaced
)
SELECT 
    Module_ID AS moduleId, 
    Module_Author AS authorUserId, 
    Skill_Id AS skillId,
    (Module_Metadata->>'surveyId')::text AS surveyId
FROM Modules, params
WHERE 
    Module_Type = params.selfpaced
    AND (Module_Metadata->>'isAutoResetEnabled')::boolean = true;
