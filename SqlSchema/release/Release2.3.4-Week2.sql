

-- New App Setting for Report Builder under System Settings JSON - Setting 42
IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.reportBuilderConfiguration') AS NVARCHAR(max)) FROM Application_settings WHERE Setting_Id = 42) IS NULL
BEGIN
	PRINT 'Adding new setting for Report Builder under Setting_Id = 42';
	UPDATE Application_settings
	SET Setting_Value = JSON_MODIFY(Setting_Value, '$.reportBuilderConfiguration', 
		JSON_QUERY(N'{ "webUrl": "", "apiUrl": "", "isEnabled": false, "apiKey": null }')
	)
	WHERE Setting_Id = 42;
END
ELSE 
	PRINT 'Setting for Report Builder already present under Setting_Id = 42';
GO


IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 69)
BEGIN
INSERT INTO Constants_Email_Types VALUES(69,'When a user completes a {term_classroom_module_1} Batch','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html','learnerFirstName,learnerLastName,classroomModuleName,moduleTypeName,batchName,moduleUrl',
'You have completed the batch in {{moduleTypeName}} - {{classroomModuleName}}',
'Dear {{learnerFirstName}} {{learnerLastName}},<br/><br/>You have completed the {{moduleTypeName}} <b>"{{classroomModuleName}}"</b>. Please click GO TO MODULE to access the training materials and post-reads on the {{moduleTypeName}} - {{classroomModuleName}}.',
'<br/><br/>The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"{term_classroom_module_1}","categoryOrder":3}',
NULL)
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
	@orderByType VARCHAR(1000)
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

IF @skillIds is not null
BEGIN
	insert into #tblSkillIds
	select [value] from OPENJSON(@skillIds)
END

IF @filterDataCriteria is not null
BEGIN
	insert into #tblFilterUserIds
	exec FilterUserIds @filterDataCriteria,null,null,null,null,null,null,null,null,null,null,null,null,null,null,null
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
		@filterDataCriteria is null 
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
		@filterDataCriteria is null 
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
		@filterDataCriteria is null 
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
		@filterDataCriteria is null 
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
		@filterDataCriteria is null 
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




IF NOT EXISTS(Select TOP 1 * FROM Constants_Email_Types Where Email_Type_Id = 69)
BEGIN
INSERT INTO Constants_Email_Types VALUES(69,'When a user completes a {term_classroom_module_1} Batch','https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassroomParticipantsNotification.html','learnerFirstName,learnerLastName,classroomModuleName,moduleTypeName,batchName,moduleUrl',
'You have completed the batch in {{moduleTypeName}} - {{classroomModuleName}}',
'Dear {{learnerFirstName}} {{learnerLastName}},<br/><br/>You have completed the {{moduleTypeName}} <b>"{{classroomModuleName}}"</b>. Please click GO TO MODULE to access the training materials and post-reads on the {{moduleTypeName}} - {{classroomModuleName}}.',
'<br/><br/>The Disprz Team',
'https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/logo/disprzlogo.png',
'{"category":"{term_classroom_module_1}","categoryOrder":3}',
NULL)
END
GO


CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsert_Evaluation_Responses] ON [dbo].[Evaluation_Responses]
FOR INSERT
AS  

DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluatorUserId INT;
DECLARE @evaluationQuestionId INT;
DECLARE @externalQuestionId NVARCHAR(100);
DECLARE @points INT;
DECLARE @yesOrNo BIT;
DECLARE @choice NVARCHAR(MAX);

DECLARE evaluation_responses_insert_trg_cursor CURSOR LOCAL FOR 
select Evaluation_Id,Evaluation_Run_Id,Evaluator_User_Id,Evaluation_Question_Id,External_Question_Id,Points,Yes_Or_No,Choice from INSERTED

OPEN evaluation_responses_insert_trg_cursor  
FETCH NEXT FROM evaluation_responses_insert_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice

WHILE @@FETCH_STATUS = 0  
BEGIN
	DECLARE @count INT = null
	DECLARE @sum DECIMAL = null
	DECLARE @choices NVARCHAR(MAX) = null
	DECLARE @questionType INT = null

	select @questionType = Evaluation_Question_Type  from Evaluation_Questions 
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)


		-- Count Aggregation for NULL
	UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
	where 
	Evaluation_Id  = @evaluationId 
	and Evaluation_Run_Id is null
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 1

	-- SUM Aggregation  for NULL
	UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
	where 
	Evaluation_Id  = @evaluationId 
	and Evaluation_Run_Id is null
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 2

	-- AVG Aggregation for NULL
	UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
	where 
	Evaluation_Id  = @evaluationId 
	and Evaluation_Run_Id is null
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 3

	IF @evaluationRunId IS NOT NULL
		  BEGIN 
		-- Count Aggregation
		UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id = @evaluationRunId
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 1

		-- SUM Aggregation
		UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id = @evaluationRunId
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 2

		-- AVG Aggregation	
		UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id = @evaluationRunId
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 3

	END

	-- Updating Choices for COUNT
	IF @questionType = 1
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when label = cast(@points as varchar(5)) then aggregateValue + 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		)
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END
	ELSE IF @questionType = 2
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when label = 'yes' and @yesOrNo = 1 then aggregateValue + 1 
			when label = 'no' and @yesOrNo = 0 then aggregateValue + 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		)
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END
	ELSE IF @questionType = 3
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when 
				label = @choice 
				or
				(
					ISJSON(@choice) = 1
					and 
					exists
					(
						select 
						[value]
						from
						OPENJSON(@choice)
						where [value] = label
					)
				)
			then aggregateValue + 1 
			else aggregateValue 
			end as aggregateValue 
			from OPENJSON(Choices)
			WITH
			(
				label NVARCHAR(200) '$.label',
				aggregateValue DECIMAL '$.aggregateValue'
			)
			FOR JSON PATH
		)
		where 
		Evaluation_Id  = @evaluationId 
		and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type in (1,3)
	END

	FETCH NEXT FROM evaluation_responses_insert_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice
