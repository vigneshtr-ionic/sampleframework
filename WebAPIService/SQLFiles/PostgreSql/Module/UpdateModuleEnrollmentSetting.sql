UPDATE Modules
SET
    Module_Auto_Publish = FALSE, 
    Allow_Self_Enrollment = TRUE,
    Module_Metadata = jsonb_set(
        COALESCE(Module_Metadata, '{}'::jsonb),
        '{targetAudienceFor}',
        '0'
    ),
    Latest_Version_Id = @moduleId
WHERE
    Parent_Module_Id = @parentModuleId
    AND Module_ID <> @moduleId;