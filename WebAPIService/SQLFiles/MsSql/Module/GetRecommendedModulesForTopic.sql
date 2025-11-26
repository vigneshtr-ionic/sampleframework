DECLARE @liveModuleType INT = 2,
@moduleStatePublished INT = 2,
@moduleStateReopened INT = 4,
@learnerContextType INT = 2;

DECLARE @isContentRetirementEnabled BIT = (
    SELECT
        CAST(
            JSON_VALUE(
                Setting_Value,
                '$.webEntitlements.enableContentRetirementView'
            ) AS bit
        )
    FROM
        Application_Settings
    WHERE
        Setting_Id = 33
);

DECLARE @isLxpEssentialsClient BIT = 
(
    SELECT CASE WHEN EXISTS (
        SELECT 1
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42 AND value = 'lxp'
    ) THEN 1 ELSE 0 END
);

DECLARE @isVersionEnabled BIT = (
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
        Setting_Id = 44
);

CREATE TABLE #tblModules (
ModuleId INT
) CREATE TABLE #tblModulesRegistered (
moduleId INT
);

CREATE TABLE #tblRecoModules (
moduleId INT
);

CREATE TABLE #tblSkillIds (
skillId INT
);

CREATE TABLE #tblModulesWithAllSkills(
	moduleId INT,
	allSkills NVARCHAR(MAX),
    skillUserDetails NVARCHAR(MAX)
)
INSERT INTO
    #tblRecoModules
SELECT
    VALUE
FROM
    OPENJSON(@recoModuleIds)
WHERE
    ISJSON(@recoModuleIds) = 1;

INSERT INTO
    #tblModulesRegistered
SELECT
    VALUE
FROM
    OPENJSON(@moduleIdsIamRegistered)
WHERE
    ISJSON(@moduleIdsIamRegistered) = 1;

INSERT INTO
    #tblSkillIds
SELECT
    VALUE
FROM
    OPENJSON(@mySkillIds)
WHERE
    ISJSON(@mySkillIds) = 1;

IF (
    @isVersionEnabled = 1
    AND @getOnlyMaxVersion = 1
) BEGIN
INSERT INTO
    #tblModules
SELECT
    DISTINCT (
        CASE
            WHEN (
                m.Module_Type = 1
                AND ISJSON(m.Module_Metadata) > 0
                AND CAST(
                    JSON_VALUE(
                        m.Module_Metadata,
                        '$.versionSetting.isVersionEnabled'
                    ) AS BIT
                ) = 1
            ) THEN m.Latest_Version_Id
            ELSE m.Module_ID
        END
    )
FROM
    Modules m
