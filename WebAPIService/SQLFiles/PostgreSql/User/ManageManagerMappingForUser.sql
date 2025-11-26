DROP TABLE IF EXISTS tblParams;

SELECT 
@userId AS p_userId,
@newMappings AS p_newMappings
INTO tblParams;

-- Temp table to capture updated rows
CREATE TEMP TABLE UpdatedManagers (
    User_Id INT,
    Manager_Type_Id INT,
    OldManagerId INT,
    NewManagerId INT
);

DO $$
DECLARE 
    userId INT; 
    newMappings JSON;
BEGIN
    SELECT p_userId, p_newMappings INTO userId, newMappings FROM tblParams LIMIT 1;

    -- Create a temporary table to hold new mappings
    CREATE TEMP TABLE NewMappingTable (
        Manager_Type_Id INT,
        Manager_Id INT
    );

    -- Insert new mappings into the temporary table
    INSERT INTO NewMappingTable (Manager_Type_Id, Manager_Id)
    SELECT 
        (elem->>'ManagerTypeId')::INT AS Manager_Type_Id,
        (elem->>'ManagerId')::INT AS Manager_Id
    FROM json_array_elements(newMappings) AS elem;

    -- Use INSERT ... ON CONFLICT for upserting
    INSERT INTO User_Managers (User_Id, Manager_Id, Manager_Type_Id, Updated_On)
    SELECT 
        userId, Manager_Id, Manager_Type_Id, NOW()
    FROM NewMappingTable
    ON CONFLICT (User_Id, Manager_Type_Id) 
    DO UPDATE SET 
        Manager_Id = EXCLUDED.Manager_Id, 
        Updated_On = NOW()
    WHERE User_Managers.Manager_Id <> EXCLUDED.Manager_Id
    RETURNING
        User_Managers.User_Id AS User_Id,
        User_Managers.Manager_Type_Id AS Manager_Type_Id,
        User_Managers.Manager_Id AS OldManagerId,
        EXCLUDED.Manager_Id AS NewManagerId
    INTO UpdatedManagers;
END $$;

SELECT 
    User_Id AS "UserId",
    Manager_Type_Id AS "ManagerTypeId",
    OldManagerId,
    NewManagerId
FROM UpdatedManagers;