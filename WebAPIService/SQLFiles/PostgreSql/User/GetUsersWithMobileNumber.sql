WITH cteUserIds AS (
    SELECT string_split(@learnerIds, ',') AS userId
)
SELECT
    *
FROM
    Users
    JOIN cteUserIds ON Users.User_Id = cteUserIds.userId
WHERE
    Mobile_Number IS NOT NULL
    AND Mobile_Number <> '';