WHERE
    (
        @hasRecos = 0
        OR 1 = (
            CASE
                WHEN EXISTS (
                    SELECT
                        1
                    FROM
                        #tblRecoModules WHERE #tblRecoModules.moduleId = m.Module_ID) THEN 1 ELSE 0 END))	
                        AND (
                            @skillId = 0
                            OR (
                                @skillId = -1
                                AND 1 = (
                                    CASE
                                        WHEN EXISTS (
                                            SELECT
                                                1
                                            FROM
                                                #tblSkillIds WHERE #tblSkillIds.skillId = m.Skill_ID) THEN 1 ELSE 0 END)) OR m.Skill_ID = @skillId)
                                        END
                                        ELSE BEGIN
                                        INSERT INTO
                                            #tblModules
                                        SELECT
                                            Module_Id
                                        FROM
                                            Modules m
                                        WHERE
                                            (
                                                @hasRecos = 0
                                                OR 1 = (
                                                    CASE
                                                        WHEN EXISTS (
                                                            SELECT
                                                                1
                                                            FROM
                                                                #tblRecoModules WHERE #tblRecoModules.moduleId = m.Module_ID) THEN 1 ELSE 0 END))	
                                                                AND (
                                                                    @skillId = 0
                                                                    OR (
                                                                        @skillId = -1
                                                                        AND 1 = (
                                                                            CASE
                                                                                WHEN EXISTS (
                                                                                    SELECT
                                                                                        1
                                                                                    FROM
                                                                                        #tblSkillIds WHERE #tblSkillIds.skillId = m.Skill_ID) THEN 1 ELSE 0 END)) OR m.Skill_ID = @skillId)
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
                                                                                    cpm.Provider_Id AS moocPartnerId,
                                                                                    m.Module_ID AS moduleId,
                                                                                    m.Module_Name AS [name],
                                                                                    m.Module_Description AS [description],
                                                                                    m.Module_State AS [state],
                                                                                    0 AS isEnrolledAlready,
                                                                                    s.Skill_Name AS skillName,
                                                                                    (
                                                                                        SELECT
                                                                                            Program_Name
                                                                                        FROM
                                                                                            Programs
                                                                                        WHERE
                                                                                            Program_Id = s.Program_Id
                                                                                    ) AS programName,
                                                                                    COALESCE(
                                                                                        NULLIF(ISNULL(m.Module_Image_URL, ''), ''),
                                                                                        s.Skill_Image_URL
                                                                                    ) AS moduleImageUrl,
                                                                                    CAST(
                                                                                        (
                                                                                            SELECT
                                                                                                COUNT(1)
                                                                                            FROM
                                                                                                Module_Prerequisites
                                                                                            WHERE
                                                                                                Module_Id = m.Module_Id
                                                                                        ) AS INT
                                                                                    ) AS preRequisiteCount,
                                                                                    CAST(
                                                                                        (
                                                                                            SELECT
                                                                                                COUNT(1)
                                                                                            FROM
                                                                                                Module_Audiences
                                                                                            WHERE
                                                                                                Module_Id = m.Module_Id
                                                                                                AND Is_Complete = 1
                                                                                        ) AS INT
                                                                                    ) AS completedLearnersCount,
                                                                                    CAST(
                                                                                        (
                                                                                            SELECT
                                                                                                COUNT(1)
                                                                                            FROM
                                                                                                Module_Audiences
                                                                                            WHERE
                                                                                                Module_Id = m.Module_Id
                                                                                        ) AS INT
                                                                                    ) AS allLearnersCount,
                                                                                    CAST(
                                                                                        (
                                                                                            SELECT
                                                                                                COUNT(1)
                                                                                            FROM
                                                                                                Skill_Users_Mapping
                                                                                            WHERE
                                                                                                Skill_Id = s.Skill_ID
                                                                                                AND User_Id = @userId
                                                                                                AND User_Context_Id = @learnerContextType
                                                                                        ) AS BIT
                                                                                    ) AS isEnrolledInSkill,
                                                                                    CAST(
                                                                                        ISNULL(
                                                                                            (
                                                                                                SELECT
                                                                                                    Current_Competency_Level
                                                                                                FROM
                                                                                                    Skill_Users_Mapping
                                                                                                WHERE
                                                                                                    Skill_Id = s.Skill_ID
                                                                                                    AND User_Id = @userId
                                                                                                    AND User_Context_Id = @learnerContextType
                                                                                            ),
                                                                                            0
                                                                                        ) AS INT
                                                                                    ) AS targetCompetencyLevel,
                                                                                    m.Module_LessonId AS lessonId,
                                                                                    m.Average_Rating AS rating,
                                                                                    m.Module_Metadata AS metaInformation,
                                                                                    m.Module_Type AS moduleType,
                                                                                    m.Skill_ID AS skillId,
                                                                                    m.Allow_Self_Enrollment AS allowSelfEnrollment,
                                                                                    m.Module_Publish_Date AS publishDate,
                                                                                    m.Module_Due_Date AS moduleDueDate,
                                                                                    mdv.Discoverability_Settings AS discoverabilityData,
                                                                                    m.Parent_Module_Id AS parentModuleId,
                                                                                    m.Version_Name AS versionName,
                                                                                    m.Version_Number AS versionNumber,
                                                                                    p.Program_Type as programType,
																				    tma.allSkills as allSkills,
                                                                                    tma.skillUserDetails AS skillUserDetails
                                                                                FROM
                                                                                    #tblModules
                                                                                    JOIN Modules m ON m.Module_ID = #tblModules.ModuleId 
                                                                                    JOIN Content_Providers_Modules_View cpm ON m.Module_ID = cpm.Module_ID
                                                                                    JOIN Skills s ON m.Skill_ID = s.Skill_ID
                                                                                    JOIN Programs p ON s.Program_Id = p.Program_Id 
                                                                                    JOIN Modules_Discoverability_View mdv ON mdv.Module_Id = m.Module_Id
                                                                                    LEFT JOIN #tblModulesWithAllSkills tma on tma.moduleId = m.Module_ID
                                                                                WHERE
                                                                                    m.Allow_Self_Enrollment = 1
                                                                                    AND m.Module_Author <> @userId
                                                                                    AND (
                                                                                        1 = (
                                                                                            CASE
                                                                                                WHEN EXISTS (
                                                                                                    SELECT
                                                                                                        1
                                                                                                    FROM
                                                                                                        #tblModulesRegistered WHERE #tblModulesRegistered.moduleId = m.Module_ID) THEN 0 ELSE 1 END))
                                                                                                        AND (
                                                                                                            m.Module_Type = @liveModuleType
                                                                                                            OR m.Module_State = @moduleStatePublished
                                                                                                            OR m.Module_State = @moduleStateReopened
                                                                                                        )
                                                                                                        AND (
                                                                                                            @isContentRetirementEnabled = 0
                                                                                                            OR ISNULL(m.Is_Retired, 0) = 0
                                                                                                            OR (m.Removed_On IS NULL)
                                                                                                            OR (DATEDIFF(DAY, GETUTCDATE(), m.Removed_On) > 0)
                                                                                                        )