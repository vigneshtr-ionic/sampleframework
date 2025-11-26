CREATE TABLE #tblUserWithContextAsTrainer (
    User_Id INT PRIMARY KEY
)

INSERT INTO #tblUserWithContextAsTrainer (User_Id)
SELECT User_Id
FROM Users
WHERE User_Contexts LIKE '%1%' and User_Status = 1

-- Check if content authoring is enabled
IF EXISTS (
    SELECT 1
    FROM Application_Settings
    WHERE Setting_Id = 44
      AND JSON_VALUE(Setting_Value, '$.selfpacedModuleConfig.allowContentAuthoring') = 'true'
)
BEGIN
    -- Insert for each user if permission is not already assigned
    INSERT INTO User_Product_Permissions (
        User_Id,
        User_Role_Permission_Id,
        Updated_On
    )
    SELECT
        u.User_Id,
        153, -- permissionId to create AI Content to our existing customer
        GETUTCDATE()
    FROM #tblUserWithContextAsTrainer u
    WHERE NOT EXISTS (
        SELECT 1
        FROM User_Product_Permissions up
        WHERE up.User_Id = u.User_Id
          AND up.User_Role_Permission_Id = 153
    )
END

--  Drop the temp table
DROP TABLE #tblUserWithContextAsTrainer

GO