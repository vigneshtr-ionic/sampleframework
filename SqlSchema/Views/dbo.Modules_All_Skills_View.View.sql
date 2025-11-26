CREATE OR ALTER VIEW Modules_All_Skills_View AS
SELECT
    m.Module_ID,
    s.Skill_ID
FROM Modules m
JOIN Skills s 
    ON (
        (
            ISJSON(m.All_Skill_Ids) = 1
            AND s.Disprz_Skill_Id IN (
                SELECT SkillId 
                FROM OPENJSON(m.All_Skill_Ids) WITH (SkillId INT '$')
            )
        )
        OR (m.Skill_Id = s.Skill_Id)
    );
