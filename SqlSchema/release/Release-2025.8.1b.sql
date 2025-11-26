

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[RecomputeSelfPacedModuleProgressWithCompletion]
 @ModuleId INT,
 @UserId INT = NULL
AS  
BEGIN

	/**
	this procedure recomputes:
	- Learner_Module_Summary table - Completed_Activities count
	- Module_Audiences table - Percentage_Completion column using activity counts - completed / total
	- Module_Audiences table - Is_Complete column using mandatory activity counts - mandatory-completed / mandatory-total
	- Module_Audiences table - Cumulative_Time_Spent column using individual activity-level times spent
	- Module_Audiences table - Completed_on column using the info on recent activity completion date
	- E-Signature - Update the learner timestamp and check for it to complete the module if mapped
	For all users in a module
	*/
	
  DECLARE @Module_Type INT;
  SELECT  @Module_Type = Module_Type FROM Modules WHERE Module_ID = @ModuleId;

  DECLARE @Module_Status INT;
  SELECT  @Module_Status = Module_State FROM Modules WHERE Module_ID = @ModuleId;

  IF(@Module_Type = 4)
  BEGIN
		UPDATE Module_Audiences SET Last_Accessed_On = GETUTCDATE() 
		WHERE Module_ID = @ModuleId AND User_Id = @UserId;
		RETURN;
  END

  DECLARE @tblModuleActivityIds TABLE(Activity_Id INT, Is_Mandatory BIT,groupId varchar(100));
  INSERT INTO @tblModuleActivityIds
  SELECT      MAP.Activity_ID, ACT.Is_Mandatory,JSON_VALUE(Mapping_Meta_Data,'$.groupId') as groupId
  FROM        Module_Activities_Mapping MAP
  INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
  WHERE       MAP.Module_ID = @ModuleId;

  DECLARE @TotalActivitiesCount INT 
  SET @TotalActivitiesCount = 0;
  SELECT @TotalActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds

  DECLARE @MandatoryActivitiesCount INT;
  SELECT  @MandatoryActivitiesCount = COUNT(distinct groupId) FROM @tblModuleActivityIds WHERE Is_Mandatory = 1 

  IF(@TotalActivitiesCount > 0)
  BEGIN
	  
	-- Prepare this data set for user completion on activities in the module 
	-- for updating analytics tables
	DECLARE @UserActivitiesCompletionMetrics TABLE (
		User_ID INT,
		Accessed_Activities_Count INT,
		Accessed_Mandatory_Activities_Count INT,
		Activities_Total_Time_Spent_Mins INT,
		Recent_Activity_Completed_On DATETIME NULL,
		Completed_Activities_Count INT,
		Completed_Mandatory_Activities_Count INT,
		Started_On DATETIME,
		Last_Accessed_On DATETIME,
		ESignatureRequired Bit,
		AuditLogId Uniqueidentifier,
		ESignedOn DATETIME
	)
	INSERT INTO @UserActivitiesCompletionMetrics
	SELECT DISTINCT MA.User_ID,
		   ISNULL(ACT_ACCESS_DATA.Accessed_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_MANDANT_DATA.Accessed_Mandatory_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_DATA.Activities_Total_Time_Spent_Mins, 0),
		   ACT_COMP_MANDANT_DATA.Recent_Activity_Completed_On,
		   ISNULL(ACT_COMP_DATA.Completed_Activities_Count, 0),
		   ISNULL(ACT_COMP_MANDANT_DATA.Completed_Mandatory_Activities_Count, 0),
		   ACT_ACCESS_DATA.Started_On,
		   ACT_ACCESS_DATA.Last_Accessed_On,
		   ACT_E_SIGNATURE.ESignatureRequired,
		   ACT_E_SIGNATURE.AuditLogId,
		   ACT_E_SIGNATURE.SignedOn
	FROM   Module_Audiences MA
	LEFT OUTER JOIN (
		  SELECT COMP.User_Id, 
					COUNT(DISTINCT IDS.groupId) AS Completed_Activities_Count
	 	  FROM Learner_Activity_Completion COMP
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	 	  WHERE COMP.Is_Complete = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	 	  GROUP BY COMP.User_Id
	) ACT_COMP_DATA ON MA.User_Id = ACT_COMP_DATA.User_id
	LEFT OUTER JOIN (
	 	  SELECT COMP.User_Id, 
		  		 MAX(COMP.Completed_On) AS Recent_Activity_Completed_On,
				 COUNT(Distinct IDS.groupId) AS Completed_Mandatory_Activities_Count				 	  
	 	  FROM Learner_Activity_Completion COMP
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	 	  WHERE COMP.Is_Complete = 1 AND IDS.Is_Mandatory = 1
		  AND (@UserId IS NULL OR COMP.User_Id = @UserId)
	 	  GROUP BY COMP.User_Id
	) ACT_COMP_MANDANT_DATA ON MA.User_Id = ACT_COMP_MANDANT_DATA.User_id
	LEFT OUTER JOIN (
	 	  SELECT ANALS.User_Id, 
				 COUNT(Distinct IDS.groupId) AS Accessed_Mandatory_Activities_Count				 	  
	 	  FROM Learner_Activity_Analytics ANALS
	 	  INNER JOIN @tblModuleActivityIds IDS ON IDS.Activity_Id = ANALS.Activity_Id
	 	  WHERE IDS.Is_Mandatory = 1
		  AND (@UserId IS NULL OR ANALS.User_Id = @UserId)
	 	  GROUP BY ANALS.User_Id
	) ACT_ACCESS_MANDANT_DATA ON MA.User_Id = ACT_ACCESS_MANDANT_DATA.User_id
	LEFT OUTER JOIN (
			SELECT 
				ANALS.User_Id,
				COUNT(DISTINCT IDS.groupId) AS Accessed_Activities_Count,
				CASE
					WHEN SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60 = 0 THEN 1
					ELSE SUM(COALESCE(QP.Timespent/1000, ANALS.timeDiff)) / 60
				END AS Activities_Total_Time_Spent_Mins,
				MIN(ANALS.Started_On) AS Started_On,
				MAX(ANALS.Last_Accessed_On) AS Last_Accessed_On
			FROM @tblModuleActivityIds IDS  
			JOIN (
				SELECT 
					ANALS.User_Id,
					ANALS.Activity_Id,
					SUM(
						CASE 
							WHEN COMP.Is_Complete = 1 AND ANALS.End_Time > COMP.Completed_On THEN 0
							ELSE DATEDIFF(SECOND, ANALS.Start_Time, ANALS.End_Time)
						END
						) AS timeDiff,
					MIN(Start_Time) as Started_On,
					MAX(Start_Time) as Last_Accessed_On
				FROM Learner_Activity_Analytics ANALS
				LEFT JOIN Learner_Activity_Completion COMP ON 
					COMP.Activity_Id = ANALS.Activity_Id AND 
					COMP.User_Id = ANALS.User_Id
				WHERE (@UserId IS NULL OR ANALS.User_Id = @UserId)
				GROUP BY ANALS.User_Id, ANALS.Activity_Id
			) ANALS ON IDS.Activity_Id = ANALS.Activity_Id
			LEFT JOIN Quiz_Participants QP ON QP.Quiz_ID = ANALS.Activity_Id AND QP.Participant_User_Id = ANALS.User_Id
			GROUP BY ANALS.User_Id
	) ACT_ACCESS_DATA ON MA.User_Id = ACT_ACCESS_DATA.User_Id
	LEFT OUTER JOIN (
	 	  SELECT
			EL.Learner_Id AS UserId,
			CASE WHEN EL.Learner_TimeStamp is  null
			THEN CAST(1 AS BIT) 
			ELSE CAST(0 AS BIT) 
			END AS 
			ESignatureRequired,
			EL.ID AS AuditLogId ,
			EL.Learner_TimeStamp as SignedOn
			FROM 
			   E_Signature_Entity_Mappings EM
			  JOIN E_Signature_Audit_Logs EL on EL.E_Signature_Mapping_Id = EM.ID AND El.Signature_Id = EM.Signature_Id
			  JOIN Modules M on EM.Entity_Id = M.Module_ID AND EM.Entity_Type = @Module_Type AND M.Module_Type = @Module_Type
			  WHERE EM.Entity_Id = @ModuleId  AND @Module_Type = 1  
	) ACT_E_SIGNATURE ON MA.User_Id = ACT_E_SIGNATURE.UserId
	WHERE  MA.Module_ID = @ModuleId
	AND    (@UserId IS NULL OR MA.User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary
	SET    Learner_Module_Summary.Completed_Activities = ACT.Completed_Activities_Count,
           Updated_On = GETUTCDATE()
	FROM   Learner_Module_Summary
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Learner_Module_Summary.User_Id
	WHERE Learner_Module_Summary.Module_Id = @ModuleId
	AND   (@UserId IS NULL OR Learner_Module_Summary.User_Id = @UserId);


	-- IF ANY reopend occurs in any activity(quiz) we are clearing the e-signature 
	UPDATE  EA SET Learner_TimeStamp = NUll
	FROM E_Signature_Audit_Logs EA 
	JOIN @UserActivitiesCompletionMetrics ACT on ACT.User_ID = EA.Learner_Id AND EA.ID = ACT.AuditLogId
	WHERE NOT (@MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count)
	AND (@Module_Status = 2 OR @Module_Status = 4) -- 2 is Published and 4 is Re-Published 

	-- Update all MOdule_Audience Records
	-- Use @UserActivitiesCompletionMetrics to update Module_Audiences records
	UPDATE Module_Audiences
	SET Module_Audiences.Completion_Percentage = (
				CASE WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count
						THEN 100
					WHEN ACT.Completed_Mandatory_Activities_Count > 0 
						THEN 100 * (CAST (ACT.Completed_Mandatory_Activities_Count AS decimal(18,2)) / @MandatoryActivitiesCount)
					WHEN ACT.Accessed_Mandatory_Activities_Count > 0 
						THEN -- Each accessed activity gets 50% completion
							50 * (CAST (ACT.Accessed_Mandatory_Activities_Count AS decimal(18,2)) / @MandatoryActivitiesCount)
					ELSE 0
				END
	  	   ),
       	   Module_Audiences.Is_Complete = (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count 
							AND ISNULL(ACT.ESignatureRequired , 0) != 1
							THEN 1 ELSE 0
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN 1 ELSE 0
						END
				END
	  	   ),
		   Module_Audiences.Cumulative_Time_Spent = ACT.Activities_Total_Time_Spent_Mins,
		   Module_Audiences.Started_On = ACT.Started_On,
		   Module_Audiences.Last_Accessed_On =  ACT.Last_Accessed_On,
		   Module_Audiences.Completed_On = 
		   (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count 
							AND ISNULL(ACT.ESignatureRequired , 0) != 1
							THEN	 
								COALESCE(ACT.ESignedOn , ACT.Recent_Activity_Completed_On) 
							ELSE NULL
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
				END
	  	   ),
		  Module_Audiences.Audience_Metadata = (  
		  		CASE 
					WHEN (@MandatoryActivitiesCount > 0 AND @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count) 
							OR @TotalActivitiesCount <= ACT.Completed_Activities_Count
					THEN 
						CASE 
							WHEN Audience_Metadata IS NOT NULL AND CAST(JSON_VALUE(Audience_metadata, '$.isTrainerCompletion') AS BIT) = 1
								THEN Audience_Metadata
							ELSE 
								JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)) 
						END
					ELSE 
						CASE 
							WHEN (@MandatoryActivitiesCount > ACT.Completed_Mandatory_Activities_Count 
									OR @TotalActivitiesCount > ACT.Completed_Activities_Count) 
								THEN 
									JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)) 
							ELSE
								Audience_Metadata
						END
				END
		  ),
		  Module_Audiences.Average_Score = tbl.Score,
		  Module_Audiences.Pass_Percentage = tbl.PassPercentage,
	  	  Updated_On = GETUTCDATE()
	FROM   Module_Audiences
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Module_Audiences.User_Id
	LEFT JOIN 
	        (
		        SELECT
		        @ModuleId as moduleId,
		        lac.User_Id as userId,
		        AVG(Activity_Score) as Score,
		        CASE WHEN COUNT(Activity_Result) > 0 
			        THEN CAST(COUNT(case when Activity_Result = 'Pass' then 1 else null end) / CAST(COUNT(Activity_Result) as decimal(18,2)) * 100 as INT)
			        ELSE NULL
		        END as PassPercentage 
		        FROM Learner_Activity_Completion lac
		        JOIN Module_Activities_Mapping mam on lac.Activity_Id = mam.Activity_ID
		        WHERE mam.Module_ID = @ModuleId
		        GROUP BY lac.User_Id,mam.Module_ID
	        ) as tbl on tbl.moduleId = Module_Audiences.Module_ID AND Module_Audiences.User_Id = tbl.userId
	WHERE  Module_Audiences.Module_Id = @ModuleId
	AND    (@UserId IS NULL OR Module_Audiences.User_Id = @UserId);

  END

  ELSE
  BEGIN

	-- Update all MOdule_Audience Records
	UPDATE Module_Audiences
	SET    Completion_Percentage = 0,
		   Is_Complete = 0,
		   Started_On = null,
		   Last_Accessed_On = null,
		   Completed_On = NULL,
		   Cumulative_Time_Spent = 0,
		   Updated_On = GETUTCDATE(),
		   Audience_Metadata = JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT)),
		   Average_Score = NULL,
		   Pass_Percentage = NULL
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

	-- Update all Learner_Module_Summary Records
	UPDATE Learner_Module_Summary 
	SET    Completed_Activities = 0
	WHERE  Module_Id = @ModuleId
	AND    (@UserId IS NULL OR User_Id = @UserId);

  END  

END  

GO
---- End of Script 1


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
---- End of Script 2


