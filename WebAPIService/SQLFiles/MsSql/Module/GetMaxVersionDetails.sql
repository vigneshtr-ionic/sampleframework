DECLARE @draftState INT = 1;
SELECT
    TOP 1 
    Module_Id as moduleId,
    Version_Number as versionNumber,
    Version_Name as versionName,
    Parent_Module_Id as parentModuleId,
    Module_State as versionModuleState,
    CAST(
        ISNULL(JSON_VALUE(Module_Metadata, '$.isReopened'), 0) AS BIT
    )
FROM
    Modules
WHERE
    Parent_Module_Id = @parentModuleId
    AND (
        @onlyPublishedVersion = 0
        OR Module_State <> @draftState
    )
    AND ISJSON(Module_Metadata) > 0
ORDER BY
    Version_Number DESC