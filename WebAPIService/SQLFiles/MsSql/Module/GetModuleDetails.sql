--Note: At Max possible recommendedModuleIds input count will be 30
DECLARE @moduleConfig INT = 44;
DECLARE @selfPaced INT = 1;
DECLARE @published INT = 2;
DECLARE @rePublished INT = 4;
DECLARE @skillMaster INT = 1;
DECLARE @isVersionEnabled BIT = 
(
    SELECT
        CAST(
            ISNULL(
                JSON_VALUE(
                    Setting_value,
                    '$.selfpacedModuleConfig.versionConfig.isVersionEnabled'
                ),
                0
            ) AS BIT
        )
    FROM
        Application_Settings
    WHERE
        Setting_Id = @moduleConfig
)

DECLARE @isLxpEssentialsClient BIT = 
(
    SELECT CASE WHEN EXISTS (
        SELECT 1
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42 AND value = 'lxp'
    ) THEN 1 ELSE 0 END
);

CREATE TABLE #tblModules 
(
    moduleId INT
)
CREATE TABLE #tblModulesWithAllSkills(
	moduleId INT,
	allSkills NVARCHAR(MAX),
    skillUserDetails NVARCHAR(MAX)
)

IF 
(
    @isVersionEnabled = 1
    AND @getOnlyMaxVersionOfModule = 1
) 
BEGIN
INSERT INTO
    #tblModules
SELECT
    DISTINCT (
        CASE
            WHEN (
                m.Module_Type = @selfPaced
                AND ISJSON(m.Module_Metadata) > 0
                AND CAST(
                    JSON_VALUE(
                        m.Module_Metadata,
                        '$.versionSetting.isVersionEnabled'
                    ) AS BIT
                ) = 1
            ) THEN CASE
                WHEN (
                    SELECT
                        TOP 1 1
                    FROM
                        Module_Audiences
                    WHERE
                        Module_ID = m.Latest_Version_Id
                        AND User_Id = @userId
                ) = 1 THEN 0
                ELSE m.Latest_Version_Id
            END
            ELSE m.Module_ID
        END
    )
FROM
    OPENJSON(@moduleIdsJson)
    JOIN Modules m ON m.Module_ID = value
END
ELSE 
BEGIN
INSERT INTO
    #tblModules
SELECT
    value
FROM
    OPENJSON(@moduleIdsJson)
END

IF(dbo.IsMultiSkillTaggingEnabledForLXP() = 1)
BEGIN
 INSERT INTO #tblModulesWithAllSkills
SELECT 
    m.Module_ID AS moduleId,
    (
        SELECT 
            s.Skill_ID AS skillId,
            s.Skill_Name AS skillName
        FROM Skills s
        WHERE EXISTS (
            SELECT 1 
            FROM OPENJSON(m.All_Skill_Ids) WITH (SkillId INT '$') AS ids
             WHERE ids.SkillId = s.Disprz_Skill_ID
            )
            FOR JSON PATH
        ) AS allSkills,
        (
            SELECT 
                s.Skill_ID AS SkillId,
                s.Skill_Name AS SkillName,
                CASE 
                    WHEN EXISTS (
                        SELECT 1 
                        FROM Skill_Users_Mapping su
                        WHERE su.Skill_ID = s.Skill_ID
                          AND su.User_Id = @userId
                          AND (
                              @isLxpEssentialsClient = 0
                              OR su.Is_Skill_Driven_Enrolment = 1
                              OR su.Is_Skill_Driven_Enrolment IS NULL
                          )
                    ) THEN CAST(1 AS BIT)
                    ELSE CAST(0 AS BIT)
                END AS IsMapped
            FROM Skills s
            WHERE EXISTS (
                SELECT 1 
                FROM OPENJSON(m.All_Skill_Ids) WITH (SkillId INT '$') ids
            WHERE ids.SkillId = s.Disprz_Skill_ID
        )
        FOR JSON PATH
    ) AS skillUserDetails
FROM #tblModules tm 
JOIN Modules m ON m.Module_ID = tm.moduleId
END

SELECT
    cp.Provider_Id AS moocPartnerId,
    m.Module_ID AS moduleId,
    m.Module_Name AS [name],
    m.Module_Description AS [description],
    0 AS isEnrolledAlready,
    (
        SELECT
            COUNT(1)
        FROM
            Module_Audiences ma
        WHERE
            ma.Module_ID = m.Module_ID
            AND ma.Is_Complete = 1
    ) AS completedLearnersCount,
    0 AS targetCompetencyLevel,
    m.Module_Metadata AS metaInformation,
    m.Module_Est_Time AS estimatedTime,
    m.Module_State AS [state],
    m.Module_Type AS moduleType,
    m.Skill_ID AS skillId,
    m.Allow_Self_Enrollment AS allowSelfEnrollment,
    s.Skill_Name AS skillName,
    mas.allSkills as allSkills,
    mas.skillUserDetails as skillUserDetails,
    m.Module_Publish_Date AS publishDate,
    m.Module_Due_Date AS moduleDueDate,
    m.Module_LessonId AS lessonId,
    m.Module_Image_URL AS moduleImageUrl,
    CASE
        WHEN EXISTS (
            SELECT
                1
            FROM
                Skill_Users_Mapping su
            WHERE
                su.User_Id = @userId
                AND su.User_Context_Id = @skillMaster
                AND su.Skill_ID = m.Skill_ID
        )
        OR s.Skill_Created_By = @userId THEN 1
        ELSE 0
    END AS isAccessible,
    ISNULL(m.Is_Retired, 0) AS isRetired,
    m.Retired_On AS retiredOn,
    m.Removed_On AS removedOn,
    m.Parent_Module_Id AS parentModuleId,
    m.Version_Name AS versionName,
    m.Version_Number AS versionNumber,
    (
        SELECT
            COUNT(1)
        FROM
            Module_Audiences ma
        WHERE
            ma.Module_ID = m.Module_ID
    ) AS enrolledUsers,
    p.Program_Type as programType
FROM
    #tblModules tm
    JOIN Modules m ON tm.moduleId = m.Module_ID
    AND m.Allow_Self_Enrollment = 1
    AND (
        (
            m.Module_Type = @selfPaced
            AND m.Module_State IN (@published, @rePublished)
        )
        OR m.Module_Type <> @selfPaced
    )
    JOIN Content_Providers_Modules_View cp ON m.Module_ID = cp.Module_ID
    JOIN Skills s ON m.Skill_ID = s.Skill_ID
    JOIN Programs p ON s.Program_Id = p.Program_Id
    LEFT JOIN #tblModulesWithAllSkills mas ON mas.ModuleId = m.Module_ID