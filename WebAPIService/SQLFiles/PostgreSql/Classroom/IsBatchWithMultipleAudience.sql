WITH audMeta AS (
    SELECT
        User_Id,
        (audience_meta::jsonb->>'batchId')::INT AS Batch_Id
    FROM
        Module_Audiences,
        LATERAL jsonb_array_elements_text(CASE
            WHEN jsonb_typeof(audience_metadata->'additionalBatches') = 'array'
            THEN audience_metadata->'additionalBatches'
            ELSE '[]'::jsonb
        END) AS batches(batch_json),
        LATERAL (
            SELECT
                jsonb_build_array(
                    jsonb_build_object('batchId', audience_metadata->>'batchId')
                ) || batches.batch_json AS audience_meta
        ) AS merged_batches
    WHERE
        Module_ID = @moduleId
        AND audience_meta IS NOT NULL
        AND audience_meta <> '{}'
)
SELECT
    CASE
        WHEN COUNT(User_Id) > 1 THEN TRUE
        ELSE FALSE
    END AS result
FROM
    audMeta
WHERE
    Batch_Id = @batchId;