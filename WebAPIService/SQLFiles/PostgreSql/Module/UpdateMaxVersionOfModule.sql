WITH cteVariables AS (
	SELECT 1 AS selfPaced
)
UPDATE
    Modules
SET
    Parent_Module_Id = CASE
                            WHEN @currModuleId = Module_Id THEN NULL
                            ELSE @parentModuleId
                        END,
    Latest_Version_Id = @latestVersionId
WHERE
    Module_Type = (SELECT selfPaced FROM cteVariables)
    AND Parent_Module_Id = @parentModuleId;

UPDATE
    Module_Remedial_Courses
SET
    Remedial_Module_Id = @latestVersionId
WHERE
    Remedial_Module_Id = @currModuleId;