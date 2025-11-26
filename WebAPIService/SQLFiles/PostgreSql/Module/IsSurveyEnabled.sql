
SELECT COALESCE((Module_Metadata->>'isSurveyEnabled')::BOOLEAN, FALSE) AS isSurveyEnabled
FROM Modules
WHERE Module_Id = @moduleId
AND Module_Metadata IS NOT NULL
AND Module_Metadata <> ''
AND Module_Metadata::jsonb IS NOT NULL;