DECLARE @MODULE_ENROLLMENT_TYPE__PUSH INT = 1;            
DECLARE @MODULE_ENROLLMENT_TYPE__SELF INT = 2;            
DECLARE @MODULE_ENROLLMENT_TYPE__MANAGER INT = 3;  
DECLARE @moduleConfig INT = 44;
DECLARE @learner INT = 2;
DECLARE @MODULE_STATE__DRAFT INT = 1;            
DECLARE @MODULE_STATE__PUBLISHED INT = 2;            
DECLARE @MODULE_STATE__REOPENED INT = 3;            
DECLARE @MODULE_STATE__REPUBLISHED INT = 4;  

DECLARE @MODULE_TYPE__SELFPACED INT = 1;            
DECLARE @MODULE_TYPE__LIVE INT = 2;            
DECLARE @MODULE_TYPE__MOOC INT = 3;  
DECLARE @MODULE_TYPE__CLASSROOM INT = 4;  
DECLARE @MODULE_TYPE__ARTIFACT INT = 5;  
DECLARE @isContentForRolebasedSkillExist BIT = 0;
DECLARE @isArtefactEnabled BIT = (
    SELECT CASE 
              WHEN JSON_VALUE(setting_value, '$.artifactModuleConfig.enabled') = 'true' 
              THEN 1 
              ELSE 0 
           END 
    FROM Application_Settings 
    WHERE Setting_Id = @moduleConfig
);

-- Drop temporary table if it exists
DROP TABLE IF EXISTS #tmpSkillIds;

-- Create temporary table to hold skill IDs
CREATE TABLE #tmpSkillIds (
    skillId INT
);

-- Insert skill IDs into the temporary table
INSERT INTO #tmpSkillIds (skillId)
SELECT Skill_Users_Mapping.Skill_Id
FROM Skill_Users_Mapping 
INNER JOIN Skills 
    ON Skill_Users_Mapping.Skill_ID = Skills.Skill_ID 
WHERE 
    User_Id = @userId 
    AND User_Context_Id = @learner
    AND Skill_Users_Mapping.Is_User_Self_Enrolled = 0;

-- Check for role-based skill content existence
SET @isContentForRolebasedSkillExist = (
    SELECT TOP 1 ma.module_id
    FROM Module_Audiences ma
    INNER JOIN MODULES m 
        ON ma.module_id = m.Module_ID
    INNER JOIN Content_Providers_Modules_View cpmv 
        ON m.Module_ID = cpmv.Module_ID
    INNER JOIN #tmpSkillIds 
        ON m.Skill_ID = #tmpSkillIds.skillId
    WHERE 
        ma.enrollment_type = @MODULE_ENROLLMENT_TYPE__SELF 
        AND NOT EXISTS (
            SELECT 1 
            FROM Module_Audiences mau 
            WHERE mau.User_Id = @userId 
              AND mau.Module_ID = ma.Module_ID
        ) 
        AND m.Allow_Self_Enrollment = 1
        AND m.Module_type IN (@MODULE_TYPE__SELFPACED, @MODULE_TYPE__MOOC)
        AND m.Module_State IN (@MODULE_STATE__PUBLISHED, @MODULE_STATE__REPUBLISHED)
        AND (@moocPartnerIds IS NULL OR cpmv.Provider_Id IN (SELECT value FROM OPENJSON(@moocPartnerIds)))
);

-- Additional check for artifact enabled and role-based skill content existence
IF @isArtefactEnabled = 1 AND @isContentForRolebasedSkillExist = 0
BEGIN
    SET @isContentForRolebasedSkillExist = (
        SELECT TOP 1 a.Artifact_Id
        FROM Artifact_Audiences aa
        INNER JOIN Artifacts a 
            ON aa.Artifact_Id = a.Artifact_Id
        INNER JOIN #tmpSkillDetails 
            ON aa.Client_Skill_Id = #tmpSkillDetails.skillId
        WHERE 
            NOT EXISTS (
                SELECT 1 
                FROM Artifact_Audiences aau 
                WHERE aau.User_Id = @userId 
                  AND aau.Artifact_Id = aa.Artifact_Id
            )
            AND (@artifactTypes IS NULL OR a.Artifact_Provider_Type IN (SELECT value FROM OPENJSON(@artifactTypes)))
    );
END;

-- Select the result
SELECT @isContentForRolebasedSkillExist;
