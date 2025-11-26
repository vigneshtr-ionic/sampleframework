SELECT
    TOP 1 T.Team_Id
FROM
    [dbo].[Teams] T
WHERE
    T.Team_Id = @teamId