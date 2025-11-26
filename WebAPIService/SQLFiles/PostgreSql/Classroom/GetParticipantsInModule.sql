WITH variables AS (
	SELECT 4 AS classroom
)
SELECT
    M.Module_ID AS Module_Id,
    MA.User_Id AS User_Id,
    COALESCE(
        MA.Audience_Metadata->>'batchId',
        additional_batch->>'batchId'
    )::INT AS batch_id,
    COALESCE(
        MA.Audience_Metadata->>'participantMode',
        additional_batch->>'participantMode'
    )::INT AS Batch_User_Status
FROM
    Module_Audiences MA
    JOIN Modules M ON M.Module_ID = MA.Module_ID
    LEFT JOIN LATERAL jsonb_array_elements(MA.Audience_Metadata->'additionalBatches') AS additional_batch ON true, variables
WHERE
    M.Module_Type = variables.classroom
    AND M.Module_ID = @moduleId;