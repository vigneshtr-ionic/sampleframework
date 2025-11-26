SELECT
    count(distinct MA.User_Id)
FROM
    Module_Audiences MA
    JOIN LATERAL (
        SELECT
            (MA.Audience_Metadata->>'participantMode')::INT AS participantMode,
            (MA.Audience_Metadata->>'batchId')::INT AS batchId
        UNION ALL
        SELECT
            (jsonb_elem->>'participantMode')::INT AS participantMode,
            (jsonb_elem->>'batchId')::INT AS batchId
        FROM
            jsonb_array_elements(MA.Audience_Metadata->'additionalBatches') AS jsonb_elem
    ) AS audMeta ON true
    JOIN Module_Batches mb ON mb.Module_Id = MA.Module_Id
WHERE
    MA.Module_ID = :moduleId
    AND audMeta.batchId = :batchId
    AND audMeta.participantMode = :participantMode