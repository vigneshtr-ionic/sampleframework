SELECT 
    MAX(CASE WHEN JSON_VALUE(j.value, '$.itemIdentifier') = 'term_skill_short' THEN JSON_VALUE(j.value, '$.itemName') END) AS skill,
    MAX(CASE WHEN JSON_VALUE(j.value, '$.itemIdentifier') = 'term_module' THEN JSON_VALUE(j.value, '$.itemName') END) AS module,
    MAX(CASE WHEN JSON_VALUE(j.value, '$.itemIdentifier') = 'term_journey' THEN JSON_VALUE(j.value, '$.itemName') END) AS journey,
    MAX(CASE WHEN JSON_VALUE(j.value, '$.itemIdentifier') = 'term_batch' THEN JSON_VALUE(j.value, '$.itemName') END) AS batch,
    MAX(CASE WHEN JSON_VALUE(j.value, '$.itemIdentifier') = 'term_classroom_module' THEN JSON_VALUE(j.value, '$.itemName') END) AS classroomModule
FROM 
    Organization_Information
CROSS APPLY 
    OPENJSON(Terminology_Information, '$.en') AS j