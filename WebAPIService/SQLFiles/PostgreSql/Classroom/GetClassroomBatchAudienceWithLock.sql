SELECT 
    ma.Module_Id,
    ma.User_Id,
    mb.Batch_Id,
    COALESCE(
        NULLIF(
            CASE 
                WHEN ma.Audience_Metadata::text IS JSON THEN 
                    (ma.Audience_Metadata::jsonb->>'participantMode')::integer
            END, 
            NULL
        ),
        0
    ) AS Batch_user_status
FROM 
    (
        SELECT 
            Module_ID,
            User_Id,
            audienceMeta.audienceData as Audience_Metadata
        FROM module_audiences ma
        CROSS JOIN LATERAL (
            SELECT ma.Audience_Metadata::jsonb as baseData
            WHERE ma.Audience_Metadata::text IS JSON
        ) base
        CROSS JOIN LATERAL (
            SELECT base.baseData as audienceData
            UNION ALL
            SELECT elem::jsonb
            FROM jsonb_array_elements(base.baseData->'additionalBatches') elem
        ) audienceMeta
        WHERE module_id IN (SELECT Module_ID FROM modules WHERE Module_Type = 4)
    ) as ma
LEFT JOIN Module_Batches mb 
    ON (ma.Audience_Metadata->>'batchId')::integer = mb.batch_id
INNER JOIN Modules MODULE 
    ON MODULE.Module_ID = ma.Module_ID
WHERE 
    ma.Module_ID = $1
    AND mb.Batch_Id = $2
FOR UPDATE NOWAIT;