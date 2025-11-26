WITH cte_constants AS (
    SELECT
        1 AS SKILL_ENROLLMENT_TYPE__ROLEBASED,
        2 AS SKILL_ENROLLMENT_TYPE__SELF,
        1 AS MODULE_ENROLLMENT_TYPE__PUSH,
        2 AS MODULE_ENROLLMENT_TYPE__SELF,
        3 AS MODULE_ENROLLMENT_TYPE__MANAGER,
        1 AS MODULE_STATE__DRAFT,
        2 AS MODULE_STATE__PUBLISHED,
        3 AS MODULE_STATE__REOPENED,
        4 AS MODULE_STATE__REPUBLISHED,
        1 AS MODULE_TYPE__SELFPACED,
        2 AS MODULE_TYPE__LIVE,
        3 AS MODULE_TYPE__MOOC,
        4 AS MODULE_TYPE__CLASSROOM,
        5 AS MODULE_TYPE__ARTIFACT,
        2 AS learner,
		44 AS moduleConfig,
		33 AS clientEntitlements
),
cte_is_artefact_enabled AS (
    SELECT 
        CASE 
            WHEN (setting_value::jsonb->>'artifactModuleConfig.enabled')::BOOLEAN THEN TRUE 
            ELSE FALSE 
        END AS value 
    FROM application_settings 
    WHERE setting_id = (SELECT moduleConfig FROM cte_constants)
),
cte_is_lxp_client AS (
    SELECT public.is_lxp_client() AS value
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
    LEFT JOIN mooc_partners mp ON s.skill_id = (NULLIF(COALESCE(mp.meta_data->>'fallbackSkillId', '0'), '0'))::INT
    WHERE su.user_id = @userId
      AND su.user_context_id = (SELECT learner FROM cte_constants)
      AND (
        CASE
            WHEN (
                @enrollmentType IS NULL OR 
                (@enrollmentType = (SELECT SKILL_ENROLLMENT_TYPE__ROLEBASED FROM cte_constants) AND su.is_user_self_enrolled = FALSE) OR 
                (@enrollmentType = (SELECT SKILL_ENROLLMENT_TYPE__SELF FROM cte_constants) AND su.is_user_self_enrolled = TRUE)
            ) THEN TRUE 
            ELSE FALSE 
        END
    ) = TRUE
      AND (
        (SELECT value FROM cte_is_lxp_client) = FALSE OR 
        mp.meta_data->>'fallbackSkillId' IS NULL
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
    WHERE ma.enrollment_type = (SELECT MODULE_ENROLLMENT_TYPE__SELF FROM cte_constants)
      AND (
        (m.module_type = (SELECT MODULE_TYPE__SELFPACED FROM cte_constants) AND m.module_metadata->>'versionSetting.isVersionEnabled' = 'true') OR 
        (NOT EXISTS (
            SELECT 1 
            FROM module_audiences mau 
            WHERE mau.user_id = @userId AND mau.module_id = ma.module_id
        ) AND m.allow_self_enrollment = TRUE)
      )
      AND m.module_type IN ((SELECT MODULE_TYPE__SELFPACED FROM cte_constants), (SELECT MODULE_TYPE__MOOC FROM cte_constants))
      AND m.module_state IN ((SELECT MODULE_STATE__PUBLISHED FROM cte_constants), (SELECT MODULE_STATE__REPUBLISHED FROM cte_constants))
      AND (
        EXISTS (
            SELECT 1 
            FROM jsonb_array_elements_text(@moocPartnerIds) AS x(value)
            WHERE x.value::INT = cpmv.provider_id
        ) OR @moocPartnerIds IS NULL
      )
      AND ((SELECT value FROM cte_is_content_retirement_enabled) <> TRUE OR COALESCE(m.is_retired, FALSE) <> TRUE OR EXTRACT(EPOCH FROM (m.removed_on - now())) > 0)
    GROUP BY ma.module_id
    ORDER BY enrolled_count DESC
    LIMIT 30
),
cte_artefact_enabled AS (
    SELECT 
        CAST(aa.artifact_id AS TEXT) AS id,
        2 AS learning_item_type,
        COUNT(aa.user_id) AS enrolled_count
    FROM artifact_audiences aa
    JOIN artifacts a ON aa.artifact_id = a.artifact_id
    JOIN cte_skill_ids ts ON aa.client_skill_id = ts.skill_id
    WHERE NOT EXISTS (
        SELECT 1 
        FROM artifact_audiences aau 
        WHERE aau.user_id = @userId AND aau.artifact_id = aa.artifact_id
    )
      AND (
        EXISTS (
            SELECT 1 
            FROM jsonb_array_elements_text(@artifactTypes) AS x(value)
            WHERE x.value = a.artifact_provider_type
        ) OR @artifactTypes IS NULL
      )
    GROUP BY aa.artifact_id
    ORDER BY enrolled_count DESC
    LIMIT 30
),
cte_combined AS (
    SELECT 
        id,
        learning_item_type,
        enrolled_count
    FROM cte_tmp_learning_item
    UNION ALL
    SELECT 
        id,
        learning_item_type,
        enrolled_count
    FROM cte_artefact_enabled
)

SELECT 
    id,
    learning_item_type,
    ROW_NUMBER() OVER (ORDER BY enrolled_count DESC) AS rank
FROM cte_combined
ORDER BY enrolled_count DESC
LIMIT 30;