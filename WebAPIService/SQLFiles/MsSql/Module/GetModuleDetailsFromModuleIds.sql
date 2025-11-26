DROP TABLE IF EXISTS #tblModuleIds;
CREATE TABLE #tblModuleIds (moduleId INT);
INSERT INTO #tblModuleIds 
SELECT value 
FROM string_split(@moduleIds, ',');

SELECT
    m.Module_ID as entityId,
    m.Module_Name as entityName
FROM Modules m
INNER JOIN #tblModuleIds ti ON m.Module_ID = ti.moduleId;