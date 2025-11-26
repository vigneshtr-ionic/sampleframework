

CREATE OR ALTER PROCEDURE UpdateSameGroupActivitySettings
	@groupId VARCHAR(100),
	@isMandatory BIT,
	@estimatedDuration INT,
	@activityType INT,
	@isDownloadable BIT,
	@activityMeta VARCHAR(MAX) = '',
	@isRevealed BIT = 0
AS
BEGIN

   -- Assignment Activity settings not included here, since the language option is not done yet --

   UPDATE Activities SET Is_Mandatory = @isMandatory, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

   -- Estimated duration should not be updated for Video/Youtube/Interactive Activity
   IF(@activityType != 8 AND @activityType != 11 AND @activityType != 9)
    BEGIN 
   UPDATE Activities SET  Estimated_Duration = @estimatedDuration, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END

   IF(@activityType = 1 OR @activityType = 8 OR @activityType = 9)
   BEGIN 

      UPDATE Activities SET Is_Downloadable = @isDownloadable WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

     UPDATE Document_Activity_Details SET Is_Downloadable = @isDownloadable,Updated_On = GETUTCDATE()
	 WHERE Activity_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
   IF(@activityType = 3)
   BEGIN
   UPDATE Activities SET Activity_Meta_Information = @activityMeta, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

   UPDATE Quizzes SET Is_Revealed = @isRevealed,Quiz_Metadata = @activityMeta, Updated_On = GETUTCDATE()
	 WHERE Quiz_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
END
GO


CREATE OR ALTER PROCEDURE UpdateSameGroupActivitySettings
	@groupId VARCHAR(100),
	@isMandatory BIT,
	@estimatedDuration INT,
	@activityType INT,
	@isDownloadable BIT,
	@activityMeta VARCHAR(MAX) = '',
	@isRevealed BIT = 0
AS
BEGIN

   -- Assignment Activity settings not included here, since the language option is not done yet --

   UPDATE Activities SET Is_Mandatory = @isMandatory, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

   -- Estimated duration should not be updated for Video/Youtube/Interactive Activity
   IF(@activityType != 8 AND @activityType != 11 AND @activityType != 9)
    BEGIN 
   UPDATE Activities SET  Estimated_Duration = @estimatedDuration, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END

   IF(@activityType = 1 OR @activityType = 8 OR @activityType = 9)
   BEGIN 

      UPDATE Activities SET Is_Downloadable = @isDownloadable WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

     UPDATE Document_Activity_Details SET Is_Downloadable = @isDownloadable,Updated_On = GETUTCDATE()
	 WHERE Activity_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
   IF(@activityType = 3)
   BEGIN
   UPDATE Activities SET Activity_Meta_Information = @activityMeta, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

   UPDATE Quizzes SET Is_Revealed = @isRevealed,Quiz_Metadata = @activityMeta, Updated_On = GETUTCDATE()
	 WHERE Quiz_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
END
GO


CREATE OR ALTER PROCEDURE UpdateSameGroupActivitySettings
	@groupId VARCHAR(100),
	@isMandatory BIT,
	@estimatedDuration INT,
	@activityType INT,
	@isDownloadable BIT,
	@activityMeta VARCHAR(MAX) = '',
	@isRevealed BIT = 0
AS
BEGIN

   -- Assignment Activity settings not included here, since the language option is not done yet --

   UPDATE Activities SET Is_Mandatory = @isMandatory, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

   -- Estimated duration should not be updated for Video/Youtube/Interactive Activity
   IF(@activityType != 8 AND @activityType != 11 AND @activityType != 9)
    BEGIN 
   UPDATE Activities SET  Estimated_Duration = @estimatedDuration, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END

   IF(@activityType = 1 OR @activityType = 8 OR @activityType = 9)
   BEGIN 

      UPDATE Activities SET Is_Downloadable = @isDownloadable WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

     UPDATE Document_Activity_Details SET Is_Downloadable = @isDownloadable,Updated_On = GETUTCDATE()
	 WHERE Activity_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
   IF(@activityType = 3)
   BEGIN
   UPDATE Activities SET Activity_Meta_Information = @activityMeta, Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

   UPDATE Quizzes SET Is_Revealed = @isRevealed,Quiz_Metadata = @activityMeta, Updated_On = GETUTCDATE()
	 WHERE Quiz_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
