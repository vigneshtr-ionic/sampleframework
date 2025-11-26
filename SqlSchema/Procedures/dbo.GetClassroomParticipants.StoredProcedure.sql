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
		SELECT mam.User_Id
		FROM Module_Audience_Metadata mam
		WHERE mam.Module_Id = @moduleId AND mam.Batch_Id = @batchId;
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
		SET @totalUserCount = (SELECT COUNT(mam.User_Id)
		FROM Module_Audience_Metadata mam
		JOIN #tblFilteredUserIds ON mam.User_Id = #tblFilteredUserIds.User_Id
		WHERE mam.Module_Id = @moduleId AND mam.Batch_Id = @batchId
		AND (mam.Participant_Mode = @participantMode OR @participantMode IS NULL));
	END
END

DECLARE @Query NVARCHAR(MAX) = '';
DECLARE @dateType NVARCHAR(30)
IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'

IF(@fetchAllUsers = 1)
BEGIN
	IF(@isInstructorList =1)
	BEGIN
		SELECT Instructor_User_Id FROM Module_Batch_Instructors MBI
		JOIN #tblFilteredUserIds on MBI.Instructor_User_Id = #tblFilteredUserIds.User_Id
		WHERE Module_Id = @moduleId AND Batch_Id = @batchId
	END
	ELSE IF(@inviteList = 1)
	BEGIN
		SELECT MNI.User_Id as userId FROM Module_Nomination_Invitees MNI
		JOIN #tblFilteredUserIds on MNI.User_Id = #tblFilteredUserIds.User_Id
		WHERE Module_Id = @moduleId AND Batch_Id = @batchId AND User_Status = @participantMode
	END
	ELSE
	BEGIN
		SELECT mam.User_Id as userId
		FROM Module_Audience_Metadata mam
		JOIN #tblFilteredUserIds ON mam.User_Id = #tblFilteredUserIds.User_Id
		WHERE mam.Module_Id = @moduleId AND mam.Batch_Id = @batchId;
	END
	RETURN
END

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
			SELECT 
				mam.Module_Id as moduleId,
				mam.User_Id as participantId,
				mam.User_Id as UserId,
				mam.Participant_Mode as participantMode,
				mam.Batch_Id as batchId,
				ma.Audience_Metadata as metaInfo,
				ma.Participation_Log as participationLog,
				CAST(SWITCHOFFSET(ma.Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ') as enrolledDate,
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
			FROM Module_Audience_Metadata mam
			JOIN Module_Audiences ma ON mam.Module_Id = ma.Module_Id AND mam.User_Id = ma.User_Id
			LEFT JOIN Module_Participation_Log mpl ON mam.Module_Id = mpl.Module_Id AND mam.User_Id = mpl.User_Id AND mam.Batch_Id = mpl.Batch_Id
			JOIN #tblFilteredUserIds ON mam.User_Id = #tblFilteredUserIds.User_Id
			JOIN Users U ON mam.User_Id = U.User_Id
			LEFT JOIN UDF_Summary ON #tblFilteredUserIds.User_Id = UDF_Summary.User_Id
			WHERE mam.Module_Id = '+CAST(@moduleId AS NVARCHAR(10))+ ' AND mam.Batch_Id = '+CAST(@batchId AS NVARCHAR(10)) + ' AND mam.Participant_Mode = '+ CAST(@participantMode AS NVARCHAR(10)) +'
			ORDER BY '+ ISNULL(@sortByField,'User_Name') +' '+ ISNULL(@sortOrder,'ASC')
			+ ' OFFSET '+ CAST(@offSet AS NVARCHAR(10)) + ' ROWS FETCH NEXT '+ CAST(@fetchCount AS NVARCHAR(10)) +' ROWS ONLY'
	END
END

EXEC(@Query)
END
GO
