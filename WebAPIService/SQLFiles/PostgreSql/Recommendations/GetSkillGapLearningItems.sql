WITH system_configuration AS (
    SELECT 42 AS value
),
skill_scoring_configuration AS (
    SELECT 47 AS value
),
user_context_types_learner AS (
    SELECT 2 AS value
),
is_lxp_growth AS (
    SELECT
        CASE
            WHEN EXISTS (
                SELECT 1
                FROM application_settings
                CROSS JOIN LATERAL jsonb_array_elements_text(setting_value::jsonb->'clientProducts') AS clientProduct
                WHERE setting_id = (SELECT value FROM system_configuration)
                AND clientProduct = 'lxpgrowth'
            )
            THEN true
            ELSE false
        END AS value
),
persona_field_id AS (
    SELECT COALESCE(
        (SELECT (setting_value::jsonb->>'userPersonaUDFId')::INT FROM application_settings WHERE setting_id = (SELECT value FROM skill_scoring_configuration)),
        0
    ) AS value
),
mapping_ids AS (
    SELECT string_agg(mapping_id::text, ',') AS value
    FROM (
        SELECT mapping_id
        FROM udfs_mapping_field_value_associations umfva
        JOIN organisation_meta_data_definitions omdd
            ON umfva.field_id = omdd.field_id AND omdd.field_type = 'List'
        JOIN user_meta_data umd
            ON umd.field_id = umfva.field_id
            AND umd.field_value::INT IS NOT NULL
            AND umd.field_value::int = umfva.list_item_id
            AND umd.user_id = @userId
        GROUP BY mapping_id
        HAVING count(DISTINCT umfva.field_id) = (
            SELECT count(DISTINCT umfva1.field_id)
            FROM udfs_mapping_field_value_associations umfva1
            WHERE umfva1.mapping_id = umfva.mapping_id
        )
        AND string_agg(concat(umfva.field_id::text, ':', umfva.list_item_id::text), '#') = (
            SELECT string_agg(concat(umd.field_id::text, ':', umd.field_value::text), '#')
            FROM user_meta_data umd
            WHERE umd.user_id = @userId
        )
        AND EXISTS (
            SELECT 1
            FROM udfs_mapping_field_value_associations umfva2
            WHERE umfva2.field_id = (SELECT value FROM persona_field_id)
            AND umfva2.mapping_id = umfva.mapping_id
        )
    ) AS subquery
),
tbl_mapping_with_skill_ids AS (
    SELECT
        ROW_NUMBER() OVER (PARTITION BY sa.skill_id ORDER BY sa.updated_on DESC) AS row_num,
        sa.mapping_id,
        sa.skill_id
    FROM udfs_mapping_skill_associations sa
    WHERE sa.mapping_id IN (SELECT unnest(string_to_array((SELECT value FROM mapping_ids), ','))::INT)
)

-- Select skill data
SELECT
    su.skill_id AS skillId,
    s.disprz_skill_id AS disprzSkillId,
    CASE
        WHEN (SELECT value FROM is_lxp_growth) = false THEN ROUND(
            COALESCE(public.get_current_skill_proficiency(sa.target_competency_level, su.current_skill_score::integer), 0),
            0
        )
        ELSE su.current_competency_level
    END AS currentProficiencyLevel,
    LEAST(sm.deg_360_assessments_score, 100) AS skillFeedbackScore,
    CASE
        WHEN (SELECT value FROM is_lxp_growth) = true THEN 5
        ELSE COALESCE(sa.target_competency_level, 0)
    END AS targetProficiencyLevel
FROM skill_users_mapping su
JOIN skills s ON s.skill_id = su.skill_id
LEFT JOIN user_skill_scoring_components sm ON su.skill_id = sm.skill_id
    AND sm.user_id = @userId
    AND (SELECT value FROM is_lxp_growth) = false
LEFT JOIN tbl_mapping_with_skill_ids ms ON ms.skill_id = sm.skill_id
    AND ms.row_num = 1
    AND (SELECT value FROM is_lxp_growth) = false
LEFT JOIN udfs_mapping_skill_associations sa ON sa.skill_id = s.skill_id
    AND ms.mapping_id = sa.mapping_id
    AND (SELECT value FROM is_lxp_growth) = false
WHERE su.user_id = @userId
  AND s.disprz_skill_id > 0
  AND su.user_context_id = (SELECT value FROM user_context_types_learner)
  AND (
    ((SELECT value FROM is_lxp_growth) = true AND su.current_competency_level > 0)
    OR ((SELECT value FROM is_lxp_growth) = false AND su.is_user_self_enrolled = false AND su.current_skill_score IS NOT NULL)
);