/****** Object:  StoredProcedure [dbo].[UpdateUsers]    Script Date: 20-02-2025 11:32:48 ******/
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
---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[GetIltParticipantsAttendanceDetails]
(
    @batchId INT,
    @moduleId INT,
    @userId INT,
    @offset INT,
    @fetchCount INT,
    @orderBy NVARCHAR(100),
    @orderByType NVARCHAR(10),
    @isReport BIT = 0,
	@filterValue INT = null,
	@sessionId INT = 0,
    @totalCount INT OUTPUT
)
AS
--DROP TABLE IF EXISTS #tblModuleAttributes,#liveSessionTimeSpent,#batchDetails,#iltParticipants , #allowedUserIds , #participantActivityCount, #iltBuzzDetails,#iltParticipantLogs , #sessionParticipantDetails
BEGIN

	DECLARE @Query NVARCHAR(MAX) 
	DECLARE @allowedUserIdsForAdminAccessCount INT 
	DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX) = null
	DECLARE @isSessionAvailable BIT = 0
	DECLARE @isSurveyAvailable BIT = 0

    DECLARE @securitySettingId INT = 41
	DECLARE @systemConfig INT = 42
    DECLARE @preReadType INT = 1
    DECLARE @materialTrainingType INT = 2
    DECLARE @postReadType INT = 3
	DECLARE @moduleFeedbackType INT = 1
	DECLARE @buzzSpecificShareType INT = 6
	DECLARE @buzzPost INT = 1
	DECLARE @clientTimeZoneSetting INT =13
	DECLARE @fullDayHours INT = 8
	DECLARE @msteamD INT = 50004
	DECLARE @gameinar INT = 50002
	DECLARE @Gmeet INT = 50005
	DECLARE @manualAttendanceUpdate INT = 1
	DECLARE @marked INT = 1
    DECLARE @unMarked INT = 2
	DECLARE @timeZone NVARCHAR(MAX)
	DECLARE @isStrictSchedule BIT
	DECLARE @ModuleAttributeColumns AS NVARCHAR(MAX) = NULL;
	DECLARE @TableAttributeColumns AS NVARCHAR(MAX) = NULL;

	--DROP TABLE IF EXISTS #iltParticipants,
	--					#allowedUserIds,
	--					#participantActivityCount, 
	--					#iltBuzzDetails,
	--					#iltParticipantLogs,
	--					#sessionParticipantDetails,
	--					#batchDetails,
	--					#liveSessionTimeSpent
	--					#tblModuleAttributes


	CREATE TABLE #iltParticipants
	(
		user_Id INT,
		batch_Id INT,
		module_Id INT,
		moduleName nvarchar(max),
		moduleDescription nvarchar(max),
		isSurveyTaken INT
	)

	CREATE TABLE #allowedUserIds
	(
		user_Id INT
	)

	CREATE NONCLUSTERED INDEX idx_user_Id
	ON #allowedUserIds (user_Id);

	CREATE TABLE #participantActivityCount
	(
		user_Id INT, 
		preModuleCompletionCount INT,
		materialCompletionCount INT,
		postModuleCompletionCount INT
	)

	create table #iltBuzzDetails
	(
		user_Id INT,
		batch_Id INT,
		buzzPostId INT
	)

	CREATE TABLE #iltParticipantLogs
	(
		user_Id INT,
		batch_Id INT,
		metaInfo NVARCHAR(MAX),
		participationLog NVARCHAR(MAX),
		session_start DATETIME,
		session_end DATETIME,
	)

	CREATE TABLE #sessionParticipantDetails
	(
		user_Id INT, 
		batch_Id INT,
		module_Id INT,
		session_Id INT,
		session_name NVARCHAR(MAX),
		session_start DATETIME,
		session_end DATETIME,
		participationLog NVARCHAR(MAX)
	)

	CREATE TABLE #batchDetails
	(
		batch_Id INT,
		batch_name NVARCHAR(MAX),
		batch_cost INT,
		batch_venue NVARCHAR(MAX),
		start_Date DATETIME,
		end_date DATETIME,
		batch_Instructor_Ids NVARCHAR(300)
	)

	CREATE TABLE #liveSessionTimeSpent
	(
		userId INT,
		liveSessionId INT,
		timeSpent FLOAT
	)

	CREATE TABLE #tblModuleAttributes
	(
		Module_Id INT
	);

	DECLARE @ColumnEncrytpionEnabled AS BIT;
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value, '$.piiDataEncyrpted')
										FROM   Application_Settings
										WHERE  Setting_Id = @securitySettingId);
    
    SET @timeZone  = (select Setting_Value from Application_Settings where Setting_Id = @clientTimeZoneSetting)
	SET @isStrictSchedule = (select JSON_VALUE(Setting_Value, '$.clientDefaults.isStrictSchedule') FROM Application_Settings WHERE setting_ID = @systemConfig)

	DECLARE @sessionFilterQuery AS NVARCHAR(max);
	DECLARE @batchFilterQuery AS NVARCHAR(max);
	

	DECLARE @filter NVARCHAR(MAX) = (CASE WHEN @filterValue = @unMarked THEN @unMarked ELSE @marked END);
	DECLARE @ComparisonSymbol NVARCHAR(MAX) = (CASE WHEN @filterValue = @unMarked THEN '=' ELSE ' <= ' END);

	SET @sessionFilterQuery = ' AND (EXISTS (
                                             SELECT 1
                                             FROM OPENJSON(iltpl.participationLog, ''$.sessionParticipationLog'')
                                             WHERE iltpl.participationLog IS NOT NULL
                                             AND iltpl.participationLog <> ''''
                                             AND JSON_VALUE([value], ''$.sessionId'') = ' + CAST(@sessionId AS NVARCHAR(MAX)) + '
                                               AND JSON_VALUE([value], ''$.attendance'')  ' + @ComparisonSymbol + @filter + '
                                            ) OR (JSON_VALUE(iltpl.participationLog,''$.attendance'')  ' + @ComparisonSymbol + @filter + ' AND ( JSON_QUERY(iltpl.participationLog, ''$.sessionParticipationLog'') = JSON_QUERY(''[]'') OR
											 NOT EXISTS (
                                                 SELECT 1
                                                 FROM OPENJSON(iltpl.participationLog, ''$.sessionParticipationLog'')
                                                 WHERE JSON_VALUE([value], ''$.sessionId'') =' + CAST(@sessionId AS NVARCHAR(MAX)) + '))))';
	SET @batchFilterQuery = ' AND (iltpl.participationLog IS NOT NULL AND iltpl.participationLog <> '''') AND JSON_VALUE(iltpl.participationLog,''$.attendance'')  ' + @ComparisonSymbol + @filter + '';

	INSERT INTO #allowedUserIds
		SELECT User_Id FROM GetAllowedUserIdsForAdminAccess(@userId)

	SET @allowedUserIdsForAdminAccessCount = (SELECT TOP 1 1 FROM #allowedUserIds)

	SET @Query = N'INSERT INTO #iltParticipants
                    SELECT u.user_Id as userId,
						b.batchId, 
						ma.Module_Id,
						m.module_Name as moduleName,
						m.module_Description as moduleDescription,
						ISNULL(MAX(ea.evaluation_status), 0) as isSurveyTaken
						FROM module_Audiences ma 
						CROSS APPLY
						(
							SELECT 
								JSON_VALUE(Audience_Metadata, ''$.batchId'') AS batchId,
								JSON_VALUE(Audience_Metadata, ''$.participantMode'') as ParticipantMode
							UNION ALL
							SELECT
								batchId,
								participantMode
								FROM OPENJSON (Audience_Metadata, ''$.additionalBatches'') 
								WITH (
									batchId INT ''$.batchId'',
									participantMode  INT ''$.participantMode''
								)
						) AS b
						INNER JOIN USERS u on u.user_id = ma.user_id 
						INNER JOIN Modules m on m.module_Id =  '+cast(@moduleId as nvarchar(max)) +'
						INNER JOIN module_batches mb on mb.batch_Id = b.batchId and mb.Batch_Status <> 1 and mb.module_ID = '+ cast(@moduleId as nvarchar(max)) 
						+ IIF(@allowedUserIdsForAdminAccessCount = 1, ' INNER JOIN #allowedUserIds au ON au.user_Id = u.user_Id', '') +'
						LEFT JOIN Evaluations e ON e.Evaluation_Entity_Id = ' + cast(@moduleId as nvarchar(max)) + ' and Evaluation_Type = 1
						LEFT JOIN Evaluation_Runs er ON er.evaluation_run_entity_Id = b.batchId and e.Evaluation_Id = er.Evaluation_Id
						LEFT JOIN Evaluation_Audiences ea ON ea.evaluation_Id = er.evaluation_Id AND ea.evaluation_run_Id = er.evaluation_run_Id AND ea.Evaluatee_User_Id = ma.user_Id
						WHERE ma.module_Id = ' + cast(@moduleId as nvarchar(max)) + '
						AND ISJSON(mb.Batch_metaData) = 1 
						AND CAST(ISNULL(JSON_VALUE(mb.Batch_metaData, ''$.isNominationBatch''), 0) AS BIT) = 0 
						AND b.participantMode = 1
						AND (b.batchId = ' + cast(@batchId as nvarchar(max)) + '
						OR ' + cast(@batchId as nvarchar(max)) + ' = 0)
						GROUP BY u.user_Id,b.batchId,ma.Module_Id,m.Module_Name,m.Module_Description, '+ CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + '
						ORDER BY '+ CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + ' ' +CAST(ISNULL(@orderByType, ' ASC ') as nvarchar(10));

						IF @filterValue IS NULL
						BEGIN
						SET @Query = @Query + '
						OFFSET '+ CAST(ISNULL(@offset, 0) as nvarchar(10)) +' ROWS 
						FETCH NEXT '+ CAST(ISNULL(@fetchCount, '2000000000') as nvarchar(20))+' ROWS ONLY'
						END
	EXEC(@Query)


	INSERT INTO #participantActivityCount
		select 
			a.user_Id, 
			SUM(preModuleCompletionCount) AS preModuleCompletionCount, 
			SUM(materialCompletionCount) AS materialCompletionCount, 
			SUM(postModuleCompletionCount) AS postModuleCompletionCount
		from 
		(
			select 
				iltp.user_Id, JSON_VALUE(mam.Mapping_Meta_Data, '$.groupId') as groupId, 
				ISNULL(IIF(Mapping_Type = 1, MAX(CAST(Is_Complete as int)), 0), 0) AS preModuleCompletionCount,
				ISNULL(IIF(Mapping_Type = 2, MAX(CAST(Is_Complete as int)), 0), 0) AS materialCompletionCount,
				ISNULL(IIF(Mapping_Type = 3, MAX(CAST(Is_Complete as int)), 0), 0) AS postModuleCompletionCount
			from 
			(
				SELECT DISTINCT 
					user_id, module_Id 
				FROM #iltParticipants
			) iltp
			LEFT JOIN module_activities_mapping mam ON mam.module_Id = iltp.module_Id
			LEFT JOIN Learner_Activity_Completion lac ON lac.user_id = iltp.user_Id AND mam.activity_Id =lac.activity_Id
			GROUP BY iltp.user_Id, JSON_VALUE(mam.Mapping_Meta_Data, '$.groupId'), mam.Mapping_Type
		) a
		group by a.user_ID
 
	INSERT INTO #iltBuzzDetails
	SELECT
    iltp.user_Id,
    iltp.batch_Id,
    bpa.buzzPost_Id
    FROM #iltParticipants iltp
    JOIN BuzzPosts bp ON iltp.batch_Id = TRY_CAST(JSON_VALUE(ISNULL(NULLIF(bp.BuzzPost_MetaData,''),'{}'),'$.batchId') AS INT)
    JOIN BuzzPost_Audience bpa ON iltp.user_Id = bpa.User_Id  AND bpa.buzzpost_Id = bp.buzzPost_Id
    WHERE
        bp.BuzzPost_Type = @buzzPost
        AND bp.BuzzPost_Share_Type = @buzzSpecificShareType
        AND ISNULL(bp.BuzzPost_MetaData, '') <> ''
        AND ISJSON(bp.BuzzPost_MetaData) = 1
        AND TRY_CAST(JSON_VALUE(ISNULL(NULLIF(bp.BuzzPost_MetaData,''),'{}'), '$.batchId') AS INT) IS NOT NULL

	INSERT INTO #iltParticipantLogs
		SELECT iltp.user_ID, iltp.batch_Id,
			(SELECT
				amd.enrollmentType,
				amd.participantMode,
				amd.batchId,
				amd.viewSource
					FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
				) AS metaInfo,
			(SELECT 
				pl.batchId,
				pl.attendance,
				pl.comments,
				ISNULL(JSON_QUERY(sessionParticipationLog, '$'), '[]') as sessionParticipationLog,
				ISNULL(pl.isByQrCode, 0) as isByQrCode,
				pl.scannedOn
					FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
				) AS participationLog,
				null, null
				FROM #iltParticipants iltp
				JOIN module_audiences ma ON iltp.user_Id = ma.user_Id AND iltp.module_Id = ma.module_Id
				OUTER APPLY (
					SELECT * FROM OPENJSON(ma.audience_metaData) WITH 
						(
							enrollmentType INT,
							participantMode INT, 
							batchId INT,
							viewSource NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
					UNION
					SELECT * FROM OPENJSON(JSON_QUERY(ma.audience_metaData, '$.additionalBatches')) WITH 
						(
							enrollmentType INT,
							participantMode INT, 
							batchId INT,
							viewSource NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
				) amd
				OUTER APPLY (
					SELECT * FROM OPENJSON(ma.participation_Log) WITH 
						(
							batchId INT,
							attendance INT,
							comments NVARCHAR(MAX),
							sessionParticipationLog NVARCHAR(MAX) AS JSON,
							isByQrCode BIT,
							scannedOn NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
					UNION
					SELECT * FROM OPENJSON(JSON_Query(ma.participation_Log, '$.additionalParticipationLogs')) WITH 
						(
							batchId INT,
							attendance INT,
							comments NVARCHAR(MAX),
							sessionParticipationLog NVARCHAR(MAX) AS JSON,
							isByQrCode BIT,
							scannedOn NVARCHAR(MAX)
						)
						WHERE batchId = iltp.batch_Id
				) pl

	IF @isReport = 0
	BEGIN

        IF @offset = 0
		BEGIN
			SET @Query = N'SET @totalCount = 
							(SELECT count(1)
										FROM module_Audiences ma 
										CROSS APPLY
										(
											SELECT 
								               JSON_VALUE(Audience_Metadata, ''$.batchId'') AS batchId,
								               JSON_VALUE(Audience_Metadata, ''$.participantMode'') as participantMode
							                UNION ALL
							                SELECT
								               batchId,
								               participantMode
								               FROM OPENJSON (Audience_Metadata, ''$.additionalBatches'') 
								               WITH (
								               	batchId INT ''$.batchId'',
								               	participantMode  INT ''$.participantMode''
								               )
								        ) AS b
										INNER JOIN USERS u on u.user_id = ma.user_id  '
										+IIF(@filterValue >= 0, ' JOIN #iltParticipants iltp ON ma.user_Id = iltp.user_Id and ma.module_Id = iltp.module_Id
										JOIN #iltParticipantLogs iltpl ON iltp.user_Id = iltpl.user_Id and iltpl.batch_Id = iltp.batch_Id', '') + 
										+ IIF(@allowedUserIdsForAdminAccessCount = 1, ' INNER JOIN #allowedUserIds au ON au.user_Id = u.user_Id', '') +'
										WHERE ma.module_Id = ' + cast(@moduleId as nvarchar(max)) + '
										AND (b.batchId = ' + cast(@batchId as nvarchar(max)) + '
										AND b.participantMode = 1
										OR ' + cast(@batchId as nvarchar(max)) + ' = 0)'

			IF @filterValue IS NOT NULL
            BEGIN
              IF @sessionId > 0
                BEGIN

                 SET @Query = @Query + @sessionFilterQuery;
                END
            ELSE
            BEGIN
            SET @Query = @Query +  @batchFilterQuery
            END
            END

			SET @Query = @Query + ' )';
										
			EXEC sp_executesql @Query, N'@totalCount int out', @totalCount = @totalCount OUTPUT;

END
        SET @Query = N'SELECT u.user_Name as userName,
            u.display_name as participantName,
            iltp.user_Id as participantId,
            u.User_Status as userStatus,
            iltp.module_Id as moduleId,
            iltp.batch_Id as batchId,
            ISNULL(pac.preModuleCompletionCount, 0) as preModuleCompletionCount,
            ISNULL(pac.materialCompletionCount, 0) as materialCompletionCount,
            ISNULL(pac.postModuleCompletionCount, 0) as postModuleCompletionCount,
            iltpl.metaInfo as metaInfo,
            iltpl.participationLog as participationLog,
            iltp.isSurveyTaken,
            ibd.buzzPostId
            FROM #iltParticipants iltp
			INNER JOIN Users u on u.user_Id = iltp.user_Id
            JOIN Module_Audiences ma ON ma.user_Id = iltp.user_Id and ma.module_Id = iltp.module_Id
            JOIN #iltParticipantLogs iltpl ON iltp.user_Id = iltpl.user_Id and iltpl.batch_Id = iltp.batch_Id
            LEFT JOIN #participantActivityCount pac ON pac.user_Id = iltp.user_ID
            LEFT JOIN #iltBuzzDetails ibd on ibd.user_Id = iltp.user_Id and ibd.batch_Id = iltp.batch_Id
            WHERE 1 = 1';
	   
	        IF @filterValue IS NOT NULL
            BEGIN
              IF @sessionId > 0
                BEGIN

                 SET @Query = @Query + @sessionFilterQuery;
                END
            ELSE
            BEGIN
            SET @Query = @Query +  @batchFilterQuery
            END
            END

       
        SET @Query = @Query + ' ORDER BY '+ CAST(ISNULL(@orderBy, IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name ')) as nvarchar(100)) + ' ' +CAST(ISNULL(@orderByType, ' ASC ') as nvarchar(10));

        IF @filterValue IS NOT NULL

            SET @Query = @Query +' OFFSET '+ CAST(ISNULL(@offset, 0) as nvarchar(10)) +' ROWS
                         FETCH NEXT '+ CAST(ISNULL(@fetchCount, '2000000000') as nvarchar(20))+' ROWS ONLY'
       
        EXEC(@Query)
	END
	ELSE
	BEGIN

		SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
				+ columnName
		FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  REPLACE(Field_Name,' ','_') + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

		SELECT @ModuleAttributeColumns   =	COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
												FROM
													(SELECT DISTINCT mad.Attribute_Name
													 FROM Module_Attribute_Definitions AS mad 
													 JOIN Module_Attribute_Values AS mav 
													 ON mad.Attribute_Id = mav.Attribute_Id
													 WHERE mav.Module_Id = @moduleId
													) AS mod_attributes
		IF @ModuleAttributeColumns <> '' AND @ModuleAttributeColumns IS NOT NULL
			BEGIN
				SELECT @TableAttributeColumns =	ISNULL(@TableAttributeColumns + ', ','') + columnName
												FROM 
												(SELECT DISTINCT QUOTENAME(Attribute_Name) + ' NVARCHAR(300)' AS columnName 
												FROM Module_Attribute_Definitions AS mad 
												JOIN Module_Attribute_Values AS mav ON mad.Attribute_Id = mav.Attribute_Id
												WHERE mav.Module_Id = @moduleId) AS columnNames
										
				SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableAttributeColumns
				EXEC(@Query)

				SET @Query = 'INSERT INTO #tblModuleAttributes
								SELECT *
								FROM 
									(
									SELECT 
									mav.Module_Id,
									mad.Attribute_Name,
									mav.Attribute_Value
									FROM 
									Module_Attribute_Definitions mad
									JOIN 
									Module_Attribute_Values mav on mav.Attribute_Id = mad.Attribute_Id
									WHERE 
									mav.Module_Id = ' + CAST(@moduleId AS VARCHAR(10)) + ' 
									) AS PivotData
							PIVOT(
								MIN(Attribute_Value)
								FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
							) AS PivotResult
							'
				EXEC(@Query)
			END

		INSERT INTO #sessionParticipantDetails
			SELECT 
			iltp.user_Id,
			iltp.batch_Id,
			iltp.module_Id,
			bs.module_sessionRecord_Id,
			bs.session_name,
			bs.session_start_date,
			bs.session_end_date,
			(SELECT 
					attendance,
					comments,
					scannedOn
					FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES
			) as participationLog
			FROM 
			#iltParticipants iltp
			JOIN Batch_Sessions bs on iltp.batch_Id = bs.batch_Id and iltp.module_Id = bs.module_Id
			JOIN #iltParticipantLogs iltpl on iltp.batch_Id = iltpl.batch_Id and iltp.user_ID = iltpl.user_Id
			OUTER APPLY(
				select * from OPENJSON(JSON_QUERY(iltpl.participationLog, '$.sessionParticipationLog')) with
				(
					sessionId int,
					attendance int,
					comments nvarchar(max),
					scannedOn nvarchar(max)
				) s
				where s.sessionId = bs.Module_SessionRecord_Id or s.sessionId is null
			) a

		SET @isSessionAvailable = (select top 1 1 from #sessionParticipantDetails)
		SET @isSurveyAvailable = (SELECT top 1 1 from Evaluations where Evaluation_Entity_Id = @moduleId and Evaluation_Type = @moduleFeedbackType)
			
		IF @isSessionAvailable = 1
		BEGIN
			INSERT INTO #sessionParticipantDetails
			SELECT 
				user_Id,
				iltpl.batch_Id,
				@moduleId,
				0,null, null,null,
				participationLog
				FROM #iltParticipantLogs iltpl
				LEFT JOIN Batch_Sessions bs on iltpl.batch_Id = bs.batch_Id 
				WHERE @batchId = 0 
				AND bs.Module_SessionRecord_Id IS NULL
				AND (JSON_Query(iltpl.participationLog, '$.sessionParticipationLog') IS NULL OR JSON_Query(iltpl.participationLog, '$.sessionParticipationLog') = '[]')
		
		END

		INSERT INTO #batchDetails
			SELECT 
			mb.batch_Id,
			mb.batch_name,
			JSON_VALUE(mb.batch_metaData, '$.costperlearner') as cost,
			JSON_VALUE(mb.batch_metaData, '$.venue') as batch_venue,
			batch_start_date,
			batch_End_Date,
			'[' + STRING_AGG(u.User_Id, ',') + ']'
			FROM
			module_batches mb
			LEFT JOIN Module_Batch_Instructors mbi ON mbi.module_Id = mb.module_Id AND mbi.batch_Id = mb.batch_Id
			LEFT JOIN Users u on u.user_Id = mbi.Instructor_User_Id
			WHERE mb.module_ID = @moduleId
			GROUP BY mb.batch_Id, mb.batch_name, JSON_VALUE(mb.batch_metaData, '$.costperlearner'), JSON_VALUE(mb.batch_metaData, '$.venue'), batch_start_date, batch_End_Date
	

		

		IF @isSessionAvailable = 1 AND (select CAST(JSON_VALUE(Setting_Value, '$.clientDefaults.enableHybridClassroom') AS BIT)  FROM application_settings WHERE setting_Id  = 42) = 1
		BEGIN
			INSERT INTO #liveSessionTimeSpent
				SELECT User_Id AS userId,
					Entity_Id As liveSessionId,
					IIF((Live_Session_Provider_Type = @msteamD) OR Live_Session_Provider_Type = @gameinar, 
						ROUND(CAST(JSON_VALUE(a.Audience_Metadata, '$.sessionAttendedDuration') AS FLOAT),2), 
						ROUND(SUM(duration),2)) 
						AS timeSpent
					FROM
					(
						SELECT DISTINCT 
							lsema.User_Id, 
							lsema.Entity_Id,
							pl.startTime, 
							pl.endTime, 
							pl.duration,
							lsema.Audience_Metadata,
							lsem.Live_Session_Provider_Type
							FROM Live_Session_To_Entity_Module_Audiences lsema 
							JOIN Live_Session_To_Entity_Mappings lsem ON lsem.Entity_Id = lsema.Entity_ID
							JOIN #iltParticipants iltp ON iltp.user_Id = lsema.user_ID 
							JOIN Batch_Sessions bs ON bs.Module_SessionRecord_Id = lsem.Entity_Id AND iltp.batch_Id = bs.batch_Id
							JOIN MOOC_Partners MP on MP.Partner_Id = lsem.Live_Session_Provider_Type
							OUTER APPLY OPENJSON(JSON_QUERY(Audience_Metadata, '$.patricipationLogs'))
							WITH (
								startTime nvarchar(max) '$.startTime',
								endTime nvarchar(max) '$.endTime',
								duration float
							) pl
							WHERE lsem.Entity_Type = 1 
							AND ISJSON(Audience_Metadata) = 1
							AND 1 = (
								CASE 
									WHEN MP.Partner_Id = @Gmeet  
										 AND ISJSON(MP.Meta_Data) = 1 
										 AND CAST(JSON_VALUE(MP.Meta_Data, '$.isBasicGmeet') AS bit) = 1
									THEN 0
									WHEN MP.Partner_Id = @msteamD 
										 AND bs.Attendance_Sync_Type = @manualAttendanceUpdate
									THEN 0
									ELSE 1
								END
							)
					) a
				GROUP BY  a.User_Id, a.Entity_Id, a.Audience_Metadata, a.Live_Session_Provider_Type
		END

		DECLARE @preModuleCount INT = (SELECT COUNT(DISTINCT JSON_VALUE(mapping_meta_data, '$.groupId')) FROM module_activities_mapping WHERE module_Id = @moduleId AND mapping_type = @preReadType)
		DECLARE @materialCount INT = (SELECT COUNT(DISTINCT JSON_VALUE(mapping_meta_data, '$.groupId')) FROM module_activities_mapping WHERE module_Id = @moduleId AND mapping_type = @materialTrainingType)
		DECLARE @postModuleCount INT = (SELECT COUNT(DISTINCT JSON_VALUE(mapping_meta_data, '$.groupId')) FROM module_activities_mapping WHERE module_Id = @moduleId AND mapping_type = @postReadType)
	
	
		SET @Query = N'SELECT 
			u.user_Name AS [User ID],
			u.display_name AS [Name],
			iltp.moduleName AS [Classroom Module Name],
			iltp.moduleDescription AS [Classroom Module Description],
			CASE WHEN u.User_Status = 1 THEN ''Active'' 
				WHEN u.User_Status = 2 THEN ''Inactive'' 
				WHEN u.User_Status = 3 THEN ''Locked'' 
				WHEN u.User_Status = 4 THEN ''Guest'' 
				ELSE ''Active'' 
			END AS [User Status], '
			+ IIF(@isSessionAvailable = 1,
				'iltpl.session_name as [Session Name], 
				 iltpl.session_start as [Session Start Date],
				 iltpl.session_end as [Session End Date], ',
				'')+
			'CASE WHEN lst.timeSpent is not null 
					THEN cast(lst.timeSpent as nvarchar(10))
				WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 0 AND ' + cast(ISNULL(@isSessionAvailable, 0) as nvarchar(10)) + ' = 1
					THEN cast(dbo.GetCumulativeTimeSpentForClassroom(iltp.module_Id, iltp.batch_Id, iltp.user_Id,''' + @timeZone+''', ' +CAST(@fullDayHours as nvarchar(10))+',iltpl.session_start, iltpl.session_end,1,1) as nvarchar(10))
				WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 0
					THEN cast(dbo.GetCumulativeTimeSpentForClassroom(iltp.module_Id, iltp.batch_Id, iltp.user_Id,''' + @timeZone+''', ' +CAST(@fullDayHours as nvarchar(10))+',bd.start_Date, bd.end_date,1,1) as nvarchar(10))
				ELSE ''-'' END AS [Time Spent (mins)],
			CASE WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 0 THEN ''Present'' 
				WHEN JSON_VALUE(iltpl.participationLog,''$.attendance'') = 1 THEN ''Absent'' 
				ELSE ''Unmarked'' 
			END AS [Attendance],
			JSON_VALUE(iltpl.participationLog,''$.comments'') AS [Comments],
			JSON_VALUE(iltpl.participationLog,''$.scannedOn'') AS [QR Code Scanned On],'
			+IIF(@preModuleCount > 0, 'CASE WHEN pac.preModuleCompletionCount = 0 THEN ''Not completed'' WHEN pac.preModuleCompletionCount = '+cast(@preModuleCount as nvarchar(10))+' THEN ''Completed'' ELSE ''In Progress'' END AS [Pre-Read], ', '')+
			+IIF(@materialCount > 0, 'CASE WHEN pac.materialCompletionCount = 0 THEN ''Not completed'' WHEN pac.materialCompletionCount = '+cast(@materialCount as nvarchar(10))+' THEN ''Completed'' ELSE ''In Progress'' END AS [Training Material], ', '')+
			+IIF(@postModuleCount > 0, 'CASE WHEN pac.postModuleCompletionCount = 0 THEN ''Not completed'' WHEN pac.postModuleCompletionCount = '+cast(@postModuleCount as nvarchar(10))+' THEN ''Completed'' ELSE ''In Progress'' END AS [Post-Read], ', '')+
			+IIF(@isSurveyAvailable = 1, 'CASE WHEN iltp.isSurveyTaken > 0 THEN ''Completed'' ELSE ''Not completed'' END AS [Survey], ', '')+ 
			'CONCAT(
                bd.batch_name,
                CASE
                  WHEN bd.batch_venue <> '''' AND bd.batch_venue IS NOT NULL THEN '' - '' + bd.batch_venue
                ELSE ''''
                END
             ) AS [Batch Name],
             bd.batch_cost AS [Batch Cost],
             bd.start_Date AS [Start Date],
             bd.end_date AS [End Date],
             bd.batch_Id AS [Batch Id],
             '''' AS [Batch Instructors],
             '''' AS [Batch Instructor Ids],
			' + @UdfSummaryColumnName + '
			' + IIF((@ModuleAttributeColumns <> '' AND @ModuleAttributeColumns IS NOT NULL AND @isReport = 1), ',' + @ModuleAttributeColumns,'') + '
			FROM 
			#iltParticipants iltp
			JOIN Users u on u.user_Id = iltp.user_Id
			JOIN Module_Audiences ma ON ma.user_Id = iltp.user_Id AND ma.module_Id = iltp.module_Id '
			+ IIF(@isSessionAvailable = 1, 
				' LEFT JOIN #sessionParticipantDetails ', 
				' LEFT JOIN #iltParticipantLogs ') 
			+' iltpl ON iltp.user_Id = iltpl.user_Id AND iltpl.batch_Id = iltp.batch_Id 
			LEFT JOIN #liveSessionTimeSpent lst ON lst.liveSessionId = '+IIF(@isSessionAvailable = 1, 'iltpl.session_Id' , '0') +' AND lst.userId = iltpl.user_Id 
			JOIN #batchDetails bd ON bd.batch_ID = iltp.batch_Id 
			LEFT JOIN #participantActivityCount pac ON pac.user_Id = iltp.user_ID

			LEFT JOIN UDF_Summary us ON iltp.User_Id = us.User_Id
			' + IIF((@ModuleAttributeColumns <> '' AND @ModuleAttributeColumns IS NOT NULL AND @isReport = 1), 'LEFT JOIN #tblModuleAttributes ON ma.Module_Id = #tblModuleAttributes.Module_Id','') + '
			ORDER BY bd.batch_name asc, '+ IIF(@ColumnEncrytpionEnabled = 1, 'u.updated_on', 'u.user_name') + ' ASC'

			EXEC(@Query)
	END
END
GO

---- End of Script 4


CREATE OR ALTER FUNCTION [dbo].[GetActualTimeSpentForClassroom]
(
    @moduleId INT,
    @batchId INT,
    @userId INT
)
RETURNS INT
AS
BEGIN
    DECLARE @TotalTimeSpent INT;
    DECLARE @msteamD INT = 50004
    DECLARE @gameinar INT = 50002
    DECLARE @Gmeet INT = 50005
    DECLARE @isStrictSchedule BIT, @isBasicGmeet BIT
    DECLARE @systemConfig INT = 42
    DECLARE @manualAttendanceUpdate INT = 1;

    -- Get configuration values once
    SELECT @isStrictSchedule = JSON_VALUE(Setting_Value, '$.clientDefaults.isStrictSchedule') 
    FROM Application_Settings 
    WHERE setting_ID = @systemConfig;
    
    SELECT @isBasicGmeet = CAST(ISNULL(JSON_VALUE(Meta_Data,'$.isBasicGmeet'),0) AS BIT) 
    FROM MOOC_Partners 
    WHERE Partner_Id = @Gmeet;

    -- Calculate total time spent directly without the CTE
    SELECT @TotalTimeSpent = ISNULL(
        SUM(
           CASE
                WHEN lst.Entity_ID IS NOT NULL AND 
                     ((lsem.Live_Session_Provider_Type = @Gmeet AND @isBasicGmeet = 1) OR 
                      (lsem.Live_Session_Provider_Type = @msteamD AND bs.Attendance_Sync_Type = @manualAttendanceUpdate))
                    THEN CAST((DATEDIFF(SECOND, bs.Session_Start_Date, bs.Session_End_Date)) / 60 AS DECIMAL(18,2))
                WHEN lst.Entity_ID IS NOT NULL 
                    THEN CAST(JSON_VALUE(lst.Audience_Metadata, '$.sessionAttendedDuration') AS DECIMAL(18,2))
                WHEN bs.Module_SessionRecord_Id IS NOT NULL 
                    THEN CAST((DATEDIFF(SECOND, bs.Session_Start_Date, bs.Session_End_Date)) / 60 AS DECIMAL(18,2))
                ELSE CAST((DATEDIFF(SECOND, mb.Batch_Start_Date, mb.Batch_End_Date)) / 60 AS DECIMAL(18,2))
            END
        ),
        0
    )
    FROM Module_Batches mb
    -- Join directly with attendance tables with optimized filters
    LEFT JOIN Module_Session_Participation_Log mspl ON 
        mspl.Module_Id = @moduleId AND 
        mspl.Batch_Id = @batchId AND 
        mspl.User_Id = @userId AND 
        mspl.Attendance = 0
    LEFT JOIN Module_Participation_Log mpl ON 
        mpl.Module_Id = @moduleId AND 
        mpl.Batch_Id = @batchId AND 
        mpl.User_Id = @userId AND 
        mpl.Attendance = 0 AND
        mspl.Session_Id IS NULL
    LEFT JOIN Batch_Sessions bs ON 
        bs.Batch_id = mb.Batch_Id AND 
        mb.Module_Id = bs.Module_Id AND 
        (bs.Module_SessionRecord_Id = mspl.Session_Id OR mspl.Session_Id IS NULL)
    LEFT JOIN Live_Session_To_Entity_Mappings lsem ON 
        bs.Module_SessionRecord_Id = lsem.Entity_Id
    LEFT JOIN Live_Session_To_Entity_Module_Audiences lst ON 
        bs.Module_SessionRecord_Id = lst.Entity_ID AND 
        lst.User_Id = @userId
    WHERE
        mb.Module_Id = @moduleId AND
        mb.Batch_Id = @batchId AND
        mb.Batch_Status = 3;

    RETURN @TotalTimeSpent;
END;
GO
---- End of Script 5


CREATE OR ALTER TRIGGER [dbo].[TR_Module_Audiences_Delete]
ON [dbo].[Module_Audiences]
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Delete from Module_Audience_Metadata
    DELETE mam
    FROM [dbo].[Module_Audience_Metadata] mam
    INNER JOIN deleted d ON d.Module_ID = mam.Module_ID AND d.User_Id = mam.User_Id;
    
    -- Delete from Module_Participation_Log
    DELETE mpl
    FROM [dbo].[Module_Participation_Log] mpl
    INNER JOIN deleted d ON d.Module_ID = mpl.Module_ID AND d.User_Id = mpl.User_Id;
    
    -- Delete from Module_Session_Participation_Log
    DELETE mspl
    FROM [dbo].[Module_Session_Participation_Log] mspl
    INNER JOIN deleted d ON d.Module_ID = mspl.Module_ID AND d.User_Id = mspl.User_Id;
END;
---- End of Script 6


/****** Object:  Trigger [dbo].[TR_Module_Audiences_Insert_Update]    Script Date: 30-07-2025 02:07:54 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER TRIGGER [dbo].[TR_Module_Audiences_Insert_Update]
ON [dbo].[Module_Audiences]
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Check if this is an INSERT or if specific columns were updated
    DECLARE @IsInsert BIT = 0;
    DECLARE @IsRelevantUpdate BIT = 0;
    
    -- Check if there are any rows in inserted but not in deleted (INSERT operation)
    IF EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN
        SET @IsInsert = 1;
    END
    
    -- Check if Audience_Metadata or Participation_Log columns were updated
    IF UPDATE(Audience_Metadata) OR UPDATE(Participation_Log)
    BEGIN
        SET @IsRelevantUpdate = 1;
    END
    
    -- Exit if this is not an insert and the relevant columns weren't updated
    IF @IsInsert = 0 AND @IsRelevantUpdate = 0
    BEGIN
        RETURN;
    END;

    -- Add early exit condition for JSON validation
    IF NOT EXISTS (
        SELECT 1 FROM inserted 
        WHERE (ISJSON(Participation_Log) = 1 AND Participation_Log IS NOT NULL)
           OR (ISJSON(Audience_Metadata) = 1 AND Audience_Metadata IS NOT NULL)
    )
    BEGIN
        RETURN;
    END;

    -- Table to track which Module_ID/User_ID combinations are being processed
    DECLARE @ProcessedRecords TABLE (
        Module_ID INT,
        User_Id INT,
        ProcessAudienceMetadata BIT,
        ProcessParticipationLog BIT
    );

    -- Populate processed records table
    INSERT INTO @ProcessedRecords
    SELECT DISTINCT
        Module_ID,
        User_Id,
        CASE WHEN (@IsInsert = 1 OR UPDATE(Audience_Metadata)) AND ISJSON(Audience_Metadata) = 1 THEN 1 ELSE 0 END,
        CASE WHEN (@IsInsert = 1 OR UPDATE(Participation_Log)) AND ISJSON(Participation_Log) = 1 THEN 1 ELSE 0 END
    FROM inserted;

    -- Table variables for optimized JSON processing
    DECLARE @AudienceMetadataData TABLE (
        Module_ID INT,
        User_Id INT,
        BatchId INT,
        EnrollmentType INT,
        ParticipantMode INT,
        WebhookResponse NVARCHAR(MAX),
        RowType TINYINT -- 1=main, 2=additional
    );

    DECLARE @ParticipationLogData TABLE (
        Module_ID INT,
        User_Id INT,
        BatchId INT,
        Attendance INT,
        Comments NVARCHAR(MAX),
        ScannedOn NVARCHAR(MAX),
        IsByQrCode BIT,
        JoinUrl NVARCHAR(MAX),
        RowType TINYINT -- 1=main, 2=additional
    );

    DECLARE @SessionParticipationData TABLE (
        Module_ID INT,
        User_Id INT,
        BatchId INT,
        SessionId INT,
        Attendance INT,
        Comments NVARCHAR(MAX),
        ScannedOn NVARCHAR(MAX),
        IsByQrCode BIT,
        JoinUrl NVARCHAR(MAX),
        RowType TINYINT -- 1=main, 2=additional
    );

    -- Process Audience_Metadata JSON once and store in table variable
    IF @IsInsert = 1 OR UPDATE(Audience_Metadata)
    BEGIN
        -- Main Audience_Metadata
        INSERT INTO @AudienceMetadataData
        SELECT 
            i.Module_ID,
            i.User_Id,
            CAST(JSON_VALUE(i.Audience_Metadata, '$.batchId') AS INT),
            CAST(JSON_VALUE(i.Audience_Metadata, '$.enrollmentType') AS INT),
            CAST(JSON_VALUE(i.Audience_Metadata, '$.participantMode') AS INT),
            JSON_VALUE(i.Audience_Metadata, '$.webhookResponse'),
            1
        FROM inserted i
        WHERE ISJSON(i.Audience_Metadata) = 1 
          AND JSON_VALUE(i.Audience_Metadata, '$.batchId') IS NOT NULL;

        -- Additional Audience_Metadata batches
        INSERT INTO @AudienceMetadataData
        SELECT 
            i.Module_ID,
            i.User_Id,
            ab.batchId,
            ab.enrollmentType,
            ab.participantMode,
            ab.webhookResponse,
            2
        FROM inserted i
        CROSS APPLY OPENJSON(i.Audience_Metadata, '$.additionalBatches')
        WITH (
            enrollmentType INT '$.enrollmentType',
            participantMode INT '$.participantMode',
            batchId INT '$.batchId',
            webhookResponse NVARCHAR(MAX) '$.webhookResponse'
        ) ab
        WHERE ISJSON(i.Audience_Metadata) = 1 
          AND ab.batchId IS NOT NULL;
    END;

    -- Process Participation_Log JSON once and store in table variable
    IF @IsInsert = 1 OR UPDATE(Participation_Log)
    BEGIN
        -- Main Participation_Log
        INSERT INTO @ParticipationLogData
        SELECT 
            i.Module_ID,
            i.User_Id,
            CAST(JSON_VALUE(i.Participation_Log, '$.batchId') AS INT),
            CAST(JSON_VALUE(i.Participation_Log, '$.attendance') AS INT),
            JSON_VALUE(i.Participation_Log, '$.comments'),
            JSON_VALUE(i.Participation_Log, '$.scannedOn'),
            CAST(JSON_VALUE(i.Participation_Log, '$.isByQrCode') AS BIT),
            JSON_VALUE(i.Participation_Log, '$.joinUrl'),
            1
        FROM inserted i
        WHERE ISJSON(i.Participation_Log) = 1 
          AND JSON_VALUE(i.Participation_Log, '$.batchId') IS NOT NULL;

        -- Additional Participation_Log entries
        INSERT INTO @ParticipationLogData
        SELECT 
            i.Module_ID,
            i.User_Id,
            apl.batchId,
            apl.attendance,
            apl.comments,
            apl.scannedOn,
            apl.isByQrCode,
            apl.joinUrl,
            2
        FROM inserted i
        CROSS APPLY OPENJSON(i.Participation_Log, '$.additionalParticipationLogs')
        WITH (
            attendance INT '$.attendance',
            comments NVARCHAR(MAX) '$.comments',
            batchId INT '$.batchId',
            scannedOn NVARCHAR(MAX) '$.scannedOn',
            isByQrCode BIT '$.isByQrCode',
            joinUrl NVARCHAR(MAX) '$.joinUrl'
        ) apl
        WHERE ISJSON(i.Participation_Log) = 1 
          AND apl.batchId IS NOT NULL;

        -- Session Participation Log - Main
        INSERT INTO @SessionParticipationData
        SELECT 
            i.Module_ID,
            i.User_Id,
            CAST(JSON_VALUE(i.Participation_Log, '$.batchId') AS INT),
            sl.sessionId,
            sl.attendance,
            sl.comments,
            sl.scannedOn,
            sl.isByQrCode,
            sl.joinUrl,
            1
        FROM inserted i
        CROSS APPLY OPENJSON(JSON_QUERY(i.Participation_Log, '$.sessionParticipationLog'))
        WITH (
            attendance INT '$.attendance',
            comments NVARCHAR(MAX) '$.comments',
            sessionId INT '$.sessionId',
            scannedOn NVARCHAR(MAX) '$.scannedOn',
            isByQrCode BIT '$.isByQrCode',
            joinUrl NVARCHAR(MAX) '$.joinUrl'
        ) sl
        WHERE ISJSON(i.Participation_Log) = 1 
          AND JSON_QUERY(i.Participation_Log, '$.sessionParticipationLog') IS NOT NULL
          AND JSON_VALUE(i.Participation_Log, '$.batchId') IS NOT NULL
          AND sl.sessionId IS NOT NULL;

        -- Session Participation Log - Additional
        INSERT INTO @SessionParticipationData
        SELECT 
            i.Module_ID,
            i.User_Id,
            apl.batchId,
            sl.sessionId,
            sl.attendance,
            sl.comments,
            sl.scannedOn,
            sl.isByQrCode,
            sl.joinUrl,
            2
        FROM inserted i
        CROSS APPLY OPENJSON(i.Participation_Log, '$.additionalParticipationLogs')
        WITH (
            batchId INT '$.batchId',
            sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' AS JSON
        ) apl
        CROSS APPLY OPENJSON(apl.sessionParticipationLog)
        WITH (
            attendance INT '$.attendance',
            comments NVARCHAR(MAX) '$.comments',
            sessionId INT '$.sessionId',
            scannedOn NVARCHAR(MAX) '$.scannedOn',
            isByQrCode BIT '$.isByQrCode',
            joinUrl NVARCHAR(MAX) '$.joinUrl'
        ) sl
        WHERE ISJSON(i.Participation_Log) = 1 
          AND apl.batchId IS NOT NULL
          AND sl.sessionId IS NOT NULL;
    END;

    -- Handle Audience_Metadata with EXISTS-based deduplication and deletion support
    IF EXISTS (SELECT 1 FROM @ProcessedRecords WHERE ProcessAudienceMetadata = 1)
    BEGIN
        MERGE [dbo].[Module_Audience_Metadata] AS target
        USING (
            SELECT DISTINCT
                Module_ID, User_Id, BatchId, EnrollmentType, ParticipantMode, WebhookResponse
            FROM @AudienceMetadataData amd1
            WHERE BatchId IS NOT NULL
              AND NOT EXISTS (
                  SELECT 1 FROM @AudienceMetadataData amd2 
                  WHERE amd2.Module_ID = amd1.Module_ID
                    AND amd2.User_Id = amd1.User_Id
                    AND ISNULL(amd2.BatchId, 0) = ISNULL(amd1.BatchId, 0)
                    AND (amd2.EnrollmentType > amd1.EnrollmentType
                         OR (amd2.EnrollmentType = amd1.EnrollmentType AND amd2.ParticipantMode > amd1.ParticipantMode))
              )
        ) AS source
        ON target.Module_Id = source.Module_ID
            AND target.User_Id = source.User_Id
            AND ISNULL(target.Batch_Id, 0) = ISNULL(source.BatchId, 0)
        WHEN MATCHED THEN
            UPDATE SET
                Enrollment_Type = source.EnrollmentType,
                Participant_Mode = source.ParticipantMode,
                Webhook_Response = source.WebhookResponse,
                Updated_Date = GETDATE()
        WHEN NOT MATCHED THEN
            INSERT (Module_Id, User_Id, Batch_Id, Enrollment_Type, Participant_Mode, Webhook_Response)
            VALUES (source.Module_ID, source.User_Id, source.BatchId,
                    source.EnrollmentType, source.ParticipantMode, source.WebhookResponse)
        WHEN NOT MATCHED BY SOURCE 
            AND EXISTS (
                SELECT 1 FROM @ProcessedRecords pr 
                WHERE pr.Module_ID = target.Module_Id 
                  AND pr.User_Id = target.User_Id 
                  AND pr.ProcessAudienceMetadata = 1
            )
        THEN DELETE;
    END;

    -- Handle Participation_Log with EXISTS-based deduplication and deletion support
    IF EXISTS (SELECT 1 FROM @ProcessedRecords WHERE ProcessParticipationLog = 1)
    BEGIN
        MERGE [dbo].[Module_Participation_Log] AS target
        USING (
            SELECT DISTINCT
                Module_ID, User_Id, BatchId, Attendance, Comments, ScannedOn, IsByQrCode, JoinUrl
            FROM @ParticipationLogData pld1
            WHERE BatchId IS NOT NULL
              AND NOT EXISTS (
                  SELECT 1 FROM @ParticipationLogData pld2 
                  WHERE pld2.Module_ID = pld1.Module_ID
                    AND pld2.User_Id = pld1.User_Id
                    AND ISNULL(pld2.BatchId, 0) = ISNULL(pld1.BatchId, 0)
                    AND pld2.Attendance > pld1.Attendance
              )
        ) AS source
        ON target.Module_Id = source.Module_ID
            AND target.User_Id = source.User_Id
            AND ISNULL(target.Batch_Id, 0) = ISNULL(source.BatchId, 0)
        WHEN MATCHED THEN
            UPDATE SET
                Attendance = source.Attendance,
                Comments = source.Comments,
                Scanned_On = source.ScannedOn,
                Is_By_QR_Code = source.IsByQrCode,
                Join_Url = source.JoinUrl,
                Updated_Date = GETDATE()
        WHEN NOT MATCHED THEN
            INSERT (Module_Id, User_Id, Batch_Id, Attendance, Comments, Scanned_On, Is_By_QR_Code, Join_Url)
            VALUES (source.Module_ID, source.User_Id, source.BatchId,
                    source.Attendance, source.Comments, source.ScannedOn,
                    source.IsByQrCode, source.JoinUrl)
        WHEN NOT MATCHED BY SOURCE 
            AND EXISTS (
                SELECT 1 FROM @ProcessedRecords pr 
                WHERE pr.Module_ID = target.Module_Id 
                  AND pr.User_Id = target.User_Id 
                  AND pr.ProcessParticipationLog = 1
            )
        THEN DELETE;
    END;

    -- Handle Session Participation Log with EXISTS-based deduplication and deletion support
    IF EXISTS (SELECT 1 FROM @ProcessedRecords WHERE ProcessParticipationLog = 1)
    BEGIN
        MERGE [dbo].[Module_Session_Participation_Log] AS target
        USING (
            SELECT DISTINCT
                Module_ID, User_Id, BatchId, SessionId, Attendance, Comments, ScannedOn, IsByQrCode, JoinUrl
            FROM @SessionParticipationData spd1
            WHERE BatchId IS NOT NULL 
              AND SessionId IS NOT NULL
              AND NOT EXISTS (
                  SELECT 1 FROM @SessionParticipationData spd2 
                  WHERE spd2.Module_ID = spd1.Module_ID
                    AND spd2.User_Id = spd1.User_Id
                    AND ISNULL(spd2.BatchId, 0) = ISNULL(spd1.BatchId, 0)
                    AND ISNULL(spd2.SessionId, 0) = ISNULL(spd1.SessionId, 0)
                    AND spd2.Attendance > spd1.Attendance
              )
        ) AS source
        ON target.Module_Id = source.Module_ID
            AND target.User_Id = source.User_Id
            AND ISNULL(target.Batch_Id, 0) = ISNULL(source.BatchId, 0)
            AND ISNULL(target.Session_Id, 0) = ISNULL(source.SessionId, 0)
        WHEN MATCHED THEN
            UPDATE SET
                Attendance = source.Attendance,
                Comments = source.Comments,
                Scanned_On = source.ScannedOn,
                Is_By_QR_Code = source.IsByQrCode,
                Join_Url = source.JoinUrl,
                Updated_Date = GETDATE()
        WHEN NOT MATCHED THEN
            INSERT (Module_Id, User_Id, Batch_Id, Session_Id, Attendance, Comments, Scanned_On, Is_By_QR_Code, Join_Url)
            VALUES (source.Module_ID, source.User_Id, source.BatchId,
                    source.SessionId, source.Attendance, source.Comments, source.ScannedOn,
                    source.IsByQrCode, source.JoinUrl)
        WHEN NOT MATCHED BY SOURCE 
            AND EXISTS (
                SELECT 1 FROM @ProcessedRecords pr 
                WHERE pr.Module_ID = target.Module_Id 
                  AND pr.User_Id = target.User_Id 
                  AND pr.ProcessParticipationLog = 1
            )
        THEN DELETE;
    END;
END;
---- End of Script 7


CREATE OR ALTER VIEW [dbo].[ClassRoom_Module_Users] AS
WITH SettingValue AS (
    SELECT CAST(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') AS BIT) as ConsiderAllSessions
    FROM Application_Settings 
    WHERE Setting_Id = 44
),
SessionStats AS (
    SELECT 
        mspl.Module_Id,
        mspl.User_Id,
        mspl.Batch_Id,
        COUNT(1) as TotalParticipationRecords,
        COUNT(CASE WHEN mspl.Attendance = 0 THEN 1 END) as SessionsAttended,
        COUNT(CASE WHEN mspl.Attendance != 0 THEN 1 END) as SessionsNotAttended,
        STRING_AGG(NULLIF(Comments,''),',') as AggregatedComments,
        '[' + STRING_AGG(
            '{"attendance":' + CAST(ISNULL(Attendance, 0) AS NVARCHAR) + 
            ',"comments":"' + ISNULL(Comments, '') + 
            '","sessionId":' + CAST(ISNULL(Session_Id, 0) AS NVARCHAR) + 
            ',"scannedOn":"' + ISNULL(Scanned_On, '') + 
            '","isByQrCode":' + CAST(ISNULL(Is_By_QR_Code, 0) AS NVARCHAR) + 
            ',"joinUrl":"' + ISNULL(Join_Url, '') + '"}', ','
        ) + ']' as SessionLogJson
    FROM Module_Session_Participation_Log mspl
    GROUP BY mspl.Module_Id, mspl.User_Id, mspl.Batch_Id
),
BatchSessionCounts AS (
    SELECT 
        bs.Module_Id,
        bs.Batch_Id,
        COUNT(1) as TotalSessions
    FROM Batch_Sessions bs
    GROUP BY bs.Module_Id, bs.Batch_Id
),
EvaluationInfo AS (
    SELECT DISTINCT
        e.Evaluation_Entity_Id as Module_Id,
        e.Evaluation_Id,
        1 as HasSurvey
    FROM Evaluations e
),
SurveyAttendance AS (
    SELECT DISTINCT
        ea.Evaluator_User_Id as User_Id,
        e.Evaluation_Entity_Id as Module_Id,
        er.Evaluation_Run_Entity_Id as Batch_Id,
        1 as SurveyAttended
    FROM Evaluation_Audiences ea
    JOIN Evaluation_Runs er ON ea.Evaluation_Id = er.Evaluation_Id 
        AND ea.Evaluation_Run_Id = er.Evaluation_Run_Id
    JOIN Evaluations e ON ea.Evaluation_Id = e.Evaluation_Id
    WHERE ea.Evaluation_Status = 1
)

SELECT 
    ma.Module_Id,
    ma.User_Id,
    mb.Batch_Id,
    mb.Batch_Start_Date as batchStartDate,
    mb.Batch_End_Date as batchEndDate,
    ISNULL(mam.Participant_Mode, 0) as Batch_user_status,
    
    CASE 
        WHEN mpl.Attendance = 0 THEN 'present'
        WHEN ss.Module_Id IS NULL THEN 'absent'  -- No session participation records
        WHEN sv.ConsiderAllSessions = 0 AND ss.SessionsAttended > 0 THEN 'present'
        WHEN sv.ConsiderAllSessions = 1 AND ss.SessionsNotAttended = 0 THEN 'present'
        ELSE 'absent'
    END as Attendance_status,
    
    CASE 
        WHEN ss.Module_Id IS NULL THEN mpl.Comments
        ELSE ss.AggregatedComments
    END as Comments,
    
    -- Pre-calculated counts
    ISNULL(bsc.TotalSessions, 0) as TotalSessions,
    ISNULL(ss.SessionsAttended, 0) as SessionsAttended,
    
    ss.SessionLogJson as SessionParticipationLog,
    
    ma.Published_On as EnrolledOn,
    ISNULL(ei.HasSurvey, 0) AS isSurveyAvailable,
    ISNULL(sa.SurveyAttended, 0) AS isSurveyAttended,
    mb.Batch_Status as batchStatus

FROM module_audiences ma
INNER JOIN Modules MODULE ON MODULE.Module_ID = ma.Module_ID AND Module_Type = 4
LEFT JOIN Module_Audience_Metadata mam ON ma.Module_ID = mam.Module_Id AND ma.User_Id = mam.User_Id
LEFT JOIN Module_Participation_Log mpl ON ma.Module_ID = mpl.Module_Id AND ma.User_Id = mpl.User_Id AND mam.Batch_Id = mpl.Batch_Id
LEFT JOIN Module_Batches mb ON mam.Batch_Id = mb.Batch_Id
CROSS JOIN SettingValue sv
LEFT JOIN SessionStats ss ON ma.Module_Id = ss.Module_Id AND ma.User_Id = ss.User_Id AND mb.Batch_Id = ss.Batch_Id
LEFT JOIN BatchSessionCounts bsc ON ma.Module_Id = bsc.Module_Id AND mb.Batch_Id = bsc.Batch_Id
LEFT JOIN EvaluationInfo ei ON ma.Module_Id = ei.Module_Id
LEFT JOIN SurveyAttendance sa ON ma.Module_Id = sa.Module_Id AND ma.User_Id = sa.User_Id AND mb.Batch_Id = sa.Batch_Id;
---- End of Script 8


/****** Object:  StoredProcedure [dbo].[GetAssessmentPendingFeedbackCount]    Script Date: 03/04/2023 10:45:56 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetAssessmentPendingFeedbackCount]
(
	@EvaluatorId INT
)
AS
BEGIN  
    SELECT 
        COUNT(DISTINCT ass.Assignment_Id)
    FROM Assignments ass 
    JOIN Assignment_Participants ap ON ass.Assignment_Id = ap.Assignment_Id
    JOIN Assignment_Participants_Metadata apm ON ap.Assignment_Id = apm.Assignment_Id 
                                            AND ap.Participant_User_Id = apm.Participant_User_Id
    WHERE ISJSON(ass.Grading_Settings) = 1
    AND CAST(JSON_VALUE(ass.Grading_Settings, N'$.allowGrading') AS BIT) = 1
    AND apm.Evaluator_Id = @EvaluatorId
    AND apm.Is_Evaluated = 0
    AND ap.Participant_Status > 1  
END
GO
---- End of Script 9


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentAnalytics]
	@assignmentIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@adminUserId INT,
	@offSet INT = 0,
	@rowCount INT = 100,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@participantStatus INT = 10,
	@isReport BIT = 0,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@searchText NVARCHAR(150) = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
AS
BEGIN

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

CREATE TABLE #tblActivityIds
(
  Activity_ID INT
);

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@assignmentIds,',');

	DECLARE @Query AS NVARCHAR(MAX);

	CREATE TABLE #tblGradings
	(
	  assignmentId INT,
	  totalGrading decimal(18,2)
	);

	DECLARE @moduleId INT 
	SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = (Select top 1 Activity_ID from #tblActivityIds));

	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)
	DECLARE @isSubAdmin BIT = 0;
	DECLARE @isFilterApplied BIT = 0;

	
	IF EXISTS(SELECT * FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id  = @adminUserId)
	BEGIN
		SET @isSubAdmin = 1
	END

	IF (@isSubAdmin = 1 OR 
		(@firstName IS NOT NULL OR 
		@lastName IS NOT NULL OR 
		@userNameForEncryption IS NOT NULL OR 
		@emailForEncryption IS NOT NULL OR 
		@searchStringForEncryption IS NOT NULL OR 
		@userName IS NOT NULL OR 
		@email IS NOT NULL OR 
		@searchText IS NOT NULL OR 
		@udfFilterJson IS NOT NULL)
		)
	BEGIN
		SET @isFilterApplied = 1
	END


	IF (@isFilterApplied = 1)
		BEGIN
		IF (ISNULL(@columnEncrytpionEnabled, 0) = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
			EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,null
		END
		ELSE
		BEGIN		
			insert into #tblFilteredUserIds
			EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,null,null,@searchText,null,null,null
		END
	END

	CREATE TABLE #tblUserIds ( UserId INT, DisplayName NVARCHAR(MAX), UpdatedOn Datetime )

	Declare @participationStatusFilter nvarchar(max)
	SET @participationStatusFilter= ''
	IF @participantStatus <> 10  AND @participantStatus <> 0 
	BEGIN
        SET @participationStatusFilter ='INNER Join 
										(SELECT Participant_User_Id as User_Id  FROM Assignment_Participants a 
										JOIN #tblActivityIds t ON a.Assignment_Id = t.Activity_ID
										LEFT JOIN Learner_Activity_Completion lac ON lac.Activity_ID = t.Activity_ID
										WHERE Participant_Status =  '+ cast(@participantStatus as nvarchar(20)) +' OR lac.Activity_Score is not null ) as US
										ON Module_Audiences.User_Id = US.User_Id
										' 						
	END

	Declare @paginatedQuery nvarchar(max)
	Set @paginatedQuery = '	INSERT INTO #tblUserIds  
							SELECT DISTINCT Module_Audiences.User_Id,' + IIF ('true' = @ColumnEncrytpionEnabled, 'null', ' U.Display_Name') + ',U.Updated_On
							FROM Module_Audiences 
							'+@participationStatusFilter +'
							'+IIF((@isFilterApplied = 1), 'INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Module_Audiences.User_Id','') +'
							Inner Join Users U on Module_Audiences.User_Id= U.User_Id
							WHERE Module_ID = ' + cast(@moduleId as nvarchar(20)) +''
							+case when @isPaginated = 1
							then
							+' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' U.Updated_On',' U.Display_Name') 
							+' OFFSET '+cast(@offSet as nvarchar(20))+' ROWS 
							FETCH NEXT '+cast(@rowCount as nvarchar(20))+' ROWS ONLY
							'
							else ' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' U.Updated_On',' U.Display_Name') end
							+
							'
	'

	EXEC(@paginatedQuery)

	CREATE TABLE #tblTotalUserInModule
	(
		User_Id INT
	)
	DECLARE @totalUserQuery nvarchar(max)
	SET @totalUserQuery='	INSERT INTO #tblTotalUserInModule
							SELECT DISTINCT m.User_Id AS User_Id
							FROM Module_Audiences m
							'+IIF((@isFilterApplied = 1),'INNER JOIN #tblFilteredUserIds f  ON m.User_Id = f.User_Id' ,'')+'
							WHERE Module_ID=  '+cast(@moduleId as nvarchar(20)) +''


	EXEC(@totalUserQuery)

	DECLARE @ColumnName AS NVARCHAR(MAX)
	DECLARE @TableColumns AS NVARCHAR(MAX)


	SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
			+ QUOTENAME(Field_Name)
	FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


	SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
			+ columnName
	FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

	CREATE TABLE #tblUserDetails
	(
	User_Id INT,
	User_Status INT
	)
	SET @Query = 'ALTER TABLE #tblUserDetails ADD ' + @TableColumns
	EXEC(@Query)
	
	SET @Query =
	N'
	insert into #tblUserDetails
	select * from
	(
	select 
	Users.User_Id,	
	User_Status,
	Organisation_Meta_Data_Definitions.Field_Name as fieldName,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	from Users
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	) as sourcetable
	PIVOT 
	(
	MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable
	'
	EXEC(@Query)


INSERT INTO #tblGradings
		select Assignment_Id,SUM(cast(ROUND(maxPoint,2) as decimal(18,2))) from Assignments 
		JOIN #tblActivityIds on Assignment_Id = #tblActivityIds.Activity_ID	
		CROSS APPLY
		OPENJSON(Grading_Settings,'$.grades')
		WITH
		(
			maxPoint VARCHAR(10) '$.maxPoint'
		)
		where 
		Grading_Settings is not null and
		Grading_Settings <> '' and
		ISJSON(Grading_Settings) > 0 and
		ISNULL(maxPoint,'') <> '' 
		group by Assignment_Id


	CREATE TABLE #tblAssignmentUserScores
	(
		User_Id int,
		Assignment_Id INT,
		Total_Score decimal(18,2),
		User_Score decimal(18,2),
		Participant_Status int
	)

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	User_Id as User_Id,
	Assignment_Scores_View.Activity_Id as Assignment_Id,
	(select top 1 totalGrading from #tblGradings where assignmentId = Assignment_Scores_View.Activity_Id) as Total_Score,
	Avg_Score as User_Score,
	CASE WHEN Avg_Score IS NOT NULL THEN 4 ELSE Participant_Status END as Participant_Status
	from Assignment_Scores_View 
	JOIN #tblActivityIds on Assignment_Scores_View.Activity_Id = #tblActivityIds.Activity_ID

	INSERT INTO #tblAssignmentUserScores
	SELECT 
	UserId as User_Id,
	Assignment_Id,
	(select top 1 totalGrading from #tblGradings Where assignmentId = Assignment_Id) as Total_Score,
	NULL as User_Score,
	0 as Participant_Status
	FROM #tblUserIds 
	left join #tblAssignmentUserScores ON #tblUserIds.UserId = #tblAssignmentUserScores.User_Id
	WHERE #tblAssignmentUserScores.User_Id IS NULL

	CREATE TABLE #tblTotalParticipants
	(
	User_Id int,
	Participant_Status int
	)

	INSERT INTO #tblTotalParticipants
	SELECT 
	distinct Participant_User_Id as User_Id,
	CASE WHEN Activity_Score IS NOT NULL THEN 4 ELSE Participant_Status END as Participant_Status
	from Assignment_Participants ap
	JOIN #tblActivityIds ac on ap.Assignment_Id = ac.Activity_ID
	LEFT JOIN Learner_Activity_Completion lac on lac.User_Id = ap.Participant_User_Id and lac.Activity_Id =  ac.Activity_ID

	INSERT INTO #tblTotalParticipants
	SELECT 
	u.User_Id as User_Id,
	0 as Participant_Status
	FROM #tblTotalUserInModule u
	left join #tblTotalParticipants tp ON u.User_Id = tp.User_Id
	WHERE tp.User_Id IS NULL

	DECLARE @filterQuery NVARCHAR(MAX) 
	SET @filterQuery = '';
	IF @participantStatus = 10
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblTotalUserInModule)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblTotalParticipants where Participant_Status =  @participantStatus)
		SET @filterQuery = ' where Participant_Status = '+cast(@participantStatus as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) 
	SET @aliasForUserFullName = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) 
	SET @aliasForUserName = case when @isReport = 1 then '[User Id]' else '[User Name]' end

	--Mark Score as NULL if not completed--
	DECLARE @activityId int = (select top 1 Activity_ID from #tblActivityIds)
	DECLARE @minEvaluators INT = 1;
	DECLARE @passPercentage INT = 0;
	DECLARE @isPassNeeded BIT = 0;
	DECLARE @evaluatorType INT = 0;

	;WITH activityMetaInformation AS
	(
		SELECT 
			ami.passPercentage AS passPercentage,
			ami.isPassNeeded AS isPassNeeded,
			ami.minEvaluatorCount AS minEvaluators,
			ami.evaluatorType AS evaluatorType
		FROM Activities
		CROSS APPLY OPENJSON(Activity_Meta_Information) 
		WITH (
			passPercentage INT,
			isPassNeeded BIT,
			minEvaluatorCount INT,
			evaluatorType INT
		) ami
		WHERE Activity_ID = @activityId
		AND ISJSON(Activity_Meta_Information) = 1
	)
	SELECT 
		@minEvaluators = minEvaluators,
		@passPercentage = passPercentage,
		@isPassNeeded = isPassNeeded,
		@evaluatorType = evaluatorType
	FROM activityMetaInformation;


	IF (@isPassNeeded=1)
	BEGIN
		CREATE TABLE #gradedByEvaluators (User_Id int, Total_Evaluations INT, Graded_Evaluations INT)
		
		INSERT INTO #gradedByEvaluators
		SELECT 
			ap.Participant_User_Id,
			COUNT(apm.Evaluator_Id) AS Total_Evaluations,
			SUM(CASE WHEN apm.Is_Evaluated = 1 THEN 1 ELSE 0 END) AS Graded_Evaluations
		FROM Assignment_Participants ap
		LEFT JOIN Assignment_Participants_Metadata apm ON ap.Assignment_Id = apm.Assignment_Id AND ap.Participant_User_Id = apm.Participant_User_Id
		WHERE ap.Assignment_Id = @activityId
		GROUP BY ap.Participant_User_Id;

		UPDATE A
			SET A.User_Score = NULL
		FROM #tblAssignmentUserScores A
		JOIN #gradedByEvaluators G ON A.User_Id = G.User_Id
		WHERE (G.Graded_Evaluations < @minEvaluators AND G.Graded_Evaluations <> G.Total_Evaluations)
		AND @evaluatorType = 0 -- specific people

	END
	SET @Query = 
	N'	
	select 
	participantUserDetails.Display_Name as '+@aliasForUserFullName+',
	participantUserDetails.User_Name as '+@aliasForUserName+',
	'+case when @isReport = 0
	then
	'participantUser.User_Id,'
	else  '' end +'
	participantUserDetails.Email as [User Email],
	Total_Score as [Total Score],
	case when Participant_Status = 3 then null else User_Score end as [User Score],
	case when User_Score is not null then cast((User_Score/Total_Score*100) as decimal(18,2)) else null end as [Score Percentage],
	'+case when @passPercentage > 0
	then+
		'case when User_Score is not null then 
		case when cast((User_Score/Total_Score*100) as int)>='+CAST(@passPercentage AS varchar)+' then ''PASS''
		else ''FAIL'' end
		else null end'
	else  +
		' case when User_Score is not null then
		''PASS''
		else null end' end +' as [Result],'+
	' case when User_Score is not null then (select count(Attempt_Number)+1 from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id)
	else null end
	as [AttemptCount],
	case when Participant_Status = 0 then
	''Not Started''
	when Participant_Status = 1 then
	''In Progress''
	when Participant_Status IN(2,3) then
	''Submitted and Not Graded''
	when Participant_Status = 4 then
	''Submitted and Graded'' else
		null
	end as [Participant Status],
	Module_Audiences.Published_On as [Enrolled On],
	case when Participant_Status != 0 then
	(
		SELECT MIN(Start_Time) from Learner_Activity_Analytics where Activity_Id IN ('+ @assignmentIds +') and USER_ID = #tblAssignmentUserScores.User_Id
	)else
		null
	end as [Started On],
	(select count(Attempt_Number) from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id) as [ReattemptCount],
	Learner_Activity_Completion.Completed_On as [Completed On],
	'+ @ColumnName + '
	from #tblAssignmentUserScores 
	LEFT JOIN Module_Audiences on #tblAssignmentUserScores.User_Id = Module_Audiences.User_Id and Module_Audiences.Module_ID = '+ (cast( @moduleId as varchar(10))) +'
	LEFT JOIN Learner_Activity_Completion on #tblAssignmentUserScores.User_Id = Learner_Activity_Completion.User_Id and Learner_Activity_Completion.Activity_Id IN ('+ @assignmentIds +')
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = #tblAssignmentUserScores.User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id 
	'+@filterQuery + 
	''

	EXEC(@Query)

END
GO
---- End of Script 10


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentFeedbackList]
    @EvaluatorId INT,
    @offset INT,
    @fetchCount INT,  
    @searchText NVARCHAR(MAX),
    @orderBy NVARCHAR(MAX),
    @orderByType NVARCHAR(MAX),
    @isHistory BIT
AS
BEGIN

SET @searchText =  REPLACE(@searchText,'''','''''')

--DROP TABLE IF EXISTS #tblAssessmentDetails

CREATE TABLE #tblAssessmentDetails
(
    assessmentId INT,
    assessmentName NVARCHAR(MAX),
    moduleName NVARCHAR(MAX),
    reporteesEvaluated INT,
    reporteesAttempted INT
)

INSERT INTO #tblAssessmentDetails
SELECT 
    ass.Assignment_Id AS assessmentId,
    a.Activity_Name as assessmentName,
    m.Module_Name AS moduleName,
    COUNT(CASE WHEN apm.Is_Evaluated = 1 THEN 1 END) AS reporteesEvaluated,
    COUNT(ap.Participant_User_Id) AS reporteesAttempted
FROM Assignments ass 
JOIN Activities a ON a.Activity_Id = ass.Assignment_Id
JOIN Assignment_Participants ap ON ass.Assignment_Id = ap.Assignment_Id
JOIN Module_Activities_Mapping mam ON mam.Activity_ID = ap.Assignment_Id
JOIN Modules m ON m.Module_ID = mam.Module_ID
JOIN Assignment_Participants_Metadata apm ON ap.Assignment_Id = apm.Assignment_Id 
                                        AND ap.Participant_User_Id = apm.Participant_User_Id
WHERE ISJSON(ass.Grading_Settings) = 1
AND CAST(JSON_VALUE(ass.Grading_Settings,N'$.allowGrading') AS BIT) = 1
AND apm.Evaluator_Id = @EvaluatorId
AND a.Activity_Type_Id = 2 
AND ap.Participant_Status > 1
GROUP BY ass.Assignment_Id, m.Module_Name, a.Activity_Name

IF @isHistory = 0 
BEGIN
    SELECT COUNT(1)
    FROM #tblAssessmentDetails tad
    where reporteesAttempted > reporteesEvaluated
    AND (@searchText IS NULL OR assessmentName LIKE '%'+@searchText+'%')

    DECLARE @feedbackQuery NVARCHAR(MAX)='SELECT 
        assessmentId,
        assessmentName,
        moduleName,
        reporteesAttempted,
        reporteesEvaluated
    FROM #tblAssessmentDetails tad
    where reporteesAttempted > reporteesEvaluated
    '+IIF(@searchText IS NULL,' ','AND assessmentName LIKE ''%'+ISNULL(@searchText, '')+'%''')+'
    GROUP BY assessmentId,assessmentName,moduleName,reporteesAttempted,reporteesEvaluated
    ORDER BY ' + @orderBy + ' ' + ISNULL(@orderByType,'ASC ') + '
    OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
    FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
    '

    EXEC (@feedbackQuery)
END  
ELSE
BEGIN
    SELECT COUNT(1)
    FROM #tblAssessmentDetails tad
    where reporteesAttempted = reporteesEvaluated
    AND (@searchText IS NULL OR assessmentName LIKE '%'+@searchText+'%')

    DECLARE @historyQuery NVARCHAR(MAX)='SELECT 
        assessmentId,
        assessmentName,
        moduleName,
        reporteesAttempted,
        reporteesEvaluated,
        max(apm.Updated_On) as lastEvaluatedOn
    FROM #tblAssessmentDetails tad
    JOIN Assignment_Participants_Metadata apm ON apm.Assignment_Id = tad.assessmentId
    JOIN Question_Collection qc ON qc.Question_Context_Id = tad.assessmentId
    JOIN Question_User_Responses qur ON qur.Question_Id = qc.Question_Id
    where reporteesAttempted = reporteesEvaluated
    AND apm.Evaluator_Id = '+CAST(@EvaluatorId AS VARCHAR(10))+'
    '+IIF(@searchText IS NULL,' ','AND assessmentName LIKE ''%'+ISNULL(@searchText, '')+'%''')+'
    GROUP BY assessmentId,assessmentName,moduleName,reporteesAttempted,reporteesEvaluated
    ORDER BY ' + @orderBy + ' ' + ISNULL(@orderByType,'ASC ') + '
    OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
    FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
    '

    EXEC (@historyQuery)
END

END

GO
---- End of Script 11


-- =======================================================
-- Create Stored Procedure Template for Azure SQL Database
-- =======================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Author:      <Author, , Name>
-- Create Date: <Create Date, , >
-- Description: <Description, , >
-- =============================================


CREATE OR ALTER PROCEDURE [dbo].[GetDetailedFeedback]
(
	@AssignmentId INT,
	@EvaluatorId INT,
	@byUser BIT,
    @searchText NVARCHAR (150),
    @searchTextEncrypted NVARCHAR(150),
	@offset INT, 
	@limit INT, 
	@orderBy NVARCHAR (50), 
	@orderByType NVARCHAR (4)
)
AS
BEGIN
	DECLARE @moduleId INT = (
		SELECT 
			Module_Id 
		FROM Module_Activities_Mapping 
		WHERE Activity_ID = @AssignmentId
	)


	 --DROP TABLE IF EXISTS #tblAllowedUserIds,
 	-- 					 	#tblAssignmentUsersMapping,
	 --						#tblByUsersMapping,
	 --						#tblAssignmentUserQuestionGradedBy,
	 --						#tblAssignmentUserGradedByEvaluator,
	 --				    	#tblQuestionUserMapping,
	 --						#tblQuestionDefinitions,
	 --				    	#tblQuestionName,
	 --						#tblByQuestionMapping

	DECLARE @Security_Settings INT = 41;

	SET @searchText =  REPLACE(@searchText,'''','''''')


	DECLARE @ColumnEncryptionEnabled AS BIT = (	SELECT 
													CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
												FROM Application_Settings
												WHERE Setting_Id = @Security_Settings );
	CREATE TABLE #tblAllowedUserIds
	(
		UserId INT
	);

	CREATE TABLE #tblAssignmentUsersMapping
	(
		UserId INT,
		UserName NVARCHAR(MAX),
		ProfilePic NVARCHAR(MAX),
		ReattemptCount INT,
		EnrolledOn DateTime
	);

	CREATE TABLE #tblByUsersMapping
	(
		UserId INT,
		UserName NVARCHAR(MAX),
		ProfilePic NVARCHAR(MAX),
		ReattemptCount INT,
		EnrolledOn DateTime,
		CompletionStatus INT
	);

	CREATE TABLE #tblAssignmentUserQuestionGradedBy
	(
		QuestionId INT,
		UserId INT,
		GradedBy NVARCHAR(MAX),
		UpdatedOn DateTime
	);

	CREATE TABLE #tblAssignmentUserGradedByEvaluator
	(
		UserId INT,
		GradedBy NVARCHAR(MAX)
	);

	CREATE TABLE #tblQuestionUserMapping
	(
		QuestionId INT, 
		LearnerAttempted INT, 
		ReporteesEvaluated INT
	);


	CREATE TABLE #tblQuestionDefinitions
	(
		QuestionId INT, 
		QuestionDefinition NVARCHAR(MAX)
	);

	CREATE TABLE #tblQuestionName
	(
		questionId INT, 
		questionName NVARCHAR(MAX)
	);

	CREATE TABLE #tblByQuestionMapping
	(
		QuestionId INT, 
		QuestionName NVARCHAR(MAX), 
		LearnerAttempted INT, 
		ReporteesEvaluated INT
	);

	INSERT INTO #tblAllowedUserIds
		SELECT 
			User_Id 
		FROM dbo.GetAllowedUserIdsForAdminAccess(@EvaluatorId)

	DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(1) FROM #tblAllowedUserIds)

	DECLARE @userMappingQuery  NVARCHAR(MAX) = N'WITH MaxAttempts AS (
			SELECT
				ap.Participant_User_Id,
				ISNULL(MAX(app.Attempt_Number),0) AS MaxAttemptNumber
			FROM Assignment_Participants ap
			LEFT JOIN Assignment_Participants_Past_Attempts app 
				ON ap.Assignment_Id = app.Assignment_Id 
				AND ap.Participant_User_Id = app.Participant_User_Id
			WHERE ap.Assignment_id = ' + CAST(@AssignmentId AS NVARCHAR(20)) + '
			GROUP BY ap.Participant_User_Id
		)
		SELECT
			u.User_Id AS UserId,
			u.Display_Name AS UserName,
			u.Profile_Pic AS ProfilePic,
			mat.MaxAttemptNumber,
			ma.Published_On AS EnrolledOn
		FROM Users u
		JOIN Assignment_Participants ap ON ap.Participant_User_Id =  u.User_id
		'+ IIF(@allowedUserIdsForAdminAccessCount > 0,N' JOIN #tblAllowedUserIds aui ON ap.Participant_User_Id = aui.UserId ',' ') +'
		JOIN MaxAttempts mat ON mat.Participant_User_Id = ap.Participant_User_Id
		JOIN Module_Audiences ma ON ma.Module_Id = '+ CAST(@moduleId AS NVARCHAR(20)) +' AND ap.Participant_User_Id = ma.User_Id
		JOIN Assignment_Participants_Metadata apm ON apm.Assignment_Id = ap.Assignment_Id AND apm.Participant_User_Id = ap.Participant_User_Id
		WHERE ap.Assignment_id = '+ CAST(@AssignmentId AS NVARCHAR(20)) +'
		AND ap.Participant_Status > 1
		AND apm.Evaluator_Id = '+ CAST(@evaluatorId AS NVARCHAR(20)) +'
		'+ IIF( @byUser = 1 , ' AND apm.Is_Evaluated = 0  ', '  ')+''  

	INSERT INTO #tblAssignmentUsersMapping
		EXEC(@userMappingQuery)

	INSERT INTO #tblAssignmentUserQuestionGradedBy
		SELECT 
			q.Question_Id AS QuestionId,
			q.User_Id AS UserId,
			additionalEvaluations.gradedByUserId AS GradedBy,
			MAX(q.Updated_On) AS UpdatedOn 
		FROM Question_User_Responses q
		JOIN Question_Collection qc ON qc.Question_Id = q.Question_Id
		JOIN #tblAssignmentUsersMapping tum on tum.UserId = q.User_Id
		OUTER APPLY   
		(
			SELECT gradedByUserId FROM OPENJSON
			(
				IIF(
					ISNULL(q.User_Response_MetaData, '') = '',
					'{}',
					IIF(
						ISJSON(q.User_Response_MetaData) = 1,
						q.User_Response_MetaData
						, '{}'
						)
					), 
				N'$.additionalEvaluations'
			)
			WITH 
			(
				gradedByUserId INT
			)
			UNION
			SELECT JSON_VALUE(
								IIF(ISJSON(q.User_Response_MetaData) = 1,
									q.User_Response_MetaData,
									'{}'
									)
								,'$.gradedByUserId'
							)
		) AS additionalEvaluations
		WHERE qc.Question_Context_Id = @AssignmentId
		GROUP BY q.Question_Id,q.User_Id, additionalEvaluations.gradedByUserId


	
	INSERT INTO #tblAssignmentUserGradedByEvaluator
		SELECT 
			UserId AS UserId,
			'['+STRING_AGG(GradedBy,',')+']' AS GradedBy
		FROM #tblAssignmentUserQuestionGradedBy
		Where GradedBy = @EvaluatorId
		GROUP BY UserId

	INSERT INTO #tblByUsersMapping
	SELECT 
		tum.UserId AS UserId,
		UserName,
		ProfilePic,
		ReattemptCount,
		EnrolledOn,
		CASE WHEN GradedBy IS NOT NULL THEN 4 ELSE 2 END AS CompletionStatus
	FROM #tblAssignmentUsersMapping tum
	LEFT JOIN #tblAssignmentUserGradedByEvaluator tag ON tum.UserId = tag.UserId

	INSERT INTO #tblQuestionUserMapping
	SELECT 
		a.QuestionId as questionId,
		Count(DISTINCT UserId) as learnerAttempted,
		(
			SELECT 
				COUNT(UserId) 
			FROM #tblAssignmentUserQuestionGradedBy 
			WHERE Gradedby = @evaluatorId 
			AND QuestionId = a.QuestionId
		)  AS reporteesEvaluated
	FROM #tblAssignmentUserQuestionGradedBy a
	GROUP BY a.QuestionId

	INSERT INTO #tblQuestionDefinitions
		SELECT
			DISTINCT qc.Question_Id ,qc.Question_Definition 
		FROM Question_User_Responses q 
		INNER JOIN Question_Collection qc ON q.Question_Id=qc.Question_Id
		where qc.Question_Context_Id=@AssignmentId

	INSERT INTO #tblQuestionName
		SELECT 
			DISTINCT qc.questionId ,STRING_AGG(blocks.text, ' <br/> ') as questionName 
		FROM #tblQuestionDefinitions qc 
		OUTER APPLY  OPENJSON
		(
			IIF
				(
					ISNULL(qc.questionDefinition, '') = '', 
					'{}', 
					IIF(ISJSON(qc.questionDefinition) = 1,
					qc.questionDefinition,
					'{}')
				), 
				N'$.blocks'
		)
		WITH
		(
			text NVARCHAR(MAX)
		)
		AS blocks
		GROUP BY qc.questionId

	INSERT INTO #tblByQuestionMapping
		SELECT 
			qum.questionId,qc.questionName, qum.learnerAttempted, qum.reporteesEvaluated
		FROM #tblQuestionUserMapping qum
		INNER JOIN #tblQuestionName qc ON qc.questionId= qum.questionId
		WHERE qum.learnerAttempted <> qum.reporteesEvaluated

	DECLARE @searchQuery NVARCHAR(200)=''
	DECLARE @sortQuery NVARCHAR(200)=' order by '+ @orderBy + ' ' + @orderByType 
	DECLARE @offsetQuery NVARCHAR(200)=	' OFFSET ' + CAST (@offset AS NVARCHAR (100)) + ' ROWS FETCH NEXT ' + CAST (@limit AS NVARCHAR (100)) + ' ROWS ONLY ';

	IF @byUser = 1 
	BEGIN
		IF(@searchText!='')
		BEGIN
			IF (1 = ISNULL(@ColumnEncryptionEnabled,0))
				SET @searchQuery=' where userName = '+@searchTextEncrypted+''
			ELSE
				SET @searchQuery=' where userName like ''%'+@searchText+'%'' '
		END
		EXEC
		('
			SELECT COUNT(userId) 
			FROM #tblByUsersMapping 
			'+@searchQuery+'
			SELECT 
				userId, UserName, ProfilePic, ReattemptCount, EnrolledOn as enrolledOn, CompletionStatus 
			FROM #tblByUsersMapping'
			+ @searchQuery 
			+ @sortQuery 
			+ @offsetQuery
		)
	END
	ELSE 
	BEGIN
		IF(@searchText!='')
		BEGIN
			SET @searchQuery=' where questionName like ''%'+@searchText+'%'' '
		END
		EXEC
		('
			SELECT 
				COUNT(questionId) 
			FROM #tblByQuestionMapping '
			+@searchQuery+'
			SELECT
				questionId, questionName, learnerAttempted, reporteesEvaluated
			FROM #tblByQuestionMapping'
			+ @searchQuery 
			+ @sortQuery 
			+ @offsetQuery
		)
	END
END
GO
---- End of Script 12


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[SelfPacedAudienceBulkReset]
	-- Add the parameters for the stored procedure here
	@userIdsJson NVARCHAR(MAX),
	@moduleId INT,
	@isAutoReset BIT = 0,
	@isUnenrollment BIT = 0,
	@resetType INT = 1,
	@canDeleteCertificate BIT = 1
AS
BEGIN
	DECLARE @now datetime = GETUTCDATE();
	DECLARE @error nvarchar(max) = NULL;
	DECLARE @resetDelayInDays int;
	DECLARE @moduleType int;
	
	SET @resetDelayInDays = (SELECT JSON_VALUE(Module_Metadata, '$.resetDelayInDays') FROM Modules WHERE Module_Id = @moduleId);
	SET @moduleType = (SELECT Module_Type FROM Modules WHERE Module_ID = @moduleId)
	
	CREATE TABLE #tblInputUserIds
	(
	  User_Id INT
	);

	CREATE TABLE #tblModuleActivities
	(
		Activity_Id int,
		Activity_Type_Id int
	);

	CREATE TABLE #blobAssetsToDelete
	(
		Blob_Url nvarchar(1000)
	);

	CREATE TABLE #assignmentIdsToRemoveNotifications
	(
		Assignment_Id int
	);

	CREATE TABLE #surveyResponseTokens
	(
		Token nvarchar(500)
	);

	IF EXISTS(SELECT 1 FROM Modules WHERE Module_ID = @moduleId)
	BEGIN TRY
 
      BEGIN TRANSACTION

			-- users to reset module who exists in module_audience table
			INSERT INTO #tblInputUserIds 
			SELECT DISTINCT value 
			FROM OPENJSON(@userIdsJson,'$')
			INNER JOIN Module_Audiences
				on Module_Audiences.User_Id = value
			WHERE Module_Audiences.Module_ID = @moduleId;

			--Activities of the module
			INSERT INTO #tblModuleActivities
				 ( Activity_Id, Activity_Type_Id )
			SELECT distinct Activities.Activity_Id, Activities.Activity_Type_ID FROM Activities
			INNER JOIN Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID 
			WHERE Module_ID = @moduleId;

			INSERT INTO #assignmentIdsToRemoveNotifications
				( Assignment_Id )
			SELECT distinct #tblModuleActivities.Activity_Id
			FROM #tblModuleActivities
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--Archive Module_Audiences record
			IF @isAutoReset = 1 OR @resetType = 3
			BEGIN
				INSERT INTO Module_Audiences_Archive
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On, Started_On, Last_Accessed_On, Average_Score,Archival_Type )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now, Started_On, Last_Accessed_On, Average_Score, @resetType 
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			END


			--removing module usage entries for users
			--tables to remove records
	
			--1. Participant_Activity_Engagement_Analytics
			INSERT INTO Participant_Activity_Engagement_Analytics_DELETED
				 ( Participant_Id, Participant_Session_Id, Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, Updated_On )
			SELECT Participant_Id, Participant_Session_Id, Participant_Activity_Engagement_Analytics.Activity_Id, Activity_Engagement_Metadata, Activity_Current_Engagement_Metadata, @now
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Participant_Activity_Engagement_Analytics.Participant_Id = #tblInputUserIds.User_Id

			DELETE Participant_Activity_Engagement_Analytics
			FROM  Participant_Activity_Engagement_Analytics
			INNER JOIN #tblModuleActivities on Participant_Activity_Engagement_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Participant_Activity_Engagement_Analytics.Participant_Id = #tblInputUserIds.User_Id

			--2. Learner_Activity_Completion
			INSERT INTO Learner_Activity_Completion_DELETED
				 ( Activity_Id, User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent, Updated_On )
			SELECT Learner_Activity_Completion.Activity_Id, Learner_Activity_Completion.User_Id, Completion_Metadata, Is_Complete, Completed_On, Cumulative_Time_Spent,  @now
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Completion.User_Id = #tblInputUserIds.User_Id

			DELETE Learner_Activity_Completion
			FROM  Learner_Activity_Completion
			INNER JOIN #tblModuleActivities on Learner_Activity_Completion.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Completion.User_Id = #tblInputUserIds.User_Id

			--3. Learner_Activity_Analytics
			INSERT INTO Learner_Activity_Analytics_DELETED
				 ( Analytics_Id, User_Id, Activity_Id, Start_Time, End_Time, Meta_Data, Updated_On )
			SELECT Analytics_Id, Learner_Activity_Analytics.User_Id, Learner_Activity_Analytics.Activity_Id, Start_Time, End_Time, Meta_Data,  @now	
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Analytics.User_Id = #tblInputUserIds.User_Id

			DELETE Learner_Activity_Analytics
			FROM  Learner_Activity_Analytics
			INNER JOIN #tblModuleActivities on Learner_Activity_Analytics.Activity_Id = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Learner_Activity_Analytics.User_Id = #tblInputUserIds.User_Id

			--4. Learner_Module_Summary
			INSERT INTO Learner_Module_Summary_DELETED
				 ( Module_Id, User_Id, Completed_Activities, Updated_On )
			SELECT Module_Id, Learner_Module_Summary.User_Id, Completed_Activities, @now
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputUserIds on Learner_Module_Summary.User_Id = #tblInputUserIds.User_Id
			WHERE Learner_Module_Summary.Module_Id = @moduleId

			DELETE Learner_Module_Summary
			FROM  Learner_Module_Summary
			INNER JOIN #tblInputUserIds on Learner_Module_Summary.User_Id = #tblInputUserIds.User_Id
			WHERE Learner_Module_Summary.Module_Id = @moduleId

			--5. Quiz_Participants
			INSERT INTO Quiz_Participants_DELETED
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent, Meta_Data )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent, Meta_Data
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants
			FROM  Quiz_Participants
			INNER JOIN #tblModuleActivities on Quiz_Participants.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--6 Quiz_Participant_Answers
			INSERT INTO Quiz_Participant_Answers_DELETED
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, @now, Participant_Answer_Data
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers
			FROM  Quiz_Participant_Answers
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--7. Quiz_Participants_Past_Attempts 
			INSERT INTO Quiz_Participants_Past_Attempts_DELETED
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent, Attempt_Number )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent, Attempt_Number
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participants_Past_Attempts
			FROM  Quiz_Participants_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participants_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ
	
			--8. Quiz_Participant_Answers_Past_Attempts
			INSERT INTO Quiz_Participant_Answers_Past_Attempts_DELETED
				 ( Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, Updated_On, Attempt_Number, Participant_Answer_Data )
			SELECT Quiz_Id, Question_No, Participant_User_Id, Participant_Answer, Is_Correct, Participant_Workings, @now, Attempt_Number, Participant_Answer_Data
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			DELETE Quiz_Participant_Answers_Past_Attempts
			FROM  Quiz_Participant_Answers_Past_Attempts
			INNER JOIN #tblModuleActivities on Quiz_Participant_Answers_Past_Attempts.Quiz_ID = #tblModuleActivities.Activity_Id
			INNER JOIN #tblInputUserIds on Quiz_Participant_Answers_Past_Attempts.Participant_User_Id = #tblInputUserIds.User_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 3 -- Activity Type Id 3 is for QUIZ

			--9. Question_User_Responses --FLAHSCARD
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds 
				on Question_User_Responses.User_Id = #tblInputUserIds.User_Id
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds 
				on Question_User_Responses.User_Id = #tblInputUserIds.User_Id
			INNER JOIN Question_Collection 
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id 
				and Question_Collection.Question_Context_Type = 3 -- Question_Context_Type 3 is for FLASHCARD
			INNER JOIN #tblModuleActivities 
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 12 -- Activity Type Id 12 is for FLASHCARD

			--10. File_Attachment_Pages - ASSIGNMENT
			INSERT INTO #blobAssetsToDelete
				 ( Blob_Url )
			SELECT File_Attachment_Pages.Page_Url 
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			INSERT INTO File_Attachment_Pages_DELETED 
				 ( Attachment_Id, Page_Sequence, Page_Url, Page_Size, Updated_On )
			SELECT File_Attachment_Pages.Attachment_Id, Page_Sequence, Page_Url, Page_Size, @now
			FROM File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			DELETE File_Attachment_Pages
			FROM  File_Attachment_Pages
			INNER JOIN File_Attachments 
				on File_Attachments.Attachment_Id = File_Attachment_Pages.Attachment_Id
				and File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id

			--11. File_Attachments
			INSERT INTO #blobAssetsToDelete
				 ( Blob_Url )
			SELECT File_Attachments.Orginal_File_Url
			FROM File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			INSERT INTO File_Attachments_DELETED 
				 ( Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, Updated_On, Uploaded_By, Uploaded_For )
			SELECT Attachment_Context_Type, Attachment_Context_Id, Attachment_Id, Orginal_File_Url, File_Extn, Attachment_MetaData, Is_Downloadable, @now, Uploaded_By, Uploaded_For
			FROM File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			DELETE File_Attachments
			FROM  File_Attachments
			INNER JOIN Question_User_Responses
				on Question_User_Responses.Question_Id = File_Attachments.Attachment_Context_Id
				and (
					Question_User_Responses.User_Id = File_Attachments.Uploaded_By
					or Question_User_Responses.User_Id = File_Attachments.Uploaded_For
				)
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			WHERE File_Attachments.Attachment_Context_Type in (4, 15) -- Attachment_Contect_Type for ASSIGNMENT_QUESTION_RESPONSE is 4 and ASSIGNMENT_RESPONSE_FEEDBACK is 15

			--12. Question_User_Responses - ASSIGNMENT
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Question_User_Responses
			FROM  Question_User_Responses
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 2 -- Question_Context_Type 2 is for ASSIGNMENT
			INNER JOIN #tblModuleActivities
				on Question_Collection.Question_Context_Id = #tblModuleActivities.Activity_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			--13. Assignment_Participants
			INSERT INTO Assignment_Participants_DELETED
				 ( Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On )
			SELECT Assignment_Id, Participant_User_Id, Participant_Status, Submitted_On, Timespent, Updated_On
			FROM Assignment_Participants
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Assignment_Participants.Participant_User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE Assignment_Participants
			FROM Assignment_Participants
			INNER JOIN #tblInputUserIds 
				on #tblInputUserIds.User_Id = Assignment_Participants.Participant_User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignment_Participants.Assignment_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 2 -- Activity Type Id 2 is for ASSIGNMENT

			DELETE APM
			FROM Assignment_Participants_Metadata APM
			INNER JOIN #tblInputUserIds UI
				ON UI.User_Id = APM.Participant_User_Id
			INNER JOIN #tblModuleActivities MA
				ON MA.Activity_Id = APM.Assignment_Id;

			--14. Question_User_Responses - INTERACTIVE_VIDEO
			INSERT INTO Question_User_Responses_DELETED
				 ( Question_Id, User_Id, User_Response, User_Response_MetaData, Updated_On )
			SELECT Question_User_Responses.Question_Id, Question_User_Responses.User_Id, User_Response, User_Response_MetaData, @now
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO

			DELETE Question_User_Responses
			FROM Question_User_Responses
			INNER JOIN Question_Collection
				on Question_Collection.Question_Id = Question_User_Responses.Question_Id
				and Question_Collection.Question_Context_Type = 1 -- Question Context Type 1 is for INTERACTIVE_VIDEO
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Question_User_Responses.User_Id
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Question_Collection.Question_Context_Id
			WHERE #tblModuleActivities.Activity_Type_Id = 8 -- Activity Type Id 8 is for VIDEO
			
			--15. User_Preference			
			INSERT INTO User_Preference
				 ( User_Id, User_Preference, Updated_On )
			SELECT #tblInputUserIds.User_Id, CAST('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' + CAST(IsNull(Module_Audiences.Cumulative_Time_Spent, 0) as nvarchar(100)) + ' }' as nvarchar(max)), @now
			FROM #tblInputUserIds
			INNER JOIN Module_Audiences 
				on Module_Audiences.User_Id = #tblInputUserIds.User_Id
				and Module_Audiences.Module_ID = @moduleId
			LEFT JOIN User_Preference 
				on #tblInputUserIds.User_Id = User_Preference.User_Id
			WHERE User_Preference.User_Id is null


			UPDATE User_Preference
				SET User_Preference.User_Preference = IIF(
					ISNULL(ISJSON(User_Preference.User_Preference), 0) = 0,
					CAST('{"lastLoggedInMode":0,"viewPreference":0,"unEnrolledModulesCumulativeTimeSpent":' + IsNull(Module_Audiences.Cumulative_Time_Spent, 0) + ' }' as nvarchar(max)),
					CAST(JSON_MODIFY(User_Preference.User_Preference, '$.unEnrolledModulesCumulativeTimeSpent', CAST(ISNULL(JSON_VALUE(User_Preference.User_Preference, '$.unEnrolledModulesCumulativeTimeSpent'), 0) AS int) + IsNull(Module_Audiences.Cumulative_Time_Spent, 0)) as nvarchar(max))
				)
			FROM User_Preference
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = User_Preference.User_Id
			INNER JOIN Module_Audiences
				on Module_Audiences.User_Id = #tblInputUserIds.User_Id
				and Module_Audiences.Module_ID = @moduleId

			
			IF @canDeleteCertificate = 1
			BEGIN
				--16. User_Certificates
				INSERT INTO User_Certificates_DELETED
					( User_Certificate_Id, User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, Updated_On, MetaData, Certificate_PDF_Url )
				SELECT User_Certificate_Id, User_Certificates.User_Id, Certificate_Type, Certificate_Entity_Id, Certificate_Image_Url, Issuing_Authority, Course_Accreditation_Name, Issued_On, Valid_Until, @now, MetaData, Certificate_PDF_Url
				FROM User_Certificates
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = User_Certificates.User_Id
				WHERE User_Certificates.Certificate_Entity_Id = @moduleId
				AND User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE

				DELETE User_Certificates
				FROM User_Certificates
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = User_Certificates.User_Id
				WHERE User_Certificates.Certificate_Entity_Id = @moduleId
				AND User_Certificates.Certificate_Type = 1 -- Certificate_Type 1 is for INTERNAL_MODULE
			END

			--17. Mark Quizzes draft if there are no submissions post delete
			UPDATE Quizzes
			SET Quizzes.Quiz_Status = 1, -- DRAFT
				Quizzes.Is_Published = 0,
				Quizzes.Quiz_Launched_On = NULL
			FROM Quizzes
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Quizzes.Quiz_ID
				and #tblModuleActivities.Activity_Type_Id = 3 -- Activity Id 3 is for QUIZ
			WHERE (
				SELECT COUNT(1) 
				FROM Quiz_Participants
				WHERE Quiz_Participants.Quiz_ID = Quizzes.Quiz_ID
				AND Quiz_Participants.Participant_Status = 2 -- Participant_Status 2 is for SUBMITTED
			) = 0

			--18. Mark Assignment draft if there are no submissions post delete
			UPDATE Assignments
			SET Assignments.Assignment_Status = 1 -- DRAFT
			FROM Assignments
			INNER JOIN #tblModuleActivities
				on #tblModuleActivities.Activity_Id = Assignments.Assignment_Id
				and #tblModuleActivities.Activity_Type_Id = 2 -- Activity Id 2 is for ASSIGNMENT
			WHERE (
				SELECT COUNT(1) 
				FROM Assignment_Participants
				WHERE Assignment_Participants.Assignment_Id = Assignments.Assignment_Id
				AND Assignment_Participants.Participant_Status IN (2,4,7) -- Participant_Status 2,4,7 is for SUBMITTED, SUBMITTED_AND_GRADED AND SUBMITTED_AND_GRADED_BY_MANAGER
			) = 0


			--capture response tokens
			INSERT INTO #surveyResponseTokens
			SELECT distinct JSON_VALUE(JSON_VALUE(Audience_Metadata, '$.webhookResponse'), '$.form_response.token')
			FROM Module_Audiences
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Module_Audiences.User_Id
			WHERE Module_Audiences.Module_ID = @moduleId
			AND ISJSON(Audience_Metadata) = 1 
			AND JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null
			AND ISJSON(JSON_VALUE(Audience_Metadata, '$.webhookResponse')) = 1
			AND JSON_QUERY(JSON_VALUE(Audience_Metadata, '$.webhookResponse'), '$.form_response') is not null

			IF @isUnenrollment <> 1
			BEGIN
			--Update the module_audience table with changed due date
				UPDATE Module_Audiences
				SET Module_Audiences.Is_Complete = 0,
					Module_Audiences.Completed_On = null,
					Module_Audiences.Started_On = null,
					Module_Audiences.Completion_Percentage = 0,
					Module_Audiences.Updated_On = @now,
					Module_Audiences.Cumulative_Time_Spent = 0,
					Module_Audiences.Pass_Percentage = NULL,
					Module_Audiences.Average_Score = NULL,
					Module_Audiences.Completion_Due_Date = IIF(@isAutoReset = 1 and @resetDelayInDays is not null, DATEADD(DAY, @resetDelayInDays, @now), Module_Audiences.Completion_Due_Date),
					Audience_Metadata = (
						CASE WHEN @moduleType = 1 
							THEN JSON_MODIFY(ISNULL(Audience_Metadata,'{}'), '$.isTrainerCompletion', CAST(0 AS BIT))
						ELSE IIF(ISJSON(Audience_Metadata) = 1 and JSON_VALUE(Audience_Metadata, '$.webhookResponse') is not null, JSON_MODIFY(Audience_Metadata, '$.webhookResponse', ''), NULL)
						END
					)
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			END

			IF @isUnenrollment = 1
			BEGIN

				INSERT INTO Module_Audiences_DELETED
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Started_On, Last_Accessed_On, Average_Score )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Started_On, Last_Accessed_On, Average_Score
				FROM Module_Audiences
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = Module_Audiences.User_Id
				WHERE Module_Audiences.Module_ID = @moduleId
			
				DELETE ma from Module_Audiences ma
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = ma.User_Id
				WHERE ma.Module_Id = @moduleId

				DELETE maa from Module_Audiences_Archive maa
				INNER JOIN #tblInputUserIds
					on #tblInputUserIds.User_Id = maa.User_Id
				WHERE maa.Module_Id = @moduleId
			END

		IF @@TRANCOUNT > 0
         COMMIT
		
   END TRY

   BEGIN CATCH 

      IF @@TRANCOUNT > 0
         ROLLBACK
	 SELECT @error = ERROR_MESSAGE()

   END CATCH
   SELECT @error
	SELECT distinct Assignment_Id FROM #assignmentIdsToRemoveNotifications
	SELECT distinct Blob_Url FROM #blobAssetsToDelete
	SELECT distinct Token FROM #surveyResponseTokens
END
GO
---- End of Script 13


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentParticipantIdsForStatus]
	@assignmentId INT,
	@adminUserId INT,
	@participantStatus INT,
	@offset INT,
	@fetchCount INT
AS

BEGIN

--DROP TABLE IF EXISTS #tblAssignmentParticipantStatus
--DROP TABLE IF EXISTS #tblUserIdList
--DROP TABLE IF EXISTS #tblManagerEvaluators

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @moduleId INT 
SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
						WHERE Activity_ID = @assignmentId);

DECLARE @moduleAuthorId INT = (SELECT 
								TOP 1 Module_Author 
                               FROM Modules 
                               WHERE Module_ID = @moduleId);

DECLARE @isModuleAuthor BIT = CASE  WHEN @moduleAuthorId = @adminUserId THEN CAST (1 AS BIT)
									ELSE CAST(0 AS BIT)
							  END;


DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
							 FROM Assignments WHERE Assignment_Id  = @assignmentId 
							 AND ISJSON(Grading_Settings) = 1);
							
DECLARE @evaluatorType INT = (SELECT 
								JSON_VALUE(a.Activity_Meta_Information,'$.evaluatorType')
							  FROM Activities a
							  WHERE ISJSON(a.Activity_Meta_Information) = 1
							  AND a.Activity_Id = @assignmentId);


DECLARE @isAdditionalEvaluator BIT = CASE WHEN EXISTS(
	SELECT 1 FROM Assignment_Participants_Metadata 
	WHERE Assignment_Id = @assignmentId
	AND Evaluator_Id = @adminUserId
) THEN 1 ELSE 0 END


CREATE TABLE #tblManagerEvaluators
(
	evaluatorId INT,
	participantUserId INT
);

CREATE TABLE #tblAssignmentParticipantStatus
(
	assignmentId INT,
	ParticipantUserId INT,
	participantStatus INT
);

CREATE TABLE #tblUserIdList ( 
	UserId INT 
);

/*Get all assignment evaluators to check whether the current user is evaluator or not.
Hence to update the participant status*/

IF @isModuleAuthor = 0 AND @allowGrading = 1
BEGIN
	IF @evaluatorType > 0
		BEGIN
			INSERT INTO #tblManagerEvaluators
				SELECT 
					 apm.Evaluator_Id,
					apm.Participant_User_Id
				FROM Assignment_Participants_Metadata apm
				WHERE
				apm.Assignment_Id = @assignmentId
				AND apm.Evaluator_Id = @adminUserId
		END
END

DECLARE @isEvaluator BIT = (SELECT CASE WHEN @isAdditionalEvaluator = 1 OR EXISTS (SELECT 1 FROM #tblManagerEvaluators WHERE evaluatorId = @adminUserId) THEN 1 ELSE 0 END);
/*Handling subadmin case*/
INSERT INTO #tblUserIdList  
	SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId
	and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  
  
	IF NOT EXISTS (SELECT 1 FROM #tblUserIdList)  
	BEGIN  
		INSERT INTO #tblUserIdList  
		SELECT User_Id FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
	END

IF (@isEvaluator = 1 AND @evaluatorType = 0) OR @isModuleAuthor = 1
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		ap.Assignment_Id,
		ap.Participant_User_Id,
		(CASE  WHEN ap.Participant_Status = 1 THEN 1  
			   WHEN @allowGrading = 1 AND apm.Is_Evaluated IS NOT NULL AND ap.Participant_Status > 1
					THEN 
						CASE WHEN apm.Is_Evaluated = 1 
								THEN 4 
								ELSE 3 
						END -- 3 - Submitted and not graded, 4 - Submitted and graded
					ELSE  
						CASE WHEN ap.Participant_Status = 4
								THEN 6 
								ELSE 5
						END -- 5 - Submitted and not viewed, 6 - Submitted and viewed
		END) AS participantStatus
	FROM Assignment_participants ap
	LEFT JOIN Assignment_Participants_Metadata apm ON 
		ap.Assignment_Id = apm.Assignment_Id AND 
		ap.Participant_User_Id = apm.Participant_User_Id AND
		(apm.Evaluator_Id = @adminUserId OR apm.Evaluator_Id IS NULL)
	WHERE ap.Assignment_Id = @assignmentId
	AND (@allowGrading = 0 
          OR (
            @allowGrading = 1 
            AND (
			ap.Participant_Status = 1 
			OR
			(ap.Participant_Status > 1 AND apm.Evaluator_Id IS NOT NULL) 
            )
        ))
END
ELSE IF @isEvaluator = 1 AND @evaluatorType > 0
BEGIN 
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		ap.Assignment_Id,
		ap.Participant_User_Id,
		(CASE  WHEN ap.Participant_Status = 1 THEN 1  -- 1 - Inprogress
			   WHEN ap.Participant_Status = 7 AND tme.evaluatorId = @adminUserId THEN 4  --4 - Submitted and graded
			   ELSE 3
		END) AS participantStatus
	FROM Assignment_participants ap
	LEFT JOIN #tblManagerEvaluators tme ON tme.participantUserId = ap.Participant_User_Id
	WHERE ap.Assignment_Id = @assignmentId
END
ELSE
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT
		Assignment_Id,
		Participant_User_Id,
		CASE WHEN Participant_Status = 1 THEN 1 -- 1 - Inprogress
			 WHEN @allowGrading = 0 THEN 5 -- 5 - Submitted and not viewed
			 ELSE 3 -- 3 - Submitted and not graded
		END AS participantStatus 
	FROM Assignment_Participants
	WHERE Assignment_Id=@assignmentId
END

DECLARE @Query NVARCHAR(MAX) = N'SELECT
	ma.User_Id
FROM
Module_Audiences ma 
JOIN Users on ma.User_Id = Users.User_Id 
JOIN Module_activities_mapping mam ON mam.Module_Id=ma.Module_Id
LEFT JOIN #tblAssignmentParticipantStatus ap ON mam.Activity_Id=ap.assignmentId AND ma.user_Id=ap.ParticipantUserId
JOIN #tblUserIdList USER_IDS ON USER_IDS.UserId = ma.User_Id
WHERE mam.Activity_Id = '+ CAST(@assignmentId AS NVARCHAR(20)) +'
AND ISNULL(participantStatus,0) = '+ CAST(@participantStatus AS NVARCHAR(20)) +'
ORDER BY '+IIF( ISNULL(@ColumnEncrytpionEnabled,0) = 1,'Users.UPDATED_ON',' Users.Display_Name') +'
OFFSET '+ CAST(@offset AS NVARCHAR(20)) +' ROWS   
FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(20)) +' ROWS ONLY'

	EXEC(@Query)
END
GO
---- End of Script 14


CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentSubmissionsCount]
	@assignmentId INT,
	@adminUserId INT
AS

BEGIN

-- DROP TABLE IF EXISTS #tblAssignmentParticipantStatus
-- DROP TABLE IF EXISTS #tblManagerEvaluators
-- DROP TABLE IF EXISTS #tblUserIds

DECLARE @moduleId INT = (SELECT 
							TOP 1 Module_Id 
						 FROM Module_Activities_Mapping
						 WHERE Activity_ID = @assignmentId);

DECLARE @moduleAuthorId INT = (SELECT 
								TOP 1 Module_Author 
                               FROM Modules 
                               WHERE Module_ID = @moduleId);

DECLARE @isModuleAuthor BIT = CASE  WHEN @moduleAuthorId = @adminUserId THEN CAST (1 AS BIT)
									ELSE CAST(0 AS BIT)
							  END;

DECLARE @evaluatorType INT = (SELECT 
								JSON_VALUE(a.Activity_Meta_Information,'$.evaluatorType')
							  FROM Activities a
							  WHERE ISJSON(a.Activity_Meta_Information) = 1
							  AND a.Activity_Id = @assignmentId);

DECLARE @attachmentCount INT = (SELECT COUNT(1) FROM Question_Collection qc
							    JOIN File_Attachments fa ON qc.Question_Id = fa.Attachment_Context_Id
								WHERE 
								Question_Context_Type = 2 
								and Attachment_Context_Type = 4 and qc.Question_Context_Id = @assignmentId);

DECLARE @allowGrading BIT = (SELECT CAST(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
							 FROM Assignments WHERE Assignment_Id  = @assignmentId 
							 AND ISJSON(Grading_Settings) = 1);

DECLARE @isAdditionalEvaluator BIT = CASE WHEN EXISTS(
	SELECT 1 FROM Assignment_Participants_Metadata 
	WHERE Assignment_Id = @assignmentId
	AND Evaluator_Id = @adminUserId
) THEN 1 ELSE 0 END

CREATE TABLE #tblManagerEvaluators
(
	evaluatorId INT,
	participantUserId INT
);

CREATE TABLE #tblAssignmentParticipantStatus
(
	assignmentId INT,
	ParticipantUserId INT,
	participantStatus INT
);

CREATE TABLE #tblUserIds ( 
	UserId INT
);

/*Handling subadmin case*/
INSERT INTO #tblUserIds  
	SELECT 
		User_Id 
	FROM Module_Audiences 
	WHERE Module_ID = @moduleId
	AND User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))  

IF NOT EXISTS (SELECT 1 FROM #tblUserIds)  
BEGIN  
	INSERT INTO #tblUserIds  
		SELECT 
			User_Id 
		FROM Module_Audiences  
		WHERE Module_Id = @moduleId;
END

/*Get all assignment evaluators to check whether the current user is evaluator or not.
Hence to update the participant status*/

IF @isModuleAuthor = 0 AND @allowGrading = 1
BEGIN
	IF @evaluatorType > 0
		BEGIN
			INSERT INTO #tblManagerEvaluators
				SELECT 
					 apm.Evaluator_Id,
					 apm.Participant_User_Id
				FROM Assignment_Participants_Metadata apm
				WHERE
				apm.Assignment_Id = @assignmentId
				AND apm.Evaluator_Id = @adminUserId
		END
END

DECLARE @isEvaluator BIT = (SELECT CASE WHEN @isAdditionalEvaluator = 1 OR EXISTS (SELECT 1 FROM #tblManagerEvaluators WHERE evaluatorId = @adminUserId) THEN 1 ELSE 0 END);

IF (@isEvaluator = 1 AND @evaluatorType = 0) OR @isModuleAuthor = 1
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		ap.Assignment_Id,
		ap.Participant_User_Id,
		(CASE  WHEN ap.Participant_Status = 1 THEN 1  
			   WHEN @allowGrading = 1 AND apm.Is_Evaluated IS NOT NULL AND ap.Participant_Status > 1
					THEN 
						CASE WHEN apm.Is_Evaluated = 1 
								THEN 4 
								ELSE 3 
						END -- 3 - Submitted and not graded, 4 - Submitted and graded
					ELSE  
						CASE WHEN ap.Participant_Status = 4
								THEN 6 
								ELSE 5
						END -- 5 - Submitted and not viewed, 6 - Submitted and viewed
		END) AS participantStatus
	FROM Assignment_Participants ap
	LEFT JOIN Assignment_Participants_Metadata apm ON 
		ap.Assignment_Id = apm.Assignment_Id AND 
		ap.Participant_User_Id = apm.Participant_User_Id AND
		apm.Evaluator_Id = @adminUserId
	WHERE ap.Assignment_Id = @assignmentId
	AND (@allowGrading = 0 
          OR (
            @allowGrading = 1 
            AND (
			ap.Participant_Status = 1 
			OR
			(ap.Participant_Status > 1)
            )
        ))
END
ELSE IF @isEvaluator = 1 AND @evaluatorType > 0
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		ap.Assignment_Id,
		ap.Participant_User_Id,
		(CASE  WHEN ap.Participant_Status = 1 THEN 1  -- 1 - Inprogress
			   WHEN ap.Participant_Status = 7 AND tme.evaluatorId = @adminUserId THEN 4  --4 - Submitted and graded
			   ELSE 3
		END) AS participantStatus
	FROM Assignment_Participants ap
	LEFT JOIN #tblManagerEvaluators tme ON tme.participantUserId = ap.Participant_User_Id
	WHERE Assignment_Id = @assignmentId
END
ELSE
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
		SELECT
			Assignment_Id,
			Participant_User_Id,
			CASE WHEN Participant_Status = 1 THEN 1 -- 1 - Inprogress
				 WHEN @allowGrading = 0 THEN 5 -- 5 - Submitted and not viewed
				 ELSE 3 -- 3 - Submitted and not graded
			END AS participantStatus 
		FROM Assignment_Participants
		WHERE Assignment_Id = @assignmentId
END
 
SELECT  
	ISNULL(participantStatus, 0) AS participantStatus,
	COUNT(1) AS statusCount,
	@attachmentCount AS attachmentCount
FROM
Module_Audiences ma
JOIN Module_activities_mapping mam ON mam.Module_Id = ma.Module_Id
LEFT JOIN #tblAssignmentParticipantStatus ap ON mam.Activity_Id = ap.assignmentId AND ma.user_Id = ap.ParticipantUserId
JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = ma.User_Id
WHERE mam.Activity_Id = @assignmentId
GROUP BY participantStatus

END

GO
---- End of Script 15


/****** Object:  View [dbo].[ActivityScores_View]    Script Date: 23/11/20 1:46:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER VIEW [dbo].[ActivityScores_View] AS

Select 
    Learner_Activity_Completion.Activity_Id as ActivityId,
    User_Id as UserId,
    ISNULL(Activity_Score,0) as UserScorePercentage,
    case 
		when Activity_Type_Id = 2 and ap.Participant_Status = 2 and apm.Is_Evaluated = 0
		Then 'Pending Evaluation'
	    else 
			case 
				when Activity_Type_ID = 2 and asg.Grading_Settings <> '' and Cast(JSON_VALUE(ISNULL(asg.Grading_Settings,'{}'),'$.allowGrading') as BIT) = 0
					then null
				else 
					ISNULL(Activity_Result,'Fail') 
			end
	end as Result
from Learner_Activity_Completion
JOIN Activities on Learner_Activity_Completion.Activity_Id = Activities.Activity_ID
LEFT JOIN Assignment_Participants ap on ap.Assignment_Id = Learner_Activity_Completion.Activity_Id and Learner_Activity_Completion.User_Id = ap.Participant_User_Id
LEFT JOIN Assignment_Participants_Metadata apm on apm.Assignment_Id = ap.Assignment_Id and apm.Participant_User_Id = ap.Participant_User_Id
LEFT JOIN Assignments asg on asg.Assignment_Id = Learner_Activity_Completion.Activity_Id and Activity_Type_ID = 2
Where ((Activity_Type_ID IN (2,3)) 
OR (Activity_Type_Id=6 and Activity_Meta_Information like '%thetrainingarcade.com%' and Completion_Metadata != ''))

GO
---- End of Script 16


CREATE OR ALTER PROCEDURE [dbo].[GetAccessiblePendingModuleIds]    
@userId INT,  
@sortColumn INT = 0,  
@sortType BIT = 0,  
@rowCount INT,  
@offSet INT,  
@totalModuleCount INT OUTPUT,  
@selfPacedModuleCount INT OUTPUT,
@liveModuleCount INT OUTPUT,
@iltModuleCount INT OUTPUT,
@moocModuleCount INT OUTPUT,
@moduleTypes NVARCHAR(MAX),
@moduleProviders NVARCHAR(MAX),
@skills NVARCHAR(MAX),
@programs NVARCHAR(MAX) = null,
@status NVARCHAR(100),
@enrolledPeriods NVARCHAR(MAX),
@duePeriods NVARCHAR(MAX),
@filteredModulesCount INT OUTPUT, 
@timeZoneOffset INT =0,
@forSkills NVARCHAR(MAX) = null,
@excludeSkills NVARCHAR(MAX) = null,
@excludePastDueModules BIT = 0,
@searchText NVARCHAR(MAX) = null
AS  
  
BEGIN  
  
--DROP TABLE IF EXISTS #tblSPModules
--DROP TABLE IF EXISTS #tblLiveModules
--DROP TABLE IF EXISTS #tblILTModules
--DROP TABLE IF EXISTS #tblMoocModules
--DROP TABLE IF EXISTS #tblAccessibleModules
--DROP TABLE IF EXISTS #tblFinalResult
--DROP TABLE IF EXISTS #allModulesToFilter
--DROP TABLE IF EXISTS #applicableFilters
--DROP TABLE IF EXISTS #FilteredSkillIds

SET @searchText =  REPLACE(@searchText,'''','''''')

DECLARE @SPModuleType INT = 1;
DECLARE @LiveModuleType INT = 2;
DECLARE @MOOCModuleType INT = 3;
DECLARE @ILTModuleType INT = 4;


 DECLARE @isContentRetirementEnabled BIT = ISNULL((
    SELECT 
        1 
    FROM Application_Settings
    Where setting_id = 33 AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0)


CREATE TABLE #tblAccessibleModules  
(  
 moduleId INT,
 moduleType INT,
 modulePriority INT, -- 1 - ILT, 2 - Live, 3 - SP, 4 - MOOC  
 dueDate DATETIME,
 lastAccessedOn DATETIME, 
 enrolledOn DATETIME,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT,
 versionName NVARCHAR(10),
 parentModuleId INT
);  

CREATE TABLE #tblSPModules 
(  
 moduleId INT,
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT,
 versionName NVARCHAR(10),
 parentModuleId INT
); 

CREATE TABLE #tblLiveModules  
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME, 
 lastAccessedOn DATETIME,
 enrolledOn DATETIME ,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT,
 versionName NVARCHAR(10),
 parentModuleId INT
);  

CREATE TABLE #tblILTModules  
( 
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT,
 versionName NVARCHAR(10),
 parentModuleId INT
);

CREATE TABLE #tblMoocModules  
(  
 moduleId INT,  
 moduleType INT, 
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME ,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT,
 versionName NVARCHAR(10),
 parentModuleId INT
); 

CREATE TABLE #FilteredSkillIds  
(  
	Skill_Id INT 
)

-- All SkillIds or if @forSkills is provided only @forSkills or if @excludeSkills is provided SkillIds excluding @excludeSkills from either all skills or @forSkills will be inserted below.

insert into #FilteredSkillIds
select Skill_Id from Skills
LEFT JOIN
(
	select value as forSkillId from STRING_SPLIT(@forSkills,',')
)forSkills ON Skills.Skill_Id = forSkills.forSkillId
LEFT JOIN
(
	select value as excludeSkillId  from STRING_SPLIT(@excludeSkills,',')
)excludeSkills on Skills.Skill_Id = excludeSkills.excludeSkillId
where (@forSkills is null or forSkillId is not null) and (@excludeSkills is null or excludeSkillId is null)

Insert Into #tblSPModules
 Select ma.Module_Id, 
 m.Module_Type as moduleType,
 3 as modulePriority,
 ma.Completion_Due_Date AS dueDate,
 last_accessed_on AS lastAccessedOn,
 ma.Published_On as enrolledOn,
 m.Is_Retired as isRetired,
 m.Removed_On as removedOn,
 m.Version_Number as versionNumber,
 m.Version_Name as versionName,
 m.Parent_Module_Id as parentModuleId
 from Module_Audiences AS ma
 join Modules m on m.Module_Id = ma.Module_Id
 join #FilteredSkillIds on m.Skill_Id = #FilteredSkillIds.Skill_Id
 where 
 m.Module_Type = @SPModuleType and m.Module_State IN (2,4) AND ma.Is_Complete = 0 AND
 ma.User_Id = @userId AND
 (
	 (
		 (
			 @excludePastDueModules = 0
			 OR
			 @excludePastDueModules = 1 AND ma.Completion_Due_Date > GETUTCDATE()
		 )
		 AND
		 (
		 m.Module_Metadata IS NULL OR m.Module_Metadata = '' OR 
		 ISJSON(m.Module_Metadata) = 0   
		 OR 
			(
			(m.Module_Metadata IS NOT NULL AND m.Module_Metadata <> '' AND LEN(m.Module_Metadata) > 0)
			AND
			(
			(
			CAST(JSON_VALUE(ISNULL(NULLIF(m.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 1 AND 
			(
			 (CAST(JSON_VALUE(ISNULL(NULLIF(m.Module_Metadata,''),'{}'),'$.isFixedDueDate') AS BIT) = 1 AND ma.Completion_Due_Date >= GETUTCDATE()) 
			  OR   
			  m.Module_Due_Date >= GETUTCDATE()  
			)  
		  )  
		  OR 
			(
				JSON_VALUE(ISNULL(NULLIF(m.Module_Metadata,''),'{}'),'$.isDueLockNeeded') IS NULL 
				OR
				CAST(JSON_VALUE(ISNULL(NULLIF(m.Module_Metadata,''),'{}'),'$.isDueLockNeeded') AS BIT) = 0
			)  
		  )  
		  )  
		 ) 
	)
)
AND m.Module_Name LIKE CASE WHEN @searchText IS NOT NULL THEN '%' + @searchText + '%' ELSE '%' END

Insert Into #tblLiveModules  
Select ma.Module_Id,  
 m.Module_Type as moduleType,  
 2 as modulePriority,  
    CASE WHEN  
 (  
  (m.Module_Metadata IS NOT NULL AND LEN(m.Module_Metadata) > 0) AND  
  ISJSON(m.Module_Metadata) > 0 AND   
  (JSON_VALUE(m.Module_Metadata,'$.scheduledDate') != '' AND  
  JSON_VALUE(m.Module_Metadata,'$.scheduledDate') IS NOT NULL)
 )  
 THEN
 TRY_PARSE(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') AS DATETIME)  
 else ma.Completion_Due_Date END as dueDate,  
 ma.Updated_On as lastAccessedOn,  
 ma.Published_On as enrolledOn ,
 CAST(0 AS BIT) as isRetired,
 null AS removedOn,
 m.Version_Number as versionNumber,
 m.Version_Name as versionName,
 m.Parent_Module_Id as parentModuleId
 from Module_Audiences AS ma
 inner join Modules m on m.Module_Id = ma.Module_Id 
 inner join #FilteredSkillIds on m.Skill_Id = #FilteredSkillIds.Skill_Id
 where 
 m.Module_Type = @LiveModuleType AND
 ma.User_Id = @userId AND   
 ma.Is_Complete = 0 AND  
 (  
 m.Module_Metadata IS NULL OR m.Module_Metadata = '' OR 
 ISJSON(m.Module_Metadata) = 0 OR    
    ((CAST(JSON_VALUE(m.Module_Metadata,'$.recordSession') AS BIT) = 1 AND   
    CAST(JSON_VALUE(m.Module_Metadata,'$.isRecordingAvailable') AS BIT) = 1) 
  OR  
    ( 
    ((m.Module_Metadata IS NOT NULL AND m.Module_Metadata <> '' 
    AND LEN(m.Module_Metadata) > 0)   
    AND ISJSON(m.Module_Metadata) > 0)
    AND TRY_PARSE(JSON_VALUE(m.Module_Metadata,'$.scheduledDate') AS DATETIME) >= GETUTCDATE() AND m.Module_State = 1 
    )  
   ))
   AND m.Module_Name LIKE CASE WHEN @searchText IS NOT NULL THEN '%' + @searchText + '%' ELSE '%' END
   
Insert Into #tblMoocModules  
Select ma.Module_Id,  
    m.Module_Type as moduleType,  
    4 as modulePriority,  
    dateadd(yy,2,ma.Completion_Due_Date) AS dueDate, 
    ma.Updated_On as lastAccessedOn,  
    ma.Published_On as enrolledOn,
	m.Is_Retired as isRetired,
	m.Removed_On as removedOn,
	m.Version_Number as versionNumber,
	m.Version_Name as versionName,
	m.Parent_Module_Id as parentModuleId
 from Module_Audiences AS ma
 inner join Modules m on m.Module_Id = ma.Module_Id
 inner join #FilteredSkillIds on m.Skill_Id = #FilteredSkillIds.Skill_Id
 where m.Module_Type = @MOOCModuleType AND ma.User_Id = @userId AND ma.Is_Complete = 0
 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
  
Insert Into #tblILTModules 
select Module_Id,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId from
(
Select ma.Module_Id,  
     m.Module_Type as moduleType, 
     1 as modulePriority,  
     CASE WHEN @excludePastDueModules = 0
	 THEN mb.Batch_Start_Date
	 ELSE mb.Batch_End_Date END as dueDate,  
     CASE 
		WHEN(ma.Last_Accessed_On IS NOT NULL AND ma.Last_Accessed_On > ma.Updated_On) 
			THEN ma.Last_Accessed_On
		ELSE 
			ma.Updated_On
	 END as lastAccessedOn,
     ma.Published_On as enrolledOn,
	  CAST(0 AS BIT) as isRetired,
	  null as removedOn,
	  m.Version_Number as versionNumber,
	  m.Version_Name as versionName,
	  m.Parent_Module_Id as parentModuleId,
	  ROW_NUMBER() OVER (Partition by m.Module_Id order by m.Module_Id)rn
 from Module_Audiences ma   
 join Modules m on m.Module_ID = ma.Module_ID
 inner join #FilteredSkillIds on m.Skill_Id = #FilteredSkillIds.Skill_Id
  cross apply 
    ( 
        select JSON_VALUE(Participation_Log,'$.attendance') as attendance,JSON_Query(Participation_Log,'$.sessionParticipationLog') as sessionParticipationLog,JSON_VALUE(Participation_Log,'$.batchId') as batchId 
        union  
        select  
        attendance,sessionParticipationLog,batchId 
        from OPENJSON(Participation_Log,'$.additionalParticipationLogs') 
        with 
        ( 
            attendance int '$.attendance', 
            sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,  
            batchId int '$.batchId' 
        ) 
		WHERE m.Module_Type = @ILTModuleType AND CHARINDEX('{',Participation_Log) > 0
    )as participation 
    cross apply 
    ( 
        select 
        JSON_VALUE(Audience_Metadata,'$.batchId') as batchId
        
        union 

        select  
        batchId
        from OPENJSON(Audience_Metadata,'$.additionalBatches') 
        with 
        ( 
            batchId int '$.batchId'
        ) 
		WHERE m.Module_Type = @ILTModuleType AND CHARINDEX('{',Audience_Metadata) > 0
    )as audMeta
    join Module_Batches mb on audMeta.batchId = mb.Batch_Id AND ma.Module_Id = mb.Module_Id 
    OUTER APPLY (
        select 
            cast(JSON_VALUE(Setting_Value,'$.classroomModuleConfig.considerAllSessionAttendanceForBatchCompletion') as bit) as value
        from Application_Settings 
        where Setting_Id = 44
    ) as considerAllSessionAttendance
    OUTER APPLY (
        SELECT CASE  
            WHEN (participation.sessionParticipationLog IS NULL OR participation.sessionParticipationLog = '[]') AND participation.attendance = 0 THEN 'present'
            WHEN considerAllSessionAttendance.[value] = 0 AND participation.sessionParticipationLog IS NOT NULL AND participation.sessionParticipationLog <> '[]' AND 
                EXISTS 
                ( 
                    select  
                    attendance 
                    from OPENJSON(participation.sessionParticipationLog) 
                    with  
                    ( 
                        attendance int '$.attendance' 
                    ) 
                    where attendance = 0 
                ) 
                THEN 'present' 
            WHEN considerAllSessionAttendance.[value] = 1  
                AND participation.sessionParticipationLog IS NOT NULL AND participation.sessionParticipationLog <> '[]' AND 
                ( 
                    0 
                    = 
                    ALL 
                    ( 
                        select  
                        attendance 
                        from OPENJSON(participation.sessionParticipationLog) 
                        with  
                        ( 
                            attendance int '$.attendance' 
                        ) 
                    ) 
                ) 
                THEN 'present' 
            ELSE 'absent' 
        END AS value
    ) as Attendance_status
  OUTER APPLY (
    SELECT CASE WHEN  
		EXISTS(SELECT TOP 1 * FROM Evaluations WHERE Evaluation_Entity_Id = ma.Module_Id) 
		THEN 
		1 ELSE 0 END AS value
  ) as isSurveyAvailable
  OUTER APPLY (
    SELECT CASE WHEN exists 
		( 
			SELECT TOP 1 * FROM Evaluation_Audiences 
			JOIN Evaluation_Runs ON Evaluation_Audiences.Evaluation_Id = Evaluation_Runs.Evaluation_Id
			AND Evaluation_Audiences.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id WHERE 
			Evaluation_Audiences.Evaluation_Id = coalesce((SELECT TOP 1 Evaluation_Id FROM Evaluations WHERE Evaluation_Entity_Id = ma.Module_Id),0)
			AND Evaluation_Runs.Evaluation_Run_Entity_Id = mb.Batch_Id AND Evaluator_User_Id = ma.User_Id AND Evaluation_Status = 1
		) 
		THEN 
		1 ELSE 0 END AS value
  ) as isSurveyAttended
  where 
    audMeta.batchId = participation.batchId and
     m.Module_Type = @ILTModuleType and m.Module_State IN (2,4,3) AND ma.Is_Complete = 0 AND
	 (
		 (@excludePastDueModules = 0 
		 OR (@excludePastDueModules = 1 AND mb.Batch_End_Date > GETUTCDATE())
		 )
		 AND
		 (ma.User_Id = @userId AND  
		 (  
		  --Draft and Completed
		(mb.Batch_Status != 3 AND mb.Batch_Status != 1) OR
		  (  
		   isSurveyAvailable.[value] = 1 AND 
		   isSurveyAttended.[value] = 0 AND  
		    Attendance_status.[value] = 'present'
		  ) 
		 ))
	 )
	 and m.Module_Name like case when @searchText is not null then '%' + @searchText + '%' else '%' end
	)a where rn = 1

 --Default Sort Selfpaced,Live and ILT modules sorted by due date then mooc module sort by Last accessed on
 CREATE TABLE #tblFinalResult  
(  
 Id INT IDENTITY(1,1),
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT,
 versionName NVARCHAR(10),
 parentModuleId INT
);  

 CREATE TABLE #allModulesToFilter
(  
 moduleId INT,  
 moduleType INT,
 modulePriority INT,
 dueDate DATETIME,  
 lastAccessedOn DATETIME,
 enrolledOn DATETIME,
 isRetired BIT,
 removedOn DATETIME,
 versionNumber INT,
 versionName NVARCHAR(10),
 parentModuleId INT
);  

INSERT INTO #allModulesToFilter
SELECT *
FROM (
	select * from #tblSPModules
	union
	select * from #tblLiveModules
	union
	select * from #tblILTModules
	union
	select * from #tblMoocModules
) AS allModules
WHERE (
    @isContentRetirementEnabled <> 1 OR
    ISNULL(isRetired, 0) <> 1 OR
    DATEDIFF(SECOND, GETUTCDATE(), removedOn) > 0
);

SET @totalModuleCount = (Select Count(moduleId) from #allModulesToFilter);

DECLARE @currentDateTime DATETIME;
SELECT @currentDateTime=DATEADD(MINUTE,@timeZoneOffset,GETUTCDATE());
PRINT @currentDateTime	

--Applicable Filters
CREATE TABLE #applicableFilters
(
FilterSection nvarchar(1000),
FilterName nvarchar(1000),
FilterValueId int,
FilterCount int
);

--Getting applicable filters
--IF(@offSet=0 AND @rowCount>1)
--BEGIN
--Module Type FilterSection
DECLARE @countoffilter int =0;
DECLARE @tmpCount int=0;

INSERT INTO #applicableFilters(FilterSection,FilterName,FilterValueId,FilterCount)
SELECT 'moduleType',moduleType,moduleType,Count(moduleId)
FROM #allModulesToFilter GROUP BY moduleType;

--ModuleProvider FilterSection
--Module Providers for mooc modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=3);--to check whether mooc filter is applicable

IF(@tmpCount>0)
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	Select DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',COUNT(mcc.MOOC_Course_ID) from MOOC_Partners as mp
	inner join MOOC_Course_Catalog as mcc on mp.Partner_Id=mcc.Partner_ID
	AND mcc.MOOC_Course_ID IN (select Module_LessonId FROM Modules where Module_Id IN  (Select moduleId from #allModulesToFilter))
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	
--Module Providers for selfpaced modules
SET @tmpCount=(Select count(*) from #applicableFilters where FilterSection='moduleType' and FilterValueId=1);
DECLARE @tblSPModulePartners table (Module_ID INT, ModuleCourseType INT);
IF(@tmpCount>0)
BEGIN
	SET @tmpCount=0;
	INSERT INTO @tblSPModulePartners
	select Module_ID,
			ModuleCourseType
			from Modules
			CROSS APPLY OPENJSON(Module_Metadata) WITH(moduleCourseType INT '$.moduleCourseType')
			WHERE Module_ID IN (SELECT moduleId from #allModulesToFilter WHERE moduleType=1)  AND moduleCourseType>100 AND Module_Metadata!='' AND LEN(Module_MetaData)>0;

	Select @tmpCount=count(*) from @tblSPModulePartners;
	IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
	SELECT DISTINCT mp.Partner_Name,mp.Partner_Id,'moduleProvider',Count(Module_ID)
	FROM MOOC_Partners as mp
	inner join @tblSPModulePartners as spm on mp.Partner_Id=spm.ModuleCourseType
	GROUP BY mp.Partner_Id,mp.Partner_Name;
	SET @tmpCount=0;
	END
END

--Skills FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT s.Skill_Name,s.Skill_Id,'skills',Count(Module_ID) FROM Skills as s
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY s.Skill_Name,s.Skill_ID;


--Programs FilterSection
INSERT INTO #applicableFilters(FilterName,FilterValueId,FilterSection,FilterCount)
SELECT DISTINCT p.Program_Name,p.Program_Id,'programs',Count(Module_ID) 
FROM Skills as s
JOIN Programs p on s.Program_Id = p.Program_Id
INNER JOIN Modules as m on s.Skill_ID=m.Skill_ID
WHERE m.Module_ID IN (Select moduleId from #allModulesToFilter)
GROUP BY p.Program_Name,p.Program_Id;

--Due Date Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Past Due Date','dueDate',-1,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','dueDate',2,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Tomorrow','dueDate',3,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 7 days','dueDate',10,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 30 days','dueDate',11,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 90 days','dueDate',12,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 180 days','dueDate',13,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Next 365 days','dueDate',14,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days','dueDate',15,@tmpCount);
	SET @tmpCount=0;
	END
	
--Enrolled Section
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;
IF(@excludePastDueModules = 0 AND @tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Yesterday','enrolledDate',1,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Today','enrolledDate',2,@tmpCount);
	SET @tmpCount=0;
	END
	
SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 7 days','enrolledDate',4,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 30 days','enrolledDate',5,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 90 days','enrolledDate',6,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 180 days','enrolledDate',7,@tmpCount)
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('Last 365 days','enrolledDate',8,@tmpCount);
	SET @tmpCount=0;
	END

SELECT @tmpCount=Count(*) from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
IF(@tmpCount>0)
	BEGIN
	INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
	VALUES('> 365 days ago','enrolledDate',9,@tmpCount);
	SET @tmpCount=0;
	END
SET @tmpCount=0;

--Check for in progress, not started and insert
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0);
	
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',1,@tmpCount);
		SET @tmpCount=0;
	END
	
	SELECT @tmpCount=Count(Module_ID) FROM #allModulesToFilter as m INNER JOIN Module_Audiences as ma on m.moduleId=ma.Module_ID
	AND ma.User_Id=@userId AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0);
	IF(@tmpCount>0)
	BEGIN
		INSERT INTO #applicableFilters(FilterName,FilterSection,FilterValueId,FilterCount)
		VALUES('','status',0,@tmpCount);
		SET @tmpCount=0;
	END	
--END

--Filter initializations to filter out modules

--Module providers
DECLARE @tblFilterModuleProviders table(Module_Provider int);
IF (@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
BEGIN
	insert into @tblFilterModuleProviders SELECT Item FROM UTIL_SplitString(@moduleProviders,',');
END

--Skill Ids
DECLARE @tblFilterSkillIds table(Skill_ID int);
IF (@skills IS NOT NULL and LEN(@skills) > 0)
BEGIN
	insert into @tblFilterSkillIds SELECT Item FROM UTIL_SplitString(@skills,',');
END

--Program Ids
DECLARE @tblFilterProgramIds table(Program_Id int);
IF (@programs IS NOT NULL and LEN(@programs) > 0)
BEGIN
	insert into @tblFilterProgramIds SELECT Item FROM UTIL_SplitString(@programs,',');
END

--Status
DECLARE @tblFilterStatus table(Status int);
IF (@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	insert into @tblFilterStatus SELECT Item FROM UTIL_SplitString(@status,',');
END

--Enrolled Periods
DECLARE @tblFilterEnrollPeriods table(EnrollPeriods int);
IF (@enrolledPeriods IS NOT NULL and LEN(@enrolledPeriods) > 0)
BEGIN
	insert into @tblFilterEnrollPeriods SELECT Item FROM UTIL_SplitString(@enrolledPeriods,',');
END

--Due Periods
DECLARE @tblFilterDuePeriods table(DuePeriods int);
IF (@duePeriods IS NOT NULL and LEN(@duePeriods) > 0)
BEGIN
	insert into @tblFilterDuePeriods SELECT Item FROM UTIL_SplitString(@duePeriods,',');
END

DECLARE @tblEnrolledModuleIds table(moduleId int);
DECLARE @tblDueModuleIds table(moduleId int);
DECLARE @tblModuleProviderFilterIds table(moduleId int);

--Deleting Filtered values from #allModulesToFilter
IF(@moduleProviders IS NOT NULL and LEN(@moduleProviders) > 0)
	BEGIN
		INSERT INTO @tblModuleProviderFilterIds Select moduleId from #allModulesToFilter AS am inner join Modules as m on am.moduleId=m.Module_ID
														inner join MOOC_Course_Catalog AS mcc on mcc.MOOC_Course_ID=m.Module_LessonId
														inner join MOOC_Partners as mp on mp.Partner_ID=mcc.Partner_ID
														AND mcc.Partner_ID IN (Select Module_Provider from @tblFilterModuleProviders)
		INSERT INTO @tblModuleProviderFilterIds 
		SELECT Module_ID FROM Modules 
		WHERE  Module_ID IN (SELECT moduleId FROM #allModulesToFilter)
		AND    Module_Metadata IS NOT NULL AND LEN(Module_Metadata) > 0
		AND    JSON_VALUE(Module_Metadata, '$.moduleCourseType') IN (SELECT Module_Provider FROM @tblFilterModuleProviders);
		DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblModuleProviderFilterIds);
	END

IF(@skills IS NOT NULL and LEN(@skills) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (
	SELECT moduleId from #allModulesToFilter as m 
	inner join Modules as mod on mod.Module_ID=m.moduleId 
	inner join Skills as s on mod.Skill_ID=s.Skill_ID
	AND s.Skill_ID IN (Select Skill_ID from @tblFilterSkillIds));	

IF(@programs IS NOT NULL and LEN(@programs) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (
	SELECT moduleId from #allModulesToFilter as m 
	inner join Modules as mod on mod.Module_ID=m.moduleId 
	inner join Skills as s on mod.Skill_ID=s.Skill_ID
	AND s.Program_Id IN (Select Program_Id from @tblFilterProgramIds));	

IF(@status IS NOT NULL and LEN(@status) > 0)
BEGIN
	IF(LEN(@status)=1)
	BEGIN
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=1)) --In Progress
			BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
																AND (ma.Is_Complete=0 AND ma.Completion_Percentage>0));
			END
		IF(EXISTS(SELECT Status from @tblFilterStatus WHERE Status=0)) --Not Started
		BEGIN
			DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (Select moduleId from #allModulesToFilter AS m inner join Module_Audiences as ma on m.moduleId=ma.Module_ID
																AND ma.User_Id=@userId
															AND (ma.Is_Complete=0 AND ma.Completion_Percentage=0));
		END
	END	
END

IF(@enrolledPeriods IS NOT NULL AND LEN(@enrolledPeriods)>0)
BEGIN
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=1)) --YESTERDAY
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=1;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=2)) --Today
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)=0;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=4)) --LAST 7 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=7;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=5)) --LAST 30 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=30;		
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=6)) --LAST 90 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=90;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=7)) --LAST 180 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=180;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=8)) --LAST 365 Days
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)<=365;
	IF(EXISTS(SELECT EnrollPeriods from @tblFilterEnrollPeriods WHERE EnrollPeriods=9)) --Greater than 365 Days ago
		INSERT INTO @tblEnrolledModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,DATEADD(MINUTE,@timeZoneOffset,enrolledOn),@currentDateTime)>365;
	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblEnrolledModuleIds);
END

IF(@duePeriods IS NOT NULL AND LEN(@duePeriods)>0)
BEGIN
	IF(@excludePastDueModules = 0 AND EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=-1)) --Past Due Date
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=2)) --Today
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=0;	
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=3)) --Tomorrow
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))=1;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=10)) --Next 7 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND  DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=7;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=11)) --Next 30 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=30;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=12)) --Next 90 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=90;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=13)) --Next 180 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=180;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=14)) --Next 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>=0 AND DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))<=365;
	IF(EXISTS(SELECT DuePeriods from @tblFilterDuePeriods WHERE DuePeriods=15)) --Greater than 365 days
		INSERT INTO @tblDueModuleIds SELECT moduleId from #allModulesToFilter WHERE DATEDIFF(DAY,@currentDateTime,DATEADD(MINUTE,@timeZoneOffset,dueDate))>365;

	DELETE FROM #allModulesToFilter WHERE moduleId NOT IN (SELECT moduleId from @tblDueModuleIds);
END

SET @selfPacedModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 1);
SET @liveModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 2);
SET @moocModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 3);
SET @iltModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 4);

--Filtering Module types after fetching module types count
DECLARE @tblFilterModuleTypes table(Module_Type int);
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

SET @selfPacedModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 1);
SET @liveModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 2);
SET @moocModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 3);
SET @iltModuleCount = (Select Count(moduleId) from #allModulesToFilter where ModuleType = 4);

--Filtering Module types after fetching module types count
IF (@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
BEGIN
	insert into @tblFilterModuleTypes SELECT Item FROM UTIL_SplitString(@moduleTypes,',');
END

--Deleting Filtered values from #@tblFilterModuleTypes
IF(@moduleTypes IS NOT NULL and LEN(@moduleTypes) > 0)
	DELETE FROM #allModulesToFilter WHERE moduleType NOT IN (SELECT Module_Type from @tblFilterModuleTypes);

SET @filteredModulesCount = (Select Count(moduleId) from #allModulesToFilter);

--
IF @sortColumn = 0  
BEGIN  
 INSERT INTO  
 #tblAccessibleModules  
  Select * from #tblSPModules   
  union  
  Select * from #tblLiveModules 
  union  
  Select * from #tblILTModules  Order By lastAccessedOn DESC, enrolledOn DESC
  
INSERT INTO #tblAccessibleModules
Select * from #tblMoocModules Order by lastAccessedOn DESC, enrolledOn DESC;

DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);

IF @rowCount > 0 
	BEGIN
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules order by lastAccessedOn DESC, enrolledOn DESC   
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	END
Else  
 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
 Select * from #tblAccessibleModules order by lastAccessedOn DESC, enrolledOn DESC   
END  
ELSE
BEGIN
	INSERT INTO  
	 #tblAccessibleModules  	
	  Select * from #tblSPModules
	  union  
	  Select * from #tblLiveModules  
	  union  
	  Select * from #tblILTModules  
	  union  
	  Select * from #tblMoocModules 

	--Filtering out results based on filter
	DELETE FROM #tblAccessibleModules where moduleId NOT IN(Select moduleId from #allModulesToFilter);
	-- Sort by Due Date  
	IF @sortColumn = 1  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	 ASC OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By dueDate,modulePriority   
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By dueDate DESC,modulePriority   
	END  
	-- Sort by Enrollment Date  
	ELSE IF @sortColumn = 2  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By enrolledOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By enrolledOn DESC,modulePriority ASC  
	END  
	
	-- Sort by Last accessed on  
	ELSE IF @sortColumn = 3  
	BEGIN  
	IF @rowCount > 0  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	 OFFSET @offset ROWS FETCH NEXT @rowCount ROWS ONLY  
	Else  
	IF @sortType = 0  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn,modulePriority ASC  
	ELSE  
	 INSERT INTO #tblFinalResult (moduleId,moduleType,modulePriority,dueDate,lastAccessedOn,enrolledOn,isRetired,removedOn,versionNumber,versionName,parentModuleId)  
	 Select * from #tblAccessibleModules Order By lastAccessedOn DESC,modulePriority ASC  
	END  
END

select   
moduleId,  
moduleType,  
modulePriority,  
dueDate,  
lastAccessedOn,  
enrolledOn,  
(  
 select TOP 1  
 Module_ID as moduleId,  
 Enrollment_Type as enrollmentType,  
 Audience_Metadata as audienceMeta,  
 Participation_Log as participationLog,  
 Completion_Percentage as completionPercentage,  
 Is_Complete as isCompleted,  
 Completion_Due_Date as completionDueDate,  
 Started_on as startedOn,
 Published_On as publishedDate,  
 Updated_On as updatedOn  
 from Module_Audiences where Module_Id = moduleId and User_Id = @userId  
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleAudienceJSON,  
(  
 select TOP 1  
 Module_Type as moduleType,
 Module_LessonId as lessonId,  
 Module_ID as moduleId,  
 Module_Name as name,  
 Module_Activity_Count as activityCount,  
 Module_Metadata as metaInformation,  
 Module_Due_Date as moduleDueDate,  
 Module_State as state,  
 Skill_ID as skillId,  
 Module_Description as description,  
 Module_Auto_Publish as autoPublish,  
 Allow_Self_Enrollment as allowSelfEnrollment,
 Module_Image_URL as imageUrl, 
 Module_Cost AS moduleCost,
 CASE 
      WHEN Is_Retired = 1 AND DATEDIFF(DAY,GETUTCDATE(), Removed_On) >= 0 THEN 1 
      ELSE 0 
 END AS isRetired,
 Removed_On AS removedOn,
 Version_Number AS versionNumber,
 Version_Name AS versionName,
 Parent_Module_Id AS parentModuleId
 from Modules where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleJSON,  
(  
 select  
 mpq.Prerequesite_Module_Id as PrerequesiteModuleId,  
 mpq.Module_Id as ModuleId,
 m.Module_Name as name,
 ma.Is_Complete as isComplete,
 ( select Parent_Module_Id from Modules where Module_id = mpq.Prerequesite_Module_Id ) as PrerequesiteParentModuleId
 from Module_Prerequisites mpq
 JOIN Modules m on mpq.Prerequesite_Module_Id = m.Module_ID
 LEFT JOIN Module_Audiences ma on mpq.Prerequesite_Module_Id = ma.Module_ID and ma.User_Id = @userId
 where mpq.Module_Id = moduleId
 FOR JSON PATH  
) as modulePrerequisitesJSON,  
(  
 select  
 Module_Activities_Mapping.Activity_ID as activityId,  
 cast  
 (  
 case   
 when exists (select 1 from Learner_Activity_Completion where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = @userId and Is_Complete = 1) then 1  
 else 0  
 end  
 as bit) as isConsumed,  
 Activity_Type_ID as activityType  
 from Module_Activities_Mapping inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID  
 where Module_Id = moduleId   
 FOR JSON PATH  
) as activitiesJSON,  
(  
 select TOP 1  
 Program_Id as programId,  
 Skill_Name as name  
 from Modules inner join Skills on Modules.Skill_Id = Skills.Skill_Id  
 where Module_Id = moduleId   
 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER  
) as moduleSkillJSON  
from #tblFinalResult 
ORDER BY Id  

SELECT * FROM #applicableFilters;
END    
GO
---- End of Script 17


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[DeleteAssignmentActivities]    
 @activityIds NVARCHAR(MAX)
AS  
BEGIN      
	BEGIN TRY      
		BEGIN TRANSACTION
			IF(@activityIds IS NOT NULL AND @activityIds <> '')
			BEGIN
			
				--DROP TABLE IF EXISTS #tempActivities					
				CREATE TABLE #tempActivities
				(
					Activity_ID INT
				)

				--DROP TABLE IF EXISTS #tempQuestions				
				CREATE TABLE #tempQuestions
				(
					Question_Id INT
				)

				INSERT INTO #tempActivities
					SELECT Value from STRING_SPLIT(@activityIds,',')

				DECLARE @QuestionIds NVARCHAR(MAX) = ''
				DECLARE @ASSIGNMENT_CONTEXT_TYPE INT = 2

				-- Related QuestionId for the Activities
				SET @QuestionIds =
				(
					SELECT DISTINCT STRING_AGG(Question_Id,',') FROM Question_Collection INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Question_Context_Id AND Question_Context_Type = @ASSIGNMENT_CONTEXT_TYPE
				)		

				INSERT INTO #tempQuestions
					SELECT Value from STRING_SPLIT(@QuestionIds,',')

				DECLARE @whereConditionForActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForActivity_Id = 'WHERE Activity_Id IN (' + @activityIds +')'

				DECLARE @whereConditionForAssignmentActivity_Id NVARCHAR(MAX)      
				SET @whereConditionForAssignmentActivity_Id = 'WHERE Assignment_Id IN (' + @activityIds +')'

				DECLARE @whereConditionForQuestionId NVARCHAR(MAX)      
				SET @whereConditionForQuestionId = 'WHERE Question_Id IN (' + @QuestionIds +')'

				DECLARE @whereConditionForGradeBook_Components NVARCHAR(MAX)      
				SET @whereConditionForGradeBook_Components = 'WHERE Component_Id IN (' + @activityIds +') AND Component_Type = 1'

				EXEC DeleteLearnerActivityAnalytics @activityIds

				EXEC InsertToDeletedTable 'GradeBook_Components',@whereConditionForGradeBook_Components;
				DELETE GradeBook_Components FROM GradeBook_Components INNER JOIN #tempActivities
					ON #tempActivities.Activity_ID = Component_Id AND Component_Type = 1

				EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForQuestionId;
				DELETE Question_User_Responses FROM Question_User_Responses INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_User_Responses.Question_Id
				
				EXEC InsertToDeletedTable 'Question_Collection',@whereConditionForQuestionId;
				DELETE Question_Collection FROM Question_Collection INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Question_Collection.Question_Id

				EXEC InsertToDeletedTable 'Assignment_Rubrics',@whereConditionForQuestionId;
				DELETE Assignment_Rubrics FROM Assignment_Rubrics INNER JOIN #tempQuestions
					ON #tempQuestions.Question_Id = Assignment_Rubrics.Question_Id
				
				EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForAssignmentActivity_Id;
				DELETE Assignment_Participants FROM Assignment_Participants INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Assignment_Participants.Assignment_Id

				EXEC InsertToDeletedTable 'Assignments',@whereConditionForAssignmentActivity_Id;
				DELETE Assignments FROM Assignments INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Assignment_Id
				
				EXEC InsertToDeletedTable 'Module_Activities_Mapping',@whereConditionForActivity_Id;      
				DELETE Module_Activities_Mapping FROM Module_Activities_Mapping INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Module_Activities_Mapping.Activity_ID

				EXEC InsertToDeletedTable 'Activities',@whereConditionForActivity_Id;  
				DELETE Activities FROM Activities INNER JOIN #tempActivities 
					ON #tempActivities.Activity_ID = Activities.Activity_ID

				DELETE Assignment_Participants_Metadata FROM Assignment_Participants_Metadata INNER JOIN #tempActivities 
		        	ON #tempActivities.Activity_ID = Assignment_Participants_Metadata.Assignment_Id
					
			END
		COMMIT TRANSACTION      
	END TRY      
	BEGIN CATCH      
	 IF(@@TRANCOUNT > 0)      
	  ROLLBACK TRANSACTION;      
	 THROW      
	END CATCH    
END

GO
---- End of Script 18


SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER  PROCEDURE [dbo].[DeleteUsers]    
 @userIds NVARCHAR(max),    
 @isK12 INT    
AS  
      
BEGIN      
      
BEGIN TRY      
 BEGIN TRANSACTION      
  DECLARE @adminUserId INT      
  DECLARE @tblUserIds TABLE (UserId INT)      
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')      
  SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%' OR User_Contexts LIKE '%7%'))      
      
  INSERT INTO @tblUserIds SELECT Item FROM UTIL_SplitString(@userIds, ',')
  DECLARE @tblUserWithPermission TABLE (UserId INT)

  /*
  1  - add a skill permission
  18 - add a programm permission
  33 - create a journey permission
  */
  INSERT INTO @tblUserWithPermission SELECT DISTINCT user_id AS UserId FROM User_Product_Permissions 
									 WHERE User_Role_Permission_id in (1,18,33) 
									 GROUP BY user_Id  
									 HAVING count(DISTINCT User_Role_Permission_id) >= 3
  SET @adminUserId = (
					 SELECT TOP 1 Users.User_Id FROM Users 
					 JOIN @tblUserWithPermission uwp on uwp.UserId = Users.user_Id 
					 INNER JOIN User_Preference on Users.User_Id = User_Preference.User_Id
					 WHERE 
						 Users.User_Id  NOT IN (SELECT UserId FROM @tblUserIds)
						 AND User_Contexts LIKE '%1%' 
						 AND User_Contexts LIKE '%3%' 
						 AND User_status = 1
						 AND ISJSON(User_Preference.User_Preference) > 0 
						 AND JSON_VALUE(User_Preference.User_Preference,'$.autoAssignToNewSkills') = 'true'
					 ORDER BY user_contexts, Users.User_Id)

 IF @adminUserId IS NULL
 BEGIN
	SET @adminUserId = (SELECT TOP 1 User_Id FROM Users WHERE User_Id NOT IN (SELECT UserId FROM @tblUserIds) AND (User_Contexts LIKE '%3%'))      
  END
  
  DECLARE @whereConditionForUser_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_Id = 'WHERE User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_Id = 'WHERE Participant_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_Parent_Mapping NVARCHAR(MAX)      
  SET @whereConditionForStudent_Parent_Mapping = 'WHERE Student_User_Id IN (' + @userIds + ') OR Parent_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForStudent_User_Id NVARCHAR(MAX)      
  SET @whereConditionForStudent_User_Id = 'WHERE Student_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForJourney_Id NVARCHAR(MAX)      
  SET @whereConditionForJourney_Id = 'WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForCreated_By NVARCHAR(MAX)      
  SET @whereConditionForCreated_By = 'WHERE Created_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForMember_Id NVARCHAR(MAX)      
  SET @whereConditionForMember_Id = 'WHERE Member_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForAdmin_User_Id NVARCHAR(MAX)      
  SET @whereConditionForAdmin_User_Id = 'WHERE Admin_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForUser_IdOrManager_Id NVARCHAR(MAX)      
  SET @whereConditionForUser_IdOrManager_Id = 'WHERE User_Id IN (' + @userIds + ') OR Manager_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForParticipant_User_Id NVARCHAR(MAX)      
  SET @whereConditionForParticipant_User_Id = 'WHERE Participant_User_Id IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForDownloaded_By NVARCHAR(MAX)      
  SET @whereConditionForDownloaded_By = 'WHERE Downloaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForView_Id NVARCHAR(MAX)      
  SET @whereConditionForView_Id = 'WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForAttachment_Id NVARCHAR(MAX)      
  SET @whereConditionForAttachment_Id = 'WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (' + @userIds + '))'      
      
  DECLARE @whereConditionForUploaded_By NVARCHAR(MAX)      
  SET @whereConditionForUploaded_By = 'WHERE Uploaded_By IN (' + @userIds + ')'      
      
  DECLARE @whereConditionForModuleBatchInstructor NVARCHAR(MAX)    
  SET @whereConditionForModuleBatchInstructor = 'WHERE Instructor_User_Id IN (' + @userIds + ')'    
  
  DECLARE @whereConditionForEvaluatorUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluatorUserId = 'WHERE Evaluator_User_Id IN (' + @userIds + ')'

  DECLARE @whereConditionForEvaluateeUserId NVARCHAR(MAX)    
  SET @whereConditionForEvaluateeUserId = 'WHERE Evaluatee_User_Id IN (' + @userIds + ')'  
      
  UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)      
  UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)    
  UPDATE Module_Batches SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)  
  UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)
  UPDATE Learner_Journeys SET Created_By = @adminUserId WHERE Created_By IN  (SELECT UserId FROM @tblUserIds)
  Update Question_User_Responses SET User_Response_MetaData = JSON_MODIFY(User_Response_MetaData,'$.gradedByUserId',@adminUserId)  Where 
	User_Response_MetaData IS NOT NULL 
	AND User_Response_MetaData <> '' 
	AND ISJSON(User_Response_MetaData) = 1
	AND JSON_VALUE(User_Response_MetaData,'$.gradedByUserId') IN (SELECT UserId FROM @tblUserIds)  
      
      UPDATE Teams SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)   
	      
      Update Document_Activity_Details SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds);  
      
      EXEC InsertToDeletedTable 'Learner_Module_Summary',@whereConditionForUser_Id;      
      DELETE FROM Learner_Module_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);       
      
      EXEC InsertToDeletedTable 'Learner_Skill_Analytics',@whereConditionForUser_Id;      
      DELETE FROM Learner_Skill_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

     
   EXEC InsertToDeletedTable 'Module_Nomination_Invitees',@whereConditionForUser_Id;      
      DELETE FROM Module_Nomination_Invitees WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
      EXEC InsertToDeletedTable 'Module_Audiences',@whereConditionForUser_Id;      
      DELETE FROM Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
    
      EXEC InsertToDeletedTable 'User_Certificates',@whereConditionForUser_Id;      
      DELETE FROM User_Certificates WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
      
      EXEC InsertToDeletedTable 'Module_Batch_Instructors', @whereConditionForModuleBatchInstructor;    
      DELETE FROM Module_Batch_Instructors WHERE Instructor_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Participant_Activity_Engagement_Analytics',@whereConditionForParticipant_Id;      
      DELETE FROM Participant_Activity_Engagement_Analytics WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Skill_Users_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Skill_Users_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Team_Members',@whereConditionForMember_Id;      
      DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'User_Managers',@whereConditionForUser_IdOrManager_Id;      
      DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);      
      
      EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereConditionForAdmin_User_Id;     
      DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    UPDATE Quizzes SET Quiz_Author = @adminUserId WHERE Quiz_Author IN (SELECT UserId FROM @tblUserIds)      
    UPDATE Assignments SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)      
      
    EXEC InsertToDeletedTable 'Feedback_Responses',@whereConditionForUser_Id;      
    DELETE FROM Feedback_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard_Log',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Leaderboard',@whereConditionForUser_Id;      
    DELETE FROM Leaderboard WHERE User_Id IN (SELECT UserId FROM @tblUserIds);          
      
    EXEC InsertToDeletedTable 'Learner_Activity_Analytics',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Analytics WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Learner_Activity_Completion',@whereConditionForUser_Id;      
    DELETE FROM Learner_Activity_Completion WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Activity_View_Log',@whereConditionForUser_Id;      
    DELETE FROM Activity_View_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participant_Answers',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participant_Answers WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Quiz_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Quiz_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Device_Notification_Register',@whereConditionForUser_Id;      
    DELETE FROM User_Device_Notification_Register WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Content_Download_Log',@whereConditionForDownloaded_By;      
    DELETE FROM User_Content_Download_Log WHERE Downloaded_By IN (SELECT UserId FROM @tblUserIds);      
      
    
    DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 
	
	DELETE FROM User_Sensitive_Meta_Data WHERE User_Id in (SELECT UserId from @tblUserIds);
      
    EXEC InsertToDeletedTable 'User_Preference',@whereConditionForUser_Id;      
    DELETE FROM User_Preference WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
 EXEC InsertToDeletedTable 'User_Password_History',@whereConditionForUser_Id;      
    DELETE FROM User_Password_History WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
  
 EXEC InsertToDeletedTable 'User_Password_Log',@whereConditionForUser_Id;      
    DELETE FROM User_Password_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'User_Sessions',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    EXEC InsertToDeletedTable 'User_Sessions_Archived',@whereConditionForUser_Id;      
    DELETE FROM User_Sessions_Archived WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
      
    EXEC InsertToDeletedTable 'User_Product_Permissions',@whereConditionForUser_Id;      
    DELETE FROM User_Product_Permissions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Notifications',@whereConditionForUser_Id;      
    DELETE FROM Notifications WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Comments',@whereConditionForView_Id;      
    DELETE FROM BuzzPost_Comments WHERE View_Id IN (SELECT View_Id FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'BuzzPost_Views',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Views WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'BuzzPost_Audience',@whereConditionForUser_Id;      
    DELETE FROM BuzzPost_Audience WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Assignment_Participants',@whereConditionForParticipant_User_Id;      
    DELETE FROM Assignment_Participants WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
    DELETE FROM Assignment_Participants_Metadata WHERE Participant_User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'Question_User_Responses',@whereConditionForUser_Id;      
    DELETE FROM Question_User_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);      
      
    EXEC InsertToDeletedTable 'File_Attachment_Pages',@whereConditionForAttachment_Id;      
    DELETE FROM File_Attachment_Pages WHERE Attachment_Id IN (SELECT Attachment_Id FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds));      
      
    EXEC InsertToDeletedTable 'File_Attachments',@whereConditionForUploaded_By;      
    DELETE FROM File_Attachments WHERE Uploaded_By IN (SELECT UserId FROM @tblUserIds);       
      
 EXEC InsertToDeletedTable 'Password_Reset_Link_Audit_Log',@whereConditionForUser_Id;   
 DELETE FROM Password_Reset_Link_Audit_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForUser_Id;      
    DELETE FROM Journey_Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 

    DELETE FROM Journey_User_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_Transactions',@whereConditionForUser_Id;      
    DELETE FROM Wallet_Transactions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Wallet_User_Allocations',@whereConditionForUser_Id;      
    DELETE FROM Wallet_User_Allocations WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'User_Restricted_Devices',@whereConditionForUser_Id;      
    DELETE FROM User_Restricted_Devices WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
 EXEC InsertToDeletedTable 'Learning_Context_User_Mapping',@whereConditionForUser_Id;      
      DELETE FROM Learning_Context_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   
     
    DELETE FROM Metrics_Value WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
  
   -- Will be removed once we migrated to Metrics 2.0
	IF OBJECT_ID ('Metrics_Summary', 'U') IS NOT NULL
	BEGIN
		DELETE FROM Metrics_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  
	END

	DELETE FROM UDF_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

    DELETE FROM Live_Session_To_Entity_Module_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
     
  -- Coaching Tables --  
  CREATE TABLE #coachingSessions  
  (  
    coachingId INT  
  );  
  
  INSERT INTO #coachingSessions  
  Select Coaching_Id from Coaching_Sessions WHERE Coach_User_Id IN (Select userId from @tblUserIds) OR Coachee_User_Id IN (Select userId from @tblUserIds)  
  
  Delete Coaching_Skill_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Attachments where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Module_Mapping where Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  Delete Coaching_Sessions where  Coaching_Id IN (Select coachingId from #coachingSessions)  
  
  
  
  -- Coaching Tables --  
  
 -----OJT TABLES---  
DELETE FROM OJT_Attempts where Evaluatee_Id in (SELECT UserId FROM @tblUserIds);   
DELETE FROM OJT_Audience_Summary Where Audience_User_Id in (SELECT UserId FROM @tblUserIds);   
Delete from OJT_Durations where Evaluatee_Id in (SELECT UserId FROM @tblUserIds);   
  
-------------OJT Tables ends-------  
  
 --- Evaluations Delete Start    
    
 --- Deleting for Evalutaion Type 1 (Module evaluation), Type 2 (360 degree) ,Type 3 (Standalone) and Type 4 (Journey). We will delete the response since the user no longer available in the system.    
 --- We will delete the response and audience records.    
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluatorUserId;   
 DELETE Evaluation_Responses from    
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);      
    
 EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluateeUserId;    
 DELETE Evaluation_Responses from    
 Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (2,5) and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);  
    
 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluatorUserId;  
 DELETE Evaluation_Audiences from    
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (1,2,3,4) and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);      
  
 --Deleting Evaluation Type 2 (360 degree)  
 DELETE Evaluation_Audiences_Import from    
 Evaluation_Audiences_Import inner join Evaluations on Evaluation_Audiences_Import.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type = 2 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds) OR Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds)    
  
 EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluateeUserId;       
 DELETE Evaluation_Audiences from    
 Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id    
 where Evaluation_Type in (2,5) and Evaluatee_User_Id  IN (SELECT UserId FROM @tblUserIds);    
  
  
 --- Evaluations Delete End    
 
    --- eSignature audit Delete

  DELETE FROM E_Signature_Audit_Logs WHERE Learner_Id IN (SELECT UserId FROM @tblUserIds);


    DELETE FROM Leaderboard_Redemption_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);   

    -- Proctored Tables
    DELETE FROM User_FacialImage WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

   -- Skill Assessment of users table
   DELETE FROM Skill_User_Assessments WHERE User_Id IN (SELECT UserId FROM @tblUserIds);
	
	-- User Skill Proficiency Table
	DELETE FROM User_Skill_Progress WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	
	-- User Career Progression Table
	DELETE FROM User_career_progression WHERE User_Id IN (SELECT UserId FROM @tblUserIds);	


   -- Artifact_Audiences Table
   EXEC InsertToDeletedTable 'Artifact_Audiences',@whereConditionForUser_Id;      
	DELETE FROM Artifact_Audiences WHERE User_Id IN (SELECT UserId FROM @tblUserIds);	
  
    EXEC InsertToDeletedTable 'Users',@whereConditionForUser_Id;      
    DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	select @adminUserId
    
 COMMIT TRANSACTION      