END
GO


IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.redemptionConfig') AS NVARCHAR(500)) FROM Application_settings WHERE Setting_Id = 18) IS NULL
BEGIN
	PRINT 'Adding new setting for Redumption config under Setting_Id = 18';
UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.redemptionConfig', 
		JSON_QUERY(N'{ "enabled": false,"conversionFactor":1,"launchUrl":"" }')
	)
	WHERE Setting_Id = 18;
END
ELSE 
	PRINT 'Setting for Redumption config already present under Setting_Id = 18';
GO




CREATE OR ALTER PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT,
	@fetchAllowedViews BIT = 0
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserContext
--DROP TABLE IF EXISTS #tblAllowedUserIds

CREATE TABLE #tblUserContext
(
User_Id INT,
User_Context_Names NVARCHAR(200)
)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)


IF @fetchAllowedViews = 1
BEGIN
	SET @Query = N'
	insert into #tblUserContext
	select	
	Users.User_Id,
	STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
	from OPENJSON(User_Contexts,''$'') 
	inner join UserContext_View on value = User_Context_Id
	FOR XML PATH('''')), 1, 1, '''')
	FROM Users
	where ISJSON(User_Contexts) = 1 '
	 + IIF(@userIds is not null,' and User_Id in (' + @userIds + ')','')

	EXEC(@Query)
END

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

IF @allowedUserIdsForAdminAccessCount > 0
BEGIN

	insert into #tblAllowedUserIds
	SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)
	IF NOT EXISTS (SELECT User_Id FROM #tblAllowedUserIds where User_Id = @adminUserId) 
	BEGIN
		INSERT INTO #tblAllowedUserIds (User_Id) values (@adminUserId)
	END

END


SET @Query = N'
select 
(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Name],
Users.User_Name as [User Id],
Email as [User Email],
Mobile_Number as [Mobile Number],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as Status,
Created_On as [Created On],
' + IIF(@fetchAllowedViews = 1,'User_Context_Names as [Allowed Views],','null as [Allowed Views],') + '
' + @ColumnName + '
from Users
' + IIF(@fetchAllowedViews = 1,'inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id','') + '
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and 
(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
)
order by(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'

EXEC(@Query)


END

GO


Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.peopleEvaluationConfiguration.evaluationsWebUrl',N'https://evaluations-mfe.disprz.com') where Setting_Id = 42
GO

Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.journeyFeatureConfiguration.adaptiveJourneyAnalyticsWebUrl',N'https://disprzanalytics-mfe.disprz.com/#/journeyAnalytics') where Setting_Id = 42
GO

IF EXISTS(Select top 1 * from Application_Settings where Setting_Id = 48) 
BEGIN
update application_settings set setting_value = JSON_MODIFY(Setting_Value,'$.adminReportItems[0].url',N'https://disprzanalytics-mfe.disprz.com/#productrequest') where setting_id = 48
END

GO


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
	@adminUserId INT
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilterUserIds
--DROP TABLE IF EXISTS #tblSkillIds
--DROP TABLE IF EXISTS #tblLeaderboardDetails
--DROP TABLE IF EXISTS #tblSearchUserIds

CREATE TABLE #tblLeaderboardDetails
(
userId INT,
userRank INT,
userScore DECIMAL(18,2)

)

CREATE TABLE #tblFilterUserIds
(
	User_Id INT
)

CREATE TABLE #tblSkillIds
(
	Skill_Id INT
)

CREATE TABLE #tblSearchUserIds
(
	User_Id INT
)

DECLARE @filterApplied BIT

IF @skillIds is not null
BEGIN
	insert into #tblSkillIds
	select [value] from OPENJSON(@skillIds)
END

IF @filterDataCriteria is not null or (@isAdmin = 1 and (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0)
BEGIN
	insert into #tblFilterUserIds
	exec FilterUserIds @filterDataCriteria,null,null,null,null,@adminUserId,null,null,null,null,null,null,null,null,null,null
	SET @filterApplied = 1
END

DECLARE @searchCriteriaAvailable BIT
IF @isAdmin = 1 and (@firstName is not null or @lastName is not null or @userName is not null or @email is not null or @userContexts is not null or @searchText is not null or @userStatus is not null)
BEGIN
	SET @searchCriteriaAvailable = 1
	insert into #tblSearchUserIds
	exec FilterUserIds null,null,null,null,null,null,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,null,null,@searchText,null
END

IF @fromYear is null and @skillIds is null and @fromDate is null
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY MAX(Score) DESC) AS userRank,
	MAX(Score) as userScore
	from Leaderboard 
	inner join Users on Leaderboard.User_Id = Users.User_Id
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and
	(
		@filterApplied is null 
		or
		Leaderboard.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	group by Leaderboard.User_Id
END
ELSE IF @fromDate is not null and @skillIds is null
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard_Log.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
	SUM(Points_Earned) as userScore
	from Leaderboard_Log 
	inner join Leaderboard on Leaderboard_Log.User_Id = Leaderboard.User_Id
	inner join Users on Leaderboard_Log.User_Id = Users.User_Id
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and Event_Date >= @fromDate and Event_Date <= @toDate
	and
	(
		@filterApplied is null 
		or
		Leaderboard_Log.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	group by Leaderboard_Log.User_Id
END
ELSE IF @fromDate is not null and @skillIds is not null
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard_Log.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
	SUM(Points_Earned) as userScore
	from Leaderboard_Log 
	inner join Leaderboard on Leaderboard_Log.User_Id = Leaderboard.User_Id
	inner join Users on Leaderboard_Log.User_Id = Users.User_Id
	inner join #tblSkillIds on Leaderboard_Log.Skill_Id = #tblSkillIds.Skill_Id
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and Event_Date >= @fromDate and Event_Date <= @toDate
	and
	(
		@filterApplied is null 
		or
		Leaderboard_Log.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	group by Leaderboard_Log.User_Id
END
ELSE IF @skillIds is null
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard_Monthly_Summary.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
	SUM(Points_Earned) as userScore
	from Leaderboard_Monthly_Summary 
	inner join Leaderboard on Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
	inner join Users on Leaderboard_Monthly_Summary.User_Id = Users.User_Id
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and
	(
		@filterApplied is null 
		or
		Leaderboard_Monthly_Summary.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	and
	(
		@fromYear is null
		or
		(
			cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END >= cast(@fromYear as VARCHAR(5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + cast(@fromMonth as varchar(5))  ELSE cast(@fromMonth as varchar(5)) END
			and cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END <= cast(@toYear as VARCHAR(5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + cast(@toMonth as varchar(5))  ELSE cast(@toMonth as varchar(5)) END
		)
	)
	group by Leaderboard_Monthly_Summary.User_Id
END
ELSE
BEGIN
	insert into #tblLeaderboardDetails
	select 
	Leaderboard_Monthly_Summary.User_Id as userId,
	DENSE_RANK () OVER (ORDER BY SUM(pointsEarned) DESC) AS userRank,
	SUM(pointsEarned) as userScore
	from Leaderboard_Monthly_Summary 
	inner join Leaderboard on Leaderboard_Monthly_Summary.User_Id = Leaderboard.User_Id
	inner join Users on Leaderboard_Monthly_Summary.User_Id = Users.User_Id
	CROSS APPLY
	(
		select
		SUM(pointsEarned) as pointsEarned
		from
		OPENJSON(Skill_Aggregates)
		WITH
		(
			skillId INT '$.skillId',
			pointsEarned DECIMAL(18,2) '$.pointsEarned'
		) as skillAggregates
		inner join #tblSkillIds on skillAggregates.skillId = #tblSkillIds.Skill_Id
	) skillPoints
	where Is_Opted_Out = 0 and User_Status <> 2 and User_Status <> 4
	and
	(
		@filterApplied is null 
		or
		Leaderboard_Monthly_Summary.User_Id  in
		(
			select User_Id from #tblFilterUserIds
		)
	)
	and
	(
		@fromYear is null
		or
		(
			cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END >= cast(@fromYear as VARCHAR(5)) + CASE WHEN LEN(@fromMonth) = 1 THEN '0' + cast(@fromMonth as varchar(5))  ELSE cast(@fromMonth as varchar(5)) END
			and cast(Leaderboard_Monthly_Summary.Year as VARCHAR(5)) + CASE WHEN LEN(Month) = 1 THEN '0' + cast(Month as varchar(5))  ELSE cast(Month as varchar(5)) END <= cast(@toYear as VARCHAR(5)) + CASE WHEN LEN(@toMonth) = 1 THEN '0' + cast(@toMonth as varchar(5))  ELSE cast(@toMonth as varchar(5)) END
		)
	)
	and
	(
		@skillIds is null
		or
		exists
		(
			select
			skillId
			from
			OPENJSON(Skill_Aggregates)
			WITH
			(
				skillId INT '$.skillId',
				pointsEarned DECIMAL(18,2) '$.pointsEarned'
			) as skillAggregates
			inner join #tblSkillIds on skillAggregates.skillId = #tblSkillIds.Skill_Id
		)
	)
	group by Leaderboard_Monthly_Summary.User_Id
END

SELECT top 1 Year as minYear,Month as minMonth from Leaderboard_Monthly_Summary order by Year,Month asc;

SELECT COUNT(1) as totalCount from #tblLeaderboardDetails;

select 
userRank,
userId,
userScore,
First_Name + ' ' + Last_Name as userFullName,
Profile_Pic as userImage
from
#tblLeaderboardDetails
inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
order by userRank

IF ISNULL(@isAdmin,0) = 1
BEGIN
	DECLARE @QUERY VARCHAR(MAX)
	DECLARE @UDFColumnName AS VARCHAR(MAX)

	SELECT @UDFColumnName= ISNULL(@UDFColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

	declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
	declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserFullName','[User Name]') 
	declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
	declare @aliasUserRank varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserRank','[User Rank]')
	declare @aliasUserScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserScore','[User Score]')

	SET @Query = N'
				select 
				' + IIF(ISNULL(@isReport,0) = 0,'UserId,','') + '
				User_Name as ' + @aliasUserName + ',
				First_Name + '' '' + Last_Name as ' + @aliasUserDisplayName + ',
				Email,
				UserRank ' + @aliasUserRank + ',			
				UserScore ' + @aliasUserScore + ',
				case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as ' + @aliasUserStatus + ',				
				' + @UDFColumnName + '
				from
				#tblLeaderboardDetails
				inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
				' + IIF(@searchCriteriaAvailable = 1,'inner join #tblSearchUserIds on Users.User_Id = #tblSearchUserIds.User_Id',' ') + '
				left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
				order by ' + ISNULL(@orderBy,'userRank') + ' ' + ISNULL(@orderByType,'asc') + '
				OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
				FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
				'

	EXEC(@QUERY)

	SET @Query = N'
				select 
				COUNT(1) as searchCount
				from
				#tblLeaderboardDetails
				inner join Users on #tblLeaderboardDetails.userId = Users.User_Id
				' + IIF(@searchCriteriaAvailable = 1,'inner join #tblSearchUserIds on Users.User_Id = #tblSearchUserIds.User_Id',' ') + '
				left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
				'
	EXEC(@QUERY)
END

END

GO




update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.archiveQuizResponsesOnReattemptSubmission',null) where Setting_Id = 33
GO


IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 70)
BEGIN
INSERT INTO Constants_Email_Types VALUES(70,'A user has not completed a Manager Evaluation/ Feedback','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EvaluationReminders.html','evaluatorName,evaluationName,evaluateeName,evaluationUrl,evaluationDueDate',
'Reminder to complete {{evaluationName}}',
'Hi {{evaluatorName}},<br/><br/>A reminder to complete the 360 degree feedback named - <b>{{evaluationName}}</b>',
'<br/><br/>For questions or clarifications, please reach out to support@disprz.com. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!<br/><br/>Regards, <br/> Customer Success Team<br/> The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
NULL)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 71)
BEGIN
INSERT INTO Constants_Email_Types VALUES(71,'A user has not completed a Peer Evaluation/ Feedback','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EvaluationReminders.html','evaluatorName,evaluationName,evaluateeName,evaluationUrl,evaluationDueDate',
'Reminder to complete {{evaluationName}}',
'Hi {{evaluatorName}},<br/><br/>A reminder to complete the 360 degree feedback named - <b>{{evaluationName}}</b>',
'<br/><br/>For questions or clarifications, please reach out to support@disprz.com. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!<br/><br/>Regards, <br/> Customer Success Team<br/> The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
NULL)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 72)
BEGIN
INSERT INTO Constants_Email_Types VALUES(72,'A user has not completed a Reportee Evaluation/ Feedback','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EvaluationReminders.html','evaluatorName,evaluationName,evaluateeName,evaluationUrl,evaluationDueDate',
'Reminder to complete {{evaluationName}}',
'Hi {{evaluatorName}},<br/><br/>A reminder to complete the 360 degree feedback named - <b>{{evaluationName}}</b>',
'<br/><br/>For questions or clarifications, please reach out to support@disprz.com. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!<br/><br/>Regards, <br/> Customer Success Team<br/> The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
NULL)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 73)
BEGIN
INSERT INTO Constants_Email_Types VALUES(73,'A user has not completed a Self Evaluation/ Feedback','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EvaluationReminders.html','evaluatorName,evaluationName,evaluateeName,evaluationUrl,evaluationDueDate',
'Reminder to complete {{evaluationName}}',
'Hi {{evaluatorName}},<br/><br/>A reminder to complete the 360 degree feedback named - <b>{{evaluationName}}</b>',
'<br/><br/>For questions or clarifications, please reach out to support@disprz.com. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!<br/><br/>Regards, <br/> Customer Success Team<br/> The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
NULL)
END
GO

IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 74)
BEGIN
INSERT INTO Constants_Email_Types VALUES(74,'A user has not completed a Standalone Survey','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/EvaluationReminders.html','evaluatorName,evaluationName,evaluateeName,evaluationUrl,evaluationDueDate',
'Reminder to complete {{evaluationName}}',
'Hi {{evaluatorName}},<br/><br/>A reminder to complete the general feedback named - <b>{{evaluationName}}</b>',
'<br/><br/>For questions or clarifications, please reach out to support@disprz.com. You can also reach out to your Customer Success PoC or your HR for more details. Have a great day ahead!<br/><br/>Regards, <br/> Customer Success Team<br/> The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"Evaluations & Feedback", "categoryOrder": 8}',
NULL)
END
GO



Update Constants_Email_Types SET Email_Type_Description = 'A user is assigned a Manager Evaluation/ Feedback' Where Email_Type_Id = 64
Go

Update Constants_Email_Types SET Email_Type_Description = 'A user is assigned a Peer Evaluation/ Feedback' Where Email_Type_Id = 65
Go

Update Constants_Email_Types SET Email_Type_Description = 'A user is assigned a Reportee Evaluation/ Feedback' Where Email_Type_Id = 66
Go

Update Constants_Email_Types SET Email_Type_Description = 'A user is assigned a Self Evaluation/ Feedback' Where Email_Type_Id = 67
Go

Update Constants_Email_Types SET Email_Type_Description = 'A user is assigned a standalone survey' Where Email_Type_Id = 68
Go


SET IDENTITY_INSERT Constants_Notification_Types ON 
GO
IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 50)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(50,'REMINDER_FOR_EVALUATION','A reminder to complete the 360 degree feedback named - {0}. The due date to complete this is {1}.',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 51)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(51,'REMINDER_FOR_EVALUATION_WITHOUT_DUE_DATE','A reminder to complete the 360 degree feedback named - {0}.',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 52)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(52,'REMINDER_FOR_STAND_ALONE_SURVEY','A reminder to complete the general feedback named - {0}. The due date to complete this is {1}.',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

IF NOT EXISTS(SELECT * FROM Constants_Notification_Types where Notification_Type_Id = 53)
BEGIN
INSERT INTO Constants_Notification_Types
(Notification_Type_Id,Notification_Type_Name,Notification_Text,MetaData,Locale_Settings)
VALUES
(53,'REMINDER_FOR_STAND_ALONE_SURVEY_WITHOUT_DUE_DATE','A reminder to complete the general feedback named - {0}.',null,'{"Notification_Text":{"bh-ind":"","th":""}}');
END
GO

SET IDENTITY_INSERT Constants_Notification_Types OFF 
GO


IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Available_Points'

          AND Object_ID = Object_ID(N'dbo.leaderboard'))

BEGIN



ALTER TABLE Leaderboard 

ADD Available_Points decimal(18,2) NOT NULL

CONSTRAINT DF_LeaderBoard_Available_Points DEFAULT 0

END

IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Available_Points'

          AND Object_ID = Object_ID(N'dbo.leaderboard_Deleted'))

BEGIN



ALTER TABLE Leaderboard_Deleted 

ADD Available_Points decimal(18,2) NOT NULL

CONSTRAINT DF_LeaderBoard_Deleted_Available_Points DEFAULT 0

END



IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Redeemed_Points'

          AND Object_ID = Object_ID(N'dbo.leaderboard'))

BEGIN



ALTER TABLE Leaderboard 

ADD Redeemed_Points decimal(18,2) NOT NULL

CONSTRAINT DF_LeaderBoard_Redeemed_Points DEFAULT 0

END

IF NOT EXISTS(SELECT 1 FROM sys.columns 

          WHERE Name = N'Redeemed_Points'

          AND Object_ID = Object_ID(N'dbo.leaderboard_Deleted'))

BEGIN



ALTER TABLE Leaderboard_Deleted 

ADD Redeemed_Points decimal(18,2) NOT NULL

CONSTRAINT DF_LeaderBoard_Deleted_Redeemed_Points DEFAULT 0

END

IF (NOT EXISTS (SELECT * 
                 FROM INFORMATION_SCHEMA.TABLES 
                 WHERE TABLE_SCHEMA = 'dbo' 
                 AND  TABLE_NAME = 'Leaderboard_Redemption_Log'))
BEGIN
CREATE TABLE [dbo].[Leaderboard_Redemption_Log](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Redeemed_Points] [decimal](18, 2) NOT NULL,
	[Updated_On] [datetime] NOT NULL,
	[Points_MetaData] [nvarchar](max) NOT NULL,
 CONSTRAINT [PK_Leaderboard_Redemption_Log] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]


ALTER TABLE [dbo].[Leaderboard_Redemption_Log] ADD  CONSTRAINT [DF_Leaderboard_Redemption_Log_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]


ALTER TABLE [dbo].[Leaderboard_Redemption_Log]  WITH CHECK ADD  CONSTRAINT [FK_Leaderboard_Redemption_Log_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])


ALTER TABLE [dbo].[Leaderboard_Redemption_Log] CHECK CONSTRAINT [FK_Leaderboard_Redemption_Log_Users]



END
GO


/****** Object:  StoredProcedure [dbo].[DeleteUsers]    Script Date: 07/04/21 9:14:36 PM ******/
DROP PROCEDURE [dbo].[DeleteUsers]
GO
/****** Object:  StoredProcedure [dbo].[DeleteUsers]    Script Date: 07/04/21 9:14:36 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE    PROCEDURE [dbo].[DeleteUsers]    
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
  
    
  UPDATE Programs SET Program_Created_By = @adminUserId WHERE Program_Created_By IN (SELECT UserId FROM @tblUserIds)    
  UPDATE Modules SET Module_Author = @adminUserId WHERE Module_Author IN (SELECT UserId FROM @tblUserIds)  
  UPDATE Module_Batches SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)
  UPDATE Skills SET Skill_Created_By = @adminUserId WHERE Skill_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
    IF @isK12 = 1    
    BEGIN    
      -- check if user has created courses and transfer ownership    
      UPDATE Courses SET Course_Created_By = @adminUserId WHERE Course_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      -- check if user has created batches and transfer ownership    
      UPDATE Batches SET Batch_Created_By = @adminUserId WHERE Batch_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      UPDATE Lesson_Topics SET Topic_Created_By = @adminUserId WHERE Topic_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      UPDATE Lessons SET Lesson_Created_By = @adminUserId WHERE Lesson_Created_By IN (SELECT UserId FROM @tblUserIds)    
    
      EXEC InsertToDeletedTable 'Batches_User_Mapping',@whereConditionForUser_Id;    
      DELETE FROM Batches_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Course_User_Mapping',@whereConditionForUser_Id;    
      DELETE FROM Course_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Learner_Class_Participation',@whereConditionForParticipant_Id;    
      DELETE FROM Learner_Class_Participation WHERE Participant_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Student_Parent_Mapping',@whereConditionForStudent_Parent_Mapping;    
      DELETE FROM Student_Parent_Mapping WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds) OR Parent_User_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'GradeBook_Custom_Component_Student_Scores',@whereConditionForStudent_User_Id;    
      DELETE FROM GradeBook_Custom_Component_Student_Scores  WHERE Student_User_Id IN (SELECT UserId FROM @tblUserIds);    
    END    
    ELSE    
    BEGIN    
      UPDATE Teams SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)    
    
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
    
      EXEC InsertToDeletedTable 'Journey_User_Module_Sequencing',@whereConditionForJourney_Id;    
      DELETE FROM Journey_User_Module_Sequencing WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));    
    
      EXEC InsertToDeletedTable 'Journey_Modules',@whereConditionForJourney_Id;    
      DELETE FROM Journey_Modules WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));    
    
      EXEC InsertToDeletedTable 'Journey_Users',@whereConditionForJourney_Id;    
      DELETE FROM Journey_Users WHERE Journey_Id IN (SELECT Journey_Id FROM  Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds));    
    
      EXEC InsertToDeletedTable 'Learner_Journeys',@whereConditionForCreated_By;    
      DELETE FROM Learner_Journeys WHERE Created_By IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Team_Members',@whereConditionForMember_Id;    
      DELETE FROM Team_Members WHERE Member_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'User_Managers',@whereConditionForUser_IdOrManager_Id;    
      DELETE FROM User_Managers WHERE User_Id IN (SELECT UserId FROM @tblUserIds) OR Manager_Id IN (SELECT UserId FROM @tblUserIds);    
    
      EXEC InsertToDeletedTable 'Admin_User_Data_Access_Restrictions',@whereConditionForAdmin_User_Id;   
      DELETE FROM Admin_User_Data_Access_Restrictions WHERE Admin_User_Id IN (SELECT UserId FROM @tblUserIds);    
    END    
    
    UPDATE Quizzes SET Quiz_Author = @adminUserId WHERE Quiz_Author IN (SELECT UserId FROM @tblUserIds)    
    UPDATE Assignments SET Created_By = @adminUserId WHERE Created_By IN (SELECT UserId FROM @tblUserIds)    
    
    EXEC InsertToDeletedTable 'Feedback_Responses',@whereConditionForUser_Id;    
    DELETE FROM Feedback_Responses WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Leaderboard_Log',@whereConditionForUser_Id;    
    DELETE FROM Leaderboard_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Leaderboard',@whereConditionForUser_Id;    
    DELETE FROM Leaderboard WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'Document_Activity_Details',@whereConditionForCreated_By;    
    DELETE FROM Document_Activity_Details WHERE Created_By IN (SELECT UserId FROM @tblUserIds);    
    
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
    
    EXEC InsertToDeletedTable 'User_Meta_Data',@whereConditionForUser_Id;    
    DELETE FROM User_Meta_Data WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Preference',@whereConditionForUser_Id;    
    DELETE FROM User_Preference WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
	   
	EXEC InsertToDeletedTable 'User_Password_History',@whereConditionForUser_Id;    
    DELETE FROM User_Password_History WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    

	EXEC InsertToDeletedTable 'User_Password_Log',@whereConditionForUser_Id;    
    DELETE FROM User_Password_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
    EXEC InsertToDeletedTable 'User_Sessions',@whereConditionForUser_Id;    
    DELETE FROM User_Sessions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);    
    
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

	EXEC InsertToDeletedTable 'Wallet_Transactions',@whereConditionForUser_Id;    
    DELETE FROM Wallet_Transactions WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'Wallet_User_Allocations',@whereConditionForUser_Id;    
    DELETE FROM Wallet_User_Allocations WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'User_Restricted_Devices',@whereConditionForUser_Id;    
    DELETE FROM User_Restricted_Devices WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	EXEC InsertToDeletedTable 'Learning_Context_User_Mapping',@whereConditionForUser_Id;    
      DELETE FROM Learning_Context_User_Mapping WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 
   
    DELETE FROM Metrics_Value WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

    DELETE FROM Metrics_Summary WHERE User_Id IN (SELECT UserId FROM @tblUserIds);

	  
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

	--- Evaluations Delete Start

	--- Deleting for Evalutaion Type 1 (Module evaluation). We will delete the response since it the user no longer available in the system.
	--- For module evaluation we will delete the response and audience records.
	EXEC InsertToDeletedTable 'Evaluation_Responses',@whereConditionForEvaluatorUserId;    

	DELETE Evaluation_Responses from
	Evaluation_Responses inner join Evaluations on Evaluation_Responses.Evaluation_Id = Evaluations.Evaluation_Id
	where Evaluation_Type = 1 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);  

	EXEC InsertToDeletedTable 'Evaluation_Audiences',@whereConditionForEvaluatorUserId;    

	DELETE Evaluation_Audiences from
	Evaluation_Audiences inner join Evaluations on Evaluation_Audiences.Evaluation_Id = Evaluations.Evaluation_Id
	where Evaluation_Type = 1 and Evaluator_User_Id  IN (SELECT UserId FROM @tblUserIds);  

	--- Evaluations Delete End
   
    DELETE FROM Leaderboard_Redemption_Log WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 

    EXEC InsertToDeletedTable 'Users',@whereConditionForUser_Id;    
    DELETE FROM Users WHERE User_Id IN (SELECT UserId FROM @tblUserIds);  

 COMMIT TRANSACTION    
END TRY    
BEGIN CATCH    
 IF(@@TRANCOUNT > 0)    
  ROLLBACK TRANSACTION;    
 THROW    
END CATCH    
    
END    


GO
