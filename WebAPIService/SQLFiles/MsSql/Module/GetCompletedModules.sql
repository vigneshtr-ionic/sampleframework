DROP TABLE IF EXISTS #tblModuleIds;

CREATE TABLE #tblModuleIds (
    moduleId INT
);

INSERT INTO #tblModuleIds
SELECT 
    value 
FROM 
    OPENJSON(@moduleIds, '$');

SELECT 
    moduleId,
    Is_Complete 
FROM 
    #tblModuleIds 
    JOIN Module_Audiences 
        ON #tblModuleIds.moduleId = Module_Audiences.Module_ID 
        AND Module_Audiences.User_Id = @userId 
        AND Is_Complete = 1;