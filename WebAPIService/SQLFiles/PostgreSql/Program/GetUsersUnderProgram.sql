SELECT
    DISTINCT suk.User_Id
FROM
    Skill_Users_Mapping AS suk
    JOIN Skills AS sk ON suk.Skill_Id = sk.Skill_Id
    JOIN Users AS u ON suk.User_Id = u.User_Id
    AND (
        u.User_Status = @activeStatus
        OR u.User_Status = @lockedStatus
    )
WHERE
    sk.Program_Id = @programId
    AND suk.User_Id <> @currUserId