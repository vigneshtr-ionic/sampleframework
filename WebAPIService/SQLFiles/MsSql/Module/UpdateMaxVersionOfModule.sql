UPDATE
    Modules
SET
    Parent_Module_Id = IIF(@currModuleId = Module_Id, NULL, @parentModuleId),
    Latest_Version_Id = @latestVersionId
WHERE
    Module_Type = 1
    AND Parent_Module_Id = @parentModuleId --updating latest version to be mapped in remedial(considering all version as single entity)
UPDATE
    Module_Remedial_Courses
SET
    Remedial_Module_Id = @latestVersionId
WHERE
    Remedial_Module_Id = @currModuleId