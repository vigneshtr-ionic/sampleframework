WITH cte_constants AS (
    SELECT
        44 AS moduleConfig,
        33 AS clientEntitlements,
        2 AS learner,
        1 AS published,
        2 AS rePublished,
        1 AS selfpaced,
        3 AS mooc
),
cte_is_artefact_enabled AS (
    SELECT 
        CASE WHEN jsonb_extract_path_text(setting_value::jsonb, 'artifactModuleConfig', 'enabled') = 'true' THEN TRUE ELSE FALSE END AS value 
    FROM application_settings 
    WHERE setting_id = (SELECT moduleConfig FROM cte_constants)
),
cte_is_content_retirement_enabled AS (
    SELECT COALESCE(
        (SELECT TRUE 
         FROM application_settings
         WHERE setting_id = (SELECT clientEntitlements FROM cte_constants) 
           AND jsonb_extract_path_text(setting_value::jsonb, 'webEntitlements', 'enableContentRetirementView') = 'true'), 
        FALSE
    ) AS value
),
cte_tmp_manager_details AS (
    SELECT 
        um.manager_id,
        CASE WHEN EXISTS (SELECT * FROM jsonb_array_elements_text(u.user_contexts::jsonb) WHERE value::int = (SELECT learner FROM cte_constants)) THEN TRUE ELSE FALSE END AS has_learner_context
    FROM user_managers um
    JOIN users u ON um.user_id = u.user_id
    WHERE um.user_id = @userId
      AND um.manager_type_id = 1
),
cte_tmp_module_ids AS (
    SELECT DISTINCT 
        ma.module_id
    FROM module_audiences ma
    JOIN modules m ON ma.module_id = m.module_id
    JOIN content_providers_modules_view cpmv ON m.module_id = cpmv.module_id
    JOIN cte_tmp_manager_details md ON ma.user_id = md.manager_id AND md.has_learner_context = TRUE
    WHERE ma.enrollment_type = 2 
      AND m.allow_self_enrollment = TRUE
      AND (@moocPartnerIds IS NULL OR cpmv.provider_id IN (SELECT value::INT FROM jsonb_array_elements_text(@moocPartnerIds::jsonb)))
      AND (
            (SELECT value FROM cte_is_content_retirement_enabled) <> TRUE 
         OR COALESCE(m.is_retired, FALSE) <> TRUE 
         OR EXTRACT(EPOCH FROM (m.removed_on - now())) > 0
      )
),
cte_tmp_learning_item AS (
    SELECT 
        CAST(ma.module_id AS TEXT) AS id,
        1 AS learning_item_type,
        COUNT(ma.user_id) AS enrolled_count
    FROM module_audiences ma
    JOIN modules m ON ma.module_id = m.module_id
    JOIN cte_tmp_module_ids tm ON ma.module_id = tm.module_id
    WHERE ma.enrollment_type = 2 
      AND (
          (m.module_type = (SELECT selfpaced FROM cte_constants) AND jsonb_extract_path_text(m.module_metadata::jsonb, 'versionSetting', 'isVersionEnabled') = 'true') 
          OR NOT EXISTS (
              SELECT 1 
              FROM module_audiences mau 
              WHERE mau.user_id = @userId
                AND mau.module_id = ma.module_id
          )
      )
      AND m.module_type IN ((SELECT selfpaced FROM cte_constants), (SELECT mooc FROM cte_constants))
      AND m.module_state IN ((SELECT published FROM cte_constants), (SELECT rePublished FROM cte_constants))
    GROUP BY ma.module_id
),
cte_tmp_artefact_ids AS (
    SELECT DISTINCT 
        aa.artifact_id AS id
    FROM artifact_audiences aa
    JOIN artifacts a ON aa.artifact_id = a.artifact_id
    JOIN cte_tmp_manager_details md ON aa.user_id = md.manager_id AND md.has_learner_context = TRUE
    WHERE NOT EXISTS (
        SELECT 1 
        FROM artifact_audiences aau 
        WHERE aau.user_id = @userId
          AND aau.artifact_id = aa.artifact_id
    )
    AND (@artifactTypes IS NULL OR a.artifact_provider_type IN (SELECT value FROM jsonb_array_elements_text(@artifactTypes::jsonb)))
)

SELECT 
    id,
    learning_item_type,
    ROW_NUMBER() OVER (ORDER BY enrolled_count DESC) AS rank
FROM (
    SELECT id, learning_item_type, enrolled_count
    FROM cte_tmp_learning_item
    UNION ALL
    SELECT id, 2 AS learning_item_type, COUNT(aa.user_id) AS enrolled_count
    FROM artifact_audiences aa
    JOIN cte_tmp_artefact_ids tai ON aa.artifact_id = tai.id
    GROUP BY aa.artifact_id, id
) AS combined_items
ORDER BY enrolled_count DESC
LIMIT 30;