/****** Object:  StoredProcedure [dbo].[CreateUsers]    Script Date: 20-02-2025 00:27:21 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[CreateUsers]
    @usersJson NVARCHAR(MAX),
    @dbPointer NVARCHAR(255),
    @isPermissionsUpdate BIT,
	@canMapSkillsToUsers BIT,
    @canUpdateSkillMapping BIT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;
    BEGIN TRY
	    DECLARE @currentTime DATETIME = GETUTCDATE();
        DECLARE @invalidPasswordCount INT = 0;
        DECLARE @roleName NVARCHAR(5) = '';
        DECLARE @userProfileLink NVARCHAR(5) = '';
        DECLARE @tags NVARCHAR(5) = '';
        DECLARE @activeUserStatus INT = 1;
		DECLARE @permissionIdToDeleteJourney INT = 37;
		DECLARE @permissionIdToConfigAndSequenceJourney INT = 34;
		DECLARE @SYSTEM_CONFIGURATION INT = 42;
		DECLARE @userLicenseConfig NVARCHAR(500) = (
        SELECT JSON_QUERY(Setting_Value, '$.clientDefaults.userLicenseConfig')
        FROM Application_Settings
        WHERE Setting_Id = @SYSTEM_CONFIGURATION
		);
		DECLARE @lmsUdfValue NVARCHAR(10),@lxpUdfValue NVARCHAR(10),@trialUdfValue NVARCHAR(10),@nolicenseUdfValue NVARCHAR(10);
        DECLARE @remainingLMSLicense INT = 0, @remainingLXPLicense INT = 0, @remainingTrialLicense INT = 0;

		SELECT @lmsUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
		WHERE LOWER([key]) LIKE 'lms%';
		SELECT @lxpUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
		WHERE LOWER([key]) LIKE 'lxp%';
		SELECT @trialUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
		WHERE LOWER([key]) = 'trial';
		SELECT @nolicenseUdfValue = value from OPENJSON(@userLicenseConfig, '$.userLicenceUdfValues')
		WHERE LOWER([key]) = 'no_license_assigned';

        SELECT
        @remainingLMSLicense    = MAX(CASE WHEN License_Type = 'LMS' THEN [License_Procured] - [License_Consumed] END),
        @remainingLXPLicense   = MAX(CASE WHEN License_Type = 'LXP' THEN [License_Procured] - [License_Consumed] END),
        @remainingTrialLicense = MAX(CASE WHEN License_Type = 'Trial' THEN [License_Procured] - [License_Consumed] END)
        FROM Customer_License_Details;

        -- Create a table variable to hold JSON data
        DECLARE @UserTemp TABLE (
			UserId INT,
            UserName NVARCHAR(300),
            FirstName NVARCHAR(255),
            LastName NVARCHAR(255),
            CreatedBy INT,
            CreationSource NVARCHAR(255),
            ProfileHeadline NVARCHAR(255),
            ProfileDescription NVARCHAR(MAX),
            Password NVARCHAR(1000),
            SaltString NVARCHAR(500),
            MobileNumber NVARCHAR(300),
            UserContexts NVARCHAR(100),
            Email NVARCHAR(300),
            OrganizationalMetaDataFields NVARCHAR(MAX),
            ProductPermissions NVARCHAR(MAX)
        );
		-- Temp table to capture OUTPUT values
        DECLARE @InsertedUsers TABLE (
            User_Id INT,
            UserName NVARCHAR(300)
        );


        -- Insert JSON data into the table variable
        INSERT INTO @UserTemp (UserName, FirstName, LastName, CreatedBy, CreationSource, 
                               ProfileHeadline, ProfileDescription, Password, SaltString, 
                               MobileNumber, UserContexts, Email, 
                               OrganizationalMetaDataFields, ProductPermissions)
        SELECT 
            UserName, FirstName, LastName, CreatedBy, CreationSource, 
            ProfileHeadline, ProfileDescription, Password, SaltString, 
            MobileNumber, UserContexts, Email, 
            OrganizationalMetaDataFields, ProductPermissions
        FROM OPENJSON(@usersJson)
        WITH (
            UserName NVARCHAR(300) '$.UserName',
            FirstName NVARCHAR(255) '$.FirstName',
            LastName NVARCHAR(255) '$.LastName',
            CreatedBy INT '$.Created_By',
            CreationSource NVARCHAR(255) '$.Creation_Source',
            ProfileHeadline NVARCHAR(255) '$.ProfileHeadline',
            ProfileDescription NVARCHAR(MAX) '$.ProfileDescription',
            Password NVARCHAR(1000) '$.Password',
            SaltString NVARCHAR(500) '$.SaltString',
            MobileNumber NVARCHAR(300) '$.mobileNumber',
            UserContexts NVARCHAR(100) '$.contexts',
            Email NVARCHAR(300) '$.Email',
            OrganizationalMetaDataFields NVARCHAR(MAX) '$.organizationalMetaDataFields' AS JSON,
            ProductPermissions NVARCHAR(MAX) '$.productPermissions' AS JSON
        );

        -- Insert into Users using the table variable
        INSERT INTO Users (User_Name, Display_Name, First_Name, Last_Name, User_Status, Organization_Identifier, 
                           Created_On, Updated_On, Created_By, Creation_Source, 
                           Profile_Headline, Profile_Description, Password, Salt_String, Mobile_Number, Email, User_Contexts, 
                           Invalid_Password_Count, Role_Name, User_Profile_Links, Tags)
		OUTPUT INSERTED.User_Id, INSERTED.User_Name INTO @InsertedUsers(User_Id, UserName)
        SELECT 
            LTRIM(RTRIM(UserName)),
            FirstName + ' ' + LastName,
            FirstName,
            LastName,
            @activeUserStatus,
            @dbPointer,
            @currentTime,
            @currentTime,
            CreatedBy,
            CreationSource,
            ISNULL(ProfileHeadline, ''),
            ISNULL(ProfileDescription, ''),
            ISNULL(Password, ''), 
            ISNULL(SaltString, ''),
            ISNULL(MobileNumber, ''),
            ISNULL(Email, ''),
            ISNULL(UserContexts, ''),
            @invalidPasswordCount,
            @roleName,
            @userProfileLink,
        	@tags
        FROM @UserTemp;

		UPDATE ut
        SET ut.UserId = iu.User_Id
        FROM @UserTemp ut
        JOIN @InsertedUsers iu ON LTRIM(RTRIM(ut.UserName)) = iu.UserName;

        INSERT INTO User_Password_History (User_Id, Attribute_Updated, Updated_On)
        SELECT 
            UserId, 
            'Password', 
            @currentTime
        FROM @UserTemp
        WHERE Password IS NOT NULL 
          AND Password <> '';


        DROP TABLE IF EXISTS #userAttributeChangesForCache;
        CREATE TABLE #userAttributeChangesForCache (
            User_Id INT,
            FieldId INT,
            InitialFieldValue NVARCHAR(MAX),
            NewFieldValue NVARCHAR(MAX),
            FieldType NVARCHAR(100),
            FieldText NVARCHAR(MAX),
            UpdatedOn DATETIME
        );
        
        -- Get requested license type of created user

          ;WITH LicenseRequestsRankedCTE AS (
            SELECT 
                t.UserId,
                userMeta.fieldId,
                userMeta.fieldValue,
                CASE userMeta.fieldValue
                    WHEN @lmsUdfValue THEN 'LMS'
                    WHEN @lxpUdfValue THEN 'LXP'
                    WHEN @trialUdfValue THEN 'Trial'
                END AS licenseType,
                ROW_NUMBER() OVER (
                    PARTITION BY 
                        CASE userMeta.fieldValue
                            WHEN @lmsUdfValue THEN 'LMS'
                            WHEN @lxpUdfValue THEN 'LXP'
                            WHEN @trialUdfValue THEN 'Trial'
                        END
                    ORDER BY t.UserId
                ) AS rn
            FROM @UserTemp t
            CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields)
            WITH (
                 fieldId INT '$.fieldId',
                 fieldValue NVARCHAR(MAX) '$.fieldValue'
            ) userMeta
            WHERE userMeta.fieldId = CAST(JSON_VALUE(@userLicenseConfig,'$.userLicenceUdfId') AS INT)
                AND userMeta.fieldValue IN (@lmsUdfValue, @lxpUdfValue, @trialUdfValue)
            ),
            -- Get users with no License
            ExcessUsersCTE AS (
                SELECT UserId, licenseType
                FROM LicenseRequestsRankedCTE
                WHERE 
                    (licenseType = 'LMS' AND rn > @remainingLMSLicense)
                    OR (licenseType = 'LXP' AND rn > @remainingLXPLicense)
                    OR (licenseType = 'Trial' AND rn > @remainingTrialLicense)
            ),
            -- Parse metadata for users with no license and update License = 'No_license_assigned'
             ParsedFieldsCTE AS (
                    SELECT 
                        t.UserId,
                        userMeta.[key] AS JsonIndex,
                        CAST(JSON_VALUE(userMeta.value, '$.fieldId') AS INT) AS fieldId,
						CASE 
							WHEN CAST(JSON_VALUE(userMeta.value, '$.fieldId') AS INT) = CAST(JSON_VALUE(@userLicenseConfig,'$.userLicenceUdfId') AS INT) 
								 AND eu.UserId IS NOT NULL
							THEN @noLicenseUdfValue
							ELSE JSON_VALUE(userMeta.value, '$.fieldValue')
						END AS fieldValue
                    FROM @UserTemp t
                    JOIN ExcessUsersCTE eu ON t.UserId = eu.UserId
					CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) AS userMeta
                )
                -- Reconstruction metadata JSON string and updating UserTemp
                UPDATE t
                SET OrganizationalMetaDataFields = (
                    SELECT fieldId, fieldValue
                    FROM ParsedFieldsCTE pf
                    WHERE pf.UserId = t.UserId
                    FOR JSON PATH
                )
                FROM @UserTemp t
                JOIN ExcessUsersCTE eu ON t.UserId = eu.UserId;

        -- Insert User UDF details into User_Meta_Data
        INSERT INTO User_Meta_Data (User_Id, Field_Id, Field_Value, Updated_On)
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
            ) AS userMeta;

        -- Updating Customer_License_Details table with license count
		;WITH LicenseCountCTE AS (
		SELECT 
			CASE userMeta.fieldValue
				WHEN @lmsUdfValue THEN 'LMS'
				WHEN @lxpUdfValue THEN 'LXP'
				WHEN @trialUdfValue THEN 'Trial'
				WHEN @nolicenseUdfValue THEN 'No_License_Assigned'
			END AS licenseType,
			COUNT(DISTINCT t.UserId) AS userCount
		FROM @UserTemp t
		CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields)
		WITH (
			fieldId INT '$.fieldId',
			fieldValue NVARCHAR(MAX) '$.fieldValue'
		) userMeta
		WHERE userMeta.fieldId = CAST(JSON_VALUE(@userLicenseConfig,'$.userLicenceUdfId') AS INT)
			AND userMeta.fieldValue IN (@lmsUdfValue, @lxpUdfValue, @trialUdfValue, @nolicenseUdfValue)
		GROUP BY userMeta.fieldValue
		)
		UPDATE cld
		SET cld.License_Consumed = cld.License_Consumed + lc.UserCount
		FROM Customer_License_Details cld
		JOIN LicenseCountCTE lc ON lc.licenseType = cld.License_Type;

        -- Insert results into the temporary table for userAttributeChangesForCache when fieldText exists and differs
        INSERT INTO #userAttributeChangesForCache (
            User_Id, FieldId, InitialFieldValue, NewFieldValue, FieldType, FieldText, UpdatedOn
        )
        SELECT 
            DISTINCT
            t.UserId, 
            userMeta.FieldId, 
            existingMeta.Field_Value AS InitialFieldValue,
            userMeta.FieldValue AS NewFieldValue,
            userMeta.FieldType,
            userMeta.FieldText,
            @currentTime AS UpdatedOn
        FROM @UserTemp t
        CROSS APPLY OPENJSON(t.OrganizationalMetaDataFields) 
            WITH (
                FieldId INT '$.fieldId',
                FieldValue NVARCHAR(MAX) '$.fieldValue',
                FieldText NVARCHAR(MAX) '$.fieldText',
                FieldType NVARCHAR(100) '$.fieldType'
            ) AS userMeta
        JOIN User_Meta_Data existingMeta 
            ON existingMeta.User_Id = t.UserId 
            AND existingMeta.Field_Id = userMeta.FieldId
        WHERE existingMeta.Field_Value != userMeta.FieldValue
            AND NULLIF(userMeta.FieldText, '') IS NOT NULL;

        -- Update User Product Permissions
        IF @isPermissionsUpdate = 1
        BEGIN
            -- Insert new permissions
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

        INSERT INTO User_Preference
        (
            User_Id, 
            User_Preference, 
            Updated_On
        )
        SELECT 
            t.UserId,
            '{"lastLoggedInMode": 0, "viewPreference": 0, "unEnrolledModulesCumulativeTimeSpent": 0, "autoAssignToNewSkills": ' 
                + CASE 
                    WHEN @canMapSkillsToUsers = 1 THEN 'true' 
                    ELSE 'false' 
                  END + ' }',
            @currentTime
        FROM @UserTemp t


			SELECT 
                u.User_Id AS userId, 
                u.User_Name AS userName, 
                u.User_Contexts AS Contexts, 
                u.First_Name AS FirstName, 
                u.Last_Name AS LastName,
	            u.Salt_String AS SaltString,
                u.Password, 
                u.Display_Name AS UserFullName, 
                u.User_Status AS userStatus, 
                u.Mobile_Number AS mobileNumber,
	            u.Email AS email,
	            u.Organization_Identifier AS dbPointer,
	            u.Profile_Pic AS userImage,
	            ut.OrganizationalMetaDataFields,
                NULL AS UserAttributeChanges,
	            1 AS isUserCreationRequest,
	            1 AS notifyUser,
	            1 AS triggerWelcomeEmail,
                (
                    SELECT 
                        uac.*
                    FROM #userAttributeChangesForCache uac
                    WHERE uac.User_Id = u.User_Id
                    FOR JSON AUTO
                ) AS UserAttributeChangesForCache
            FROM Users u
            JOIN @UserTemp ut ON u.User_Name = ut.UserName
        COMMIT;
    END TRY
    BEGIN CATCH
        IF (@@TRANCOUNT > 0)
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;

GO