
UPDATE Modules
SET Module_metaData = JSON_MODIFY(
    Module_metaData, 
    '$.isSurveyEnabled', 
    CASE 
        WHEN JSON_VALUE(Module_metaData, '$.surveyId') IS NOT NULL 
             AND LTRIM(RTRIM(JSON_VALUE(Module_metaData, '$.surveyId'))) <> '' 
        THEN CAST(1 AS bit)
        ELSE CAST(0 AS bit)
    END
)
WHERE Module_type = 2
  AND ISJSON(Module_metaData) > 0
  AND JSON_VALUE(Module_metaData, '$.isSurveyEnabled') IS NULL;

GO;