DECLARE @publishedState INT = 2;
DECLARE @republishedState INT = 4;
DECLARE @maxVersionModuleId INT = (
    SELECT TOP 1 m.Module_Id
    FROM Modules m
    WHERE m.Parent_Module_Id = @parentModuleId
    AND m.Module_State IN (@publishedState, @republishedState)
    ORDER BY m.Version_Number DESC
);

SELECT * FROM (
    SELECT 
        md.Module_Id AS moduleId,
        md.Version_Number AS versionNumber,
        md.Version_Name AS versionName,
        md.Parent_Module_Id AS parentModuleId,
        md.Module_State AS versionModuleState,
        CAST(ISNULL(JSON_VALUE(md.Module_Metadata, '$.isReopened'), 0) AS BIT) AS isVersionReopened,
        IIF(@maxVersionModuleId = md.Module_Id, 1, 0) AS isLatestVersion
    FROM Module_Audiences ma 
    JOIN Modules md ON md.Module_Id = ma.Module_Id
    WHERE ma.User_Id = @userId
    AND md.Parent_Module_Id = @parentModuleId
    AND ISJSON(md.Module_Metadata) > 0
    
    UNION
    
    SELECT 
        m.Module_Id AS moduleId,
        m.Version_Number AS versionNumber,
        m.Version_Name AS versionName,
        m.Parent_Module_Id AS parentModuleId,
        m.Module_State AS versionModuleState,
        CAST(ISNULL(JSON_VALUE(m.Module_Metadata, '$.isReopened'), 0) AS BIT) AS isVersionReopened,
        CAST(1 AS BIT) AS isLatestVersion
    FROM Modules m
    JOIN (
        SELECT 
            Parent_Module_Id, MAX(version_number) AS maxVersion
        FROM Modules
        WHERE Parent_Module_Id = @parentModuleId
        AND Module_State IN (@publishedState, @republishedState)
        GROUP BY Parent_Module_Id
    ) max_version ON m.Parent_Module_Id = max_version.Parent_Module_Id
    WHERE m.Allow_Self_enrollment = 1
    AND m.Parent_Module_Id = @parentModuleId
    AND m.version_number = max_version.maxVersion
    AND ISJSON(m.Module_Metadata) > 0
) AS result
ORDER BY versionNumber DESC;