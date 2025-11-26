WITH tblVariables AS (
SELECT 1 AS draftState
)
SELECT
    Module_Id as moduleId,
    Version_Number as versionNumber,
    Version_Name as versionName,
    Parent_Module_Id as parentModuleId,
    Module_State as versionModuleState,
    CAST(
    COALESCE(Module_Metadata->>'isReopened', 'false') AS BOOLEAN
)
FROM
    Modules
WHERE
    Parent_Module_Id = @parentModuleId
    AND (
        @onlyPublishedVersion = 0
        OR Module_State <> (SELECT draftState FROM tblVariables)
    )
ORDER BY
    Version_Number DESC
	LIMIT 1