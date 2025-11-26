UPDATE
    Modules
SET
    Module_Auto_Publish = CAST(0 AS BIT),
    Allow_Self_Enrollment = CAST(1 AS BIT),
    Module_Metadata = JSON_MODIFY(
        ISNULL(Module_Metadata, '{}'),
        '$.targetAudienceFor',
        0
    ),
    Latest_Version_Id = @moduleId
WHERE
    Parent_Module_Id = @parentModuleId
    AND Module_ID <> @moduleId