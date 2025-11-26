WITH tblVariables AS (
	SELECT 2 AS published,
		   4 AS republished
),
tblMaxVersionModule AS (
    SELECT m.Module_Id
    FROM Modules m, tblVariables
    WHERE m.Parent_Module_Id = @parentModuleId
    AND m.Module_State IN (tblVariables.published, tblVariables.republished)
    ORDER BY m.Version_Number DESC
    LIMIT 1
),
tblMaxVersionInfo AS (
    SELECT 
        Parent_Module_Id, MAX(Version_Number) AS maxVersion
    FROM Modules, tblVariables
    WHERE Parent_Module_Id = @parentModuleId
    AND Module_State IN (tblVariables.published, tblVariables.republished)
    GROUP BY Parent_Module_Id
)
SELECT * FROM (
    SELECT 
        md.Module_Id AS moduleId,
        md.Version_Number AS versionNumber,
        md.Version_Name AS versionName,
        md.Parent_Module_Id AS parentModuleId,
        md.Module_State AS versionModuleState,
        COALESCE((md.Module_Metadata->>'$.isReopened')::boolean, false) AS isVersionReopened,
        CASE 
            WHEN (SELECT Module_Id FROM tblMaxVersionModule) = md.Module_Id THEN true 
            ELSE false 
        END AS isLatestVersion
    FROM Module_Audiences ma 
    JOIN Modules md ON md.Module_Id = ma.Module_Id
    WHERE ma.User_Id = @userId
    AND md.Parent_Module_Id = @parentModuleId
    AND md.Module_Metadata IS JSON
    
    UNION
    
    SELECT 
        m.Module_Id AS moduleId,
        m.Version_Number AS versionNumber,
        m.Version_Name AS versionName,
        m.Parent_Module_Id AS parentModuleId,
        m.Module_State AS versionModuleState,
        COALESCE((m.Module_Metadata->>'$.isReopened')::boolean, false) AS isVersionReopened,
        true AS isLatestVersion
    FROM Modules m
    JOIN tblMaxVersionInfo max_version ON m.Parent_Module_Id = max_version.Parent_Module_Id
    WHERE m.Allow_Self_enrollment = true
    AND m.Parent_Module_Id = @parentModuleId
    AND m.Version_Number = max_version.maxVersion
    AND m.Module_Metadata IS JSON
) AS result
ORDER BY versionNumber DESC;