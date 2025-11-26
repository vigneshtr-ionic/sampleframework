WITH constants AS (
    SELECT 
        1 AS MODULE_ENROLLMENT_TYPE__PUSH,
        2 AS MODULE_ENROLLMENT_TYPE__SELF,
        3 AS MODULE_ENROLLMENT_TYPE__MANAGER,
        44 AS moduleConfig,
        2 AS learner,
        1 AS MODULE_STATE__DRAFT,
        2 AS MODULE_STATE__PUBLISHED,
        3 AS MODULE_STATE__REOPENED,
        4 AS MODULE_STATE__REPUBLISHED,
        1 AS MODULE_TYPE__SELFPACED,
        2 AS MODULE_TYPE__LIVE,
        3 AS MODULE_TYPE__MOOC,
        4 AS MODULE_TYPE__CLASSROOM,
        5 AS MODULE_TYPE__ARTIFACT
),
is_artefact_enabled AS (
    SELECT 
        CASE 
            WHEN (setting_value::jsonb ->> 'artifactModuleConfig.enabled') = 'true' 
            THEN true 
            ELSE false 
        END AS is_artefact_enabled
    FROM Application_Settings 
    WHERE Setting_Id = (SELECT moduleConfig FROM constants)
),
tmpSkillIds AS (
    SELECT Skill_Users_Mapping.Skill_Id AS skillId
    FROM Skill_Users_Mapping 
    INNER JOIN Skills 
        ON Skill_Users_Mapping.Skill_ID = Skills.Skill_ID 
    WHERE 
        User_Id = @userId 
        AND User_Context_Id = (SELECT learner FROM constants)
        AND Skill_Users_Mapping.Is_User_Self_Enrolled = 0
),
is_content_for_rolebased_skill_exist AS (
    SELECT EXISTS (
        SELECT 1
        FROM Module_Audiences ma
        INNER JOIN MODULES m 
            ON ma.module_id = m.Module_ID
        INNER JOIN Content_Providers_Modules_View cpmv 
            ON m.Module_ID = cpmv.Module_ID
        INNER JOIN tmpSkillIds 
            ON m.Skill_ID = tmpSkillIds.skillId
        WHERE 
            ma.enrollment_type = (SELECT MODULE_ENROLLMENT_TYPE__SELF FROM constants) 
            AND NOT EXISTS (
                SELECT 1 
                FROM Module_Audiences mau 
                WHERE mau.User_Id = @userId 
                  AND mau.Module_ID = ma.Module_ID
            ) 
            AND m.Allow_Self_Enrollment = true
            AND m.Module_type IN ((SELECT MODULE_TYPE__SELFPACED FROM constants), (SELECT MODULE_TYPE__MOOC FROM constants))
            AND m.Module_State IN ((SELECT MODULE_STATE__PUBLISHED FROM constants), (SELECT MODULE_STATE__REPUBLISHED FROM constants))
            AND (@moocPartnerIds IS NULL OR cpmv.Provider_Id IN (SELECT value::int FROM jsonb_array_elements_text(@moocPartnerIds::jsonb)))
    ) AS content_exists
),
is_artifact_content_exist AS (
    SELECT EXISTS (
        SELECT 1
        FROM Artifact_Audiences aa
        INNER JOIN Artifacts a 
            ON aa.Artifact_Id = a.Artifact_Id
        INNER JOIN tmpSkillIds 
            ON aa.Client_Skill_Id = tmpSkillIds.skillId
        WHERE 
            NOT EXISTS (
                SELECT 1 
                FROM Artifact_Audiences aau 
                WHERE aau.User_Id = @userId 
                  AND aau.Artifact_Id = aa.Artifact_Id
            )
            AND (@artifactTypes IS NULL OR a.Artifact_Provider_Type IN (SELECT value FROM jsonb_array_elements_text(@artifactTypes::jsonb)))
    ) AS artifact_exists
)
SELECT 
    CASE
        WHEN (SELECT is_artefact_enabled FROM is_artefact_enabled) 
             AND NOT (SELECT content_exists FROM is_content_for_rolebased_skill_exist)
        THEN (SELECT artifact_exists FROM is_artifact_content_exist)
        ELSE (SELECT content_exists FROM is_content_for_rolebased_skill_exist)
    END AS isContentForRolebasedSkillExist;