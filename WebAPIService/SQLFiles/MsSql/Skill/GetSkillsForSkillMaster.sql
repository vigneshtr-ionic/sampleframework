SELECT
    DISTINCT skill.Skill_ID AS skillId
FROM
    Skill_Users_Mapping skillUsers
    INNER JOIN Skills skill ON skillUsers.Skill_ID = skill.Skill_ID
    INNER JOIN Programs program ON skill.Program_Id = program.Program_Id
WHERE
    skillUsers.User_Id = @userId
    AND skillUsers.User_Context_Id = @contextType
    AND (
        skill.Program_Id = @programId
        OR @programId = 0
    )