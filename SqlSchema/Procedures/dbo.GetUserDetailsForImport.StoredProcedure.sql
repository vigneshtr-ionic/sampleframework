/****** Object:  StoredProcedure [dbo].[GetUserDetailsForImport]    Script Date: 28-07-2025 02:48:01 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForImport](
    @userIds NVARCHAR(MAX),
    @adminUserId INT,
    @moduleId INT = 0,
    @filterModuleUsers BIT,
    @forAllUsers BIT = 0,
    @batchId INT = 0,
    @excludeAdminUsers BIT = 0
)
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Create temp table for user IDs
    CREATE TABLE #tblUserDetails (
        userId INT PRIMARY KEY,
        moduleId INT,
        batchId INT
    );
    
    -- Insert user IDs from parameter
    INSERT INTO #tblUserDetails (userId, moduleId, batchId) 
    SELECT CAST(value AS INT), @moduleId, @batchId 
    FROM STRING_SPLIT(@userIds, ',') 
    WHERE value != '';
    
    -- Get allowed user IDs count once
    DECLARE @allowedUserIdsForAdminAccessCount INT;
    SET @allowedUserIdsForAdminAccessCount = (
        SELECT COUNT(User_Id) 
        FROM GetAllowedUserIdsForAdminAccess(@adminUserId)
    );
    
    -- Create temp table for allowed users if needed (for performance)
    DECLARE @useAdminFilter BIT = CASE WHEN @allowedUserIdsForAdminAccessCount = 0 THEN 0 ELSE 1 END;
    
    CREATE TABLE #allowedUsers (
        User_Id INT PRIMARY KEY
    );
    
    IF @useAdminFilter = 1
    BEGIN
        INSERT INTO #allowedUsers (User_Id)
        SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId);
    END
    
    -- Main query logic
    IF (@filterModuleUsers = 1 AND @moduleId != 0)
    BEGIN
        -- Filter users who are NOT in the module audience
        SELECT DISTINCT 
            u.user_Id,
            User_Name,
            First_Name,
            Last_Name,
            Email,
            Profile_Pic,
            User_Profile_Links,
            Display_Name
        FROM users u
        INNER JOIN #tblUserDetails tud ON u.user_Id = tud.userId 
        LEFT JOIN Module_Audiences ma ON u.User_Id = ma.User_Id AND @moduleId = ma.Module_ID
        WHERE User_Status != 2 
            AND CHARINDEX('2', User_Contexts) > 0
            AND (@useAdminFilter = 0 OR EXISTS (SELECT 1 FROM #allowedUsers au WHERE au.User_Id = u.User_Id))
            AND ma.User_Id IS NULL;
    END
    ELSE IF (@batchId != 0 AND @filterModuleUsers = 0 AND @moduleId != 0)
    BEGIN
        -- Filter users who are NOT in the specific batch
        SELECT DISTINCT
            u.user_Id,
            User_Name,
            First_Name,
            Last_Name,
            Email,
            Profile_Pic,
            User_Profile_Links,
            Display_Name
        FROM users u
        INNER JOIN #tblUserDetails tud ON u.user_Id = tud.userId 
        WHERE User_Status != 2 
            AND CHARINDEX('2', User_Contexts) > 0
            AND (@useAdminFilter = 0 OR EXISTS (SELECT 1 FROM #allowedUsers au WHERE au.User_Id = u.User_Id))
            AND NOT EXISTS (
                SELECT 1 
                FROM Module_Audience_Metadata mam 
                WHERE mam.User_Id = u.User_Id 
                    AND mam.Module_Id = @moduleId 
                    AND mam.Batch_Id = @batchId
            );
    END
    ELSE IF (@forAllUsers = 1)
    BEGIN 
        SELECT DISTINCT 
            u.user_Id,
            User_Name,
            First_Name,
            Last_Name,
            Email,
            Profile_Pic,
            User_Profile_Links,
            Display_Name
        FROM users u
        INNER JOIN #tblUserDetails tud ON u.user_Id = tud.userId 
        WHERE User_Status != 2
            AND (@useAdminFilter = 0 OR EXISTS (SELECT 1 FROM #allowedUsers au WHERE au.User_Id = u.User_Id));
    END
    ELSE IF (@excludeAdminUsers = 1)
    BEGIN
        SELECT DISTINCT 
            u.user_Id,
            User_Name,
            First_Name,
            Last_Name,
            Email,
            Profile_Pic,
            User_Profile_Links,
            Display_Name
        FROM users u
        INNER JOIN #tblUserDetails tud ON u.user_Id = tud.userId 
        WHERE User_Status != 2 
            AND (CHARINDEX('2', User_Contexts) > 0 OR CHARINDEX('1', User_Contexts) > 0)
            AND (@useAdminFilter = 0 OR EXISTS (SELECT 1 FROM #allowedUsers au WHERE au.User_Id = u.User_Id));
    END
    ELSE
    BEGIN
        SELECT DISTINCT 
            u.user_Id,
            User_Name,
            First_Name,
            Last_Name,
            Email,
            Profile_Pic,
            User_Profile_Links,
            Display_Name
        FROM users u
        INNER JOIN #tblUserDetails tud ON u.user_Id = tud.userId 
        WHERE User_Status != 2 
            AND CHARINDEX('2', User_Contexts) > 0
            AND (@useAdminFilter = 0 OR EXISTS (SELECT 1 FROM #allowedUsers au WHERE au.User_Id = u.User_Id));
    END
    
    -- Clean up temp tables
    DROP TABLE #tblUserDetails;
    DROP TABLE #allowedUsers;
END
