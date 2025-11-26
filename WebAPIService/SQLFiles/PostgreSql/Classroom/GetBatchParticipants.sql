WITH batchIds AS (
    SELECT (jsonb_array_elements(@batchIds::jsonb)::INT) AS batchId
)
SELECT 
    (audience_metadata->>'batchId')::INT AS BatchId,
    (audience_metadata->>'participantMode')::INT AS EnrollmentMode,
    MA.user_id AS UserId
FROM 
    Module_Audiences MA
JOIN 
    batchIds BL ON BL.batchId = (audience_metadata->>'batchId')::INT
WHERE 
    MA.module_id = @moduleId
UNION ALL
SELECT 
    (ab.batch->>'batchId')::INT AS BatchId,
    (ab.batch->>'participantMode')::INT AS EnrollmentMode,
    MA.user_id AS UserId
FROM 
    Module_Audiences MA,
    jsonb_array_elements(audience_metadata->'additionalBatches') AS ab(batch)
JOIN 
    batchIds BL ON BL.batchId = (ab.batch->>'batchId')::INT
WHERE 
    MA.module_id = @moduleId AND jsonb_exists(audience_metadata, 'additionalBatches');