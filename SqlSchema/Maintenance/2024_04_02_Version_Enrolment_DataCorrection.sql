--updating enrolment setting for Old versions
WITH cteMaxVersionModuleIds as(
    SELECT MAX(Module_Id) AS maxVersionModuleId, Parent_Module_Id, MAX(Version_Number) AS maxVersionNumber
    FROM Modules
    WHERE
    Module_Type = 1 
    AND ISJSON(Module_Metadata)>0
    AND CAST(ISNULL(JSON_VALUE(Module_Metadata, '$.versionSetting.isVersionEnabled'),0) AS BIT) = 1
    AND( Module_State in (2,4) OR CAST(JSON_VALUE(Module_Metadata,'$.isReopened') AS BIT) = 1)
    GROUP BY Parent_Module_Id
)
UPDATE m
SET 
    m.Module_Auto_Publish = CAST(0 AS BIT),
    m.Allow_Self_Enrollment = CAST(1 AS BIT),
    m.Module_Metadata = JSON_MODIFY(ISNULL(m.Module_Metadata,'{}'), '$.targetAudienceFor', 0)
FROM Modules m
JOIN 
    cteMaxVersionModuleIds ctm
ON m.Parent_Module_Id = ctm.Parent_Module_Id
AND m.Version_Number < ctm.maxVersionNumber    
AND m.Module_ID <> ctm.maxVersionModuleId
WHERE ISJSON(m.Module_Metadata) > 0;
GO