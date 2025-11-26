SELECT
    User_Id,
    Module_ID,
    audMeta.batch_Id::INT AS batch_Id,
    audMeta.ParticipantMode::INT AS ParticipantMode
FROM
    Module_Audiences MA,
    LATERAL (
        SELECT
            (MA.Audience_Metadata->>'participantMode') AS ParticipantMode,
            (MA.Audience_Metadata->>'batchId') AS batch_Id
        UNION ALL
        SELECT
            (elem->>'participantMode') AS ParticipantMode,
            (elem->>'batchId') AS batch_Id
        FROM
            jsonb_array_elements(MA.Audience_Metadata->'additionalBatches') AS elem
    ) AS audMeta
WHERE
    MA.Module_ID = @moduleId
    AND (audMeta.ParticipantMode)::INT = @participantMode
    AND (audMeta.batch_Id)::INT = @batchId;