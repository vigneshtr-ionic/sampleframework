DECLARE @selfPacedModuleType INT = 1;
DECLARE @isVersionEnabled BIT = (SELECT 
                                    CAST(ISNULL(JSON_VALUE(Setting_value,'$.selfpacedModuleConfig.versionConfig.isVersionEnabled'),0) AS BIT) 
                                FROM Application_Settings 
                                where Setting_Id= 44);
WITH CompletedModules AS (
    SELECT 
        ma.Module_ID,
        m.Parent_Module_ID
    FROM Module_Audiences ma
    INNER JOIN Modules m ON m.Module_ID = ma.Module_ID
    WHERE ma.User_Id = @userId AND ma.Is_Complete = 1
),
PrereqWithParentId AS (
    SELECT 
        m.Module_ID AS moduleId,
        m.Module_Name AS moduleName,
        CASE 
			WHEN @isVersionEnabled = 1 AND m.Module_Type = @selfPacedModuleType AND ISJSON(m.Module_Metadata) = 1 
				 THEN CAST(ISNULL(JSON_VALUE(m.Module_Metadata, '$.versionSetting.isVersionEnabled'), 0) AS BIT)
			ELSE 0
		END AS isVersionEnabled,
        m.Parent_Module_ID AS parentModuleId
    FROM Modules m
    INNER JOIN OPENJSON(@preRequisiteIds) WITH (moduleId INT '$') pr ON pr.moduleId = m.Module_ID
)
SELECT
    p.moduleId,
    p.moduleName,
    CASE 
        WHEN p.isVersionEnabled = 1 AND p.parentModuleId IS NOT NULL THEN
            IIF(EXISTS (
                SELECT 1 FROM CompletedModules cm WHERE cm.Parent_Module_ID = p.parentModuleId
            ), 1, 0)
        ELSE
            IIF(EXISTS (
                SELECT 1 FROM CompletedModules cm WHERE cm.Module_ID = p.moduleId
            ), 1, 0)
    END AS isComplete
FROM PrereqWithParentId p;
