

-- =======================================================
-- Create Stored Procedure Template for Azure SQL Database
-- =======================================================
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Create Date: 10/Nov/2022
-- Description: Stored procedure to take the participants of a Classroom batch based on the enrollment mode and other filters
-- =============================================
CREATE OR ALTER PROCEDURE GetClassroomParticipants
(    
	@moduleId INT ,
	@batchId INT,
	@participantMode INT,
	@searchString NVARCHAR(MAX) = NULL,
	@searchStringEncrypted NVARCHAR(MAX) = NULL,
	@firstName NVARCHAR(150) = NULL,
	@lastName NVARCHAR(150) = NULL,
	@email NVARCHAR(150) = NULL,
	@userName NVARCHAR(150) = NULL,
	@userNameForEncryption NVARCHAR(150) = NULL,
	@emailForEncryption  NVARCHAR(150) = NULL,
	@udfFilterJson NVARCHAR(MAX) = NULL, --'[{"fieldId":40,"fieldValue":"421,1296,2558"}]'
	@sortByField NVARCHAR(150) = NULL,
	@sortOrder NVARCHAR(10) = NULL,
	@fetchAllUsers BIT = 0,
	@offSet INT = 0,
	@fetchCount INT = 0,
	@adminUserId INT = 1,
	@isReport BIT = 0,
	@isInstructorList BIT = 0,
	@inviteList BIT = 0,
	@timezoneOffsetInMins INT,
	@totalUserCount INT = 0 OUTPUT,
	@teamFilterIds NVARCHAR(MAX) = NULL,
	@userStatus INT = 0
)
AS
BEGIN
   DECLARE @ColumnEncrytpionEnabled BIT
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @userStatusInfo  INT
SET @userStatusInfo = IIF(@userStatus <> 0, @userStatus, null)


DECLARE @displayTime BIT 
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);

SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') FROM Application_Settings WHERE Setting_Id = 41)

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

DROP TABLE IF EXISTS #tblFilteredUserIds
CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);

DROP TABLE IF EXISTS #moduleAudienceIds
CREATE TABLE #moduleAudienceIds
(
	User_Id INT
)	


DECLARE @isUserFilterAvailable BIT = 0;

IF(@udfFilterJson IS NOT NULL OR @firstName IS NOT NULL OR @lastName IS NOT NULL OR @userNameForEncryption IS NOT NULL  OR @emailForEncryption IS NOT NULL OR @searchStringEncrypted IS NOT NULL OR @teamFilterIds IS NOT NULL OR @userStatusInfo IS NOT NULL)
BEGIN
	SET @isUserFilterAvailable = 1;
END

DECLARE @includeInActiveUsers BIT = 1;
DECLARE @userStatus_Active INT = 1,
		@userStatus_InActive INT = 2,
		@userStatus_Locked INT = 3,
		@userStaus_Guest INT = 4 ;
IF @userStatusInfo IS NOT NULL AND @userStatusInfo <> @userStatus_InActive
BEGIN
	SET @includeInActiveUsers = 0;
END


-- Skill score is not part of this list
IF(@sortByField = 'skillScore')
BEGIN
	SET @sortByField = 'U.Updated_On'
END

