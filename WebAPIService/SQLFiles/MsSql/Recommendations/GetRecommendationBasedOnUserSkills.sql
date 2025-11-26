DECLARE @SKILL_ENROLLMENT_TYPE__ROLEBASED INT = 1;            
DECLARE @SKILL_ENROLLMENT_TYPE__SELF INT = 2;
DECLARE @MODULE_ENROLLMENT_TYPE__PUSH INT = 1;            
DECLARE @MODULE_ENROLLMENT_TYPE__SELF INT = 2;            
DECLARE @MODULE_ENROLLMENT_TYPE__MANAGER INT = 3;  

DECLARE @MODULE_STATE__DRAFT INT = 1;            
DECLARE @MODULE_STATE__PUBLISHED INT = 2;            
DECLARE @MODULE_STATE__REOPENED INT = 3;            
DECLARE @MODULE_STATE__REPUBLISHED INT = 4;  

DECLARE @MODULE_TYPE__SELFPACED INT = 1;            
DECLARE @MODULE_TYPE__LIVE INT = 2;            
DECLARE @MODULE_TYPE__MOOC INT = 3;  
DECLARE @MODULE_TYPE__CLASSROOM INT = 4;  
DECLARE @MODULE_TYPE__ARTIFACT INT = 5;
DECLARE @learner INT = 2;
DECLARE @isLxpEssentialsClient BIT = 
(
    SELECT CASE WHEN EXISTS (
        SELECT 1
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42 AND value = 'lxp'
    ) THEN 1 ELSE 0 END
);
-- Drop temporary tables if they exist
DROP TABLE IF EXISTS #tmpLearningItem;
DROP TABLE IF EXISTS #tmpSkillIds;
DROP TABLE IF EXISTS #tblUserModules;
DROP TABLE IF EXISTS #tblModuleEnrollmentCount;

-- Declare variables
DECLARE @isArtefactEnabled BIT = (
    SELECT CASE 
        WHEN JSON_VALUE(setting_value, '$.artifactModuleConfig.enabled') = 'true' THEN 1 
        ELSE 0 
    END 
    FROM Application_Settings 
    WHERE Setting_Id = 44
);

DECLARE @IsLxpClient BIT = dbo.IsLxpClient();

DECLARE @isContentRetirementEnabled BIT = ISNULL((
    SELECT 1 
    FROM Application_Settings
    WHERE setting_id = 33 AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0);

-- Create and populate #tmpSkillIds
CREATE TABLE #tmpSkillIds (
    skillId INT,
    disprzSkillId INT
);

INSERT INTO #tmpSkillIds
SELECT 
    Skill_Users_Mapping.Skill_Id,
    Skills.Disprz_Skill_Id 
FROM Skill_Users_Mapping 
INNER JOIN Skills ON Skill_Users_Mapping.Skill_ID = Skills.Skill_ID 
JOIN Programs ON Programs.Program_Id = Skills.Program_Id
LEFT JOIN MOOC_Partners mp ON Skills.Skill_ID = ISNULL(JSON_VALUE(NULLIF(ISNULL(mp.Meta_Data, '{}'), ''), '$.fallbackSkillId'), 0)
WHERE User_Id = @userId 
  AND User_Context_Id = @learner
  AND (
    CASE
        WHEN (
            (@enrollmentType IS NULL) OR 
            (@enrollmentType = @SKILL_ENROLLMENT_TYPE__ROLEBASED AND Skill_Users_Mapping.Is_User_Self_Enrolled = 0) OR 
            (@enrollmentType = @SKILL_ENROLLMENT_TYPE__SELF AND Skill_Users_Mapping.Is_User_Self_Enrolled = 1)
        ) THEN 1 
        ELSE 0 
    END
) = 1
  AND (
    @isLxpClient = 0 OR 
    JSON_VALUE(NULLIF(ISNULL(mp.Meta_Data, '{}'), ''), '$.fallbackSkillId') IS NULL
)AND (
	Programs.Program_Type = 1
	OR (
		Programs.Program_Type = 2
		AND (
				@isLxpEssentialsClient = 0 
				OR ISNULL(Is_Skill_Driven_Enrolment, 1) <> 0
			)
	)
);

