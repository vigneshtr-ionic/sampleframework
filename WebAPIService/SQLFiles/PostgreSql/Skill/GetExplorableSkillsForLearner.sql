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
    sum.skill_Id IS NULL 
    AND (@allowedProgramCategories = '' OR pc.category_id IN (SELECT * FROM string_split(@allowedProgramCategories, ',')))
    AND (@excludeNonDisprzSkills = FALSE OR COALESCE(s.Disprz_Skill_Id, 0) > 0)
ORDER BY 
    s.skill_name;