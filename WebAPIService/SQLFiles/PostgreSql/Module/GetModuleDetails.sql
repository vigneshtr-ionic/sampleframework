WITH constants AS (
    SELECT 
        44 AS moduleConfig,
        1 AS selfPaced,
        2 AS published,
        4 AS rePublished,
        1 AS skillMaster,
        (SELECT 
            COALESCE(
                CASE WHEN Setting_value::jsonb -> 'selfpacedModuleConfig' -> 'versionConfig' ->> 'isVersionEnabled' IS NOT NULL
                     THEN CAST(Setting_value::jsonb -> 'selfpacedModuleConfig' -> 'versionConfig' ->> 'isVersionEnabled' AS BOOLEAN)
                     ELSE FALSE
                END,
                FALSE
            ) AS isVersionEnabled
        FROM 
            Application_Settings 
        WHERE 
            Setting_Id = 44
        ) AS isVersionEnabled
),
cte_modules AS (
    SELECT DISTINCT
        CASE
            WHEN m.Module_Type = (SELECT selfPaced FROM constants)
                 AND m.Module_Metadata IS JSON
                 AND CAST(
                     (m.Module_Metadata -> 'versionSetting' ->> 'isVersionEnabled') AS BOOLEAN
                 ) = TRUE THEN 
                CASE
                    WHEN EXISTS (
                        SELECT 1
                        FROM Module_Audiences
                        WHERE Module_ID = m.Latest_Version_Id
                              AND User_Id = @userId
                    ) THEN 0
                    ELSE m.Latest_Version_Id
                END
            ELSE m.Module_ID
        END AS moduleId
    FROM 
        json_array_elements_text(@moduleIdsJson::json) AS modId
    JOIN 
        Modules m ON m.Module_ID = modId::INT
    WHERE
        (SELECT isVersionEnabled FROM constants) = TRUE
        AND @getOnlyMaxVersionOfModule = true
    UNION ALL
    SELECT 
        modId::INT AS moduleId
    FROM 
        json_array_elements_text(@moduleIdsJson::json) AS modId
    WHERE 
        (SELECT isVersionEnabled FROM constants) = FALSE
        OR @getOnlyMaxVersionOfModule = false
)
SELECT
    cp.Provider_Id AS moocPartnerId,
    m.Module_ID AS moduleId,
    m.Module_Name AS name,
    m.Module_Description AS description,
    false AS isEnrolledAlready,
    (
        SELECT COUNT(1)
        FROM Module_Audiences ma
        WHERE ma.Module_ID = m.Module_ID
              AND ma.Is_Complete = TRUE
    ) AS completedLearnersCount,
    0 AS targetCompetencyLevel,
    m.Module_Metadata AS metaInformation,
    m.Module_Est_Time AS estimatedTime,
    m.Module_State AS state,
    m.Module_Type AS moduleType,
    m.Skill_ID AS skillId,
    m.Allow_Self_Enrollment AS allowSelfEnrollment,
    s.Skill_Name AS skillName,
    m.Module_Publish_Date AS publishDate,
    m.Module_Due_Date AS moduleDueDate,
    m.Module_LessonId AS lessonId,
    m.Module_Image_URL AS moduleImageUrl,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM Skill_Users_Mapping su
            WHERE su.User_Id = @userId
                  AND su.User_Context_Id = (SELECT skillMaster FROM constants)
                  AND su.Skill_ID = m.Skill_ID
        )
        OR s.Skill_Created_By = @userId THEN TRUE
        ELSE FALSE
    END AS isAccessible,
    COALESCE(m.Is_Retired, FALSE) AS isRetired,
    m.Retired_On AS retiredOn,
    m.Removed_On AS removedOn,
    m.Parent_Module_Id AS parentModuleId,
    m.Version_Name AS versionName,
    m.Version_Number AS versionNumber,
    (
        SELECT COUNT(1)
        FROM Module_Audiences ma
        WHERE ma.Module_ID = m.Module_ID
    ) AS enrolledUsers
FROM 
    cte_modules cm
JOIN 
    Modules m ON cm.moduleId = m.Module_ID
    AND m.Allow_Self_Enrollment = TRUE
    AND (
        (
            m.Module_Type = (SELECT selfPaced FROM constants)
            AND m.Module_State IN ((SELECT published FROM constants), (SELECT rePublished FROM constants))
        )
        OR m.Module_Type <> (SELECT selfPaced FROM constants)
    )
JOIN 
    Content_Providers_Modules_View cp ON m.Module_ID = cp.Module_ID
JOIN 
    Skills s ON m.Skill_ID = s.Skill_ID;