DROP TABLE IF EXISTS tblUserManagerUpdate;

CREATE TEMP TABLE tblUserManagerUpdate (User_Id INT, Manager_Id INT, Manager_Type_Id INT);

-- Temp tables for old and new mappings
CREATE TEMP TABLE OldManagers (
    User_Id INT,
    Manager_Id INT,
    Manager_Type_Id INT
);

CREATE TEMP TABLE NewManagers (
    User_Id INT,
    Manager_Id INT,
    Manager_Type_Id INT
);

WITH json_data AS (
    SELECT
        (elem->>'User_Id')::INT AS User_Id,
        (elem->>'Manager_Id')::INT AS Manager_Id,
        (elem->>'Manager_Type_Id')::INT AS Manager_Type_Id
    FROM json_array_elements(@usersToMapUnderManager::json) elem
)

INSERT INTO tblUserManagerUpdate (User_Id, Manager_Id, Manager_Type_Id)
SELECT User_Id, Manager_Id, Manager_Type_Id
FROM json_data;

DELETE FROM User_Managers existingManager
USING tblUserManagerUpdate
WHERE existingManager.User_Id = tblUserManagerUpdate.User_Id
  AND existingManager.Manager_Type_Id = tblUserManagerUpdate.Manager_Type_Id
RETURNING 
    existingManager.User_Id,
    existingManager.Manager_Id,
    existingManager.Manager_Type_Id
INTO OldManagers;

INSERT INTO User_Managers (User_Id, Manager_Id, Manager_Type_Id)
SELECT User_Id, Manager_Id, Manager_Type_Id
FROM tblUserManagerUpdate
WHERE Manager_Id != 0
RETURNING
    User_Id,
    Manager_Id,
    Manager_Type_Id
INTO NewManagers;

-- Final combined result
SELECT 
    COALESCE(o.User_Id, n.User_Id) AS "UserId",
    COALESCE(o.Manager_Type_Id, n.Manager_Type_Id) AS "ManagerTypeId",
    o.Manager_Id AS "OldManagerId",
    n.Manager_Id AS "NewManagerId"
FROM OldManagers o
FULL OUTER JOIN NewManagers n
    ON o.User_Id = n.User_Id
   AND o.Manager_Type_Id = n.Manager_Type_Id;