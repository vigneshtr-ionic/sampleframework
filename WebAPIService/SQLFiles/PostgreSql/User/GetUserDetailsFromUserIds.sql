WITH UserIds AS (
    SELECT
        value AS userId
    FROM
        string_split(@userIds, ',')
)
SELECT
    *
FROM
    Users
    JOIN UserIds ON Users.User_Id = UserIds.userId;