END

CLOSE evaluation_responses_insert_trg_cursor  
DEALLOCATE evaluation_responses_insert_trg_cursor 
GO



IF NOT EXISTS (select 1 FROM Constants_Leaderboard_Point_Definitions where Event_Name = 'buzzPostCommentCreation')
BEGIN
	PRINT 'Creating missing event buzzPostCommentCreation in Constants_Leaderboard_Point_Definitions';
	INSERT INTO Constants_Leaderboard_Point_Definitions(Event_Name,Description,Category)
	VALUES ('buzzPostCommentCreation', 'Every {term_buzz_1} post comment submission', '{term_buzz_1}');
END
GO


CREATE OR ALTER  VIEW [dbo].[Terminology_View] 
AS      

SELECT
ItemIdentifier,
ItemName,
SingularForm,
PluralForm,
[key] as Language
from Organization_Information
CROSS APPLY OPENJSON(Terminology_Information, '$')
CROSS APPLY OPENJSON(Terminology_Information, '$."' + [key] + '"' )
WITH 
(
	ItemIdentifier NVARCHAR(50) '$.itemIdentifier',
	ItemName NVARCHAR(50) '$.itemName',
	SingularForm NVARCHAR(100) '$.singularForm',
	PluralForm NVARCHAR(100) '$.pluralForm'
)

GO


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


INSERT INTO #tblUserDetails (userName,userEmail)
 SELECT userName,userEmail from OPENJSON(@userDetailsJson) WITH (
   userName varchar(Max),
   userEmail varchar(max)
 )

 DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));


IF(@filterModuleUsers = 1 AND @moduleId != 0)
BEGIN
Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
from users u
JOIN #tblUserDetails on user_name = #tblUserDetails.userName 
LEFT JOIN Module_Audiences ma on u.User_Id = ma.User_Id AND @moduleId = ma.Module_ID
where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) AND ma.User_Id IS NULL

UNION ALL

Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
from users u
JOIN #tblUserDetails on (#tblUserDetails.userEmail IS NOT NULL AND #tblUserDetails.userEmail != '') AND Email = #tblUserDetails.userEmail
LEFT JOIN Module_Audiences ma on  ma.User_Id = u.User_Id AND @moduleId = ma.Module_ID
where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0 AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))) AND ma.User_Id IS NULL

END

ELSE IF(@forAllUsers = 1)
BEGIN 
Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
from users u
JOIN #tblUserDetails on user_name = #tblUserDetails.userName 
where User_Status != 2
AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))

UNION ALL

Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
from users u
JOIN #tblUserDetails on (#tblUserDetails.userEmail IS NOT NULL AND #tblUserDetails.userEmail != '') AND Email = #tblUserDetails.userEmail
where User_Status != 2 AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))
END


-- Do not join Module audiences if we don't need to filter users
ELSE
BEGIN
Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
from users u
JOIN #tblUserDetails on user_name = #tblUserDetails.userName 
where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0
AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))

UNION ALL

Select distinct u.user_Id,User_Name,First_Name,Last_Name,Email,Profile_Pic,User_Profile_Links
from users u
JOIN #tblUserDetails on (#tblUserDetails.userEmail IS NOT NULL AND #tblUserDetails.userEmail != '') AND Email = #tblUserDetails.userEmail
where User_Status != 2 AND CHARINDEX('2',User_Contexts) > 0 AND (@allowedUserIdsForAdminAccessCount = 0 OR u.User_Id IN (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)))
END
END
GO


-- Adding new report configuration in Application Settings  

IF NOT EXISTS(Select top 1 * from Application_Settings where Setting_Id = 48) 
BEGIN
INSERT into Application_Settings (Setting_Id, Setting_Name, Setting_Value, Updated_On) values (48, 'Admin Reports Configuration', '{
"sections":[],"adminReportItems":[{"name":"Product Request","iconCls":"icon-report-jira","reportId":"productrequest","reportViewType":"reports","sectionName":"","enabled":false,"url":"https://disprzanalyticsweb.azurewebsites.net/#productrequest","metaData":"{\"jqlQuery\":\"\"}"}
]}', GETDATE())
END

GO
