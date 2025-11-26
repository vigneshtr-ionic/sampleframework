/****** Object:  StoredProcedure [dbo].[GetInvalidUsersWithReasonInILTBatch]    Script Date: 31/1/2023 11:10:20 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetInvalidUsersWithReasonInILTBatch]
(
    @userNames NVARCHAR(MAX),
    @adminUserId INT = 0,
    @emails NVARCHAR(MAX),
    @batchId INT = 0,
    @moduleId INT = 0,
    @userIds NVARCHAR(MAX)
)
AS
BEGIN
    DECLARE @ColumnEncrytpionEnabled BIT,
            @multiBatchSupportEnabled BIT,
            @allowedUserIdsForAdminAccessCount INT,
            @moduleType INT;

    -- Reason code constants
    DECLARE @Invalid_User INT = 1,
            @Deactivated_User INT = 2,
            @Locked_User INT = 3,
            @No_Access INT = 4,
            @Restricted_User INT = 5,
            @User_Already_Present_In_The_Batch INT = 6,
            @User_Already_Present_In_The_Module INT = 7;

    SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') FROM Application_Settings WHERE Setting_Id = 41)
    SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId));
    SET @multiBatchSupportEnabled = (Select TRY_CAST(JSON_VALUE(ISNULL(NULLIF(Setting_Value, ''), '{}'), '$.classroomModuleConfig.multiBatchSupportForLearners') AS BIT) FROM Application_Settings WHERE Setting_Id = 44);
    SET @moduleType = (SELECT Module_Type FROM Modules WHERE Module_Id = @moduleId);

    -- Create input processing tables
    CREATE TABLE #InputUsers (
        User_Id INT,
        UserName NVARCHAR(150),
        Email NVARCHAR(150)
    );

    CREATE TABLE #AssignmentStatus (
        User_Id INT PRIMARY KEY,
        HasSpecificBatch BIT DEFAULT 0,
        HasAnyAssignment BIT DEFAULT 0
    );

    -- Populate assignment status
    INSERT INTO #AssignmentStatus (User_Id, HasSpecificBatch, HasAnyAssignment)
    SELECT 
        User_Id,
        MAX(CASE WHEN Batch_Id = @batchId THEN 1 ELSE 0 END) as HasSpecificBatch,
        1 as HasAnyAssignment
    FROM Module_Audience_Metadata 
    WHERE Module_Id = @moduleId
    GROUP BY User_Id;

    -- Handle input based on encryption setting
    IF @ColumnEncrytpionEnabled = 1 
    BEGIN
        INSERT INTO #InputUsers (User_Id)
        SELECT CAST(value AS INT) FROM OPENJSON(@userIds);
        
        -- Main query for encrypted scenario with descriptive variable names
        SELECT 
            U.User_Id as userId,
            U.User_Name AS userName,
            U.Email AS email,
            U.Display_Name AS userFullName,
            CASE
                WHEN U.User_Id IS NULL THEN @Invalid_User
                WHEN U.User_Status = @Deactivated_User THEN @Deactivated_User
                WHEN U.User_Status = @Locked_User THEN @Locked_User
                WHEN @moduleType = 4 AND ast.HasSpecificBatch = 1 THEN @User_Already_Present_In_The_Batch
                WHEN @moduleType = 4 AND @multiBatchSupportEnabled = 0 AND ast.HasAnyAssignment = 1 THEN @User_Already_Present_In_The_Module
                WHEN (@moduleType = 1 OR @moduleType = 2) AND ast.HasAnyAssignment = 1 THEN @User_Already_Present_In_The_Module
                WHEN U.User_Contexts NOT LIKE '%2%' THEN @No_Access
                WHEN @allowedUserIdsForAdminAccessCount > 0 AND U.User_Id NOT IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)) THEN @Restricted_User
                ELSE 0
            END AS reasonCode
        FROM #InputUsers inp
        LEFT JOIN Users U ON U.User_Id = inp.User_Id
        LEFT JOIN #AssignmentStatus ast ON ast.User_Id = U.User_Id
        WHERE CASE
                WHEN U.User_Id IS NULL THEN @Invalid_User
                WHEN U.User_Status = @Deactivated_User THEN @Deactivated_User
                WHEN U.User_Status = @Locked_User THEN @Locked_User
                WHEN @moduleType = 4 AND ast.HasSpecificBatch = 1 THEN @User_Already_Present_In_The_Batch
                WHEN @moduleType = 4 AND @multiBatchSupportEnabled = 0 AND ast.HasAnyAssignment = 1 THEN @User_Already_Present_In_The_Module
                WHEN (@moduleType = 1 OR @moduleType = 2) AND ast.HasAnyAssignment = 1 THEN @User_Already_Present_In_The_Module
                WHEN U.User_Contexts NOT LIKE '%2%' THEN @No_Access
                WHEN @allowedUserIdsForAdminAccessCount > 0 AND U.User_Id NOT IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)) THEN @Restricted_User
                ELSE 0
            END > 0;
    END
    ELSE 
    BEGIN
        -- Populate input for non-encrypted scenario
        INSERT INTO #InputUsers (UserName)
        SELECT value FROM OPENJSON(@userNames) WHERE value != '';
        
        INSERT INTO #InputUsers (Email)  
        SELECT value FROM OPENJSON(@emails) WHERE value != '';

        -- Main query for non-encrypted scenario with descriptive variable names
        SELECT 
            U.User_Id as userId,
            COALESCE(U.User_Name, inp.UserName) AS userName,
            COALESCE(U.Email, inp.Email) AS email,
            U.Display_Name AS userFullName,
            CASE
                WHEN U.User_Id IS NULL THEN @Invalid_User
                WHEN U.User_Status = @Deactivated_User THEN @Deactivated_User
                WHEN U.User_Status = @Locked_User THEN @Locked_User
                WHEN @moduleType = 4 AND ast.HasSpecificBatch = 1 THEN @User_Already_Present_In_The_Batch
                WHEN @moduleType = 4 AND @multiBatchSupportEnabled = 0 AND ast.HasAnyAssignment = 1 THEN @User_Already_Present_In_The_Module
                WHEN (@moduleType = 1 OR @moduleType = 2) AND ast.HasAnyAssignment = 1 THEN @User_Already_Present_In_The_Module
                WHEN U.User_Contexts NOT LIKE '%2%' THEN @No_Access
                WHEN @allowedUserIdsForAdminAccessCount > 0 AND U.User_Id NOT IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)) THEN @Restricted_User
                ELSE 0
            END AS reasonCode
        FROM #InputUsers inp
        LEFT JOIN Users U ON U.User_Name = inp.UserName OR U.Email = inp.Email
        LEFT JOIN #AssignmentStatus ast ON ast.User_Id = U.User_Id
        WHERE CASE
                WHEN U.User_Id IS NULL THEN @Invalid_User
                WHEN U.User_Status = @Deactivated_User THEN @Deactivated_User
                WHEN U.User_Status = @Locked_User THEN @Locked_User
                WHEN @moduleType = 4 AND ast.HasSpecificBatch = 1 THEN @User_Already_Present_In_The_Batch
                WHEN @moduleType = 4 AND @multiBatchSupportEnabled = 0 AND ast.HasAnyAssignment = 1 THEN @User_Already_Present_In_The_Module
                WHEN (@moduleType = 1 OR @moduleType = 2) AND ast.HasAnyAssignment = 1 THEN @User_Already_Present_In_The_Module
                WHEN U.User_Contexts NOT LIKE '%2%' THEN @No_Access
                WHEN @allowedUserIdsForAdminAccessCount > 0 AND U.User_Id NOT IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)) THEN @Restricted_User
                ELSE 0
            END > 0;
    END

    -- Cleanup
    DROP TABLE #InputUsers;
    DROP TABLE #AssignmentStatus;
END
GO
