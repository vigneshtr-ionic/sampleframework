DROP TABLE IF EXISTS #tmpSkillIds;

DECLARE @IsLxpClient BIT = dbo.IsLxpClient();
DECLARE @clientEntitlements INT = 33;
DECLARE @learner INT = 2;
DECLARE @published INT =2;
DECLARE @rePublished INT =4;
DECLARE @selfpaced INT =1;
DECLARE @mooc INT =3;
DECLARE @isLxpEssentialsClient BIT = 
(
    SELECT CASE WHEN EXISTS (
        SELECT 1
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42 AND value = 'lxp'
    ) THEN 1 ELSE 0 END
);

DECLARE @isContentRetirementEnabled BIT = ISNULL((
    SELECT 1
    FROM Application_Settings
    WHERE setting_id = @clientEntitlements
      AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0);

CREATE TABLE #tmpSkillIds (
    skillId INT,
    disprzSkillId INT
);

INSERT INTO #tmpSkillIds
SELECT 
    Skill_Users_Mapping.Skill_Id,
    Skills.Disprz_Skill_Id 
FROM 
    Skill_Users_Mapping 
    INNER JOIN Skills ON Skill_Users_Mapping.Skill_ID = Skills.Skill_ID 
	JOIN Programs ON Programs.Program_Id = Skills.Program_Id
    LEFT JOIN MOOC_Partners mp ON Skills.Skill_ID = ISNULL(JSON_VALUE(NULLIF(ISNULL(mp.Meta_Data, '{}'), ''), '$.fallbackSkillId'), 0)
WHERE
    User_Id = @userId
    AND User_Context_Id = @learner
    AND (
        @IsLxpClient = 0 OR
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

SELECT TOP 30 
    CAST(m.Module_ID AS NVARCHAR(100)) AS id,
    1 AS learningItemType,
    RANK = ROW_NUMBER() OVER (ORDER BY m.Module_Publish_Date DESC)
FROM 
    MODULES m 
    INNER JOIN Content_Providers_Modules_View cpmv ON m.Module_ID = cpmv.Module_ID
    INNER JOIN #tmpSkillIds ON m.Skill_ID = #tmpSkillIds.skillId
WHERE 
    NOT EXISTS (SELECT 1 
                FROM Module_Audiences mau 
                WHERE mau.User_Id = @userId 
                  AND mau.Module_ID = m.Module_ID)
    AND m.Allow_Self_Enrollment = 1
    AND m.Module_type IN (@selfpaced, @mooc)
    AND m.Module_State IN (@published, @rePublished)
    AND (@moocPartnerIds IS NULL OR cpmv.Provider_Id IN (SELECT value FROM OPENJSON(@moocPartnerIds)))
    AND (
        @isContentRetirementEnabled <> 1 
        OR ISNULL(m.Is_Retired, 0) <> 1 
        OR DATEDIFF(SECOND, GETUTCDATE(), m.Removed_On) > 0
    )
ORDER BY 
    m.Module_Publish_Date DESC;
