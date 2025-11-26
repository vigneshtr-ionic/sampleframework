SELECT DISTINCT
    ma.User_Id
FROM
    Module_Audiences ma,
    LATERAL (
        SELECT (audience_metadata->>'batchId')::INT AS Batch_Id
        UNION ALL
        SELECT (jsonb_array_elements(audience_metadata->'additionalBatches')->>'batchId')::INT
    ) AS audMeta
WHERE
    ma.Module_ID = @moduleId
    AND (@batchId IN (0, audMeta.Batch_Id))
    AND audience_metadata IS JSON