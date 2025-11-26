WITH tblSkillIds AS (
    SELECT value AS skillId from string_split(@skillIds, ',')
)
SELECT DISTINCT skillId
FROM tblSkillIds ts
WHERE NOT EXISTS (
    SELECT 1
    FROM skill_users_mapping sm
    WHERE @userId = sm.user_id
      AND sm.skill_id = ts.skillId
);