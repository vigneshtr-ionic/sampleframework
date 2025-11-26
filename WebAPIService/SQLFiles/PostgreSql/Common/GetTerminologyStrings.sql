SELECT 
    MAX(CASE WHEN j.value->>'itemIdentifier' = 'term_skill_short' THEN j.value->>'itemName' END) AS skill,
    MAX(CASE WHEN j.value->>'itemIdentifier' = 'term_module' THEN j.value->>'itemName' END) AS module,
    MAX(CASE WHEN j.value->>'itemIdentifier' = 'term_journey' THEN j.value->>'itemName' END) AS journey,
    MAX(CASE WHEN j.value->>'itemIdentifier' = 'term_batch' THEN j.value->>'itemName' END) AS batch,
    MAX(CASE WHEN j.value->>'itemIdentifier' = 'term_classroom_module' THEN j.value->>'itemName' END) AS classroomModule
FROM 
    Organization_Information
CROSS JOIN 
    jsonb_array_elements(Terminology_Information->'en') AS j(value);