END TRY      
BEGIN CATCH      
 IF(@@TRANCOUNT > 0)      
  ROLLBACK TRANSACTION;      
 THROW      
END CATCH      
      
END

  
GO
---- End of Script 19


ALTER TABLE Journey_User_Summary  
ADD CONSTRAINT PK_JourneyUserSummary 
PRIMARY KEY CLUSTERED (Journey_Id, User_Id) 
WITH (ONLINE = ON);

GO
---- End of Script 20


DROP TRIGGER IF EXISTS [dbo].[TrgAfterInsert_Users];

GO
---- End of Script 21


ALTER TABLE 
    Organization_Information  
ALTER
     COLUMN Native_Apps NVARCHAR(3000);
GO

--Query to add customDeepLinkScheme in native apps
UPDATE Organization_Information
SET Native_Apps = JSON_MODIFY(Native_Apps, '$.customDeepLinkScheme', '')
GO




--Query to add isFirebaseDeepLinkEnabled key in AppSettings 42
IF (SELECT JSON_VALUE(Setting_Value, '$.firebase.isFirebaseDeepLinkEnabled') FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
    PRINT 'Adding isFirebaseDeepLinkEnabled property in firebase under Setting_Id = 42';
    UPDATE Application_Settings 
    SET Setting_Value = JSON_MODIFY(Setting_Value, '$.firebase.isFirebaseDeepLinkEnabled', CAST(1 AS BIT))
    where Setting_Id = 42
END
ELSE
    PRINT 'isFirebaseDeepLinkEnabled property is already exists in firebase under Setting_Id = 42';
GO
---- End of Script 22


-- Cleanup shortened URLS in Organization_Information table
IF (SELECT JSON_VALUE(Native_Apps, '$.clientShortenedUrl') FROM Organization_Information) IS NOT NULL
BEGIN
    UPDATE Organization_Information
    SET Native_Apps = JSON_MODIFY(Native_Apps, '$.clientShortenedUrl', NULL);
END
ELSE
    PRINT 'clientShortenedUrl property not exists in native apps';
GO



-- Cleanup shortenedUrls in Artifacts table
UPDATE Artifacts
SET Meta_Data = JSON_MODIFY(Meta_Data, '$.shareableLink', NULL)
WHERE 
    ISJSON(Meta_Data) > 0
    AND JSON_VALUE(Meta_Data, '$.shareableLink') IS NOT NULL;
GO



-- Cleanup shortenedUrls in Modules table
UPDATE Modules
SET Module_Metadata = JSON_MODIFY(
    JSON_MODIFY(Module_Metadata, '$.moduleShortenUrl', NULL),
    '$.landingPageEnrollmentPopupShortenUrl', NULL
)
WHERE 
    ISJSON(Module_Metadata) > 0
    AND (
        JSON_VALUE(Module_Metadata, '$.moduleShortenUrl') IS NOT NULL
        OR JSON_VALUE(Module_Metadata, '$.landingPageEnrollmentPopupShortenUrl') IS NOT NULL
    );
GO
---- End of Script 23


IF NOT EXISTS (
    SELECT * 
    FROM INFORMATION_SCHEMA.TABLES 
    WHERE TABLE_SCHEMA = 'dbo' 
    AND TABLE_NAME = 'Module_Audience_Metadata'
)
BEGIN
CREATE TABLE [dbo].[Module_Audience_Metadata] (
    [Id] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [Module_Id] INT NOT NULL,
    [User_Id] INT NOT NULL,
    [Batch_Id] INT NULL,
    [Enrollment_Type] INT NULL,
    [Participant_Mode] INT NULL,
    [Webhook_Response] NVARCHAR(MAX) NULL,
    [Created_Date] DATETIME2 DEFAULT GETDATE(),
    [Updated_Date] DATETIME2 DEFAULT GETDATE(),
    
    INDEX IX_Module_Audience_Metadata_Module_User ([Module_Id], [User_Id]),
    INDEX IX_Module_Audience_Metadata_Batch ([Batch_Id])
);
END

IF NOT EXISTS (
    SELECT * 
    FROM INFORMATION_SCHEMA.TABLES 
    WHERE TABLE_SCHEMA = 'dbo' 
    AND TABLE_NAME = 'Module_Participation_Log'
)
BEGIN
CREATE TABLE [dbo].[Module_Participation_Log] (
    [Id] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [Module_Id] INT NOT NULL,
    [User_Id] INT NOT NULL,
    [Batch_Id] INT NULL,
    [Attendance] INT NULL,
    [Comments] NVARCHAR(MAX) NULL,
    [Scanned_On] NVARCHAR(MAX) NULL,
    [Is_By_QR_Code] BIT NULL,
    [Join_Url] NVARCHAR(MAX) NULL,
    [Created_Date] DATETIME2 DEFAULT GETDATE(),
    [Updated_Date] DATETIME2 DEFAULT GETDATE(),
    
    INDEX IX_Module_Participation_Log_Module_User ([Module_Id], [User_Id]),
    INDEX IX_Module_Participation_Log_Batch ([Batch_Id])
);
END

IF NOT EXISTS (
    SELECT * 
    FROM INFORMATION_SCHEMA.TABLES 
    WHERE TABLE_SCHEMA = 'dbo' 
    AND TABLE_NAME = 'Module_Session_Participation_Log'
)
BEGIN
CREATE TABLE [dbo].[Module_Session_Participation_Log] (
    [Id] BIGINT IDENTITY(1,1) PRIMARY KEY,
    [Module_Id] INT NOT NULL,
    [User_Id] INT NOT NULL,
    [Batch_Id] INT NULL,
    [Session_Id] INT NULL,
    [Attendance] INT NULL,
    [Comments] NVARCHAR(MAX) NULL,
    [Scanned_On] NVARCHAR(MAX) NULL,
    [Is_By_QR_Code] BIT NULL,
    [Join_Url] NVARCHAR(MAX) NULL,
    [Created_Date] DATETIME2 DEFAULT GETDATE(),
    [Updated_Date] DATETIME2 DEFAULT GETDATE(),
    
    INDEX IX_Module_Session_Participation_Log_Module_User ([Module_Id], [User_Id]),
    INDEX IX_Module_Session_Participation_Log_Batch_Session ([Batch_Id], [Session_Id])
);
END


---- End of Script 24


CREATE TABLE Assignment_Participants_Metadata (
    Assignment_Id INT NOT NULL,
    Participant_User_Id INT NOT NULL,
    Evaluator_Id INT NOT NULL,
    Is_Evaluated BIT NOT NULL,
    Updated_On DATETIME NOT NULL DEFAULT GETDATE()
);

CREATE CLUSTERED INDEX IX_AssignmentParticipantsMetadata_Assignment_Participant_Assignment_Id_Participant_User_Id_Evaluator_Id
ON Assignment_Participants_Metadata (Assignment_Id, Participant_User_Id,Evaluator_Id);


---- End of Script 25
