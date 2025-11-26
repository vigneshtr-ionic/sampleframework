WITH variables AS (
    SELECT
        2 AS learner
)
SELECT
    DISTINCT Skills.Disprz_Skill_Id
FROM
    Skill_Users_Mapping
    INNER JOIN Skills ON Skill_Users_Mapping.Skill_ID = Skills.Skill_ID
WHERE
    User_Id = @userId
    AND User_Context_Id = (
        SELECT
            learner
        FROM
            variables
    )
    AND Skills.Disprz_Skill_Id IS NOT NULL