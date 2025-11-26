CREATE TABLE #tblSkillIds (Skill_ID INT)
INSERT INTO #tblSkillIds SELECT value FROM string_split(@skillIds, ',')

SELECT DISTINCT Skill_ID
FROM #tblSkillIds ts
WHERE NOT EXISTS (
    SELECT 1
    FROM Skill_Users_Mapping sm
    WHERE @userId = sm.User_Id and sm.Skill_ID = ts.Skill_ID
)