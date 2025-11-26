DECLARE @published INT = 2;
DECLARE @rePublished INT = 4;
SELECT
    TOP 1 ISNULL(m.Module_Id, 0)
FROM
    Modules m
WHERE
    m.Parent_Module_Id = @parentModuleId
    AND (
        m.Module_State IN (@published, @rePublished)
        OR CAST(
            ISNULL(JSON_VALUE(m.Module_Metadata, '$.isReopened'), 0) AS BIT
        ) = 1
    )
ORDER BY
    m.Version_Number DESC