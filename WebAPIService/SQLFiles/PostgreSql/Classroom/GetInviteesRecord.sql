WITH tblIltBatchesMetaData AS (
    SELECT
        User_Id,
        Module_Id,
        (audMeta.Batch_Id)::INT AS Batch_Id,
        (audMeta.ParticipantMode)::INT AS ParticipantMode
    FROM
        Module_Audiences MA,
        LATERAL (
            SELECT
                (MA.Audience_Metadata->>'batchId') AS Batch_Id,
                (MA.Audience_Metadata->>'participantMode') AS ParticipantMode
            UNION ALL
            SELECT
                (elem->>'batchId') AS Batch_Id,
                (elem->>'participantMode') AS ParticipantMode
            FROM
                jsonb_array_elements(MA.Audience_Metadata->'additionalBatches') AS elem
        ) AS audMeta
    WHERE
        MA.Module_Id = @moduleId
        AND (audMeta.Batch_Id)::INT = @batchId
)
SELECT DISTINCT
    MNI.User_Id,
    MNI.Module_Id
FROM
    Module_Nomination_Invitees MNI
    LEFT JOIN tblIltBatchesMetaData TBM ON MNI.User_Id = TBM.User_Id
WHERE
    MNI.Module_Id = @moduleId
    AND MNI.User_Status = @nominationStatus
    AND MNI.Batch_Id = @batchId
    AND (
        @nominationStatus = CAST(@nominationInviteStatus AS INT)
        OR TBM.User_Id IS NULL
);