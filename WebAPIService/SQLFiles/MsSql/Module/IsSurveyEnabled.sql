SELECT CAST(ISNULL(JSON_VALUE(Module_Metadata, '$.isSurveyEnabled'), 'false') AS BIT) AS isSurveyEnabled
FROM Modules
WHERE Module_Id = @moduleId
AND ISJSON(Module_Metadata) = 1
AND Module_Metadata <> ''

