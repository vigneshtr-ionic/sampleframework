

IF COL_LENGTH('Organisation_Meta_Data_Definitions', 'Is_System_Defined') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions]
            ADD Is_System_Defined bit Default 0 NOT NULL
    END
GO

IF COL_LENGTH('Organisation_Meta_Data_Definitions_DELETED', 'Is_System_Defined') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Organisation_Meta_Data_Definitions_DELETED]
            ADD Is_System_Defined bit Default 0 NOT NULL
    END
GO
---- End of Script 1


/****** Object:  StoredProcedure [dbo].[GetUserDefinedFieldsSummary]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE OR ALTER PROCEDURE [dbo].[GetUserDefinedFieldsSummary]
	@fieldType NVARCHAR(50),
	@forUserIds NVARCHAR(MAX),
	@returnValues BIT,
	@returnAllowedValues BIT,
	@returnIsAssignedToUsers BIT
AS

BEGIN

	declare @tblUserIds table(User_Id int)
	insert into @tblUserIds SELECT Item FROM UTIL_SplitString(@forUserIds,',')

	select 
		Field_Id as fieldId,
		Field_Name as fieldName,
		Field_Type as fieldType,
		Is_Mandatory as isMandatory,
		Is_System_Defined as isSystemDefined,
		case when @returnValues = 1
		then
		(
			case when Field_Type = 'List' then
			CONCAT('[',
			STUFF
			(
				(
					select 
					',"' + STRING_ESCAPE(List_Item_Value,'json') + '"' 
					from User_Defined_Fields_List_Master 
					inner join User_Meta_Data on User_Defined_Fields_List_Master.Field_Id = User_Meta_Data.Field_Id and cast(User_Defined_Fields_List_Master.List_Item_Id as varchar(10)) = User_Meta_Data.Field_Value
					where
					User_Defined_Fields_List_Master.Field_Id = Organisation_Meta_Data_Definitions.Field_Id 
					and Field_Value != ''
					and 
					(
						@forUserIds is null
						or
						(
						User_Id in
							(
								SELECT User_Id FROM @tblUserIds
							)
						)
					)
					group by List_Item_Value
					order by 
					COUNT(1) desc
					FOR XML PATH ('')
				)
			, 1, 1, ''),
			']')
			else
			json_query(replace(replace(
			(
				select  Field_Value as fieldValue from User_Meta_Data
				where Field_Id = Organisation_Meta_Data_Definitions.Field_Id  and Field_Value is not null and Field_Value != '' 
				and 
				(
					@forUserIds is null
					or
					(
					User_Id in
						(
							SELECT User_Id FROM @tblUserIds
						)
					)
				)
				group by Field_Value
				order by COUNT(1) desc 
				FOR JSON PATH
			)
			, '{"fieldValue":', ''), '}',''))
			end
		) 
		else null
		end
		as valuesJson,
		case when  Field_Type = 'List' and @returnAllowedValues = 1 then
		(
			select 
			Field_Id as fieldId,
			List_Item_Id as listItemId,
			List_Item_Value as listItemValue,
			List_Item_Condition as listItemCondition,
			case when @returnIsAssignedToUsers =  1 then
			cast	
			(
				case when  Field_Type = 'List' and exists
				(
					select Field_Value from User_Meta_Data where Field_Id = User_Defined_Fields_List_Master.Field_Id
					and Field_Value = CAST(List_Item_Id as NVARCHAR(300))
				)
				then 1
				else 0
				end

			as bit) 
			else null
			end
			as isAssignedToUsers,
            (
                select COUNT(1) from User_Meta_Data where Field_Id = User_Defined_Fields_List_Master.Field_Id
					and Field_Value = CAST(List_Item_Id as NVARCHAR(300))
            ) as assignedUsersCount
			from
			User_Defined_Fields_List_Master
			where Field_Id = Organisation_Meta_Data_Definitions.Field_Id
			FOR JSON PATH
		) end as allowedValuesJson
		from Organisation_Meta_Data_Definitions
		where Field_Type = ISNULL(@fieldType,Field_Type)
END

GO
---- End of Script 2


IF NOT EXISTS (
select providerType from Application_Settings 
                CROSS APPLY 
                (
                        select providerType
                        from OPENJSON(Setting_Value,'$.imageProviderConfig')
                        WITH 
                        (
                                providerType int '$.providerType'
                        )
                )temp
                where Setting_Id = 42
)
BEGIN
        DECLARE @imageCofig NVARCHAR(max) = N'{"providerType":2}';
        Update Application_Settings
        set 
        Setting_Value = JSON_MODIFY(Setting_Value,'$.imageProviderConfig',JSON_QUERY(@imageCofig))
        where Setting_Id = 42
END
Go
---- End of Script 3


/****** Object:  StoredProcedure [dbo].[GetUserDefinedFieldsSummary]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE OR ALTER PROCEDURE [dbo].[GetUserDefinedFieldsSummary]
	@fieldType NVARCHAR(50),
	@forUserIds NVARCHAR(MAX),
	@returnValues BIT,
	@returnAllowedValues BIT,
	@returnIsAssignedToUsers BIT
AS

BEGIN

	declare @tblUserIds table(User_Id int)
	insert into @tblUserIds SELECT Item FROM UTIL_SplitString(@forUserIds,',')

	select 
		Field_Id as fieldId,
		Field_Name as fieldName,
		Field_Type as fieldType,
		Is_Mandatory as isMandatory,
		Is_System_Defined as isSystemDefined,
		case when @returnValues = 1
		then
		(
			case when Field_Type = 'List' then
			CONCAT('[',
			STUFF
			(
				(
					select 
					',"' + STRING_ESCAPE(List_Item_Value,'json') + '"' 
					from User_Defined_Fields_List_Master 
					inner join User_Meta_Data on User_Defined_Fields_List_Master.Field_Id = User_Meta_Data.Field_Id and cast(User_Defined_Fields_List_Master.List_Item_Id as varchar(10)) = User_Meta_Data.Field_Value
					where
					User_Defined_Fields_List_Master.Field_Id = Organisation_Meta_Data_Definitions.Field_Id 
					and Field_Value != ''
					and 
					(
						@forUserIds is null
						or
						(
						User_Id in
							(
								SELECT User_Id FROM @tblUserIds
							)
						)
					)
					group by List_Item_Value
					order by 
					COUNT(1) desc
					FOR XML PATH ('')
				)
			, 1, 1, ''),
			']')
			else
			json_query(replace(replace(
			(
				select  Field_Value as fieldValue from User_Meta_Data
				where Field_Id = Organisation_Meta_Data_Definitions.Field_Id  and Field_Value is not null and Field_Value != '' 
				and 
				(
					@forUserIds is null
					or
					(
					User_Id in
						(
							SELECT User_Id FROM @tblUserIds
						)
					)
				)
				group by Field_Value
				order by COUNT(1) desc 
				FOR JSON PATH
			)
			, '{"fieldValue":', ''), '}',''))
			end
		) 
		else null
		end
		as valuesJson,
		case when  Field_Type = 'List' and @returnAllowedValues = 1 then
		(
			select 
			Field_Id as fieldId,
			List_Item_Id as listItemId,
			List_Item_Value as listItemValue,
			List_Item_Condition as listItemCondition,
			case when @returnIsAssignedToUsers =  1 then
			cast	
			(
				case when  Field_Type = 'List' and exists
				(
					select Field_Value from User_Meta_Data where Field_Id = User_Defined_Fields_List_Master.Field_Id
					and Field_Value = CAST(List_Item_Id as NVARCHAR(300))
				)
				then 1
				else 0
				end

			as bit) 
			else null
			end
			as isAssignedToUsers,
            (
                select COUNT(1) from User_Meta_Data where Field_Id = User_Defined_Fields_List_Master.Field_Id
					and Field_Value = CAST(List_Item_Id as NVARCHAR(300))
            ) as assignedUsersCount
			from
			User_Defined_Fields_List_Master
			where Field_Id = Organisation_Meta_Data_Definitions.Field_Id
			FOR JSON PATH
		) end as allowedValuesJson
		from Organisation_Meta_Data_Definitions
		where Field_Type = ISNULL(@fieldType,Field_Type)
END

GO
---- End of Script 4


IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.buzzConfiguration') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for buzzConfiguration under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.buzzConfiguration', 
		JSON_QUERY('{"emailConfiguration":{"administrator": true, "trainer": true, "learner": true}}')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for buzzConfiguration already present under Setting_Id = 42';
GO
---- End of Script 5


IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 85)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData)
VALUES 
(85,
'Notifying {term_learner_n} on new Buzz Post',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/BuzzPostNotification.html',
'learnerName,senderName,buzzPostData,buzzPostUrl',
'You have a new post from {{senderName}}',
'Dear {{learnerName}},<br/><br/><b>{{senderName}}</b> has sent a message to which you are a recipient.',
'<br/><br/>Regards,<br/>Administrator<br/><br/><i> Please do not reply back to this automated email.</i>',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{}'
)
END
GO
---- End of Script 6


IF NOT EXISTS(SELECT * FROM Constants_Email_Types where Email_Type_Id = 85)
BEGIN
INSERT INTO Constants_Email_Types 
(Email_Type_Id,
 Email_Type_Description,
 Template_File_Path,
 Email_Placeholders, 
 Email_Subject, 
 Email_Header_Text, 
 Email_Footer_Text, 
 Email_Footer_Image, 
 Configuration_MetaData)
VALUES 
(85,
'Notifying {term_learner_n} on new Buzz Post',
'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/BuzzPostNotification.html',
'learnerName,senderName,buzzPostData,buzzPostUrl',
'You have a new post from {{senderName}}',
'Dear {{learnerName}},<br/><br/><b>{{senderName}}</b> has sent a message to which you are a recipient.',
'<br/><br/>Regards,<br/>Administrator<br/><br/><i> Please do not reply back to this automated email.</i>',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{}'
)
END
GO
---- End of Script 7


 CREATE OR ALTER PROCEDURE UpdateSessionsParticipationLogs
	@moduleId INT,
	@sessionIds NVARCHAR(MAX)
AS 
BEGIN
		-- drop table if exists #tblSessionIds
		-- drop table if exists #tblAddtionalBatchLogs
		CREATE TABLE #tblAddtionalBatchLogs
		(
			userId INT,
			batchId INT,
			attendance int, 
			comments NVARCHAR(MAX), 
			isByQrCode BIT,
			scannedOn DATETIME,
			sessionParticipationLog NVARCHAR(MAX)
		)

		CREATE TABLE #tblSessionIds
		(
			sessionId INT
		)

		INSERT INTO #tblSessionIds
			SELECT value from openjson(@sessionIds)

		INSERT INTO #tblAddtionalBatchLogs
			select  
				User_Id as userId,batchId,attendance,comments,isByQrCode,scannedOn,sessionParticipationLog
				from Module_Audiences
				cross apply OPENJSON(Participation_Log,'$.additionalParticipationLogs') 
				with 
				( 
					attendance int '$.attendance', 
					comments NVARCHAR(MAX) '$.comments', 
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX)  '$.sessionParticipationLog'  AS JSON,  
					batchId int '$.batchId' 
				)a   Where Module_ID = @moduleId 


		Update adLog set sessionParticipationLog =
				(
				select
				a.sessionId,
				a.attendance,
				a.comments,
				a.isByQrCode,
				a.scannedOn,
				a.sessionParticipationLog
				from #tblAddtionalBatchLogs
				cross apply
				openjson(sessionParticipationLog,'$')
				with
				(
					sessionId INT '$.sessionId',
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments', 
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog' as json
				)a
				where a.sessionId NOT IN  (select sessionId from #tblSessionIds) and batchId = adLog.batchId
		FOR JSON PATH
		) from #tblAddtionalBatchLogs adLog


		-- Updating Additional participation log with Temp table 
		Update ma SET Participation_Log = 
		JSON_MODIFY(Participation_Log,'$.additionalParticipationLogs',
		(
			select 
			batchId,attendance,comments,isByQrCode,scannedOn,json_query(sessionParticipationLog) as sessionParticipationLog
			from #tblAddtionalBatchLogs for json path
		)
		) from Module_Audiences ma
		JOIN #tblAddtionalBatchLogs on #tblAddtionalBatchLogs.userId = User_Id
		Where Module_ID = @moduleId

		-- Updating participation log
		Update ma SET Participation_Log = 
		JSON_MODIFY(Participation_Log,'$.sessionParticipationLog',
		(
			select
			sessionId,
			attendance,
			comments,
			isByQrCode,
			scannedOn,
			sessionParticipationLog
			from
			openjson(participation_log,'$.sessionParticipationLog')
			with
			(
					sessionId INT '$.sessionId',
					attendance INT '$.attendance',
					comments NVARCHAR(MAX) '$.comments', 
					isByQrCode BIT '$.isByQrCode',
					scannedOn DATETIME '$.scannedOn',
					sessionParticipationLog NVARCHAR(MAX) '$.sessionParticipationLog'
			)a
			where a.sessionId NOT IN  (select sessionId from #tblSessionIds)
			FOR JSON PATH
		)
		) from Module_Audiences ma Where Module_ID = @moduleId

END

GO
---- End of Script 8


/****** Object:  StoredProcedure [dbo].[GetUserDetailsForImport]    Script Date: 12/14/2020 11:50:20 AM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetailsForImport]
(
	@userDetailsJson NVARCHAR(MAX),
	@adminUserId INT,
	@moduleId INT = 0,
	@filterModuleUsers BIT,
	@forAllUsers BIT = 0
)
AS
BEGIN

CREATE TABLE #tblUserDetails 
(
  userName varchar(max),
  userEmail varchar(max)
);

CREATE TABLE #tblUserList
(
	user_Id INT,
	User_Name NVARCHAR(MAX),
	First_Name NVARCHAR(MAX),
	Last_Name NVARCHAR(MAX),
	Email NVARCHAR(MAX),
	Profile_Pic NVARCHAR(MAX),
	User_Profile_Links NVARCHAR(MAX)
)


INSERT INTO #tblUserDetails (userName,userEmail)
 SELECT userName,userEmail from OPENJSON(@userDetailsJson) WITH (
   userName varchar(Max),
   userEmail varchar(max)
 )

 DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));


IF(@filterModuleUsers = 1 AND @moduleId != 0)
	BEGIN
		INSERT INTO #tblUserList
			Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
			from users u
			JOIN #tblUserDetails on user_name = #tblUserDetails.userName 
			LEFT JOIN Module_Audiences ma on u.User_Id = ma.User_Id AND @moduleId = ma.Module_ID
			where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
			AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) AND ma.User_Id IS NULL


		INSERT INTO #tblUserList
			Select distinct u.user_Id,u.User_Name,u.First_Name,u.Last_Name,u.Email,u.Profile_Pic,u.User_Profile_Links
			from users u
			JOIN #tblUserDetails on (#tblUserDetails.userEmail IS NOT NULL AND #tblUserDetails.userEmail != '') AND Email = #tblUserDetails.userEmail
			LEFT JOIN Module_Audiences ma on  ma.User_Id = u.User_Id AND @moduleId = ma.Module_ID
			LEFT JOIN #tblUserList on #tblUserDetails.userName = #tblUserList.User_Name
			where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0 AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) AND ma.User_Id IS NULL and #tblUserList.user_Id IS NULL


	END

ELSE IF(@forAllUsers = 1)
	BEGIN 
		INSERT INTO #tblUserList
			Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
			from users u
			JOIN #tblUserDetails on user_name = #tblUserDetails.userName 
			where User_Status != 2
			AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))

		INSERT INTO #tblUserList
			Select distinct u.user_Id,u.User_Name,u.First_Name,u.Last_Name,u.Email,u.Profile_Pic,u.User_Profile_Links
			from users u
			JOIN #tblUserDetails on (#tblUserDetails.userEmail IS NOT NULL AND #tblUserDetails.userEmail != '') AND Email = #tblUserDetails.userEmail
			LEFT JOIN #tblUserList on #tblUserDetails.userName = #tblUserList.User_Name
			where User_Status != 2 AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) and #tblUserList.user_Id IS NULL
	END


-- Do not join Module audiences if we don't need to filter users
ELSE
	BEGIN
		INSERT INTO #tblUserList
			Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
			from users u
			JOIN #tblUserDetails on user_name = #tblUserDetails.userName 
			where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
			AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))

		INSERT INTO #tblUserList
			Select distinct u.user_Id,u.User_Name,u.First_Name,u.Last_Name,u.Email,u.Profile_Pic,u.User_Profile_Links
			from users u
			JOIN #tblUserDetails on (#tblUserDetails.userEmail IS NOT NULL AND #tblUserDetails.userEmail != '') AND Email = #tblUserDetails.userEmail
			LEFT JOIN #tblUserList on #tblUserDetails.userName = #tblUserList.User_Name
			where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0 AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))  and #tblUserList.user_Id IS NULL
	END
	
			SELECT * from #tblUserList
END
GO
---- End of Script 9
