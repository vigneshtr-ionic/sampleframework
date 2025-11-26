DECLARE @isLxpEssentialsClient BIT = 
(
    SELECT CASE WHEN EXISTS (
        SELECT 1
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42 AND value = 'lxp'
    ) THEN 1 ELSE 0 END
);

SELECT
    s.Skill_ID AS skillId,
    s.skill_name AS name,
    s.Skill_image_Url AS imageUrl,
    (
        SELECT COUNT(1)
        FROM Skill_Users_Mapping sum
        WHERE sum.skill_Id = s.skill_Id AND sum.User_Context_Id = 2
    ) AS learnersCount,
    p.program_id AS programId,
    p.program_Name AS programName,
    pc.category_id AS programCategoryId,
    pc.category_Name AS programCategoryName,
    s.disprz_Skill_Id AS disprzSkillId
FROM 
    Skills s
INNER JOIN 
    PROGRAMS p ON p.program_id = s.program_id
LEFT JOIN 
    Skill_users_mapping sum ON sum.skill_Id = s.skill_id AND sum.user_id = @userId AND sum.User_Context_Id = 2
LEFT JOIN 
    program_categories pc ON pc.category_id = p.program_category_id
WHERE 
   (sum.skill_Id IS NULL
        OR (
            (p.program_type = 1)
            OR (p.program_type = 2 AND (
                    @isLxpEssentialsClient = 0
                    OR sum.Is_Skill_Driven_Enrolment = 0
                )
            )
        )
    )
    AND (@allowedProgramCategories = '' OR pc.category_id IN (SELECT ITEM FROM UTIL_SplitString(@allowedProgramCategories, ',')))
    AND (@excludeNonDisprzSkills = 0 OR IsNull(s.Disprz_Skill_Id, 0) > 0)
ORDER BY 
    s.skill_name;