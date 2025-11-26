WITH tblVariables AS (
    SELECT 1 AS notStarted
),
Counts AS (
    SELECT
        COUNT(1) FILTER (WHERE Created_by = @userId) AS createdByMe,
        COUNT(1) FILTER (WHERE Created_by <> @userId AND STATUS = tblVariables.notStarted) AS createdByOthers
    FROM ojt
    JOIN tblVariables ON 1=1
)
SELECT createdByMe + createdByOthers AS totalCount
FROM Counts;