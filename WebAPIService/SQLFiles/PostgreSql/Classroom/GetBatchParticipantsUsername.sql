SELECT
    LOWER(u.User_Name) AS userName
FROM
    module_Audiences ma
    JOIN Users u ON u.user_Id = ma.user_Id
    JOIN LATERAL (
        SELECT
            (Audience_Metadata ->> 'batchId') :: int AS batchId,
            (Audience_Metadata ->> 'participantMode') :: int AS participantMode
        UNION
        SELECT
            (batch_elem ->> 'batchId') :: int,
            (batch_elem ->> 'participantMode') :: int
        FROM
            jsonb_array_elements(Audience_Metadata -> 'additionalBatches') AS batch_elem
    ) AS b ON TRUE
WHERE
    ma.Module_Id = @moduleId
    AND b.batchId = @batchId
    AND b.participantMode = @participantMode;