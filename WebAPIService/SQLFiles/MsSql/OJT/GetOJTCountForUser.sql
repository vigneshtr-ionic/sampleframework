DECLARE @notStarted INT = 1;
SELECT
    t1.createdByMe + t2.createdByOthers AS totalCount
FROM
    (
        SELECT
            COUNT(1) AS createdByMe
        FROM
            ojt
        WHERE
            Created_by = @userId
    ) t1
    OUTER APPLY (
        SELECT
            COUNT(1) AS createdByOthers
        FROM
            ojt
        WHERE
            Created_by <> @userId
            AND STATUS = @notStarted
    ) t2