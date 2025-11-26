/****** Object:  StoredProcedure [dbo].[UpdateUsers]    Script Date: 29-09-2025 06:55:18 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[UpdateUsers]
    @usersJson NVARCHAR(MAX),
    @isPermissionsUpdate BIT,
    @canMapSkillsToUsers BIT,
    @canUpdateSkillMapping BIT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRANSACTION;
    BEGIN TRY
	    DECLARE @currentTime DATETIME = GETUTCDATE();
		DECLARE @userLicenseUdfId INT;
        DECLARE @invalidPasswordCount INT = 0;
        DECLARE @roleName NVARCHAR(50) = '';
        DECLARE @activeUserStatus INT = 1;
        DECLARE @isCreatorEconomyEnabled BIT;
		DECLARE @permissionIdToDeleteJourney INT = 37;
		DECLARE @permissionIdToConfigAndSequenceJourney INT = 34;

		SELECT @userLicenseUdfId = 
                ISNULL(
                    JSON_VALUE(
                        JSON_QUERY(Setting_Value, '$.clientDefaults'),
                        '$.userLicenseConfig.userLicenceUdfId'
                    ), 
                    -1
                )
        FROM 
            Application_Settings
        WHERE 
            Setting_Id = 42;

	    -- Create a temporary table to track user status changes
        DECLARE @UpdatedUserStatus TABLE (User_Id INT, IsUserStatusChanged BIT);

        -- Create a temporary table to store parsed user data
        DECLARE @UserTemp TABLE (
            UserId INT,
            UserName NVARCHAR(300),
            FirstName NVARCHAR(255),
            LastName NVARCHAR(255),
            ProfileHeadline NVARCHAR(255),
            ProfileDescription NVARCHAR(MAX),
            Password NVARCHAR(1000),
            SaltString NVARCHAR(500),
            MobileNumber NVARCHAR(300),
            UserContexts NVARCHAR(100),
            Email NVARCHAR(300),
            OrganizationalMetaDataFields NVARCHAR(MAX),
            ProductPermissions NVARCHAR(MAX),
            IsPasswordUpdated BIT
        );

        INSERT INTO @UserTemp (UserId, UserName, FirstName, LastName, ProfileHeadline, ProfileDescription, Password, SaltString, MobileNumber, UserContexts, Email, OrganizationalMetaDataFields, ProductPermissions, IsPasswordUpdated)
        SELECT 
            UserId, LTRIM(RTRIM(UserName)), FirstName, LastName, ProfileHeadline, ProfileDescription, Password, SaltString, MobileNumber, UserContexts, Email, OrganizationalMetaDataFields, ProductPermissions, IsPasswordUpdated
        FROM OPENJSON(@usersJson)
        WITH (
            UserId INT '$.UserId',
            UserName NVARCHAR(300) '$.UserName',
            FirstName NVARCHAR(255) '$.FirstName',
            LastName NVARCHAR(255) '$.LastName',
            ProfileHeadline NVARCHAR(255) '$.ProfileHeadline',
            ProfileDescription NVARCHAR(MAX) '$.ProfileDescription',
            Password NVARCHAR(1000) '$.Password',
            SaltString NVARCHAR(500) '$.SaltString',
            MobileNumber NVARCHAR(300) '$.mobileNumber',
            UserContexts NVARCHAR(100) '$.contexts',
            Email NVARCHAR(300) '$.Email',
            OrganizationalMetaDataFields NVARCHAR(MAX) '$.organizationalMetaDataFields' AS JSON,
            ProductPermissions NVARCHAR(MAX) '$.productPermissions' AS JSON,
            IsPasswordUpdated BIT '$.IsPasswordUpdated'
        );

        -- Batch Update Users
        UPDATE u
        SET 
            u.Display_Name = COALESCE(NULLIF(COALESCE(t.FirstName, '') + ' ' + COALESCE(t.LastName, ''), ''), u.Display_Name),
            u.First_Name = COALESCE(NULLIF(t.FirstName, ''), u.First_Name),
            u.Last_Name = COALESCE(NULLIF(t.LastName, ''), u.Last_Name),
            u.User_Status = CASE WHEN u.User_Status = 4 THEN 1 ELSE u.User_Status END,
            u.Updated_On = @currentTime,
            u.Profile_Headline = COALESCE(NULLIF(t.ProfileHeadline, ''), u.Profile_Headline),
            u.Profile_Description = COALESCE(NULLIF(t.ProfileDescription, ''), u.Profile_Description),
            u.Password = COALESCE(NULLIF(t.Password, ''), u.Password),
            u.Salt_String = COALESCE(NULLIF(t.SaltString, ''), u.Salt_String),
            u.Email = COALESCE(NULLIF(t.Email, ''), u.Email),
            u.User_Contexts = COALESCE(NULLIF(t.UserContexts, ''), u.User_Contexts),
            u.Invalid_Password_Count = @invalidPasswordCount,
            u.Role_Name = COALESCE(NULLIF(@roleName, ''), u.Role_Name),
			u.Mobile_Number = COALESCE(NULLIF(t.MobileNumber, ''), u.Mobile_Number)
			OUTPUT inserted.User_Id, 
        CASE WHEN deleted.User_Status <> inserted.User_Status THEN 1 ELSE 0 END AS IsUserStatusChanged
        INTO @UpdatedUserStatus
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Id = t.UserId;

        -- Update password history if password is set and IsPasswordUpdated is true
        UPDATE UPH
        SET UPH.Updated_On = @currentTime
        FROM User_Password_History UPH
        INNER JOIN @UserTemp t
            ON UPH.User_Id = t.UserId
        WHERE UPH.Attribute_Updated = 'Password'
          AND t.IsPasswordUpdated = 1;

        DROP TABLE IF EXISTS #userAttributeChanges;
        DROP TABLE IF EXISTS #userAttributeChangesForCache;
        
        -- Create temporary tables to hold the results
        CREATE TABLE #userAttributeChanges (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            UpdatedOn DATETIME
        );

        CREATE TABLE #userAttributeChangesForCache (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            FieldType NVARCHAR(100),
            FieldText NVARCHAR(MAX),
            UpdatedOn DATETIME
        );

        -- Insert results into the temporary table for userAttributeChanges only when the field value is different
        INSERT INTO #userAttributeChanges (User_Id, FieldId, InitialFieldValue, NewFieldValue, UpdatedOn)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            @currentTime AS UpdatedOn
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta ON existingMeta.User_Id = u.User_Id 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE userMeta.FieldId != @userLicenseUdfId 
            AND existingMeta.Field_Value != userMeta.FieldValue;


        -- Insert results into the temporary table for userAttributeChangesForCache when fieldText exists and differs
        INSERT INTO #userAttributeChangesForCache (User_Id, FieldId, InitialFieldValue, NewFieldValue, FieldType, FieldText, UpdatedOn)
        SELECT 
            DISTINCT
            u.User_Id, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            userMeta.FieldType,
            userMeta.FieldText,
            @currentTime AS UpdatedOn
        FROM Users u
        INNER JOIN @UserTemp t ON u.User_Name = t.UserName
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue',
                FieldText NVARCHAR(MAX) '$.fieldText',
                FieldType NVARCHAR(100) '$.fieldType'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta ON existingMeta.User_Id = u.User_Id 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE userMeta.FieldId != @userLicenseUdfId
            AND existingMeta.Field_Value != userMeta.FieldValue
            AND NULLIF(userMeta.FieldText, '') IS NOT NULL;

        WITH UserMetaDataCTE AS (
            SELECT 
                DISTINCT
                t.UserId,
                userMeta.FieldId, 
                COALESCE(userMeta.FieldValue, '') AS FieldValue, 
                @currentTime AS Updated_On
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
                WITH (
                    FieldId INT '$.fieldId',
                    FieldValue NVARCHAR(MAX) '$.fieldValue'
                ) AS userMeta
            WHERE userMeta.FieldId != @userLicenseUdfId
        )

        -- Update existing records
        UPDATE target
        SET 
            target.Field_Value = source.FieldValue, 
            target.Updated_On = source.Updated_On
        FROM User_Meta_Data target
        INNER JOIN UserMetaDataCTE source
            ON target.User_Id = source.UserId 
            AND target.Field_Id = source.FieldId
        WHERE target.Field_Value != source.FieldValue;


        -- Update User Product Permissions
        IF @isPermissionsUpdate = 1
        BEGIN
            DELETE FROM User_Product_Permissions 
            WHERE User_Id IN (SELECT UserId FROM @UserTemp);

            INSERT INTO User_Product_Permissions (User_Id, User_Role_Permission_Id, Updated_On)
            SELECT 
                t.UserId,
                p.PermissionId, 
                @currentTime
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.ProductPermissions) 
                WITH (PermissionId INT '$.permissionId') AS p
            WHERE NOT EXISTS (
                SELECT 1 
                FROM Admin_User_Data_Access_Restrictions a 
                WHERE a.Admin_User_Id = t.UserId
                AND (p.PermissionId = @permissionIdToDeleteJourney OR p.PermissionId = @permissionIdToConfigAndSequenceJourney)
            );
        END;

        UPDATE up
        SET 
            up.User_Preference = JSON_MODIFY(
                ISNULL(up.User_Preference, '{}'), 
                '$.autoAssignToNewSkills', 
                @canMapSkillsToUsers
            ),
            up.Updated_On = @currentTime
        FROM User_Preference up
        INNER JOIN @UserTemp t
            ON up.User_Id = t.UserId
        WHERE @canUpdateSkillMapping = 1;

    SELECT 
        u.User_Id AS userId, 
        u.User_Name AS userName, 
        u.User_Contexts AS Contexts, 
        u.First_Name AS FirstName, 
        u.Last_Name AS LastName, 
        u.Password, 
    	u.Salt_String AS SaltString,
        u.Display_Name AS UserFullName, 
        u.User_Status AS userStatus, 
        u.Mobile_Number AS mobileNumber,
    	u.Email AS email,
    	u.Organization_Identifier AS dbPointer,
    	u.Profile_Pic AS userImage,
    	ut.OrganizationalMetaDataFields,
    	1 AS notifyUser,
    	ISNULL(usrStatus.IsUserStatusChanged, 0) AS triggerWelcomeEmail,
    	    CASE 
            WHEN EXISTS (
                SELECT 1 
                FROM #userAttributeChanges uac
                WHERE uac.User_Id = u.User_Id
            ) 
            THEN 1 ELSE 0 
        END AS isUserAttributeChanged,
        (
            SELECT 
                ua.*
            FROM #userAttributeChanges ua
            WHERE ua.User_Id = u.User_Id
            FOR JSON AUTO
        ) AS UserAttributeChanges,
        (
            SELECT 
                uac.*
            FROM #userAttributeChangesForCache uac
            WHERE uac.User_Id = u.User_Id
            FOR JSON AUTO
        ) AS UserAttributeChangesForCache
    FROM Users u
    JOIN @UserTemp ut ON u.User_Id = ut.UserId
    LEFT JOIN @UpdatedUserStatus usrStatus 
        ON u.User_Id = usrStatus.User_Id


        COMMIT;
    END TRY
    BEGIN CATCH
        IF (@@TRANCOUNT > 0)
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;

GO

