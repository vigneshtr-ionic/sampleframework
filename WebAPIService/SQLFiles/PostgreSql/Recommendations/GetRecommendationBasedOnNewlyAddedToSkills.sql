WITH cte_constants AS (
    SELECT
        2 AS MODULE_STATE__PUBLISHED,
        4 AS MODULE_STATE__REPUBLISHED,
        1 AS MODULE_TYPE__SELFPACED,
        3 AS MODULE_TYPE__MOOC,
        2 AS learner,
        33 AS clientEntitlements
),
cte_is_content_retirement_enabled AS (
    SELECT COALESCE(
        (SELECT TRUE 
         FROM application_settings
         WHERE setting_id = (SELECT clientEntitlements FROM cte_constants) AND (setting_value::jsonb->>'webEntitlements.enableContentRetirementView')::BOOLEAN), 
        FALSE
    ) AS value
),
cte_skill_ids AS (
    SELECT 
        su.skill_id,
        s.disprz_skill_id 
    FROM skill_users_mapping su
    JOIN skills s ON su.skill_id = s.skill_id
    LEFT JOIN mooc_partners mp ON s.skill_id = COALESCE(NULLIF((mp.meta_data->>'fallbackSkillId')::INT, 0), NULL)
    WHERE su.user_id = @userId 
      AND su.user_context_id = (SELECT learner FROM cte_constants)
      AND (
        NOT EXISTS (
            SELECT 1
            FROM mooc_partners
            WHERE mp.meta_data->>'fallbackSkillId' IS NOT NULL
        ) OR mp.meta_data->>'fallbackSkillId' IS NULL
    )
),
cte_tmp_learning_item AS (
    SELECT 
        CAST(ma.module_id AS TEXT) AS id,
        1 AS learning_item_type,
        COUNT(ma.user_id) AS enrolled_count
    FROM module_audiences ma
    JOIN modules m ON ma.module_id = m.module_id
    JOIN content_providers_modules_view cpmv ON m.module_id = cpmv.module_id
    JOIN cte_skill_ids ts ON m.skill_id = ts.skill_id
    WHERE ma.enrollment_type = 2
      AND (
        (m.module_type = (SELECT MODULE_TYPE__SELFPACED FROM cte_constants) AND m.module_metadata->>'versionSetting.isVersionEnabled' = 'true') 
        OR NOT EXISTS (
            SELECT 1 
            FROM module_audiences mau 
            WHERE mau.user_id = @userId AND mau.module_id = ma.module_id
        )
      )
      AND m.module_type IN ((SELECT MODULE_TYPE__SELFPACED FROM cte_constants), (SELECT MODULE_TYPE__MOOC FROM cte_constants))
      AND m.module_state IN ((SELECT MODULE_STATE__PUBLISHED FROM cte_constants), (SELECT MODULE_STATE__REPUBLISHED FROM cte_constants))
      AND (@moocPartnerIds IS NULL OR cpmv.provider_id = ANY (SELECT value::INT FROM jsonb_array_elements_text(@moocPartnerIds::jsonb)))
      AND ((SELECT value FROM cte_is_content_retirement_enabled) <> TRUE OR COALESCE(m.is_retired, FALSE) <> TRUE OR EXTRACT(EPOCH FROM (m.removed_on - now())) > 0)
    GROUP BY ma.module_id
    ORDER BY enrolled_count DESC
    LIMIT 30
)

SELECT 
    id,
    learning_item_type,
    ROW_NUMBER() OVER (ORDER BY enrolled_count DESC) AS rank
FROM cte_tmp_learning_item
ORDER BY enrolled_count DESC
LIMIT 30;