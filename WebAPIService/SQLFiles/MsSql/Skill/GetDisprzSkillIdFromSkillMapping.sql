DECLARE @IsLxpClient BIT = dbo.IsLxpClient();
DECLARE @learner INT = 2;
DECLARE @isLxpEssentialsClient BIT = 
(
    SELECT CASE WHEN EXISTS (
        SELECT 1
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42 AND value = 'lxp'
    ) THEN 1 ELSE 0 END
)

SELECT
    DISTINCT Skills.Disprz_Skill_Id
FROM
    Skill_Users_Mapping
    INNER JOIN Skills ON Skill_Users_Mapping.Skill_ID = Skills.Skill_ID
	JOIN Programs ON Programs.Program_Id = Skills.Program_Id
    LEFT JOIN MOOC_Partners mp ON Skills.Skill_ID = ISNULL(
        JSON_VALUE(
            NULLIF(ISNULL(mp.Meta_Data, '{}'), ''),
            '$.fallbackSkillId'
        ),
        0
    )
WHERE
    User_Id = @userId
    AND User_Context_Id = @learner
    AND Skills.Disprz_Skill_Id IS NOT NULL
    AND (
        @isLxpClient = 0
        OR JSON_VALUE(
            NULLIF(ISNULL(mp.Meta_Data, '{}'), ''),
            '$.fallbackSkillId'
        ) IS NULL
    )
    AND (
		(Programs.Program_Type = 1 or Skill_Users_Mapping.User_Context_Id <> 2)
		OR (
			Programs.Program_Type = 2
			AND (
					@isLxpEssentialsClient = 0 
					OR ISNULL(Is_Skill_Driven_Enrolment, 1) <> 0
				)
		)
	)