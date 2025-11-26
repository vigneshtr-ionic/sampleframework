WITH parsedJson AS (
    SELECT
        (elem->>'moduleId')::int AS moduleId,
        (elem->>'sessionId')::int AS sessionId,
        (elem->>'metadata')::jsonb AS metadata
    FROM jsonb_array_elements(@metaUpdateJson::jsonb) AS elem
)
UPDATE Batch_Sessions BS
SET Session_metadata = parsedJson.metadata
FROM parsedJson
WHERE 
    BS.Module_Id = parsedJson.moduleId
    AND BS.Module_SessionRecord_Id = parsedJson.sessionId;