DROP TABLE IF EXISTS #tblUserManagerUpdate;
CREATE TABLE #tblUserManagerUpdate (User_Id INT, Manager_Id INT, Manager_Type_Id INT);

INSERT INTO #tblUserManagerUpdate
SELECT CAST(JSON_VALUE(value,'$.User_Id') AS INT), 
       CAST(JSON_VALUE(value, '$.Manager_Id') AS INT), 
       CAST(JSON_VALUE(value, '$.Manager_Type_Id') AS INT) 
FROM OPENJSON(@usersToMapUnderManager, '$');

-- Temp tables to store OLD and NEW mappings for event
DECLARE @OldManagers TABLE(User_Id INT, Manager_Id INT, Manager_Type_Id INT);
DECLARE @NewManagers TABLE(User_Id INT, Manager_Id INT, Manager_Type_Id INT);

DELETE existingManager 
OUTPUT deleted.User_Id, deleted.Manager_Id, deleted.Manager_Type_Id
INTO @OldManagers
FROM User_Managers existingManager 
JOIN #tblUserManagerUpdate ON existingManager.User_Id = #tblUserManagerUpdate.User_Id 
                           AND existingManager.Manager_Type_Id = #tblUserManagerUpdate.Manager_Type_Id;

INSERT INTO User_Managers (User_Id, Manager_Id, Manager_Type_Id) 
OUTPUT inserted.User_Id, inserted.Manager_Id, inserted.Manager_Type_Id
INTO @NewManagers
SELECT * FROM #tblUserManagerUpdate WHERE Manager_Id != 0;

SELECT  
    COALESCE(oldTbl.User_Id, newTbl.User_Id) AS UserId,
    COALESCE(oldTbl.Manager_Type_Id, newTbl.Manager_Type_Id) AS ManagerTypeId,
    oldTbl.Manager_Id AS OldManagerId,
    newTbl.Manager_Id AS NewManagerId
FROM @OldManagers oldTbl
FULL JOIN @NewManagers newTbl
    ON oldTbl.User_Id = newTbl.User_Id
   AND oldTbl.Manager_Type_Id = newTbl.Manager_Type_Id;
