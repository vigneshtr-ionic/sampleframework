SELECT
    audMeta.batchId::INT AS batchId,
    mb.Batch_Status AS batchStatus,
    mb.Batch_Start_Date AS batchStartDate,
    mb.Batch_End_Date AS batchEndDate,
    mb.Module_Id AS moduleId,
    mb.Batch_MetaData AS batchMetaData,
    mb.Batch_Name AS batchName,
    mb.Created_By AS createdBy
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
    AND audMeta.batchId = mb.Batch_Id
WHERE
    MA.Module_ID = @moduleId
    AND MA.User_Id = @userId;