CREATE TABLE #tblModuleIds (moduleId INT);

INSERT INTO #tblModuleIds
SELECT value 
FROM string_split(@moduleIds, ',');

SELECT 
    Event_Name AS eventName,
    Event_Entity_Id AS entityId,
    Points AS points
FROM 
    Leaderboard_Points_Overrides
JOIN 
    #tblModuleIds 
ON 
    Leaderboard_Points_Overrides.Event_Entity_Id = #tblModuleIds.moduleId;