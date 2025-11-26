WITH vars AS (
    SELECT
		1 AS selfpacedModuleType,
        2 AS liveModuleType,
        2 AS moduleStatePublished,
        4 AS moduleStateReopened,
        2 AS learnerContextType,
        (
            SELECT
                CAST(
                    jsonb_extract_path_text(setting_value::jsonb, 'webEntitlements', 'enableContentRetirementView') AS boolean
                )
            FROM
                application_settings
            WHERE
                setting_id = 33
        ) AS isContentRetirementEnabled,
        (
            SELECT
                CAST(
                    COALESCE(
                        jsonb_extract_path_text(setting_value::jsonb, 'selfpacedModuleConfig', 'versionConfig', 'isVersionEnabled'),
                        '0'
                    ) AS boolean
                )
            FROM
                application_settings
            WHERE
                setting_id = 44
        ) AS isVersionEnabled
),
reco_modules AS (
    SELECT value::int AS moduleId
    FROM jsonb_array_elements_text(@recoModuleIds::jsonb)
),
modules_registered AS (
    SELECT value::int AS moduleId
    FROM jsonb_array_elements_text(@moduleIdsIamRegistered::jsonb)
),
skill_ids AS (
    SELECT value::int AS skillId
    FROM jsonb_array_elements_text(@mySkillIds::jsonb)
),
filtered_modules AS (
    SELECT DISTINCT
        CASE
            WHEN m.module_type = vars.selfpacedModuleType
                AND m.module_metadata IS JSON
                AND CAST(jsonb_extract_path_text(m.module_metadata, 'versionSetting', 'isVersionEnabled') AS boolean) = true
            THEN m.latest_version_id
            ELSE m.module_id
        END AS module_id
    FROM
        modules m
        CROSS JOIN vars
    WHERE
        (@hasRecos = false OR EXISTS (SELECT 1 FROM reco_modules WHERE reco_modules.moduleId = m.module_id))
        AND (
            @skillId = 0
            OR (
                @skillId = -1
                AND EXISTS (SELECT 1 FROM skill_ids WHERE skill_ids.skillId = m.skill_id)
            )
            OR m.skill_id = @skillId
        )
),
final_modules AS (
    SELECT
        m.module_id AS moduleId,
        m.module_description AS moduleDescription,
        m.module_name AS moduleName,
        m.module_metadata AS metaInformation,
        true AS isEnrolledInSkill,
        m.module_type AS moduleType,
        m.module_image_url AS moduleImageUrl,
        m.skill_id AS skillId,
        s.skill_name AS skillName,
        m.module_publish_date AS publishDate,
        mdv.discoverability_settings AS discoverabilityData,
        m.module_lessonid AS lessonId,
        m.module_state AS state,
        (m.module_metadata->> 'sessionPresenterId')::int AS userId,
        m.module_cost AS moduleCost
    FROM
        filtered_modules fm
    JOIN modules m ON fm.module_id = m.module_id
    JOIN skills s ON s.skill_id = m.skill_id
    JOIN modules_discoverability_view mdv ON mdv.module_id = m.module_id
    JOIN vars ON true
    WHERE
        m.allow_self_enrollment = true
        AND m.module_author <> @userId
        AND NOT EXISTS (
            SELECT 1
            FROM modules_registered
            WHERE modules_registered.moduleId = m.module_id
        )
        AND (
            m.module_type = vars.liveModuleType
            OR m.module_state IN (vars.moduleStatePublished, vars.moduleStateReopened)
        )
        AND (
            vars.isContentRetirementEnabled = false
            OR COALESCE(m.is_retired, false) = false
            OR (m.removed_on IS NULL OR m.removed_on > CURRENT_DATE)
        )
)
SELECT * FROM final_modules;