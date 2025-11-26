SELECT
    M.Member_Id userId
FROM
    Team_Members M
WHERE
    M.Team_Id = @teamId