-- Create and populate #tmpLearningItem
CREATE TABLE #tmpLearningItem (
    id NVARCHAR(MAX),
    learningItemType INT,
    enrolledCount INT
);

CREATE TABLE #tblUserModules(
Module_Id int
)

CREATE NONCLUSTERED INDEX idx_UserModulesId
ON #tblUserModules (Module_Id)

INSERT INTO #tblUserModules
Select 
 Module_Id from Module_Audiences where user_Id = @userId 


CREATE TABLE #tblModuleEnrollmentCount(
Module_Id INT,
Module_Type INT,
Module_State INT,
Module_Metadata NVARCHAR(MAX),
Is_Retired BIT,
Removed_On DATETIME,
Enrollment_Count INT
)

CREATE NONCLUSTERED INDEX idx_ModuleEnrollmentCount 
ON #tblModuleEnrollmentCount (Module_Id, Module_Type, Module_State, Enrollment_Count)

INSERT INTO #tblModuleEnrollmentCount
Select m.Module_Id, m.Module_Type, m.Module_State,m.Module_Metadata,  m.Is_Retired, m.Removed_On, 
(Select COUNT(1) From Module_Audiences ma where ma.module_Id = m.Module_ID and ma.Enrollment_Type = @MODULE_ENROLLMENT_TYPE__SELF) as enrollmentCount
from #tmpSkillIds
INNER JOIN Modules m ON m.Skill_ID = #tmpSkillIds.skillId AND m.Allow_Self_Enrollment = 1
LEFT JOIN #tblUserModules tbm on tbm.Module_Id = m.Module_ID
where (
	(m.Module_Type = 1 
	AND CHARINDEX('{',m.Module_Metadata) > 0 
	AND (
            CASE 
                WHEN ISNULL(m.Module_Metadata, '') = '' THEN 0
                ELSE CAST(JSON_VALUE(m.Module_Metadata, '$.versionSetting.isVersionEnabled') AS BIT)
            END = 1
        ) )
	OR (tbm.Module_Id IS NULL)
)

INSERT INTO #tmpLearningItem
SELECT TOP 30 
    CAST(tbm.Module_ID AS NVARCHAR(100)),
    1,
	tbm.Enrollment_Count
FROM #tblModuleEnrollmentCount tbm
INNER JOIN Content_Providers_Modules_View cpmv ON tbm.Module_ID = cpmv.Module_ID
WHERE 
  tbm.Module_type IN (@MODULE_TYPE__SELFPACED, @MODULE_TYPE__MOOC)
  AND tbm.Module_State IN (@MODULE_STATE__PUBLISHED, @MODULE_STATE__REPUBLISHED)
  AND (@moocPartnerIds IS NULL OR cpmv.Provider_Id IN (SELECT value FROM OPENJSON(@moocPartnerIds)))
  AND (@isContentRetirementEnabled <> 1 OR ISNULL(tbm.Is_Retired, 0) <> 1 OR DATEDIFF(SECOND, GETUTCDATE(), tbm.Removed_On) > 0)
ORDER BY tbm.Enrollment_Count DESC


IF @isArtefactEnabled = 1
BEGIN
    INSERT INTO #tmpLearningItem
    SELECT TOP 30 
        aa.Artifact_Id,
        2,
        COUNT(aa.User_Id) AS enrolledCount
    FROM Artifact_Audiences aa
    INNER JOIN Artifacts a ON aa.Artifact_Id = a.Artifact_Id
    INNER JOIN #tmpSkillIds ON aa.Client_Skill_Id = #tmpSkillIds.skillId
    WHERE NOT EXISTS (
        SELECT 1 
        FROM Artifact_Audiences aau 
        WHERE aau.User_Id = @userId AND aau.Artifact_Id = aa.Artifact_Id
    )
      AND (@artifactTypes IS NULL OR a.Artifact_Provider_Type IN (SELECT value FROM OPENJSON(@artifactTypes)))
    GROUP BY aa.Artifact_Id 
    ORDER BY enrolledCount DESC;
END;

-- Select top 30 learning items
SELECT TOP 30 
    id,
    learningItemType,
    rank = ROW_NUMBER() OVER (ORDER BY enrolledCount DESC)
FROM #tmpLearningItem
ORDER BY enrolledCount DESC;