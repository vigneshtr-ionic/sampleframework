WITH tblVariables AS (
SELECT 
    2 AS published,
	4 as rePublished
)
SELECT
     COALESCE(m.Module_Id, 0) AS Module_Id
FROM
    Modules m
WHERE
    m.Parent_Module_Id = @parentModuleId
    AND (
        m.Module_State IN ((SELECT published FROM tblVariables), (SELECT rePublished FROM tblVariables))
        OR CAST(
            COALESCE(m.Module_Metadata->> 'isReopened', 'false') AS BOOL
        ) = true
    )
ORDER BY
    m.Version_Number DESC
LIMIT 1