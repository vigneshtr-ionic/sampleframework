WITH cte_constants AS (
    SELECT 
        2 AS MODULE_ENROLLMENT_TYPE__SELF,
        1 AS MODULE_TYPE__SELFPACED,
        3 AS MODULE_TYPE__MOOC,
        2 AS MODULE_STATE__PUBLISHED,
        4 AS MODULE_STATE__REPUBLISHED,
        44 AS MODULE_CONFIG,
        33 AS CLIENT_ENTITLEMENTS
),
cte_udf_value AS (
    SELECT field_value AS udf_value
    FROM user_meta_data 
    WHERE user_id = @userId AND field_id = @udfId
),
cte_is_artefact_enabled AS (
    SELECT (setting_value::jsonb ->> 'artifactModuleConfig.enabled')::BOOLEAN AS is_artefact_enabled
    FROM application_settings 
    WHERE setting_id = (SELECT MODULE_CONFIG FROM cte_constants)
),
cte_is_content_retirement_enabled AS (
    SELECT COALESCE(
        (SELECT TRUE
         FROM application_settings 
         WHERE setting_id = (SELECT CLIENT_ENTITLEMENTS FROM cte_constants)
           AND (setting_value::jsonb ->> 'webEntitlements.enableContentRetirementView')::BOOLEAN), 
        FALSE
    ) AS is_content_retirement_enabled
),
cte_user_ids AS (
    SELECT DISTINCT user_id 
    FROM user_meta_data 
    WHERE field_id = @udfId AND field_value = (SELECT udf_value FROM cte_udf_value)
),
cte_mooc_partner_ids AS (
    SELECT jsonb_array_elements_text(@moocPartnerIds)::INT AS partner_id
),
cte_artifact_types AS (
    SELECT jsonb_array_elements_text(@artifactTypes)::VARCHAR AS artifact_type
),
cte_tmp_learning_item AS (
    SELECT 
        CAST(ma.module_id AS TEXT) AS id,
        1 AS learning_item_type,
        COUNT(ma.user_id) AS enrolled_count
    FROM module_audiences ma
    JOIN modules m ON ma.module_id = m.module_id
    JOIN content_providers_modules_view cpmv ON m.module_id = cpmv.module_id
    JOIN cte_user_ids uids ON ma.user_id = uids.user_id
    WHERE ma.enrollment_type = (SELECT MODULE_ENROLLMENT_TYPE__SELF FROM cte_constants)
      AND (
          (m.module_type = (SELECT MODULE_TYPE__SELFPACED FROM cte_constants)
           AND m.module_metadata->>'versionSetting.isVersionEnabled' = 'true') 
          OR NOT EXISTS (
              SELECT 1 
              FROM module_audiences mau 
              WHERE mau.user_id = @userId AND mau.module_id = ma.module_id
          )
      )
      AND m.module_type IN ((SELECT MODULE_TYPE__SELFPACED FROM cte_constants), (SELECT MODULE_TYPE__MOOC FROM cte_constants))
      AND m.module_state IN ((SELECT MODULE_STATE__PUBLISHED FROM cte_constants), (SELECT MODULE_STATE__REPUBLISHED FROM cte_constants))
      AND ((SELECT COUNT(*) FROM cte_mooc_partner_ids) = 0 OR cpmv.provider_id IN (SELECT partner_id FROM cte_mooc_partner_ids))
      AND (
          (SELECT is_content_retirement_enabled FROM cte_is_content_retirement_enabled) = FALSE
          OR COALESCE(m.is_retired, FALSE) = FALSE 
          OR EXTRACT(EPOCH FROM (m.removed_on - now())) > 0
      )
    GROUP BY ma.module_id
    ORDER BY enrolled_count DESC
    LIMIT 100
),
cte_artefact_enabled AS (
    SELECT 
        CAST(aa.artifact_id AS TEXT) AS id,
        2 AS learning_item_type,
        COUNT(aa.user_id) AS enrolled_count
    FROM artifact_audiences aa
    JOIN artifacts a ON aa.artifact_id = a.artifact_id
    JOIN cte_user_ids uids ON aa.user_id = uids.user_id
    WHERE NOT EXISTS (
        SELECT 1 
        FROM artifact_audiences aau 
        WHERE aau.user_id = @userId AND aau.artifact_id = aa.artifact_id
    )
      AND ((SELECT COUNT(*) FROM cte_artifact_types) = 0 OR a.artifact_provider_type IN (SELECT artifact_type FROM cte_artifact_types))
    GROUP BY aa.artifact_id
    ORDER BY enrolled_count DESC
    LIMIT 100
),
cte_combined AS (
    SELECT id, learning_item_type, enrolled_count
    FROM cte_tmp_learning_item
    UNION ALL
    SELECT id, learning_item_type, enrolled_count
    FROM cte_artefact_enabled
)

SELECT 
    id,
    learning_item_type,
    ROW_NUMBER() OVER (ORDER BY enrolled_count DESC) AS rank
FROM cte_combined
ORDER BY enrolled_count DESC
LIMIT 30;