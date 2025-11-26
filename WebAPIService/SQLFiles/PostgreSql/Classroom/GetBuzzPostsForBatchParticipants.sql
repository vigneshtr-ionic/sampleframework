WITH participantIds AS (
    SELECT (jsonb_array_elements(@participantIds::jsonb))::INT AS value
),
batchIds AS (
    SELECT (jsonb_array_elements(@batchIds::jsonb))::INT AS value
)
SELECT DISTINCT
    bpa.user_id AS participantId,
    (bp.buzzpost_metadata->>'batchId')::INT AS batchId,
    bp.buzzpost_id AS buzzPostId
FROM
    BuzzPosts bp
    JOIN BuzzPost_Audience bpa ON bp.buzzpost_id = bpa.buzzpost_id
    JOIN participantIds p ON bpa.user_id = p.value
    JOIN batchIds b ON (bp.buzzpost_metadata->>'batchId')::INT = b.value
WHERE
    bp.buzzpost_type = 1
    AND bp.buzzpost_share_type = 6
	AND bp.buzzpost_metadata IS NOT NULL
    AND COALESCE((bp.buzzpost_metadata->>'batchId')::int, 0) > 0;