-- DROP TABLE IF EXISTS #tblMaxModuleVersionIds

DECLARE @moduleType INT = 1,
        @isVersionEnabled BIT = 0;

SELECT
    @isVersionEnabled = ISNULL(JSON_VALUE(Setting_Value, '$.selfpacedModuleConfig.versionConfig.isVersionEnabled'), CAST(0 AS BIT))
FROM Application_Settings
WHERE Setting_Id = 44;

CREATE TABLE #tblMaxModuleVersionIds
(
    moduleId INT
);

IF (@isVersionEnabled = 1)
BEGIN
    INSERT INTO #tblMaxModuleVersionIds
    SELECT DISTINCT Latest_Version_Id
    FROM Modules
    WHERE Module_Type = 1
        AND ISJSON(Module_Metadata) > 0
        AND Module_State IN (2, 4);
END;

DECLARE @query NVARCHAR(max) = N'
    SELECT
        m.Module_Name AS [name],
        m.Module_Id AS moduleId,
        m.Skill_ID AS skillId,
        s.Skill_Name AS skillName,
        m.Module_Metadata AS metaInformation,
        mdv.Discoverability_Settings AS discoverabilityData
    FROM
        Modules m' + IIF(@isVersionEnabled = 1, ' JOIN #tblMaxModuleVersionIds tmv ON tmv.moduleId = m.Module_Id', '') + '
        JOIN Skills s ON m.Skill_ID = s.Skill_ID
        JOIN Modules_Discoverability_View mdv ON mdv.Module_Id = m.Module_Id
    WHERE
        m.Module_Id <> ' + CAST(@moduleIdToExclude AS NVARCHAR(100)) + '
        AND m.Module_Type = ' + CAST(@moduleType AS NVARCHAR(20)) + '
        AND m.Module_State IN (2, 4)
        AND (m.Module_Metadata IS NOT NULL AND ISJSON(m.Module_Metadata) > 0 AND CAST(JSON_VALUE(m.Module_Metadata, ''$.isDueLockNeeded'') AS BIT) = 0)
    ORDER BY
        m.Module_Name';
EXEC(@query);