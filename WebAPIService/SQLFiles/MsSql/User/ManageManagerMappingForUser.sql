-- Temporary table to hold new mappings
DECLARE @NewMappingTable TABLE (Manager_Type_Id INT, Manager_Id INT);

-- Table variable to capture updated rows only
DECLARE @UpdatedManagers TABLE (
    MergeAction NVARCHAR(10),
    User_Id INT,
    Manager_Type_Id INT,
    OldManagerId INT,
    NewManagerId INT
);

-- Parse new mappings from JSON
INSERT INTO @NewMappingTable (Manager_Type_Id, Manager_Id)
SELECT value1, value2
FROM OPENJSON(@newMappings)
WITH (value1 INT '$.ManagerTypeId', value2 INT '$.ManagerId');

-- Use MERGE statement to insert/update mappings
MERGE INTO User_Managers AS UM
USING (SELECT Manager_Type_Id, Manager_Id FROM @NewMappingTable) AS N
ON UM.User_Id = @userId AND UM.Manager_Type_Id = N.Manager_Type_Id
WHEN MATCHED AND UM.Manager_Id <> N.Manager_Id THEN
    UPDATE SET UM.Manager_Id = N.Manager_Id, 
               UM.Updated_On = GETUTCDATE()
WHEN NOT MATCHED THEN
    INSERT (User_Id, Manager_Id, Manager_Type_Id, Updated_On)
    VALUES (@userId, N.Manager_Id, N.Manager_Type_Id, GETUTCDATE())
    
OUTPUT
    $action AS MergeAction,
    @userId AS User_Id,
    inserted.Manager_Type_Id,
    deleted.Manager_Id AS OldManagerId,
    inserted.Manager_Id AS NewManagerId
INTO @UpdatedManagers (MergeAction, User_Id, Manager_Type_Id, OldManagerId, NewManagerId);

SELECT 
    User_Id AS UserId,
    Manager_Type_Id AS ManagerTypeId, 
    OldManagerId, 
    NewManagerId
FROM @UpdatedManagers
WHERE MergeAction = 'UPDATE';
