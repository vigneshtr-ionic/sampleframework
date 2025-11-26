DELETE M
FROM
    Team_Members M
WHERE
    M.Team_Id = @teamId;

DELETE T
FROM
    Teams T
WHERE
    T.Team_Id = @teamId;