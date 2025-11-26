SELECT
    Team_Id
FROM
    Teams
WHERE
    Team_Id = @teamId
LIMIT 1