IF((@sortByField IS NULL OR (@sortByField = 'userName' OR @sortByField = 'email')) AND ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	SET @sortByField = 'U.Updated_On'
END
ELSE
BEGIN
	IF(@sortByField = 'userDisplayName')
		SET @sortByField = 'U.Display_Name'
	ELSE IF(@sortByField = 'userName')
		SET @sortByField = 'U.User_Name'
END


IF(@inviteList = 1)
BEGIN
	INSERT INTO #moduleAudienceIds
		SELECT ModuleAudience.userId
		FROM
		(
			SELECT Module_Id AS moduleId,
			User_Id AS participantId,
			User_Id AS UserId,
			participantMode,
			batchId,
			Participation_Log AS participationLog,
			Published_On AS enrolledDate
			FROM Module_Audiences
			CROSS APPLY 
			( 
				SELECT 
				JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId
				UNION  
				SELECT  
				participantMode,batchId
				FROM OPENJSON(Audience_Metadata,'$.additionalBatches') 
				WITH 
				( 
					participantMode INT '$.participantMode', 
					batchId INT '$.batchId'
				) 
			)AS audMeta
		) AS ModuleAudience
		WHERE moduleId = @moduleId AND batchId = @batchId;
END


IF(@isUserFilterAvailable = 1)
BEGIN
	IF(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
				EXEC FilterUserIdsForEncryptedDB @udfFilterJson,NULL,NULL,NULL,NULL,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,NULL,@userStatusInfo,NULL,@includeInActiveUsers,@searchStringEncrypted,NULL,null,NULL,NULL,NULL,NULL,@teamFilterIds
		END
	ELSE
		BEGIN
			INSERT INTO #tblFilteredUserIds
				EXEC FilterUserIds @udfFilterJson,NULL,NULL,NULL,NULL,@adminUserId,@firstName,@lastName,@userName,@email,NULL,@userStatusInfo,NULL,@includeInActiveUsers,@searchString,NULL,null,NULL,NULL,NULL,NULL,@teamFilterIds
		END
END
ELSE
BEGIN
	IF(@isInstructorList = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
			SELECT Instructor_User_Id from Module_Batch_Instructors WHERE Module_ID = @moduleId AND Batch_Id = @batchId
	END
	ELSE
	BEGIN
	IF(@inviteList = 1)
		BEGIN
			INSERT INTO #tblFilteredUserIds
					SELECT Module_Nomination_Invitees.User_Id from Module_Nomination_Invitees 
					WHERE Module_ID = @moduleId AND Batch_Id = @batchId
					AND (@participantMode = 1 OR not exists (select * From #moduleAudienceIds where User_Id = Module_Nomination_Invitees.User_Id))
		END
		ELSE
			BEGIN
				INSERT INTO #tblFilteredUserIds
					SELECT User_Id from Module_Audiences WHERE Module_ID = @moduleId
			END
	END
END


IF(@isInstructorList = 1)
BEGIN
	SET @totalUserCount = (SELECT COUNT(1) FROM Module_Batch_Instructors WHERE Module_Id = @moduleId AND Batch_Id = @batchId)
END
ELSE
BEGIN
	IF(@inviteList = 1)
	BEGIN
		SET @totalUserCount = (SELECT COUNT(1) FROM Module_Nomination_Invitees 
		JOIN #tblFilteredUserIds on #tblFilteredUserIds.User_Id = Module_Nomination_Invitees.User_Id
		WHERE Module_Nomination_Invitees.Module_Id = @moduleId AND Batch_Id = @batchId AND User_Status = @participantMode)
	END 
	ELSE
	BEGIN

		SET @totalUserCount = (SELECT COUNT(ModuleAudience.userId)
		FROM
		(
			SELECT Module_Id AS moduleId,
			User_Id AS participantId,
			User_Id AS UserId,
			participantMode,
			batchId,
			Participation_Log AS participationLog,
			Published_On AS enrolledDate
			FROM Module_Audiences
			CROSS APPLY 
			( 
				SELECT 
				JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId
				UNION  
				SELECT  
				participantMode,batchId
				FROM OPENJSON(Audience_Metadata,'$.additionalBatches') 
				WITH 
				( 
					participantMode INT '$.participantMode', 
					batchId INT '$.batchId'
				) 
			)AS audMeta
		) AS ModuleAudience
		JOIN #tblFilteredUserIds ON ModuleAudience.userId = #tblFilteredUserIds.User_Id
		WHERE moduleId = @moduleId AND batchId = @batchId
		AND (participantMode = @participantMode OR @participantMode IS NULL)
		);
	END
END


DECLARE @Query NVARCHAR(MAX) = '';


IF(@fetchAllUsers = 1)
BEGIN
	IF(@isInstructorList =1)
	BEGIN
		SELECT Instructor_User_Id FROM Module_Batch_Instructors MBI
		JOIN #tblFilteredUserIds on MBI.Instructor_User_Id = #tblFilteredUserIds.User_Id
		WHERE Module_Id = @moduleId AND Batch_Id = @batchId
	END
	IF(@inviteList = 1)
	BEGIN
		SELECT MNI.User_Id as userId FROM Module_Nomination_Invitees MNI
		JOIN #tblFilteredUserIds on MNI.User_Id = #tblFilteredUserIds.User_Id
		WHERE Module_Id = @moduleId AND Batch_Id = @batchId AND User_Status = @participantMode
	END
	ELSE
	BEGIN
		SELECT ModuleAudience.userId
		FROM
		(
			SELECT Module_Id AS moduleId,
			User_Id AS participantId,
			User_Id AS UserId,
			participantMode,
			batchId,
			Participation_Log AS participationLog,
			Published_On AS enrolledDate
			FROM Module_Audiences
			CROSS APPLY 
			( 
				SELECT 
				JSON_VALUE(Audience_Metadata,'$.participantMode') AS participantMode,
				JSON_VALUE(Audience_Metadata,'$.batchId') AS batchId
				UNION  
				SELECT  
				participantMode,batchId
				FROM OPENJSON(Audience_Metadata,'$.additionalBatches') 
				WITH 
				( 
					participantMode INT '$.participantMode', 
					batchId INT '$.batchId'
				) 
			)AS audMeta
		) AS ModuleAudience
		JOIN #tblFilteredUserIds ON ModuleAudience.userId = #tblFilteredUserIds.User_Id
		WHERE moduleId = @moduleId AND batchId = @batchId;
	END
	return
END


DECLARE @dateType NVARCHAR(30)
IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'


IF(@isInstructorList = 1)
	BEGIN
		SET @Query = 'SELECT 
			Module_Id AS moduleId,
			Instructor_User_Id AS participantId,
			Email AS emailId,
			Display_Name AS participantName,
			First_Name AS userFirstName,
			CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
			Last_Name AS userLastName,
			User_Name AS userName,
			First_Name AS FirstName,
			Last_Name AS LastName,
			Profile_Pic AS ProfilePic,
			Email,
			U.User_Id AS UserId,
			U.User_Name AS UserName,
			'+ @UdfSummaryColumnName +'
		FROM Module_Batch_Instructors MBI
		JOIN #tblFilteredUserIds on MBI.Instructor_User_Id = #tblFilteredUserIds.User_Id
		JOIN Users U ON MBI.Instructor_User_Id = U.User_Id
		LEFT JOIN UDF_Summary on U.User_Id = UDF_Summary.User_Id
		WHERE Module_Id = '+CAST(@moduleId AS NVARCHAR(10))+ ' AND Batch_Id = '+CAST(@batchId AS NVARCHAR(10)) +'
		ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
		+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY'
	END 
ELSE
	BEGIN
		IF(@inviteList = 1)
			BEGIN
			   SET @Query = 'SELECT U.Email as emailId,
			    U.User_Id AS UserId,
				Profile_Pic as userProfileImage,
				Display_Name participantName,
				First_Name userFirstName,
				Last_Name userLastName,
				User_Name userName,
				First_Name FirstName,
				First_Name LastName,
				Profile_Pic ProfilePic,
				Email,
				User_Name UserName,
				User_Profile_Links userProfileLinks,
				CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
				'+ @UdfSummaryColumnName +' FROM Module_Nomination_Invitees MNI
				JOIN #tblFilteredUserIds ON MNI.User_Id = #tblFilteredUserIds.User_Id
				JOIN Users U on MNI.User_Id = U.User_Id
				LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id 
				WHERE MNI.User_Status = '+ CAST(@participantMode AS NVARCHAR(10)) +' AND MNI.Module_Id = '+CAST(@moduleId AS NVARCHAR(10)) +' AND MNI.Batch_Id = '+CAST(@batchId AS NVARCHAR(10))+'
				ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
				+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY';
			END
		ELSE
			BEGIN
				SET @Query = '
				SELECT ModuleAudience.*,
				U.Email as emailId,
				Profile_Pic as userProfileImage,
				Display_Name participantName,
				First_Name userFirstName,
				Last_Name userLastName,
				User_Name userName,
				First_Name FirstName,
				First_Name LastName,
				Profile_Pic ProfilePic,
				Email,
				User_Name UserName,
				User_Profile_Links userProfileLinks,
				CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as createdOn,
				'+ @UdfSummaryColumnName +'
				FROM
				(
					SELECT Module_Id as moduleId,
					User_Id as participantId,
					User_Id as UserId,
					participantMode,
					Audience_Metadata  as metaInfo,
					batchId,
					Participation_Log as participationLog,
					CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as enrolledDate
					FROM Module_Audiences
					cross apply 
					( 
						select 
						JSON_VALUE(Audience_Metadata,''$.participantMode'') as participantMode,
						JSON_VALUE(Audience_Metadata,''$.batchId'') as batchId
						union  
						select  
						participantMode,batchId
						from OPENJSON(Audience_Metadata,''$.additionalBatches'') 
						with 
						( 
							participantMode int ''$.participantMode'', 
							batchId int ''$.batchId''
						) 
					)as audMeta
				) AS ModuleAudience
				JOIN #tblFilteredUserIds on ModuleAudience.userId = #tblFilteredUserIds.User_Id
				JOIN Users U on ModuleAudience.userId = U.User_Id
				LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id
				WHERE moduleId = '+CAST(@moduleId AS NVARCHAR(10))+ ' AND batchId = '+CAST(@batchId AS NVARCHAR(10)) + ' AND participantMode = '+ CAST(@participantMode AS NVARCHAR(10)) +'
				ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
				+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY'
			END
	END

EXEC(@Query)
END
GO
---- End of Script 1


/****** Object:  StoredProcedure [dbo].[GetModulesForAdmin]    Script Date: 18/03/2024 11:47:15 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetModulesForAdmin]
	@searchText NVARCHAR(MAX) = NULL,
    @offset INT = 0,
    @fetchCount INT = 20,
    @versionLocaleText NVARCHAR(100) = 'Version'
AS
BEGIN  
    SELECT 
        m.Module_ID AS ModuleId,
        CASE  WHEN CAST(ISNULL(JSON_VALUE(m.Module_Metadata,'$.versionSetting.isVersionEnabled'),0) AS BIT) = 1 
              THEN m.Module_Name + ' ( ' + @versionLocaleText + ' ' + m.Version_Name + ' )'
              ELSE m.Module_Name 
        END AS ModuleName,
        s.Skill_Name AS SkillName
    FROM Modules m
    JOIN Skills s ON m.Skill_ID = s.Skill_ID
    WHERE (ISNULL(@searchText, '') = '' OR m.Module_Name LIKE @searchText + '%')
    AND ISJSON(m.Module_Metadata) = 1
    ORDER BY m.Module_Name
    OFFSET @offset ROWS FETCH NEXT @fetchCount ROWS ONLY
END
GO
---- End of Script 2


CREATE OR ALTER FUNCTION [dbo].[GetTimeSpentQuery](@inputJson NVARCHAR(MAX))  
RETURNS NVARCHAR(MAX)  
AS  
BEGIN  
  

-- @fetchType 1 = Pagination Details, 2 = Results  
DECLARE @fetchType INT   
DECLARE @moduleType INT 
DECLARE @activityType INT   
DECLARE @provider INT   
DECLARE @offset INT   
DECLARE @fetchCount INT 
DECLARE @orderBy NVARCHAR(50)   
DECLARE @orderByType NVARCHAR(50)  
DECLARE @fromTimePeriod DATETIME  
DECLARE @toTimePeriod DATETIME   
DECLARE @whereQuery nvarchar(max)  
DECLARE @isReport bit 
DECLARE @includeTotalCount bit 
DECLARE @timezoneOffsetInMins int  
DECLARE @isudFilter int   
DECLARE @hasUserFilter int  

SET @fetchType = JSON_VALUE(@inputJson, '$.fetchType')
SET @moduleType = JSON_VALUE(@inputJson, '$.moduleType')
SET @activityType = JSON_VALUE(@inputJson, '$.activityType')
SET @provider = JSON_VALUE(@inputJson, '$.provider')
SET @offset = JSON_VALUE(@inputJson, '$.offset')
SET @fetchCount = JSON_VALUE(@inputJson, '$.fetchCount')
SET @orderBy = JSON_VALUE(@inputJson, '$.orderBy')
SET @orderByType = JSON_VALUE(@inputJson, '$.orderByType')
SET @fromTimePeriod = JSON_VALUE(@inputJson, '$.fromTimePeriod')
SET @toTimePeriod = JSON_VALUE(@inputJson, '$.toTimePeriod')
SET @whereQuery = JSON_VALUE(@inputJson, '$.whereQuery')
SET @isReport = JSON_VALUE(@inputJson, '$.isReport')
SET @includeTotalCount = JSON_VALUE(@inputJson, '$.includeTotalCount')
SET @timezoneOffsetInMins = JSON_VALUE(@inputJson, '$.timezoneOffsetInMins')
SET @isudFilter = JSON_VALUE(@inputJson, '$.isudfFilter')
SET @hasUserFilter = JSON_VALUE(@inputJson, '$.hasUserFilter')

DECLARE @spSelectColumns NVARCHAR(MAX)  
DECLARE @spQuery NVARCHAR(MAX) 
DECLARE @iltQuery NVARCHAR(MAX)   
DECLARE @iltPrePostQuery NVARCHAR(MAX)   
DECLARE @moocQuery NVARCHAR(MAX)   
DECLARE @artifactQuery  NVARCHAR(MAX)  
DECLARE @liveQuery NVARCHAR(MAX)
DECLARE @userIdsFilterQuery nvarchar(max) 
declare @ManagerHeaderColumnName AS nvarchar(max);
declare @ManagerHeaderColumnUserName AS nvarchar(max);

SET @userIdsFilterQuery  = '';
SET @spQuery = ''  
SET @iltQuery = ''
SET @iltPrePostQuery = ''
SET @moocQuery = '' 
SET @artifactQuery = ''
SET @liveQuery = ''

DECLARE @Query NVARCHAR(MAX)  
DECLARE @udfSummaryColumnName NVARCHAR(MAX)  
DECLARE @udfSummaryFields NVARCHAR(MAX)  
DECLARE @isUdfOrderBy BIT   
DECLARE @managerColumnName nvarchar(max)  
DECLARE @managerColumnUserName nvarchar(max)  
DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

SELECT @udfSummaryColumnName = ISNULL(@udfSummaryColumnName + ',','')   
    + columnName  
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'MAX(Field_Value_' + cast(Field_ID as varchar(10)) else 'MAX(List_Item_Value_' + cast(Field_ID as varchar(10)) end + ') as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name
) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  


SELECT @udfSummaryFields = ISNULL(@udfSummaryFields + ',','')   
    + columnName  
FROM (SELECT Field_Id, IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
IF EXISTS(select value from string_split(@udfSummaryFields,',') where value = @orderBy)  
SET @isUdfOrderBy = 1  

IF @isReport = 1  
BEGIN  
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
			FROM   (SELECT '(select Display_Name from Users where User_Id = MAX(#tblUserManagerMapping.[' + Manager_Type_Name + ' User Id])) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
					FROM   Manager_Type_Definitions) AS columnNames;
SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
			FROM   (SELECT '(select User_Name from Users where User_Id = MAX(#tblUserManagerMapping.[' + Manager_Type_Name + ' User Id])) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
					FROM   Manager_Type_Definitions) AS columnNames;
END  
  
declare @moduleTerminology VARCHAR(300) 
declare @artifactTerminology VARCHAR(300)
declare @spTerminology VARCHAR(300)
declare @iltTerminology VARCHAR(300)    
declare @moocTerminology VARCHAR(300) 
declare @liveTerminology VARCHAR(300)
declare @batchTerminology VARCHAR(300) 

SET @moduleTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')  
SET @artifactTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_artefact' and Language = 'en')  
SET @spTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_selfpaced_module' and Language = 'en')  
SET @iltTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_classroom_module' and Language = 'en')    
SET @moocTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_mooc_module' and Language = 'en')  
SET @liveTerminology = (select SingularForm from Terminology_View where ItemIdentifier = 'term_live_module' and Language = 'en')  
SET @batchTerminology = 'Batch' 

  
declare @activityTypeHeaderAlias VARCHAR(300) 
declare @activityNameHeaderAlias VARCHAR(300)
declare @providerHeaderAlias VARCHAR(300) 
declare @moduleTypeHeaderAlias VARCHAR(300) 
declare @moduleNameHeaderAlias VARCHAR(300)
declare @activityStatusHeaderAlias VARCHAR(300) 
declare @durationHeaderAlias VARCHAR(300) 
declare @enrolledOnHeaderAlias VARCHAR(300) 
declare @completedOnHeaderAlias VARCHAR(300) 
declare @languageHeaderAlias VARCHAR(300)
declare @userIdAlias VARCHAR(300)
declare @userNameAlias VARCHAR(300) 
declare @emailAlias VARCHAR(300) 
declare @userStatusAlias VARCHAR(300) 
declare @versionNumberAlias VARCHAR(300)

SET @activityTypeHeaderAlias = iif(@isReport = 1, '[Activity Type]', 'activityType')  
SET @activityNameHeaderAlias = iif(@isReport = 1, '[Activity Name]', 'activityName')  
SET @providerHeaderAlias = iif(@isReport = 1, '[Provider]', 'provider')  
SET @moduleTypeHeaderAlias = iif(@isReport = 1, '[' + @moduleTerminology + ' Type]', 'moduleType')  
SET @moduleNameHeaderAlias = iif(@isReport = 1, '[' + @moduleTerminology + ' Name]', 'moduleName')  
SET @activityStatusHeaderAlias = iif(@isReport = 1, '[Activity Status]', 'activityStatus')  
SET @durationHeaderAlias = iif(@isReport = 1, '[Duration (mins)]', 'duration')  
SET @enrolledOnHeaderAlias = iif(@isReport = 1, '[Enrolled On]', 'enrolledOn')  
SET @completedOnHeaderAlias = iif(@isReport = 1, '[Completed On]', 'completedOn')  
SET @languageHeaderAlias = iif(@isReport = 1, '[Language]', 'language')  
SET @userIdAlias = iif(@isReport = 1, '[User ID]', 'userId')  
SET @userNameAlias = iif(@isReport = 1, '[User Name]', 'userName')  
SET @emailAlias = iif(@isReport = 1, '[Email]', 'email')  
SET @userStatusAlias = iif(@isReport = 1, '[User Status]', 'userStatus')  
SET @versionNumberAlias = iif(@isReport = 1, '[Version]', 'versionNumber')


DECLARE @isArtifactAvailable bit 
SET @isArtifactAvailable  = iif(exists (select 1 from Application_Settings where Setting_Id = 44 and JSON_VALUE(Setting_Value, '$.artifactModuleConfig.enabled') = 'true'), 1, 0);  

DECLARE @isVersionEnabled BIT = (SELECT 
                                    CAST(ISNULL(JSON_VALUE(Setting_value,'$.selfpacedModuleConfig.versionConfig.isVersionEnabled'),0) AS BIT) 
                                FROM Application_Settings 
                                where Setting_Id= 44)

DECLARE @versionNumberColumnClause NVARCHAR(MAX);
SET @versionNumberColumnClause = N'
									CASE 
										WHEN ISJSON(Modules.Module_Metadata) > 0 AND CAST(JSON_VALUE(Modules.Module_Metadata, ''$.versionSetting.isVersionEnabled'') AS BIT) = 1 
											THEN CONCAT(ISNULL(Modules.Version_Number, ''1''), ''.0'')
										ELSE  ''-'' 
									END
								'

declare @userDetailsColumns nvarchar(max)
declare @dummySelectQuery nvarchar(max) 
SET @userDetailsColumns = '' ;
SET @dummySelectQuery = '' ;


set @userDetailsColumns = N'
		null ' + iif(@isReport = 1, '[User ID]', 'userId') + ',
		null  ' + iif(@isReport = 1, '[User Name]', 'userName') + ',
		null ' + iif(@isReport = 1, '[Email]', 'email') + ',
		null  ' + iif(@isReport = 1, '[User Status]', 'userStatus') + '
'

set @dummySelectQuery = N' 
	select top 0 
		' + @userDetailsColumns + '
		' + IIF(@managerColumnName is not null, ',' + @managerColumnName,'') + '
		' + IIF(@managerColumnUserName is not null, ',' + @managerColumnUserName,'') + ',
		null ' + @languageHeaderAlias + ',
		null ' + @moduleNameHeaderAlias 
        + IIF(@isVersionEnabled = 1,', null ' + @versionNumberAlias,'') + ',
		null ' + @moduleTypeHeaderAlias + ',
		null ' + @providerHeaderAlias +',
		null ' + @activityTypeHeaderAlias + ',
		null ' + @activityNameHeaderAlias + ',
		null ' + @activityStatusHeaderAlias + ',
		null ' + @durationHeaderAlias + ',
		null timeSpent,
		null ' + @enrolledOnHeaderAlias + ',
		null ' + @completedOnHeaderAlias + '
		' + iif(isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '
	from Users
	LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	' + iif(@isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
'

IF isnull(@moduleType, 1) = 1  
BEGIN  
    SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'cast(Activities.Activity_Id as nvarchar(100)) as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'1 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,','+ @versionNumberColumnClause + @versionNumberAlias,'') + '
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @spTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',case   
        when Document_Activity_Details.Activity_Id is not null then  
            ''Go1 Activity''  
        else Constants_Activity_Types.Type_Name   
        end as ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1   
    then ''Completed''  
    else ''In Progress''  
    end as ' + @activityStatusHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
            2 * MAX(Activities.Estimated_Duration)
        )
    ) / 60.0 as decimal(18,2)) timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        2 * MAX(Activities.Estimated_Duration)  
    ) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
        sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
        IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
            JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
            2 * MAX(Activities.Estimated_Duration)
        )
    ) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @spQuery = N'               
    select  
        ' + @spSelectColumns + '  
    from   
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 1') + '  
    inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
    inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
    inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
    ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
    ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
        on Constants_Language.Disprz_Language_Code in (  
            iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
            iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
        )','') + '  
    ' + IIF(@orderBy = 'activityType' or @activityType is not null or @fetchType = 2,'left join Document_Activity_Details on Document_Activity_Details.Activity_Id = Learner_Activity_Analytics.Activity_Id  
        and Document_Activity_Details.file_extn=''zip''  
        and isnumeric(substring(reverse(Original_File_Url), 4, charindex(''/'', reverse(Original_File_Url)) - 4)) = 1','') + '  
    ' + IIF(@orderBy = 'provider' or @provider is not null or @fetchType = 2,'left join MOOC_PARTNERS on IIF(Modules.Module_Metadata = '''',0,cast(JSON_VALUE(Modules.Module_Metadata,''$.moduleCourseType'') as int)) = Partner_Id','') + '  
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
            select min(start_time) start_time, activity_id, user_id   
            from Learner_Activity_Analytics innerActAnalytics  
            where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
            group by activity_id, user_id   
        ) Activity_Audiences ','') + '  
  
    where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
    and Learner_Activity_Analytics.Meta_Data <> ''''
    and Modules.Module_Type=1  
    ' + iif(  
            @activityType is not null,   
            iif(  
                @activityType = 100,   
                ' and Document_Activity_Details.Activity_Id is not null '  
                , ' and Document_Activity_Details.Activity_Id is null and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)))   
        , '') + '  
    ' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '  
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Learner_Activity_Analytics.User_Id,  
        Activities.Activity_ID  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
        ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Document_Activity_Details.Activity_Id','') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name','') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number, Modules.Module_Metadata','') + '            
    ' 
END  

IF isnull(@moduleType, 2) = 2 and @activityType is null and @provider is null
BEGIN
SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'null as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'null as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English'' ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-''  ' + @versionNumberAlias,'') + '
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @liveTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null as ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',null as ' + @activityStatusHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Module_Est_Time as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',Cumulative_Time_Spent timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(Cumulative_Time_Spent as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',
		cast(cast(Cumulative_Time_Spent as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
	'

	SET @liveQuery = N'
	select  
        ' + @spSelectColumns + '  
    from  
	' + IIF(@fetchType = 1,'Module_Audiences', '#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id ') + '
	INNER JOIN Modules ON Modules.Module_Id = Module_Audiences.Module_Id AND Modules.Module_Type = 2
	' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '
	WHERE Module_Audiences.Is_Complete = 1
	AND Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '
	GROUP BY
	Module_Audiences.User_Id
	' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
	' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '
	' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
	' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Module_Name','') + '
	' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',Module_Type','') + '
	' + IIF(@orderBy = 'duration' or @fetchType = 2,',Module_Est_Time','') + '
	' + IIF(@orderBy = 'timeSpent' or @fetchType = 2,',Cumulative_Time_Spent','') + '
	' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Module_Audiences.Published_On','') + '
	' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Module_Audiences.Completed_On','') + '
    ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '
	'
END
 
IF isnull(@moduleType, 4) = 4 and isnull(@activityType, 101) = 101 and @provider is null  
BEGIN  
set @iltQuery = N'  
select 
        ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
        ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
        ' + IIF(@fetchType = 1,'cast(Modules.Module_Id  as nvarchar(100))as Entity_Id,','') + '  
        ' + IIF(@fetchType = 1,'4 as Entity_Type','') + '  
  
		' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                            when Users.User_Status = 1 then  
                                                ''Active''  
                                            when Users.User_Status = 2 then  
                                                ''Inactive''  
                                            when Users.User_Status = 3 then  
                                                ''Locked''  
                                            when Users.User_Status = 4 then  
                                                ''Guest''  
                                            else ''Unknown''  
                                        end as  ' + @userStatusAlias,'') + '  
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
		' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  + '
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English'' ' + @languageHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '
		' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-''  ' + @versionNumberAlias,'') + '
        ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',''' + @batchTerminology + ''' ' + @activityTypeHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Module_Batches.Batch_Name ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when ((Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0) OR Attendance_Status = ''present'')  
            then ''Completed''  
            when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)  
            then ''In Progress''  
            else  
            ''Not Started''  
            end as ' + @activityStatusHeaderAlias,'') + '  
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',
				#tblBatchesDurationAndTimeSpent.Duration as ' + @durationHeaderAlias,'') + '  
        ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',
                CAST(#tblBatchesDurationAndTimeSpent.Time_Spent AS decimal(18, 2)) AS timeSpent', '') + '
        ' + IIF((@orderBy = 'timeSpent' OR @fetchType = 2) AND ISNULL(@isReport, 0) = 1, ',
                CAST(#tblBatchesDurationAndTimeSpent.Time_Spent AS NVARCHAR(150)) AS [Time Spent (mins)]','') + '
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(#tblClassroomBatches.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,
				',CASE WHEN Module_Audiences.Completed_On IS NOT NULL
				THEN cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) 
				ELSE cast(SWITCHOFFSET(Module_Audiences.Updated_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) END ' + @completedOnHeaderAlias,'') + '  
        ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    FROM   
    ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 4') + '  
          
    INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID  
    INNER JOIN Module_Batches on Module_Batches.Module_Id = Module_Audiences.Module_ID   
    INNER JOIN #tblClassroomBatches ON #tblClassroomBatches.Module_Id = Module_Audiences.Module_ID AND #tblClassroomBatches.Batch_Id = Module_Batches.Batch_Id AND #tblClassroomBatches.User_Id = Module_Audiences.User_Id  
	' + IIF(@fetchType = 2, 'INNER JOIN #tblBatchesDurationAndTimeSpent ON #tblBatchesDurationAndTimeSpent.Module_Id = Module_Audiences.Module_Id AND #tblBatchesDurationAndTimeSpent.User_Id = Module_Audiences.User_Id AND #tblBatchesDurationAndTimeSpent.Batch_Id = Module_Batches.Batch_Id', '') + '
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    WHERE Modules.Module_Type = 4  AND (Batch_Status = 3)
    AND Module_Audiences.Audience_Metadata IS NOT NULL and Module_Audiences.Audience_Metadata <> ''''
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
		Module_Batches.Batch_Id,
        Modules.Module_Id,   
        Modules.Module_Name,   
        Module_Audiences.User_Id,   
        Module_Batches.Batch_Name,  
        Modules.Module_Est_Time,  
        Module_Audiences.Is_Complete,  
		#tblClassroomBatches.Attendance_status,
        Module_Audiences.Completion_Percentage,  
        #tblClassroomBatches.Enrolled_On,  
        Module_Audiences.Completed_On,
		Module_Audiences.Updated_On,
		Batch_Start_Date, Batch_End_Date
		' + IIF(@fetchType=2, ',#tblBatchesDurationAndTimeSpent.Duration, #tblBatchesDurationAndTimeSpent.Time_Spent', '') + '
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '
'  
END 

if isnull(@moduleType, 4) = 4 and isnull(@activityType, 0) <> 100 and @provider is null
BEGIN  
    SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'cast(Learner_Activity_Analytics.Activity_Id  as nvarchar(100)) as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'40 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-''  ' + @versionNumberAlias,'') + '
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @iltTerminology + ''' ' + @moduleTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',null ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name ' + @activityNameHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Learner_Activity_Completion.Is_Complete = 1 
				then ''Completed''
				else ''In Progress''
				end as ' + @activityStatusHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Activities.Estimated_Duration/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
          
    ' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(dbo.MinOfTwo(
					sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)), 
					IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                        JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                        2 * MAX(Activities.Estimated_Duration)
                    )
				) / 60.0 as decimal(18,2)) timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(dbo.MinOfTwo(  
				sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
				2 * MAX(Activities.Estimated_Duration)  
			) / 60.0 as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(dbo.MinOfTwo(  
				sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time)),   
				IIF(MAX(Activities.Activity_Type_ID) = 3 and ISJSON(MAX(Activity_Meta_Information)) = 1 and JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') > 0,
                    JSON_VALUE(MAX(Activity_Meta_Information), ''$.allowedDuration'') * 60 ,
                    2 * MAX(Activities.Estimated_Duration)
                )
			) / 60.0 as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Activity_Audiences.start_time, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Learner_Activity_Completion.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @iltPrePostQuery = N'  
              
    select  
        ' + @spSelectColumns + '  
    from   
    ' + IIF(@fetchType = 1,'Learner_Activity_Analytics','#tblEntities inner join Learner_Activity_Analytics on #tblEntities.User_Id = Learner_Activity_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Activity_Analytics.Activity_Id and Entity_Type = 40') + '  
    inner join Module_Activities_Mapping on  Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_Id  
    inner join Activities on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id  
    inner join Modules on Modules.Module_ID = Module_Activities_Mapping.Module_Id  
         
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,'inner join Constants_Activity_Types on Constants_Activity_Types.Type_Id = Activities.Activity_Type_Id','') + '  
    ' + IIF(@orderBy in ('activityStatus','completedOn') or @fetchType = 2,'left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_Id = Learner_Activity_Analytics.Activity_Id and Learner_Activity_Completion.User_Id = Learner_Activity_Analytics.User_Id','') + '  
    ' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
        on Constants_Language.Disprz_Language_Code in (  
            iif(isjson(Module_Activities_Mapping.Mapping_Meta_Data) = 1, json_value(Module_Activities_Mapping.Mapping_Meta_Data, ''$.contentLanguage''), null),  
            iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)  
        )','') + '
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Activity_Analytics.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Learner_Activity_Analytics.User_Id = UDF_Summary.User_Id','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,'cross apply (  
            select min(start_time) start_time, activity_id, user_id   
            from Learner_Activity_Analytics innerActAnalytics  
            where innerActAnalytics.Activity_Id = Learner_Activity_Analytics.Activity_Id and innerActAnalytics.User_Id = Learner_Activity_Analytics.User_Id  
            group by activity_id, user_id   
        ) Activity_Audiences ','') + '  
  
    where Learner_Activity_Analytics.start_time >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Learner_Activity_Analytics.start_time <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
    and Modules.Module_Type=4  
    ' + iif(@activityType is not null, ' and Activities.Activity_Type_Id = ' + cast(@activityType as varchar(50)), '') + '   
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Learner_Activity_Analytics.User_Id,  
        Learner_Activity_Analytics.Activity_Id 
        ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',Activities.Activity_Name','') + '  
        ' + IIF(@orderBy in ('duration','timeSpent') or @fetchType = 2,',Activities.Estimated_Duration','') + '  
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '   
        '  + IIF(@orderBy = 'activityType' or @fetchType = 2,',Constants_Activity_Types.Type_Name','') + '  
        ' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',Learner_Activity_Completion.Is_Complete','') + '  
        ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',Activity_Audiences.start_time','') + '  
        ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',Learner_Activity_Completion.Completed_On','') + '  
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '
'  
END   

if isnull(@moduleType, 3) = 3 and @activityType is null
BEGIN  
    SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Module_Audiences.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'cast(Modules.Module_Id as nvarchar(100)) as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'3 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + ' 
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') +  '		
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',isnull(Constants_Language.Language_Name, ''English'') ' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name ' + @moduleNameHeaderAlias,'') + '
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-'' ' + @versionNumberAlias,'') + '
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @moocTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',MOOC_PARTNERS.Partner_Name ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when (Module_Audiences.Is_Complete = 1 and Module_Audiences.Completion_Percentage > 0)
				then ''Completed''
				when (Module_Audiences.Is_Complete = 0 and Module_Audiences.Completion_Percentage > 0 and  Module_Audiences.Completion_Percentage < 100)
				then ''In Progress''
				else
				''Not Started''
				end as ' + @activityStatusHeaderAlias,'') + '   
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Modules.Module_Est_Time as decimal(18,2)) ' + @durationHeaderAlias,'') + '  
		' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end as decimal(18,2)) as timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(case when Module_Audiences.Cumulative_Time_Spent > 0 then
						dbo.MinOfTwo(Module_Audiences.Cumulative_Time_Spent, 2 * Modules.Module_Est_Time)
					else 
						(Modules.Module_Est_Time * Module_Audiences.Completion_Percentage) / 100.0
					end as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Published_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Module_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '  
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @moocQuery = N'               
    select  
        ' + @spSelectColumns + '  
    from   
        ' + IIF(@fetchType = 1,'Module_Audiences','#tblEntities inner join Module_Audiences on #tblEntities.User_Id = Module_Audiences.User_Id and #tblEntities.Entity_Id = Module_Audiences.Module_Id and Entity_Type = 3') + ' 
		INNER JOIN Modules ON Modules.Module_ID = Module_Audiences.Module_ID 
		inner join MOOC_Course_Catalog on MOOC_Course_Catalog.MOOC_Course_ID = Modules.Module_LessonId
		inner join MOOC_PARTNERS on MOOC_PARTNERS.Partner_Id = MOOC_Course_Catalog.Partner_Id        
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '  
	' + IIF(@orderBy = 'language' or @fetchType = 2, 'left join Constants_Language   
        on Constants_Language.Disprz_Language_Code = iif(isjson(Modules.Module_Metadata) = 1, json_value(Modules.Module_Metadata, ''$.language''), null)','') + '  
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  
    WHERE Modules.Module_Type = 3
    and Module_Audiences.Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Module_Audiences.Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
	' + iif(@provider is not null, ' and MOOC_PARTNERS.Partner_Id = ' + cast(@provider as nvarchar(50)), '') + '
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Modules.Module_Id,   
        Modules.Module_Name,   
        Module_Audiences.User_Id,   
		Module_Audiences.Cumulative_Time_Spent,
        Modules.Module_Est_Time,  
        Module_Audiences.Is_Complete,  
        Module_Audiences.Completion_Percentage,  
        Module_Audiences.Published_On,  
        Module_Audiences.Completed_On,
		MOOC_PARTNERS.Partner_Name
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '  			 
		' + IIF(@orderBy = 'language' or @fetchType = 2, ',Constants_Language.Language_Name','') + '  			
        ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Modules.Module_Name','') + '
        ' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,',Modules.Version_Number','') + '                    
    ' 
END  

if @activityType is null and isnull(@moduleType, 5) = 5 and @isArtifactAvailable = 1 and isnull(@provider, 60000) between 60000 and 69999
BEGIN 
SET @spSelectColumns = N'  
    ' + IIF(@fetchType = 1,'null as TotalCount,',iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1,'MAX(TotalCount) as TotalCount','')) + '  
    ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics.User_Id,','') + '  
    ' + IIF(@fetchType = 1,'Artifacts.Artifact_Id as Entity_Id,','') + '  
    ' + IIF(@fetchType = 1,'5 as Entity_Type','') + '  
    ' + IIF(@orderBy = 'userId' or @fetchType = 2, iif((@includeTotalCount = 1 and isnull(@isReport, 0) <> 1) OR (@orderBy = 'userId' AND @fetchType = 1),',','') + 'Users.User_Name ' + @userIdAlias,'') + '  
    ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name ' + @userNameAlias,'') + '  
    ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email] ' + @emailAlias,'') + '  
    ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',case  
                                        when Users.User_Status = 1 then  
                                            ''Active''  
                                        when Users.User_Status = 2 then  
                                            ''Inactive''  
                                        when Users.User_Status = 3 then  
                                            ''Locked''  
                                        when Users.User_Status = 4 then  
                                            ''Guest''  
                                        else ''Unknown''  
                                    end as  ' + @userStatusAlias,'') + '  
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnName,'') <> '', ',' + @ManagerHeaderColumnName , '') + '
	' + IIF(@fetchType = 2 and @isReport = 1 and ISNULL(@ManagerHeaderColumnUserName,'') <> '', ',' + @ManagerHeaderColumnUserName , '') + '
    ' + IIF(@orderBy = 'language' or @fetchType = 2, ',''English''' + @languageHeaderAlias ,'') + '  
    ' + IIF(@orderBy = 'moduleName' or @fetchType = 2,',Artifacts.Artifact_Name ' + @moduleNameHeaderAlias,'') + '
	' + IIF(@isVersionEnabled = 1 AND @fetchType = 2,', ''-'' ' + @versionNumberAlias,'') + '
    ' + IIF(@orderBy = 'moduleType' or @fetchType = 2,',''' + @artifactTerminology + ''' ' + @moduleTypeHeaderAlias,'') + ' 		
    ' + IIF(@orderBy = 'provider' or @fetchType = 2,',concat(Constants_Artifact_Providers.Provider_Name, '' - '', Constants_Artifact_Providers.Provider_Type)  ' + @providerHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityType' or @fetchType = 2,',null ' + @activityTypeHeaderAlias,'') + '  
    ' + IIF(@orderBy = 'activityName' or @fetchType = 2,',null ' + @activityNameHeaderAlias,'') + '  
        ' + IIF(@orderBy = 'activityStatus' or @fetchType = 2,',case when Artifact_Audiences.Is_Complete = 1
				then ''Completed''
				else ''In Progress'' end as ' + @activityStatusHeaderAlias,'') + '   
		' + IIF(@orderBy = 'duration' or @fetchType = 2,',CAST(Artifacts.Estimated_Duration_Seconds/60.0 as decimal(18,2)) as ' + @durationHeaderAlias,'') + '  
		' + IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) <> 1,',cast(
					dbo.MinOfTwo(
						sum(Learner_Artifact_Analytics.Time_Spent), 
						1.5 * max(Artifacts.Estimated_Duration_Seconds)
					) / 60.0 
				as decimal(18,2)) as timeSpent','') + '  
	' +  IIF((@orderBy = 'timeSpent' or @fetchType = 2) and ISNULL(@isReport,0) = 1,',IIF(cast(
					dbo.MinOfTwo(
						sum(Learner_Artifact_Analytics.Time_Spent), 
						1.5 * max(Artifacts.Estimated_Duration_Seconds)
					) / 60.0 
				as decimal(18,2)) between 0.01 and 0.99,''< 1 Minute'',cast(cast(
					dbo.MinOfTwo(
						sum(Learner_Artifact_Analytics.Time_Spent), 
						1.5 * max(Artifacts.Estimated_Duration_Seconds)
					) / 60.0 
				as decimal(18,2)) as nvarchar(150))) [Time Spent (mins)]','') + '   
    ' + IIF(@orderBy = 'enrolledOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Enrolled_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @enrolledOnHeaderAlias,'') + ' 
    ' + IIF(@orderBy = 'completedOn' or @fetchType = 2,',cast(SWITCHOFFSET(Artifact_Audiences.Completed_On, ' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') as Datetime) ' + @completedOnHeaderAlias,'') + '   
    ' + iif((@isUdfOrderBy = 1 or @fetchType = 2) and isnull(@udfSummaryColumnName, '') <> '', ' , ' + @udfSummaryColumnName, '') + '  
    '  
  
    set @artifactQuery = N'               
        select  
        ' + @spSelectColumns + '  
    from   
        ' + IIF(@fetchType = 1,'Learner_Artifact_Analytics','#tblEntities INNER JOIN Learner_Artifact_Analytics
		on  #tblEntities.User_Id = Learner_Artifact_Analytics.User_Id and #tblEntities.Entity_Id = Learner_Artifact_Analytics.Artifact_Id and Entity_Type = 5') + ' 
			INNER JOIN Artifacts ON Learner_Artifact_Analytics.Artifact_Id = Artifacts.Artifact_Id
			INNER JOIN Artifact_Audiences on Artifact_Audiences.User_Id = Learner_Artifact_Analytics.User_Id and Artifact_Audiences.Artifact_Id = Learner_Artifact_Analytics.Artifact_Id
			LEFT JOIN Constants_Artifact_Providers 
				on Artifacts.Artifact_Provider = Constants_Artifact_Providers.Provider_Code
				and Artifacts.Artifact_Provider_Type = Constants_Artifact_Providers.Provider_Type   
    ' + IIF(@hasUserFilter=1 or @orderBy in ('userId','userName','email','userStatus') or @isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'INNER JOIN Users on Learner_Artifact_Analytics.User_Id = Users.User_Id','') + '  
    ' + IIF(@isUdfOrderBy = 1 or @isudFilter = 1 or @fetchType = 2,'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + ' 		
    ' + iif(@fetchType = 2 and @isReport = 1, 'LEFT JOIN #tblUserManagerMapping on #tblUserManagerMapping.User_Id = Users.User_Id', '') + '  		
    WHERE  Learner_Artifact_Analytics.Viewed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''  
    and Learner_Artifact_Analytics.Viewed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''  
	' + iif(@provider is not null, ' and Constants_Artifact_Providers.Provider_Id = ' + cast(@provider as varchar(100)), '') + '
    ' + iif(@whereQuery <> '', ' and ', '') + @whereQuery + '  
    group by   
        Artifacts.Artifact_Id, 
		Artifacts.Artifact_Name, 
		Learner_Artifact_Analytics.User_Id, 
		Artifacts.Estimated_Duration_Seconds,
		Artifact_Audiences.Is_Complete,
		Artifact_Audiences.Enrolled_On,
		Artifact_Audiences.Completed_On,
		Constants_Artifact_Providers.Provider_Type,
		Constants_Artifact_Providers.Provider_Name
        ' + IIF(@orderBy = 'userId' or @fetchType = 2,',Users.User_Name','') + '  
        ' + IIF(@orderBy = 'userName' or @fetchType = 2,',Users.Display_Name','') + '  
        ' + IIF(@orderBy = 'email' or @fetchType = 2,',[Email]','') + '  
        ' + IIF(@orderBy = 'userStatus' or @fetchType = 2,',Users.User_Status','') + '
    ' 
END  

DECLARE @subQuery NVARCHAR(MAX)
SET @subQuery = ''  
IF @spQuery <> ''  
SET @subQuery = @spQuery  

IF @liveQuery <> ''
BEGIN
IF @subQuery <> ''
	SET @subQuery = @subQuery + ' UNION ALL ' + @liveQuery
ELSE
	SET @subQuery = @liveQuery
END
  
IF @iltQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' + @iltQuery  
ELSE  
    SET @subQuery = @iltQuery  
END  

IF @iltPrePostQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' +  @iltPrePostQuery 
ELSE  
    SET @subQuery = @iltPrePostQuery  
END

IF @moocQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' +  @moocQuery 
ELSE  
    SET @subQuery = @moocQuery  
END

IF @artifactQuery <> ''  
BEGIN  
IF @subQuery <> ''  
    SET @subQuery = @subQuery + ' UNION ALL ' +  @artifactQuery 
ELSE  
    SET @subQuery = @artifactQuery  
END

IF(@subQuery <> '')
BEGIN
IF @fetchType = 1  
BEGIN     
	SET @Query = N'  
	insert into #tblEntities  
	select DISTINCT TotalCount,User_Id,Entity_Id,Entity_Type from  
	(  
		select ' + iif(@includeTotalCount = 1 and isnull(@isReport, 0) <> 1, 'COUNT(1) OVER() as TotalCount', 'null as TotalCount') + ',User_Id,Entity_Id,Entity_Type from  
		(  
		' + @subQuery + '  
		)a ' 
		+
		iif(@isReport = 1,
			' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @enrolledOnHeaderAlias, @userNameAlias)+',Entity_Type,Entity_Id ','order by [' + @orderBy + '],Entity_Type,Entity_Id ') + ISNULL(@orderByType,'asc ') + '  
		' + IIF(@fetchType = 1,'OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS ','') + '  
		' + IIF(@fetchType = 1,'FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY','') + '  
	)a 	
	'  
END  
ELSE
BEGIN
	SET @Query = @subQuery + iif(@isReport = 1,
			' order by ' + IIF((ISNULL(@ColumnEncrytpionEnabled,0) = 1), @enrolledOnHeaderAlias, @userNameAlias),'order by [' + @orderBy + '] ') + ISNULL(@orderByType,'asc ')   
END  
END
ELSE IF(@fetchType = 2)
BEGIN  
SET @Query = @dummySelectQuery
END
  
RETURN @Query  
  
END
GO
---- End of Script 3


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
		--DROP TABLE IF EXISTS #gradedByEvaluators
		CREATE TABLE #gradedByEvaluators (User_Id int,Total_Evaluations INT, Graded_Evaluations INT)
		
		INSERT INTO #gradedByEvaluators
		SELECT participant_user_Id,
			   COUNT(Evaluator.evaluatorId) AS Total_Evaluations,
			   SUM(CASE WHEN isEvaluated = 1 THEN 1 ELSE 0 END) AS Graded_Evaluations
		FROM Assignment_Participants
		OUTER APPLY OPENJSON(participant_metadata) 
		WITH
		(
			evaluatorId INT,
			isEvaluated BIT
		) Evaluator
		WHERE Assignment_Id = @activityId
		GROUP BY participant_user_Id, assignment_Id;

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
---- End of Script 4


CREATE OR ALTER PROCEDURE [dbo].[GetLeaderBoardDetails1]
	@filterDataCriteria NVARCHAR(MAX) ,
	@fromYear INT,
	@fromMonth INT,
	@toYear INT,
	@toMonth INT,
	@skillIds NVARCHAR(MAX),
	@isAdmin BIT,
	@isReport BIT,
	@offSet INT,
	@fetchCount INT,
	@userStatus INT,
	@fromDate DATETIME,
	@toDate DATETIME,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@searchText NVARCHAR(150),
	@orderBy VARCHAR(1000),
	@orderByType VARCHAR(1000),
	@adminUserId INT,
	@retriveAllRecords BIT,
	@userNameEncrypted NVARCHAR(150) NULL,
	@emailEncrypted NVARCHAR(150) NULL,
	@searchTextEncrypted NVARCHAR(150) NULL
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilterUserIds
--DROP TABLE IF EXISTS #tblSkillIds
--DROP TABLE IF EXISTS #tblLeaderboardDetails
--DROP TABLE IF EXISTS #tblSearchUserIds
DECLARE @userId AS INT = NULL;
    SET @userId = @adminUserId;
    DECLARE @columnEncryptionEnabled AS BIT = NULL;
    SET @columnEncryptionEnabled = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
    CREATE TABLE #tblLeaderboardDetails (
        userId    INT            ,
        userRank  INT            ,
        userScore DECIMAL (18, 2)
    );
    CREATE TABLE #tblFilterUserIds (
        User_Id INT
    );
    CREATE TABLE #tblSkillIds (
        Skill_Id INT
    );
    CREATE TABLE #tblSearchUserIds (
        User_Id INT
    );
    DECLARE @filterApplied AS BIT = NULL;
    DECLARE @QUERY AS VARCHAR (MAX) = NULL;
    DECLARE @UDFColumnName AS VARCHAR (MAX) = NULL;
    IF @skillIds IS NOT NULL
        BEGIN
            INSERT INTO #tblSkillIds
            SELECT [value]
            FROM   OPENJSON (@skillIds);
        END
    IF @filterDataCriteria IS NOT NULL
       OR (@isAdmin = 1
           AND (SELECT COUNT(User_Id)
                FROM   GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0)
        BEGIN
            SET @adminUserId = (CASE WHEN ISNULL(@isAdmin, 0) = 1 THEN @adminUserId ELSE NULL END);
            INSERT INTO #tblFilterUserIds
            EXECUTE FilterUserIds @filterDataCriteria, NULL, NULL, NULL, NULL, @adminUserId, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL;
            SET @filterApplied = 1;
        END
    DECLARE @searchCriteriaAvailable AS BIT = NULL;
    IF @isAdmin = 1
       AND (@firstName IS NOT NULL
            OR @lastName IS NOT NULL
            OR @userName IS NOT NULL
            OR @email IS NOT NULL
            OR @userContexts IS NOT NULL
            OR @searchText IS NOT NULL
            OR @userStatus IS NOT NULL)
        BEGIN
            SET @searchCriteriaAvailable = 1;
            IF @columnEncryptionEnabled = 1
                BEGIN
                    INSERT INTO #tblSearchUserIds
                    EXECUTE FilterUserIdsForEncryptedDB NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, @userNameEncrypted, @emailEncrypted, @userContexts, @userStatus, NULL, NULL, @searchTextEncrypted, NULL;
                END
            ELSE
                BEGIN
                    INSERT INTO #tblSearchUserIds
                    EXECUTE FilterUserIds NULL, NULL, NULL, NULL, NULL, NULL, @firstName, @lastName, @userName, @email, @userContexts, @userStatus, NULL, NULL, @searchText, NULL;
                END
        END
    IF @fromYear IS NULL
       AND @skillIds IS NULL
       AND @fromDate IS NULL
        BEGIN
            INSERT INTO #tblLeaderboardDetails
            SELECT   Leaderboard.User_Id AS userId,
                     DENSE_RANK() OVER (ORDER BY MAX(Score) DESC) AS userRank,
                     MAX(Score) AS userScore
            FROM     Leaderboard
                     INNER JOIN
                     Users
                     ON Leaderboard.User_Id = Users.User_Id
            WHERE    Is_Opted_Out = 0
                     AND User_Status <> 2
                     AND User_Status <> 4
                     AND (@filterApplied IS NULL
                          OR Leaderboard.User_Id IN (SELECT User_Id
                                                     FROM   #tblFilterUserIds))
            GROUP BY Leaderboard.User_Id;
        END
    ELSE
        IF @fromDate IS NOT NULL
           AND @skillIds IS NULL
            BEGIN
                INSERT INTO #tblLeaderboardDetails
                SELECT   Leaderboard_Log.User_Id AS userId,
                         DENSE_RANK() OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
                         SUM(Points_Earned) AS userScore
                FROM     Leaderboard_Log
                         INNER JOIN
                         Leaderboard
                         ON Leaderboard_Log.User_Id = Leaderboard.User_Id
                         INNER JOIN
                         Users
                         ON Leaderboard_Log.User_Id = Users.User_Id
                WHERE    Is_Opted_Out = 0
                         AND User_Status <> 2
                         AND User_Status <> 4
                         AND Event_Date >= @fromDate
                         AND Event_Date <= @toDate
                         AND (@filterApplied IS NULL
                              OR Leaderboard_Log.User_Id IN (SELECT User_Id
                                                             FROM   #tblFilterUserIds))
                GROUP BY Leaderboard_Log.User_Id;
            END
        ELSE
            IF @fromDate IS NOT NULL
               AND @skillIds IS NOT NULL
                BEGIN
                    INSERT INTO #tblLeaderboardDetails
                    SELECT   Leaderboard_Log.User_Id AS userId,
                             DENSE_RANK() OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
                             SUM(Points_Earned) AS userScore
                    FROM     Leaderboard_Log
                             INNER JOIN
                             Leaderboard
                             ON Leaderboard_Log.User_Id = Leaderboard.User_Id
                             INNER JOIN
                             Users
                             ON Leaderboard_Log.User_Id = Users.User_Id
                             INNER JOIN
                             #tblSkillIds
                             ON Leaderboard_Log.Skill_Id = #tblSkillIds.Skill_Id
                    WHERE    Is_Opted_Out = 0
                             AND User_Status <> 2
                             AND User_Status <> 4
                             AND Event_Date >= @fromDate
                             AND Event_Date <= @toDate
                             AND (@filterApplied IS NULL
                                  OR Leaderboard_Log.User_Id IN (SELECT User_Id
                                                                 FROM   #tblFilterUserIds))
                    GROUP BY Leaderboard_Log.User_Id;
                END
            ELSE
                IF @skillIds IS NULL
                    BEGIN
                        INSERT INTO #tblLeaderboardDetails
                        SELECT   Leaderboard_Monthly_Summary.User_Id AS userId,
                                 DENSE_RANK() OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
                                 SUM(Points_Earned) AS userScore
                        FROM     Leaderboard_Monthly_Summary
                                 INNER JOIN
                                 Leaderboard
                                 ON Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
                                 INNER JOIN
                                 Users
                                 ON Leaderboard_Monthly_Summary.User_Id = Users.User_Id
                        WHERE    Is_Opted_Out = 0
                                 AND User_Status <> 2
                                 AND User_Status <> 4
                                 AND (@filterApplied IS NULL
                                      OR Leaderboard_Monthly_Summary.User_Id IN (SELECT User_Id
                                                                                 FROM   #tblFilterUserIds))
                                 AND (@fromYear IS NULL
                                      OR (CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END >= CAST (@fromYear AS VARCHAR (5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + CAST (@fromMonth AS VARCHAR (5)) ELSE CAST (@fromMonth AS VARCHAR (5)) END
                                          AND CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END <= CAST (@toYear AS VARCHAR (5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + CAST (@toMonth AS VARCHAR (5)) ELSE CAST (@toMonth AS VARCHAR (5)) END))
                        GROUP BY Leaderboard_Monthly_Summary.User_Id;
                    END
                ELSE
                    BEGIN
                        INSERT INTO #tblLeaderboardDetails
                        SELECT   Leaderboard_Monthly_Summary.User_Id AS userId,
                                 DENSE_RANK() OVER (ORDER BY SUM(pointsEarned) DESC) AS userRank,
                                 SUM(pointsEarned) AS userScore
                        FROM     Leaderboard_Monthly_Summary
                                 INNER JOIN
                                 Leaderboard
                                 ON Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
                                 INNER JOIN
                                 Users
                                 ON Leaderboard_Monthly_Summary.User_Id = Users.User_Id CROSS APPLY (SELECT SUM(pointsEarned) AS pointsEarned
                                                                                                     FROM   OPENJSON (Skill_Aggregates) WITH (skillId INT '$.skillId', pointsEarned DECIMAL (18, 2) '$.pointsEarned') AS skillAggregates
                                                                                                            INNER JOIN
                                                                                                            #tblSkillIds
                                                                                                            ON skillAggregates.skillId = #tblSkillIds.Skill_Id) AS skillPoints
                        WHERE    Is_Opted_Out = 0
                                 AND User_Status <> 2
                                 AND User_Status <> 4
                                 AND (@filterApplied IS NULL
                                      OR Leaderboard_Monthly_Summary.User_Id IN (SELECT User_Id
                                                                                 FROM   #tblFilterUserIds))
                                 AND (@fromYear IS NULL
                                      OR (CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END >= CAST (@fromYear AS VARCHAR (5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + CAST (@fromMonth AS VARCHAR (5)) ELSE CAST (@fromMonth AS VARCHAR (5)) END
                                          AND CAST (Leaderboard_Monthly_Summary.Year AS VARCHAR (5)) + CASE WHEN LEN(Month) = 1 THEN '0' + CAST (Month AS VARCHAR (5)) ELSE CAST (Month AS VARCHAR (5)) END <= CAST (@toYear AS VARCHAR (5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + CAST (@toMonth AS VARCHAR (5)) ELSE CAST (@toMonth AS VARCHAR (5)) END))
                                 AND (@skillIds IS NULL
                                      OR EXISTS (SELECT skillId
                                                 FROM   OPENJSON (Skill_Aggregates) WITH (skillId INT '$.skillId', pointsEarned DECIMAL (18, 2) '$.pointsEarned') AS skillAggregates
                                                        INNER JOIN
                                                        #tblSkillIds
                                                        ON skillAggregates.skillId = #tblSkillIds.Skill_Id))
                        GROUP BY Leaderboard_Monthly_Summary.User_Id;
                    END
    SELECT   TOP 1 Year AS minYear,
                   Month AS minMonth
    FROM     Leaderboard_Monthly_Summary
    ORDER BY Year, Month ASC;
    SELECT COUNT(1) AS totalCount
    FROM   #tblLeaderboardDetails;
    DECLARE @QRY AS VARCHAR (MAX) = NULL;
    IF (ISNULL(@retriveAllRecords, 0) = 1)
        BEGIN
            SELECT   userRank,
                     userId,
                     userScore,
                     Display_Name AS userFullName,
                     Profile_Pic AS userImage
            FROM     #tblLeaderboardDetails
                     INNER JOIN
                     Users
                     ON #tblLeaderboardDetails.userId = Users.User_Id
            ORDER BY userRank;
        END
    ELSE
        BEGIN
            SET @QRY = N'select 
			userRank,
			userId,
			userScore,
			Display_Name as userFullName,
			Profile_Pic as userImage
		from
		#tblLeaderboardDetails
		inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
		WHERE Users.User_Id =' + CAST (ISNULL(@userId, 0) AS NVARCHAR (MAX));
            EXECUTE (@QRY);
            SET @QRY = N'
		select
		TOP ' + CAST (ISNULL(@fetchCount, 20) AS NVARCHAR (20)) + '  
		userRank,
		userId,
		userScore,
		Display_Name as userFullName,
		Profile_Pic as userImage
	from
	#tblLeaderboardDetails
	inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
	order by userRank
	';
            EXECUTE (@QRY);
        END
    IF ISNULL(@isAdmin, 0) = 1
        BEGIN
            SELECT @UDFColumnName = ISNULL(@UDFColumnName + ',', '') + columnName
            FROM   (SELECT Field_Id,
                           CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + IIF (ISNULL(@isReport, 0) = 0, REPLACE(Field_Name, ' ', '_'), Field_Name) + ']' AS columnName
                    FROM   Organisation_Meta_Data_Definitions) AS columnNames;
            DECLARE @conversionFactor AS NVARCHAR(MAX) = NULL;
            DECLARE @canEnableLeaderboardRedeemWorkflow BIT = 0 
            SET @canEnableLeaderboardRedeemWorkflow =(select cast(isnull(JSON_VALUE(Setting_Value,'$.webEntitlements.canEnableLeaderboardRedeemWorkflow'), 0) as bit)
            from Application_Settings
            where  Setting_Id = 33);
            IF ISNULL(@canEnableLeaderboardRedeemWorkflow,0) = 1
                BEGIN 
                    SET @conversionFactor =  (select JSON_VALUE(Setting_Value,'$.redemptionConfig.conversionFactor')
                    from Application_Settings
                    where  Setting_Id = 18);
                END
            DECLARE @aliasUserName AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserName', '[User Id]');
            DECLARE @aliasUserDisplayName AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserFullName', '[User Name]');
            DECLARE @aliasUserStatus AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserStatus', '[User Status]');
            DECLARE @aliasUserRank AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserRank', '[User Rank]');
            DECLARE @aliasUserScore AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'UserScore', '[User Score]');
            DECLARE @aliasRedeemableScore AS VARCHAR (30) = IIF (ISNULL(@isReport, 0) = 0, 'RedeemablePoints', '[Redeemable Points]');
            SET @Query = N'
				select
				' + IIF (ISNULL(@isReport, 0) = 0, 'UserId,', '') + '
				User_Name as ' + @aliasUserName + ',
				Display_Name as ' + @aliasUserDisplayName + ',
				Email,
				UserRank ' + @aliasUserRank + ',			
				UserScore ' + @aliasUserScore + ',
                '+ IIF (ISNULL(@canEnableLeaderboardRedeemWorkflow,0) = 1 , ' FLOOR('+@conversionFactor+' * (SELECT Available_Points FROM Leaderboard WHERE User_Id = UserId)) as '+ @aliasRedeemableScore+ ',' ,'') +'
				case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as ' + @aliasUserStatus + ',				
				' + @UDFColumnName + '
				from
				#tblLeaderboardDetails
				inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
				' + IIF (@searchCriteriaAvailable = 1, 'inner join #tblSearchUserIds on Users.User_Id = #tblSearchUserIds.User_Id', ' ') + '
				left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
				order by ' + ISNULL(@orderBy, 'userRank') + ' ' + ISNULL(@orderByType, 'asc') + '
				OFFSET ' + ISNULL(CAST (@offset AS VARCHAR (20)), '0') + ' ROWS 
				FETCH NEXT ' + ISNULL(CAST (@fetchCount AS VARCHAR (20)), '2000000000') + ' ROWS ONLY
				';
            EXECUTE (@QUERY);
            SET @Query = N'
				select 
				COUNT(1) as searchCount
				from
				#tblLeaderboardDetails
				inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
				' + IIF (@searchCriteriaAvailable = 1, 'inner join #tblSearchUserIds on Users.User_Id = #tblSearchUserIds.User_Id', ' ') + '
				left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
				';
            EXECUTE (@QUERY);
        END

END

GO


---- End of Script 5


/****** Object:  View [dbo].[MoocProviders_Users_View]    Script Date: 9/21/2020 ******/
DROP VIEW IF EXISTS [dbo].[MoocProviders_Users_View]
GO
/****** Object:  View [dbo].[MoocProviders_Users_View]    Script Date: 9/21/2020 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE VIEW [dbo].[MoocProviders_Users_View] AS      
	WITH ProvidersCTE AS
	(	
		SELECT 
			cpp.Rule_Id, 
			JSON_QUERY(cpp.Mooc_Access, '$.providerIds') AS Mooc, 
			eudfa.Field_Id, STRING_AGG(eudfa.List_Item_Id, ',') AS Field_Value, 
			COUNT(eudfa.Field_Id) OVER(PARTITION BY (cpp.Rule_Id)) AS TotalConditions
		FROM 
			Content_Provider_Permissions cpp
		JOIN Entity_User_Defined_Field_Associations eudfa ON cpp.Rule_Id = eudfa.Context_Id AND eudfa.Context_Type = 6
		GROUP BY eudfa.Field_Id, cpp.Rule_Id, JSON_QUERY(cpp.Mooc_Access, '$.providerIds')
	),
	UsersCTE AS
		(
			SELECT 
				umd.User_Id, p.Rule_Id, p.Mooc
			FROM 
				User_Meta_Data umd
			INNER JOIN ProvidersCTE p ON umd.Field_Id = p.Field_Id AND umd.Field_Value IN (SELECT VALUE FROM STRING_SPLIT(p.Field_Value, ','))		
			GROUP BY umd.User_Id, p.Rule_Id, p.TotalConditions, p.Mooc
			HAVING COUNT(umd.User_Id) = p.TotalConditions
		)

	SELECT 
		DISTINCT U.User_Id AS UserId, M.value as ProviderId
	FROM UsersCTE U
	CROSS APPLY OPENJSON(Mooc) M
GO
---- End of Script 6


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
	SELECT 1 FROM Assignment_participants 
	CROSS APPLY OPENJSON(Participant_Metadata)
	WITH (evaluatorId INT) e
	WHERE Assignment_Id = @assignmentId
	AND e.evaluatorId = @adminUserId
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
					um.Manager_Id,
					ap.Participant_User_Id
				FROM user_managers um 
				JOIN Assignment_Participants ap ON um.User_Id = ap.Participant_User_Id
				WHERE um.Manager_Type_Id = @evaluatorType
				AND ap.Assignment_Id = @assignmentId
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
		Assignment_Id,
		Participant_User_Id,
		(CASE  WHEN Participant_Status = 1 THEN 1  
			   WHEN @allowGrading = 1 AND isEvaluated IS NOT  NULL AND Participant_Status > 1
					THEN 
						CASE WHEN isEvaluated = 1 
								THEN 4 
								ELSE 3 
						END -- 3 - Submitted and not graded, 4 - Submitted and graded
					ELSE  
						CASE WHEN Participant_Status = 4
								THEN 6 
								ELSE 5
						END -- 5 - Submitted and not viewed, 6 - Submitted and viewed
		END) AS participantStatus
	FROM Assignment_participants 
	OUTER APPLY OPENJSON(participant_metadata)
	WITH (
		evaluatorId INT,
		isEvaluated BIT
	)
	WHERE Assignment_Id=@assignmentId
	AND (evaluatorId = @adminUserId  OR evaluatorId IS NULL)
	AND ( @allowGrading = 0 
          OR (
            @allowGrading = 1 
            AND (
			Participant_Status = 1 
			OR
			(Participant_Status > 1 AND
              participant_metadata IS NOT NULL 
              AND ISJSON(participant_metadata) = 1) 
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
	WHERE Assignment_Id=@assignmentId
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
---- End of Script 7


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
	SELECT 1 FROM Assignment_participants 
	CROSS APPLY OPENJSON(Participant_Metadata)
	WITH (evaluatorId INT) e
	WHERE Assignment_Id = @assignmentId
	AND e.evaluatorId = @adminUserId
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
					um.Manager_Id,
					ap.Participant_User_Id
				FROM user_managers um 
				JOIN Assignment_Participants ap ON um.User_Id = ap.Participant_User_Id
				WHERE um.Manager_Type_Id = @evaluatorType
				AND ap.Assignment_Id = @assignmentId
		END
END

DECLARE @isEvaluator BIT = (SELECT CASE WHEN @isAdditionalEvaluator = 1 OR EXISTS (SELECT 1 FROM #tblManagerEvaluators WHERE evaluatorId = @adminUserId) THEN 1 ELSE 0 END);

IF (@isEvaluator = 1 AND @evaluatorType = 0) OR @isModuleAuthor = 1
BEGIN
	INSERT INTO #tblAssignmentParticipantStatus
	SELECT 
		Assignment_Id,
		Participant_User_Id,
		(CASE  WHEN Participant_Status = 1 THEN 1  
			   WHEN @allowGrading = 1 AND isEvaluated IS NOT  NULL AND Participant_Status > 1
					THEN 
						CASE WHEN isEvaluated = 1 
								THEN 4 
								ELSE 3 
						END -- 3 - Submitted and not graded, 4 - Submitted and graded
					ELSE  
						CASE WHEN Participant_Status = 4
								THEN 6 
								ELSE 5
						END -- 5 - Submitted and not viewed, 6 - Submitted and viewed
		END) AS participantStatus
	FROM Assignment_participants 
	OUTER APPLY OPENJSON(participant_metadata)
	WITH (
		evaluatorId INT,
		isEvaluated BIT
	)
	WHERE Assignment_Id=@assignmentId
	AND (evaluatorId = @adminUserId  OR evaluatorId IS NULL)
	AND ( @allowGrading = 0 
          OR (
            @allowGrading = 1 
            AND (
			Participant_Status = 1 
			OR
			(Participant_Status > 1 AND
              participant_metadata IS NOT NULL 
              AND ISJSON(participant_metadata) = 1) 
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
	WHERE Assignment_Id=@assignmentId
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
 
SELECT  
	ISNULL(participantStatus, 0) AS participantStatus,
	COUNT(1) AS statusCount,
	@attachmentCount AS attachmentCount
FROM
Module_Audiences ma
JOIN Module_activities_mapping mam ON mam.Module_Id=ma.Module_Id
LEFT JOIN #tblAssignmentParticipantStatus ap ON mam.Activity_Id=ap.assignmentId AND ma.user_Id=ap.ParticipantUserId
JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = ma.User_Id
WHERE mam.Activity_Id = @assignmentId
GROUP BY participantStatus

END

GO
---- End of Script 8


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


	-- DROP TABLE IF EXISTS #tblAllowedUserIds,
 	-- 					 	#tblAssignmentUsersMapping,
	-- 						#tblByUsersMapping,
	-- 						#tblAssignmentUserQuestionGradedBy,
	-- 						#tblAssignmentUserGradedByEvaluator,
	-- 				    	#tblQuestionUserMapping,
	-- 						#tblQuestionDefinitions,
	-- 				    	#tblQuestionName,
	-- 						#tblByQuestionMapping

	DECLARE @Security_Settings INT = 41;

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

	DECLARE @userMappingQuery  NVARCHAR(MAX) = N'SELECT
			u.User_Id AS UserId,
			u.Display_Name AS UserName,
			u.Profile_Pic AS ProfilePic,
			ISNULL(app.Attempt_Number,0) AS ReattemptCount,
			ma.Published_On AS EnrolledOn
		FROM Users u
		JOIN Assignment_Participants ap ON ap.Participant_User_Id =  u.User_id
		'+ IIF(@allowedUserIdsForAdminAccessCount > 0,N' JOIN #tblAllowedUserIds aui ON ap.Participant_User_Id = aui.User_Id ',' ') +'
		LEFT JOIN Assignment_Participants_Past_Attempts app ON ap.Assignment_Id = app.Assignment_Id
		JOIN Module_Audiences ma ON ma.Module_Id = '+ CAST(@moduleId AS NVARCHAR(20)) +' AND ap.Participant_User_Id = ma.User_Id
		OUTER APPLY OPENJSON(ap.Participant_Metadata) 
		WITH
		(
			evaluatorId INT,
			isEvaluated BIT
		) Evaluator
		WHERE ap.Assignment_id = '+ CAST(@AssignmentId AS NVARCHAR(20)) +'
		AND ap.Participant_Status > 1
		AND ISJSON(ap.Participant_Metadata) = 1
		AND Evaluator.evaluatorId = '+ CAST(@evaluatorId AS NVARCHAR(20)) +'
		'+ IIF( @byUser = 1 , ' AND Evaluator.isEvaluated = 0  ', '  ')+''    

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
---- End of Script 9


UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم تعيينك لاكمال {term_mooc_module_1} ''{0}''.')
	ELSE 
	N'{"Notification_Text":{"ar":"لقد تم تعيينك لاكمال {term_mooc_module_1} ''{0}''."}}'
	END 
WHERE Notification_Type_Id = 39
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم ترشيحك للتقييم كمدير <b>{0}</b> for {1}')
	ELSE 
		N'{"Notification_Text":{"ar":"لقد تم ترشيحك للتقييم كمدير <b>{0}</b> for {1}"}}'
	END
WHERE Notification_Type_Id = 44
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم ترشيحك للتقييم كزميل <b>{0}</b> for {1}')
	ELSE 
		N'{"Notification_Text":{"ar":"لقد تم ترشيحك للتقييم كزميل <b>{0}</b> for {1}"}}'
	END
WHERE Notification_Type_Id = 45
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar',N'لقد تم ترشيحك لتقييم المدير <b>{0}</b> for {1}')
	ELSE 
		N'{"Notification_Text":{"ar":"لقد تم ترشيحك لتقييم المدير <b>{0}</b> for {1}"}}'
	END
WHERE Notification_Type_Id = 46
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar',N'لقد تم ترشيحك للتقييم الذاتي <b>{0}</b>')
	ELSE 
		N'{"Notification_Text":{"ar":"لقد تم ترشيحك للتقييم الذاتي <b>{0}</b>"}}'
	END
WHERE Notification_Type_Id = 47
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم اختيارك لمشاركة رأيك في الاستبيان ''{0}''')
	ELSE 
		N'{"Notification_Text":{"ar":"لقد تم اختيارك لمشاركة رأيك في الاستبيان ''{0}''"}}'
	END
WHERE Notification_Type_Id = 48
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar',N'تذكير لاكمال التقييم 360 - {0}.  تاريخ الانتهاء هو {1}.')
	ELSE 
		N'{"Notification_Text":{"ar":"تذكير لاكمال التقييم 360 - {0}.  تاريخ الانتهاء هو {1}."}}'
	END
WHERE Notification_Type_Id = 50
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar',N'تذكير لإكمال التقييم 360 - {0}.')
	ELSE 
		N'{"Notification_Text":{"ar":"تذكير لإكمال التقييم 360 - {0}."}}'
	END
WHERE Notification_Type_Id = 51
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'تذكير لإكمال الاستبيان - {0}.  تاريخ الانتهاء هو {1}.')
	ELSE 
	N'{"Notification_Text":{"ar":"تذكير لإكمال الاستبيان - {0}.  تاريخ الانتهاء هو {1}."}}'
	END
WHERE Notification_Type_Id = 52
GO


UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'ال {term_mooc_module_1} ''{0}'' غير مكتمل، يرجى الإكمال')
	ELSE 
		N'{"Notification_Text":{"ar":"ال {term_mooc_module_1} ''{0}'' غير مكتمل، يرجى الإكمال"}}'
	END
WHERE Notification_Type_Id = 64
GO


UPDATE Constants_Notification_Types SET
	Locale_Settings = CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
		JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'{0} طلب التطوير المهني لهذه الوظيفة \"{1}\"')
	ELSE
		N'{"Notification_Text":{"ar":"{0} طلب التطوير المهني لهذه الوظيفة \"{1}\""}}'
	END
WHERE Notification_Type_Id = 79
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
		JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم قبول طلب التطوير المهني الخاص بك.')
	ELSE
		N'{"Notification_Text":{"ar":"لقد تم قبول طلب التطوير المهني الخاص بك."}}'
	END
WHERE Notification_Type_Id = 80
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN 
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد تم رفض طلب التطوير المهني الخاص بك.')
	ELSE
		N'{"Notification_Text":{"ar":"لقد تم رفض طلب التطوير المهني الخاص بك."}}'
	END
WHERE Notification_Type_Id = 81
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'المتعلم {0} قدم طلب تقييم من المدير. إضغط هنا لبدء التقييم.')
	ELSE
		N'{"Notification_Text":{"ar":"المتعلم {0} قدم طلب تقييم من المدير. إضغط هنا لبدء التقييم."}}'
	END
WHERE Notification_Type_Id = 84
GO

UPDATE Constants_Notification_Types SET
	Locale_Settings = 
	CASE WHEN Locale_Settings IS NOT NULL 
	THEN
	JSON_MODIFY(Locale_Settings, '$.Notification_Text.ar', N'لقد أكمل مديرك تقييمك. يرجى مراجعة {term_skill_short_n} لمعرفة التقييم الجديد.')
	ELSE
		N'{"Notification_Text":{"ar":"لقد أكمل مديرك تقييمك. يرجى مراجعة {term_skill_short_n} لمعرفة التقييم الجديد."}}'
	END
WHERE Notification_Type_Id = 85
GO
---- End of Script 10


GO
IF COL_LENGTH('Document_Activity_Details','Meta_Data') is null
BEGIN
  ALTER TABLE Document_Activity_Details ADD Meta_Data nvarchar(MAX)
END
GO

IF COL_LENGTH('Document_Activity_Details_Deleted','Meta_Data') is null
BEGIN
  ALTER TABLE Document_Activity_Details_Deleted ADD Meta_Data nvarchar(MAX)
END
GO
---- End of Script 11


ALTER TABLE Question_User_Responses
ADD CONSTRAINT UC_QuestionId_UserId UNIQUE (Question_Id, User_Id);
GO
---- End of Script 12


BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                    WHERE User_Role_Permission_Id=144)
    BEGIN
    
    SET IDENTITY_INSERT Constants_Role_Permissions ON
        
        Insert into Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            144,
            'Delete Users',
            'Corporate',
            'Product',
            3
        )

    SET IDENTITY_INSERT Constants_Role_Permissions OFF
    
    END
    
END
GO




---- End of Script 13


BEGIN
   IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                   WHERE User_Role_Permission_Id=143)
   BEGIN
        SET IDENTITY_INSERT Constants_Role_Permissions ON
            INSERT INTO Constants_Role_Permissions 
            (
                User_Role_Permission_Id,
                User_Role_Permission_Name,
                User_Role_Permission_Segment,
                User_Role_Permission_Level,
                User_Role_Permission_Context_Id
            )
            VALUES
            (
                143,
                'Edit Users',
                'Corporate',
                'Product',
                3
            )
        SET IDENTITY_INSERT Constants_Role_Permissions OFF
   END
END
GO




---- End of Script 14


BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                    WHERE User_Role_Permission_Id=148)
    BEGIN
		
    SET IDENTITY_INSERT Constants_Role_Permissions ON
        
        Insert into Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            148,
            'Manage Teams',
            'Corporate',
            'Product',
            3
        )
    
    SET IDENTITY_INSERT Constants_Role_Permissions OFF
    
    END

END
GO




---- End of Script 15


BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                    WHERE User_Role_Permission_Id=146)
    BEGIN
		
    SET IDENTITY_INSERT Constants_Role_Permissions ON
        Insert into Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            146,
            'Manage User-defined fields',
            'Corporate',
            'Product',
            3
        )
    SET IDENTITY_INSERT Constants_Role_Permissions OFF

    END

END
GO




---- End of Script 16


BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                    WHERE User_Role_Permission_Id=147)
    BEGIN
		
    SET IDENTITY_INSERT Constants_Role_Permissions ON
        
    INSERT INTO Constants_Role_Permissions 
    (
        User_Role_Permission_Id,
        User_Role_Permission_Name,
        User_Role_Permission_Segment,
        User_Role_Permission_Level,
        User_Role_Permission_Context_Id
    )
    VALUES
    (
        147,
        'Manage User Devices',
        'Corporate',
        'Product',
        3
    )
    
    SET IDENTITY_INSERT Constants_Role_Permissions OFF
    
    END

END
GO




---- End of Script 17


BEGIN
    IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                   WHERE User_Role_Permission_Id=142)
    BEGIN
    SET IDENTITY_INSERT Constants_Role_Permissions ON

        INSERT INTO Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            142,
            'Add New Users',
            'Corporate',
            'Product',
            3
        )

    SET IDENTITY_INSERT Constants_Role_Permissions OFF
   END
END
GO




---- End of Script 18


BEGIN
   IF NOT EXISTS (SELECT * FROM Constants_Role_Permissions 
                   WHERE User_Role_Permission_Id=145)
   BEGIN
        SET IDENTITY_INSERT Constants_Role_Permissions ON
        
        Insert into Constants_Role_Permissions 
        (
            User_Role_Permission_Id,
            User_Role_Permission_Name,
            User_Role_Permission_Segment,
            User_Role_Permission_Level,
            User_Role_Permission_Context_Id
        )
        Values
        (
            145,
            'View Users',
            'Corporate',
            'Product',
            3
        )
        
        SET IDENTITY_INSERT Constants_Role_Permissions OFF
   END

END
GO




---- End of Script 19


BEGIN

DECLARE @userId INT
DECLARE @countAccessRestriction INT
DECLARE @IsAppTeamsEnabled BIT
DECLARE @IsWebTeamsEnabled BIT


SET @IsAppTeamsEnabled = ISNULL((SELECT JSON_VALUE(Setting_Value,'$.appEntitlements.teamsEnabled') FROM Application_Settings where Setting_Id=33),0)

Set @IsWebTeamsEnabled = ISNULL((SELECT JSON_VALUE(Setting_Value,'$.webEntitlements.isLearningTeamsEnabled') FROM Application_Settings where Setting_Id=33),0)




DECLARE users_cursor CURSOR FOR 
SELECT User_Id 
FROM Users
WHERE User_Contexts LIKE '%3%'

OPEN users_cursor  
FETCH NEXT FROM users_cursor INTO @userId  

WHILE @@FETCH_STATUS = 0  
BEGIN  
      SET @countAccessRestriction = (SELECT COUNT(*) FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id=@userId)
	  
	  IF NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=142)
	  BEGIN
			--INSERTING CREATE USER PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,142)
	  END

	  IF NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=143)
	  BEGIN
			--INSERTING EDIT USER PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,143)
	  END

	  IF NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=144)
	  BEGIN
			--INSERTING DELETE USER PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,144)
	  END

	  IF NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=145)
	  BEGIN
			--INSERTING VIEW USER PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,145)
	  END

	  IF NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=147)
	  BEGIN
			--INSERTING MANAGE USER-DEVICES PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,147)
	  END

	  IF(@countAccessRestriction=0 AND NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=146))
	  BEGIN
			--INSERTING MANAGE USER-DEFINED FIELDS PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,146)
	  END

	  IF(@IsAppTeamsEnabled=1 OR @IsWebTeamsEnabled=1 AND NOT EXISTS (SELECT * FROM User_Product_Permissions WHERE User_Id=@userId AND User_Role_Permission_Id=148))
	  BEGIN
			--INSERTING MANAGE TEAMS PERMISSION
			INSERT INTO User_Product_Permissions (User_Id,User_Role_Permission_Id) VALUES (@userId,148)
	  END

	  FETCH NEXT FROM users_cursor INTO @userId  
END 

CLOSE users_cursor  
DEALLOCATE users_cursor

END
GO



---- End of Script 20 
CREATE or ALTER FUNCTION [dbo].[GetActualEstimationTimeForClassroom]    
(    
  @moduleId INT,     
  @userId INT     
)    
RETURNS decimal(18,2)    
AS    
BEGIN        
	--This Function will calculate the Estimated duration of ILT module.
	--if user is associated with the batch in a module and if the batch is completed then it will be calculated
    DECLARE @TotalEstimation DECIMAL(18,2);     
    DECLARE @BatchStatus INT = 3; -- Only Batch which are marked as completed
     WITH cteUserAttendance AS (    
   SELECT MA.Module_id , Batch_Id    
   FROM Modules MM     
   JOIN  Module_Audiences MA on MM.Module_ID = MA.Module_ID AND MA.User_Id = @userId    
   CROSS APPLY (    
       SELECT JSON_VALUE(Audience_Metadata, '$.batchId') AS Batch_Id    
       UNION    
       SELECT Batch_Id    
       FROM OPENJSON(Audience_Metadata, '$.additionalBatches')    
       WITH ( Batch_Id int '$.batchId' )    
      ) AS audMeta    
  WHERE MA.Module_ID = @moduleId AND ISJSON(Audience_Metadata) = 1
  )    
    
  SELECT @TotalEstimation = ISNULL(    
        SUM(    
            CASE    
                WHEN bs.Module_SessionRecord_Id IS NOT NULL THEN CAST((DATEDIFF(SECOND, Session_Start_Date, Session_End_Date)) as decimal(18,2)) / 60    
                ELSE CAST((DATEDIFF(SECOND, Batch_Start_Date, Batch_End_Date))as decimal(18,2)) / 60     
            END    
        ),    
        0    
    )    
    FROM    
        Module_Batches mb    
    JOIN cteUserAttendance ON cteUserAttendance.Batch_Id = mb.Batch_Id AND cteUserAttendance.Module_ID = mb.Module_Id    
    LEFT JOIN Batch_Sessions bs ON bs.Batch_id = mb.Batch_Id AND mb.Module_Id = bs.Module_Id AND cteUserAttendance.Batch_Id = bs.Batch_id    
    WHERE    
        mb.Module_Id = @moduleId    
	AND mb.Batch_Status = @BatchStatus;    
return @TotalEstimation    
END; 
GO

---- End of Script 21
