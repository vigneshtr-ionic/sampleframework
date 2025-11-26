DECLARE @CompletionPermissionId INT = 155;
DECLARE @BatchDeletePermissionId INT = 156;

SET IDENTITY_INSERT Constants_Role_Permissions ON;

IF NOT EXISTS (SELECT 1 FROM Constants_Role_Permissions WHERE User_Role_Permission_Id = @CompletionPermissionId)
BEGIN
    INSERT INTO Constants_Role_Permissions 
    (User_Role_Permission_Id,
    User_Role_Permission_Name,
    User_Role_Permission_Segment,
    User_Role_Permission_Level, 
    User_Role_Permission_Context_Id, 
    Locale_Settings)
    VALUES 
    (@CompletionPermissionId, 
    '{term_classroom_module_n} Completion', 
    'Corporate', 
    'Skill', 
    1, 
    NULL);
END

IF NOT EXISTS (SELECT 1 FROM Constants_Role_Permissions WHERE User_Role_Permission_Id = @BatchDeletePermissionId)
BEGIN
    INSERT INTO Constants_Role_Permissions 
    (User_Role_Permission_Id,
    User_Role_Permission_Name,
    User_Role_Permission_Segment,
    User_Role_Permission_Level, 
    User_Role_Permission_Context_Id, 
    Locale_Settings)
    VALUES 
    (@BatchDeletePermissionId, 
    'Delete Batch in {term_classroom_module_n}', 
    'Corporate', 
    'Skill', 
    1, 
    NULL);
END

SET IDENTITY_INSERT Constants_Role_Permissions OFF;

GO

DECLARE @AddModulePermissionId INT = 25;
DECLARE @DeliverModulePermissionId INT = 26;
DECLARE @AddBatchPermissionId INT = 32;
DECLARE @CompletionPermissionId INT = 155;
DECLARE @BatchDeletePermissionId INT = 156;

-- Guard checks
IF NOT EXISTS (SELECT 1 FROM Constants_Role_Permissions WHERE User_Role_Permission_Id = @CompletionPermissionId)
BEGIN
    THROW 50001, 'Permission 155 not found in Constants_Role_Permissions table', 1;
END

IF NOT EXISTS (SELECT 1 FROM Constants_Role_Permissions WHERE User_Role_Permission_Id = @BatchDeletePermissionId)
BEGIN
    THROW 50002, 'Permission 156 not found in Constants_Role_Permissions table', 1;
END

;WITH RolePermissionAnalysis AS (
    SELECT 
        User_Role_Name,
        User_Role_Context_Id,
        
        CASE WHEN 
            (MAX(CASE WHEN User_Role_Permission_Id = @AddModulePermissionId THEN 1 ELSE 0 END) = 1 OR
             MAX(CASE WHEN User_Role_Permission_Id = @DeliverModulePermissionId THEN 1 ELSE 0 END) = 1 OR
             MAX(CASE WHEN User_Role_Permission_Id = @AddBatchPermissionId THEN 1 ELSE 0 END) = 1) AND
            MAX(CASE WHEN User_Role_Permission_Id = @CompletionPermissionId THEN 1 ELSE 0 END) = 0
        THEN 1 ELSE 0 END AS ShouldAddCompletion,
        
        CASE WHEN 
            (MAX(CASE WHEN User_Role_Permission_Id = @AddModulePermissionId THEN 1 ELSE 0 END) = 1 OR
             MAX(CASE WHEN User_Role_Permission_Id = @AddBatchPermissionId THEN 1 ELSE 0 END) = 1) AND
            MAX(CASE WHEN User_Role_Permission_Id = @BatchDeletePermissionId THEN 1 ELSE 0 END) = 0
        THEN 1 ELSE 0 END AS ShouldAddBatchDelete
        
    FROM User_Roles 
    GROUP BY User_Role_Name, User_Role_Context_Id
)

INSERT INTO User_Roles (User_Role_Name, User_Role_Permission_Id, User_Role_Context_Id, Updated_On, User_Role_Context_Metadata)
SELECT User_Role_Name, @CompletionPermissionId, User_Role_Context_Id, GETDATE(), ''
FROM RolePermissionAnalysis WHERE ShouldAddCompletion = 1
UNION ALL
SELECT User_Role_Name, @BatchDeletePermissionId, User_Role_Context_Id, GETDATE(), ''
FROM RolePermissionAnalysis WHERE ShouldAddBatchDelete = 1;
GO