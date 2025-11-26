WITH cteSkillsUsersCount AS (
    SELECT skill_Id AS skillId, 
    COUNT(user_Id) As learnersCount
    FROM Skill_Users_Mapping 
    WHERE user_context_Id = 2 
    GROUP BY skill_Id
)

UPDATE s 
SET Skill_Learners_count = ISNULL(cte.learnersCount, 0)
FROM skills s
LEFT JOIN cteSkillsUsersCount cte
ON cte.skillId = s.skill_ID

GO