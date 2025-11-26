DECLARE @selfpaced INT = 1;
SELECT Module_ID AS moduleId, 
Module_Author AS authorUserId, 
Skill_Id as skillId,
JSON_VALUE(Module_Metadata, '$.surveyId') surveyId
FROM Modules
WHERE Module_Type = @selfpaced
AND ISJSON(Module_Metadata) = 1
AND CAST(JSON_VALUE(Module_Metadata, '$.isAutoResetEnabled') as BIT) = 1