WITH tblUserIds AS (
    SELECT
        value::int AS userId
    FROM
        jsonb_array_elements_text(@memberIds) AS ids(value)
)
DELETE FROM
    Team_Members AS M
USING
    tblUserIds AS T
WHERE
    M.Team_Id = @teamId
AND
    M.Member_Id = T.userId;