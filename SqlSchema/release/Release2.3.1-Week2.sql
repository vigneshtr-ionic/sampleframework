

CREATE OR ALTER   PROCEDURE [dbo].[GetJourneyUsers]
	@udfFilterJson NVARCHAR(MAX),
	@journeyId INT = null,
	@offset INT,
	@fetchCount INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@searchText NVARCHAR(150),
	@includeInActiveUsers BIT

AS

BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,@journeyId,@includeInActiveUsers,@searchText,null

DECLARE @totalCount INT;

SET @totalCount = (Select count(1) from #tblFilteredUserIds);

select
users.User_id as dbId,
users.User_Name as userId,
users.User_Status as userStatus,
@totalCount as totalCount,
CONCAT(users.First_Name,' ',users.Last_Name) as userName
from users inner join #tblFilteredUserIds on users.User_Id = #tblFilteredUserIds.User_Id
ORDER BY userName ASC
OFFSET ISNULL(@offset,0) ROWS
FETCH NEXT ISNULL(@fetchCount,2000000000) ROWS ONLY





END
GO


CREATE OR ALTER   PROCEDURE [dbo].[FilterModuleIds]
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleType INT,
	@partnerId INT,
	@moduleIds VARCHAR(MAX),
	@journeyId INT,
	@journeyIds VARCHAR(MAX) = null
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilteredModuleIds

CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

DECLARE @Query AS NVARCHAR(MAX)

SET @Query = N'
insert into #tblFilteredModuleIds
select DISTINCT Modules.Module_Id from 
Modules 
' + IIF(ISNULL(@programId,0) > 0, 'inner join Skills on Modules.Skill_Id = Skills.Skill_Id inner join Programs on Skills.Program_Id = Programs.Program_Id','') + '
where 
(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))'
+ IIF(@moduleId is not null, ' and Modules.Module_Id = ' + cast(@moduleId as varchar(10)) ,'') 
+ IIF(@skillId is not null, ' and Modules.Skill_Id = ' + cast(@skillId as varchar(10)) ,'') 
+ IIF(@programId is not null, ' and Programs.Program_Id = ' + cast(@programId as varchar(10)) ,'') 
+ IIF(@moduleType is not null, ' and Module_Type = ' + cast(@moduleType as varchar(10)) ,'') 
+ IIF(@moduleIds is not null, ' and Modules.Module_Id in (SELECT value FROM STRING_SPLIT(''' +  @moduleIds + ''','',''))' ,'')
+ case when @partnerId is not null
then
'
and
(
	(
		Module_Type = 1
		and
		IIF(Module_Metadata = '''',0,cast(JSON_VALUE(Module_Metadata,''$.moduleCourseType'') as int)) = ' + cast(@partnerId as varchar(10)) + '
	)
	or
	(
		Module_Type = 3
		and
		exists
		(
			select MOOC_Course_Catalog.Partner_Id from MOOC_Course_Catalog 
			inner join MOOC_PARTNERS on MOOC_Course_Catalog.Partner_Id = MOOC_PARTNERS.Partner_Id
			where Module_LessonId = MOOC_Course_ID and MOOC_Course_Catalog.Partner_Id = ' + cast(@partnerId as varchar(10)) + '
		)
	)
)
'
else
''
end

EXEC(@Query)

IF @journeyId IS NOT NULL
BEGIN
	DELETE #tblFilteredModuleIds FROM #tblFilteredModuleIds 
	left join Journey_Modules on #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id and journey_id = @journeyId and Order_No IS NOT NULL
	WHERE  Journey_Modules.Module_Id is null 
END

IF @journeyIds IS NOT NULL
BEGIN
	DELETE #tblFilteredModuleIds FROM #tblFilteredModuleIds 
	left join Journey_Modules on #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id and journey_id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Order_No IS NOT NULL
	WHERE  Journey_Modules.Module_Id is null 
END

select * from #tblFilteredModuleIds

END

GO


CREATE OR ALTER     PROCEDURE [dbo].[FilterUserIds]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@journeyId INT,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null
AS
BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @UdfFilterQuery AS NVARCHAR(MAX)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

SET @Query = ''
DECLARE @managerUserStatus INT
IF @managerId is not null and @managerTypeId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) 
		+ ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Id = ' + cast(@managerId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id  and User_Managers.Manager_Type_Id = cteUserManager.Manager_Type_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerTypeId is not null
BEGIN
	SET @managerUserStatus = (select User_Status from Users where User_Id = @managerId)
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Type_Id = ' + cast(@managerTypeId as varchar(10))  + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)'
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			where Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + ' and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			INNER JOIN Users on User_Managers.User_Id = Users.User_Id
			WHERE User_Managers.manager_id != cteUserManager.Manager_Id and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			and (' + cast(@managerUserStatus as varchar(10)) + ' <> 2 or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1) and (User_Status <> 2 or or ' + cast(ISNULL(@includeInActiveUsers,0) as varchar(5)) + ' = 1)
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END



IF @udfFilterJson is NOT NULL
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SELECT @UdfFilterQuery= ISNULL(@UdfFilterQuery + ' INTERSECT ','') 
			+ filterQuery
	FROM (
		select 
		'select 
		distinct User_Id 
		from UDF_Summary 
		where '
		+
		case when fieldValue is null
		then
			'Field_Value_' + cast(fieldId as varchar(10)) + ' is null '
		else
			'Field_Value_' + cast(fieldId as varchar(10)) + ' in ( select Item from dbo.UTIL_SplitString(''' + ISNULL(fieldValue,'null') + ''','','') ' + ')' 
		end
		as filterQuery from OPENJSON(@udfFilterJson)
		WITH 
		(   
			fieldId   NVARCHAR(20)   '$.fieldId',  
			fieldValue  NVARCHAR(300)  '$.fieldValue'
		)as udfFilter
		inner join Organisation_Meta_Data_Definitions on udfFilter.fieldId = Organisation_Meta_Data_Definitions.Field_ID
	) AS filters

	SET @Query = @Query + @UdfFilterQuery
END

IF @userId is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'select ' + cast(@userId as varchar(10)) + ' as User_Id'
END

IF @adminUserId is not null and (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId)) > 0 
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@adminUserId as varchar(10)) + ')'
END

IF @firstName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where First_Name like ''%' + @firstName + '%'''
END

IF @lastName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where Last_Name like ''%' + @lastName + '%'''
END

IF @userName is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where User_Name like ''%' + @userName + '%'''
END

IF @searchText is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where ( first_name like ''%' + @searchText + '%'' 
			or last_name like ''%' + @searchText + '%'' 
			or user_name like ''%' + @searchText + '%'' 
			or email like ''%' + @searchText + '%'' ) '
END

IF @email is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where Email like ''%' + @email + '%'''
END

IF @userContexts is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + 
	N'SELECT User_Id from Users where ISJSON(User_Contexts) = 1 
	and  
	exists
	(
		select
		1
		from
		OPENJSON(User_Contexts,''$'') as userContext INNER JOIN OPENJSON(''' + @userContexts + ''',''$'') as filterUserContext  on userContext.value = filterUserContext.value
	)
	'
END


IF @userStatus is not null
BEGIN
	IF @Query <> ''
	BEGIN
		SET @Query = @Query + ' INTERSECT '
	END
	ELSE
	BEGIN
		SET @Query = '{insertQuery}'
	END
	SET @Query = @Query + N'SELECT User_Id from Users where User_Status = ' + cast(@userStatus as varchar(1))
END

IF @Query <> ''
BEGIN
	SET @Query = REPLACE(@Query, '{insertQuery}', 'insert into #tblFilteredUserIds ');
	print @Query
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	select User_Id from Users
END

IF @journeyId IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id = @journeyId
	WHERE  journey_users.User_Id is null
END

IF @journeyIds IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
	WHERE  journey_users.User_Id is null
END

select #tblFilteredUserIds.User_Id from #tblFilteredUserIds
inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id
where (User_Status != 2 or ISNULL(@includeInActiveUsers,0) = 1)

END

GO



CREATE OR ALTER  PROCEDURE [dbo].[GETUDFFilterValuesForReportees]
	@userId INT,
	@managerTypeId INT,
	@udfFilterJson NVARCHAR(MAX),
	@searchText NVARCHAR(150),
	@fetchPeerMetrics bit
AS
BEGIN

DECLARE @managerId INT

DECLARE @Query NVARCHAR(MAX)


CREATE TABLE #tblReporteeUserIds
(
	User_Id INT
);



IF ISNULL(@fetchPeerMetrics,0) = 1
BEGIN
		Select @managerId = Manager_Id from User_Managers where User_id = @userId
		IF ISNULL(@managerId,1) = 1
		BEGIN
			SET @managerId = @userId
		END

END 
ELSE
BEGIN
	SET @managerId = @userId
END


insert into #tblReporteeUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,1,null,null,null,null,null,null,null,null,null,null,@searchText,null


IF ISNULL(@fetchPeerMetrics,0) = 1 AND @userId <> @managerId
BEGIN

	delete from #tblReporteeUserIds where User_Id in (select User_Id from User_Managers where Manager_Id = @managerId)
END


	select @Query = ISNULL(@Query + ' UNION ','')
				+ queryText
				from
				(
				select
				'select ' + cast(Field_Id as VARCHAR(10)) + ' as Field_Id,''' + Field_Name + ''' as Field_Name,
				(
					STUFF
					(
						(
							select '','' + UdfValue from
							(
								select  DISTINCT cast(Field_Value_' + cast(Field_ID as VARCHAR(50)) + ' as NVARCHAR(300)) as UdfValue
								from UDF_Summary 
								inner join #tblReporteeUserIds on UDF_Summary.User_Id = #tblReporteeUserIds.User_Id
							)a
							order by UdfValue
							FOR XML PATH('''')
						)
					,1,1,'''')
				) as filteredValues

				' as queryText
				from Organisation_Meta_Data_Definitions
				) queryTable


				EXEC(@Query)
END

GO


CREATE OR ALTER       PROCEDURE [dbo].[GetAssignmentAnalytics]
	@assignmentIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@adminUserId INT,
	@offSet INT = 0,
	@rowCount INT = 100,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@viewType INT = 10,
	@isReport BIT = 0,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@searchText NVARCHAR(150) = null
AS
BEGIN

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

	DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = (Select top 1 Activity_ID from #tblActivityIds));

	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)
	insert into #tblFilteredUserIds
	EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,null,null,@searchText,null

	CREATE TABLE #tblUserIds ( UserId INT )
	  
	INSERT INTO #tblUserIds  
	SELECT DISTINCT Module_Audiences.User_Id FROM Module_Audiences 
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Module_Audiences.User_Id
	WHERE Module_ID = @moduleId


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
	First_Name NVARCHAR(200),
	Last_Name NVARCHAR(200),
	User_Name NVARCHAR(300),
	Email NVARCHAR(300),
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
	First_Name,
	Last_Name,
	User_Name,
	Email,
	User_Status,
	Organisation_Meta_Data_Definitions.Field_Name as fieldName,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	from Users
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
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

	DECLARE @filterQuery NVARCHAR(MAX) = '';
	IF @viewType = 10
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores where Participant_Status =  @viewType)
		SET @filterQuery = ' where Participant_Status = '+cast(@viewType as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) = case when @isReport = 1 then '[User Id]' else '[User Name]' end


	SET @Query = 
	N'	
	select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as '+@aliasForUserFullName+',
	participantUser.User_Name as '+@aliasForUserName+',
	'+case when @isReport = 0
	then
	'participantUser.User_Id,'
	else  '' end +'
	participantUser.Email as [User Email],
	Total_Score as [Total Score],
	case when Participant_Status = 3 then 0 else User_Score end as [User Score],
	case when Participant_Status = 0 then
	''Not Started''
	when Participant_Status = 1 then
	''In Progress''
	when Participant_Status = 3 then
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
	Learner_Activity_Completion.Completed_On as [Completed On],
	'+ @ColumnName + '
	from #tblAssignmentUserScores 
	LEFT JOIN Module_Audiences on #tblAssignmentUserScores.User_Id = Module_Audiences.User_Id and Module_Audiences.Module_ID = '+ (cast( @moduleId as varchar(10))) +'
	LEFT JOIN Learner_Activity_Completion on #tblAssignmentUserScores.User_Id = Learner_Activity_Completion.User_Id and Learner_Activity_Completion.Activity_Id IN ('+ @assignmentIds +')
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = #tblAssignmentUserScores.User_Id
	'+@filterQuery + case when @isPaginated = 1
	then
	'
	order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
	OFFSET '+cast(@offSet as varchar(20))+' ROWS 
	FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
	'
	else '	order by participantUser.First_Name + '' '' + participantUser.Last_Name' end
	+
	''

	EXEC(@Query)

END


GO


CREATE OR ALTER   PROCEDURE [dbo].[GetCompletionRatioByModuleTypes]

@adminUserId INT,
@udfFilterJson NVARCHAR(MAX) = null,
@managerId INT = null,
@managerTypeId INT = null,
@fetchNestedReportees BIT = null,
@userId INT = null, 
@programId INT = null,
@skillId INT = null,
@moduleId INT = null,
@moduleIds VARCHAR(MAX) = null,
@moduleType INT = null,
@partnerId INT = null,
@firstName NVARCHAR(100) = null, 
@lastName NVARCHAR(100) = null,
@userName NVARCHAR(150) = null,
@email NVARCHAR(150) = null,
@userContexts NVARCHAR(50) = null,
@userStatus INT = null,
@isComplete INT = null,
@inProgress INT = null,
@notStarted INT = null,
@moduleFromDate DATETIME = null,
@moduleToDate DATETIME = null,
@fromTimePeriod DATETIME = null,
@toTimePeriod DATETIME = null,
@journeyId INT = null,
@includeInActiveUsers BIT,
@searchText NVARCHAR(150) = null,
@journeyIds VARCHAR(MAX) = null
AS

BEGIN

--DROP TABLE IF EXISTS #tblModuleTypes
--DROP TABLE IF EXISTS #tblModuleCounts
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds

DECLARE @Query NVARCHAR(MAX)

CREATE TABLE #tblModuleTypes
(
Module_Id INT,
Module_Type_Name NVARCHAR(300),
Module_Type INT,
Partner_Id INT
)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblModuleCounts
(
Module_Id INT,
NotStartedCount INT,
InProgressCount INT,
CompletedCount INT,
InProgressWeightedAverage DECIMAL(38,17),
CompletedWeightedAverage DECIMAL(38,17)
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

insert into #tblModuleTypes
select 
Module_Id,
(
	case when Partner_Name is not null then Partner_Name	 
	when Module_Type != 3 then Type_Name 
	else 
	(
		SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
		(
			SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
		)
	)
	end
)
as Module_Type_Name,
Module_Type,
(
	case when Partner_Id is not null then Partner_Id
	when Module_Type != 3 then null 
	else
	(
		SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
		(
			SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
		)
	)
	end
)
as [Partner_Id]
from Modules
inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
where
(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))

SET @Query = N'
insert into #tblModuleCounts
select
Module_Audiences.Module_Id,
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage <= 0) then 1 else 0 end
) as NotStarted,
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then 1 else 0 end
) as InProgress,
SUM
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then 1 else 0 end
) as Completed,
AVG
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then Completion_Percentage else null end
) 
*
SUM
(
	case when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) then 1 else 0 end
)
as InProgressWeightedAverage,
AVG
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then Completion_Percentage else null end
) 
*
SUM
(
	case when (Is_Complete = 1 and Completion_Percentage > 0) then 1 else 0 end
)
as CompletedWeightedAverage
from
Module_Audiences 
inner join #tblFilteredUserIds on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
inner join #tblFilteredModuleIds on Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
'
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'
left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
'
else
''
end
+
	case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
	TRIM
	('and ' FROM
		' where '
		+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
		+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
		+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
		+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
		+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
		+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
		(
			(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
			or 
			(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
			or 
			(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		) 
		and ','')
		+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
		(
			Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
			or 
			Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
			or 
			Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		) 
		and ','')
		+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
		(
			Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			or 
			Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
			or 
			Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		) and ','')
	)
	else
	''
	end
+

'
group by Module_Audiences.Module_Id
'

EXEC(@Query)

select 
Module_Type as ModuleType,
Partner_Id as MoocPartnerId,
case when Partner_Id is not null then Module_Type_Name else null end as MoocCourseProviderName,
COUNT(DISTINCT #tblModuleTypes.Module_Id) as ModuleCount,
COUNT(DISTINCT #tblModuleCounts.Module_Id) as EnrolledModuleCount,
SUM
(
	NotStartedCount
) as NotStartedUserCount,
SUM
(
	InProgressCount
) as InProgressUserCount,
SUM
(
	CompletedCount
) as CompletedUserCount,
0 as NotStartedWeightedAverage,
SUM
(
InProgressWeightedAverage
)
/ISNULL(NULLIF(SUM(InProgressCount),0),1) as InProgressWeightedAverage,
SUM
(
CompletedWeightedAverage
)
/ISNULL(NULLIF(SUM(CompletedCount),0),1) as CompletedWeightedAverage
from #tblModuleTypes
left join #tblModuleCounts on #tblModuleTypes.Module_Id = #tblModuleCounts.Module_Id
group by Module_Type,Module_Type_Name,Partner_Id
order by Module_Type,Partner_Id

END

GO


CREATE OR ALTER   PROCEDURE [dbo].[GetCompletionRatioByPrograms]
	@adminUserId INT = null,
	@udfFilterJson NVARCHAR(MAX) = null,
	@managerId INT = null,
	@managerTypeId INT = null,
	@fetchNestedReportees BIT = null,
	@userId INT = null,
	@moduleFromDate DATETIME = null,
	@moduleToDate DATETIME = null,
	@programId INT = null,
	@skillId INT = null,
	@moduleType INT = null,
	@partnerId INT = null,
	@isComplete INT = null,
	@inProgress INT = null,
	@notStarted INT = null,
	@moduleId INT = null,
	@moduleIds VARCHAR(MAX) = null,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@userContexts NVARCHAR(50) = null,
	@userStatus INT  = null,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@journeyId INT = null,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150) = null,
	@journeyIds VARCHAR(MAX) = null
AS
BEGIN
	
	
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds


DECLARE @Query AS NVARCHAR(MAX)

DECLARE @fieldType NVARCHAR(100)

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,null,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

SET @Query = N'
select
COUNT(Module_Audiences.User_Id) as moduleAudiencesCount,
SUM(case when Is_Complete = 1 then 1 else 0 end) * AVG(case when Is_Complete = 1 then Completion_Percentage else null end) as completionRatio,
SUM(case when Is_Complete = 1 then 1 else 0 end) as completedAudiencesCount,
COUNT(DISTINCT Module_Audiences.User_Id) as learnersCount,
AVG(Completion_Percentage) as averageCompletionPercentage,
COUNT(DISTINCT Modules.Module_Id) as modulesCount,
Skills.Skill_Id as skillId,
Skill_Name as skillName,
MAX(Programs.Program_Id) as programId,
MAX(Program_Name) as programName
from
Module_Audiences
inner join Users on Module_Audiences.User_Id = Users.User_Id
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
inner join #tblFilteredUserIds on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
inner join #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID
inner join Skills on Modules.Skill_Id = Skills.Skill_Id
inner join Programs on Skills.Program_Id = Programs.Program_Id 
'
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end
+
'group by Skills.Skill_Id,Skill_Name
order by Skill_Name
'

EXEC(@Query)


END

GO


CREATE OR ALTER         PROCEDURE [dbo].[GetDetailedQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds

CREATE TABLE #tblQuizIds
(
	quizId int
);
if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
BEGIN
	insert into #tblQuizIds
	SELECT value FROM string_split(@quizIds,',');
END

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)



if @isUDFFilterToBeApplied = 1 and @udfFilterJson is not null
BEGIN
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,null,null,null,null,null,null,null,null,null
SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'
SET @totalUserCount = (select COUNT(Participant_User_Id) from Quiz_Participants 
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
where Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
where Participant_Status = 2)
END

SET @Query =
N'
insert into #tblUserDetails
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status
from Users
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants 
JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
)'+@FilterQuery+'
'
+
case when @isPaginated = 1
then
'
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
'
else '' end
+
''
EXEC(@Query)

SET @Query = 
N'
select 
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
CASE WHEN qsv.AttemptNumber = 0
THEN
(
select top 1 Number from 
Numbers_View
left join Quiz_Participants_Past_Attempts on Number = Quiz_Participants_Past_Attempts.Attempt_Number and quiz_id = #tblQuizIds.quizId  and Participant_User_Id = us.user_id 
where Attempt_Number is null 
) ELSE
qsv.AttemptNumber
END as attemptCount,'
+
case when @fetchParticipantAnswers = 1
then
'(
select
Question_No as questionNo,
is_Correct as isCorrect, 
JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
from
Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
FOR JSON PATH
) as quizAnswerDetails,'
else '' end
+ @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_Attempts_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join 
(
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,0 as Attempt_Number from Quiz_Participants
	UNION
	select Participant_User_Id,Quiz_ID,Updated_On,Timespent,Participant_Status,Attempt_Number from Quiz_Participants_Past_Attempts
) as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID and qsv.AttemptNumber = qp.Attempt_Number
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
where qp.Participant_Status = 2 order by us.user_name,attemptCount
'
EXEC(@Query)
END

GO


CREATE OR ALTER PROCEDURE [dbo].[GetLeaderBoardDetails]
	@filterDataCriteria NVARCHAR(MAX) ,
	@fromYear INT,
	@fromMonth INT,
	@toYear INT,
	@toMonth INT,
	@minYear INT OUTPUT,
	@minMonth INT OUTPUT,
	@skillIds NVARCHAR(MAX)
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilterUserIds
--DROP TABLE IF EXISTS #tblSkillIds
--DROP TABLE IF EXISTS #tblLeaderboardDetails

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

IF @fromYear is null and @skillIds is null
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

SELECT top 1 @minYear=Year,@minMonth=Month  from Leaderboard_Monthly_Summary order by Year,Month asc;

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

END

GO


CREATE OR ALTER     PROCEDURE [dbo].[GetLearnerAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@adminUserId INT,
	@fetchTotalUserCount BIT,
	@moduleType INT,
	@partnerId INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@fetchCompletionDetails BIT,
	@fetchSkillCount BIT,
	@orderBy NVARCHAR(50),
	@orderByType NVARCHAR(50),
	@fetchAssesmentResult BIT,
	@fetchParticipationDetails BIT,
	@isReport BIT,
	@fromTimePeriod DATETIME,
	@toTimePeriod DATETIME,
	@journeyId INT = null,
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@journeyIds VARCHAR(MAX) = null
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserSkillDetails
--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblEligibleUserIds
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleAudienceDetailsByUserId
--DROP TABLE IF EXISTS #tblModuleParticipationCount
--DROP TABLE IF EXISTS #tblModuleAssesmentCount
--DROP TABLE IF EXISTS #tblModuleAssesmentDetail
--DROP TABLE IF EXISTS #tblModuleAssesmentResult
--DROP TABLE IF EXISTS #tblUserAssesmentCount
--DROP TABLE IF EXISTS #tblPaginatedUserIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @ModuleAudienceDetailsByUserIdQuery NVARCHAR(MAX)
DECLARE @UserSkillDetailsQuery NVARCHAR(MAX)
DECLARE @ModuleParticipationCountQuery NVARCHAR(MAX)
DECLARE @ModuleUserAssesmentCountQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentDetailQuery NVARCHAR(MAX)
DECLARE @ModuleAssesmentResultQuery NVARCHAR(MAX)
DECLARE @offSetQuery NVARCHAR(MAX)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

declare @moduleAudienceFilter NVARCHAR(MAX)


IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
END

CREATE TABLE #tblUserSkillDetails
(
User_Id INT,
TotalCount INT,
SkillCount INT
)


CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)

CREATE TABLE #tblEligibleUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblEligibleUserIds ON #tblEligibleUserIds (User_Id);

CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId)

CREATE TABLE #tblModuleAudienceDetailsByUserId
(
User_Id INT,
TotalCount INT,
ModuleCount INT,
CompletionCount INT,
AvgCompletionPercentage DECIMAL(18,2),
CompletionRatio  DECIMAL(18,2),
)

CREATE TABLE #tblModuleAssesmentCount
(
Module_Id INT,
AssesmentCount INT
)

CREATE TABLE #tblUserAssesmentCount
(
User_Id INT,
TotalCount INT,
AssesmentCount INT
)

CREATE TABLE #tblModuleParticipationCount
(
User_Id INT,
TotalCount INT,
ParticipationCount INT
)

CREATE TABLE #tblModuleAssesmentDetail
(
User_Id INT,
TotalCount INT,
PassCount INT,
AverageScore DECIMAL(18,2)
)

CREATE TABLE #tblModuleAssesmentResult
(
User_Id INT,
TotalCount INT,
AssesmentResult NVARCHAR(MAX)
)

CREATE TABLE #tblPaginatedUserIds
(
	User_Id INT,
	TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			REPLACE(Manager_Type_Name,'' '',''_'') as Manager_Type_Name,
		
			(
				select (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable

	'
	EXEC(@Query)
END

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

SET @ModuleAudienceDetailsByUserIdQuery = N'
select
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Module_Audiences.Module_Id) as ModuleCount'
+
case when @fetchCompletionDetails = 1 then
',
COUNT
(
	DISTINCT
	(
		case when Is_Complete = 1 then Module_Audiences.Module_Id else null end
	)
) as CompletionCount,
AVG(Completion_Percentage) as AvgCompletionPercentage,
AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as CompletionRatio
'
else
',null,null,null'
end
+
' from
Module_Audiences
inner join #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ ' 
group by Module_Audiences.User_Id
'

SET @UserSkillDetailsQuery = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT(DISTINCT Skill_Users_Mapping.Skill_Id) as SkillCount 
from 
Module_Audiences
inner join #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id 
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
left join Skill_Users_Mapping  on Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and Module_Audiences.User_Id = Skill_Users_Mapping .User_Id 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleParticipationCountQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case 
			when Module_Type = 1 and isParticipated = 1 then Module_Audiences.Module_Id
			when  Modules.Module_Type IN (2,3) and Module_Audiences.Completion_Percentage > 0 then Module_Audiences.Module_Id
			when Modules.Module_Type = 4 and Module_Audiences.Is_Complete = 1 then Module_Audiences.Module_Id
			else null
		end
	)
) as ParticipationCount
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
OUTER APPLY ( select TOP 1 cast(1 as bit) as isParticipated from Learner_Activity_Analytics where Activity_ID = Module_Activities_Mapping.Activity_ID and User_Id = Module_Audiences.User_ID) la 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleUserAssesmentCountQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
SUM(AssesmentCount) as AssesmentCount
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN #tblModuleAssesmentCount on  Module_Audiences.Module_Id = #tblModuleAssesmentCount.Module_Id
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'


SET @ModuleAssesmentDetailQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
COUNT
(
	DISTINCT
	(
		case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
	)
) as PassCount,
AVG(UserScorePercentage) as AverageScore
from  Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id 
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences.User_Id = #tblActivityScoresView.UserId
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

SET @ModuleAssesmentResultQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or  Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
	MAX(Result)
else
	cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
end as AssesmentResult
from Module_Audiences
INNER JOIN #tblPaginatedUserIds on Module_Audiences.User_Id = #tblPaginatedUserIds.User_Id
INNER JOIN #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
INNER JOIN Modules on Module_Audiences.Module_Id = Modules.Module_Id
LEFT JOIN Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
left join Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
left join #tblActivityScoresView on Module_Activities_Mapping.Activity_Id = #tblActivityScoresView.ActivityId and Module_Audiences.User_Id = #tblActivityScoresView.UserId 
' 
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences.Module_Id
) learnerActivityAnalytics 
'
else
''
end

+ @moduleAudienceFilter 
+ '
group by Module_Audiences.User_Id
'

IF @fetchAssesmentDetail = 1 
BEGIN
	insert into #tblModuleAssesmentCount
	select 
	Modules.Module_Id,
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount
	FROM Modules 
	INNER JOIN Module_Activities_Mapping ON Modules.Module_ID = Module_Activities_Mapping.Module_ID 
	INNER JOIN #tblFilteredModuleIds on  Modules.Module_Id = #tblFilteredModuleIds.Module_Id
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
	group by Modules.Module_Id
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END



SET  @orderBy = ISNULL(@orderBy,'UserName') 

IF @orderBy = 'UserName' or @orderBy = 'UserId' or @orderBy = 'Email' or @UdfSummaryColumnName like '%' + @orderBy + '%' or @ManagerColumnName like '%' + @orderBy + '%'
BEGIN

		IF @orderBy = 'UserName'
		BEGIN
			SET @orderBy = '(First_Name + '' '' + Last_Name)'
		END
		ELSE IF @orderBy = 'UserId'
		BEGIN
			SET @orderBy = 'User_Name'
		END
		ELSE IF @UdfSummaryColumnName like '%' + @orderBy + '%'
		BEGIN
			SET @orderBy = 
			(
				SELECT case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end FROM Organisation_Meta_Data_Definitions
				where  REPLACE(Field_Name,' ','_') = @orderBy
			)
		END


		SET @Query = N'
			INSERT INTO #tblPaginatedUserIds
			select 
			Users.User_Id '
			+ IIF(@fetchTotalUserCount = 1 , ',COUNT(1) OVER() as TotalCount',',null') + '
			from
			Users 
			' + IIF(@UdfSummaryColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
			' + IIF(@ManagerColumnName like '%' + QUOTENAME(@orderBy) + '%', 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
			where Users.User_Id in
			(
				select
				Module_Audiences.User_Id
				from Module_Audiences
				inner join #tblFilteredUserIds on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
				inner join #tblFilteredModuleIds on  Module_Audiences.Module_Id = #tblFilteredModuleIds.Module_Id
				'
				+ 
				case when @fromTimePeriod is not null or @toTimePeriod is not null then
				'OUTER APPLY
				(
					select
					MAX(Start_Time) as Latest_Activity_On
					from Module_Activities_Mapping
					INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
					where Module_Id = Module_Audiences.Module_Id
				) learnerActivityAnalytics 
				'
				else
				''
				end

				+ @moduleAudienceFilter 
				+ '
			)
			order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
			'

			EXEC(@Query)
END

SET @offSetQuery = N'
order by ' + @orderBy + ' ' + ISNULL(@orderByType,'asc ') + '
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
'

IF 'ModuleCount,CompletionCount,AvgCompletionPercentage,CompletionRatio,SkillCount,ParticipationCount,AssesmentCount,PassCount,AverageScore,AssesmentResult' like '%' + @orderBy + '%'
BEGIN
	DECLARE @offsetFilterQuery NVARCHAR(MAX)
	IF @orderBy = 'ModuleCount' or @orderBy = 'CompletionCount' or @orderBy = 'AvgCompletionPercentage' or @orderBy = 'CompletionRatio'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAudienceDetailsByUserIdQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'SkillCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@UserSkillDetailsQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'ParticipationCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleParticipationCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentCount'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleUserAssesmentCountQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'PassCount' or @orderBy = 'AverageScore'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentDetailQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END
	ELSE IF @orderBy = 'AssesmentResult'
	BEGIN
		SET @offsetFilterQuery = REPLACE(@ModuleAssesmentResultQuery,'#tblPaginatedUserIds','#tblFilteredUserIds')
	END


	SET @Query = N'
	INSERT INTO #tblPaginatedUserIds 
	select User_Id,
	TotalCount
	from 
	(
		' + @offsetFilterQuery + @offSetQuery
	+')a'

	EXEC(@Query)
END

IF (@fetchAssesmentDetail = 1 or @fetchAssesmentResult = 1) and (@orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblPaginatedUserIds  on ActivityScores_View.UserId = #tblPaginatedUserIds.User_Id
END	


SET @Query = N'
insert into #tblModuleAudienceDetailsByUserId'
+ @ModuleAudienceDetailsByUserIdQuery
EXEC(@Query)

IF @fetchSkillCount = 1
BEGIN
	SET @Query = N'
	insert into #tblUserSkillDetails'
	+ @UserSkillDetailsQuery
	EXEC(@Query)
END

IF @fetchParticipationDetails = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleParticipationCount'
	+ @ModuleParticipationCountQuery
	EXEC(@Query)
END



IF @fetchAssesmentDetail = 1 
BEGIN

	SET @Query = N'
	insert into #tblUserAssesmentCount'
	+ @ModuleUserAssesmentCountQuery

	EXEC(@Query)

	SET @Query = N'
	insert into #tblModuleAssesmentDetail'
	+ @ModuleAssesmentDetailQuery

	EXEC(@Query)

END

IF @fetchAssesmentResult = 1
BEGIN
	SET @Query = N'
	insert into #tblModuleAssesmentResult'
	+ @ModuleAssesmentResultQuery

	EXEC(@Query)

END

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

DECLARE @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]')
DECLARE @aliasUserId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserId','[User Id]')
DECLARE @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Name]')
DECLARE @aliasModuleCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleCount','['+@moduleTerminology+' Count]')
DECLARE @aliasSkillCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillCount','['+@skillTerminology+' Count]')
DECLARE @aliasParticipationCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationCount','[Participation Count]')
DECLARE @aliasCompletionCount varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CompletionCount','[Completed '+@moduleTerminology+' Count]')
DECLARE @aliasAvgCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AvgCompletionPercentage','[Avg Completion Percentage]')
DECLARE @aliasCompletionRatio varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionRatio','[Completion Ratio]')
DECLARE @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assesment Count]')
DECLARE @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
DECLARE @aliasPassCountPercent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassPercent','[Pass %]')
DECLARE @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
DECLARE @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
DECLARE @aliasJourneyModulesCount varchar(100) = IIF(ISNULL(@isReport,0) = 0, 'JourneyModulesCount','['+@journeyTerminology+' '+@moduleTerminology+' Count]')
DECLARE @aliasParticipationAvg varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationPercent','[Participation %]')

SET @Query = N'
SELECT  
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as DbId,','') + '
User_Name as ' + @aliasUserId + ',(First_Name + '' '' + Last_Name) as ' + @aliasUserName + ',Email,ModuleCount as ' + @aliasModuleCount 
+ IIF(@fetchTotalUserCount = 1 , ',#tblPaginatedUserIds.TotalCount as ' + @aliasTotalCount ,'') 
+ IIF(@journeyId is not null , ',(select count(1) from #tblFilteredModuleIds) as ' + @aliasJourneyModulesCount ,'') 
+ IIF(@fetchSkillCount = 1, ',SkillCount as ' + @aliasSkillCount,'') 
+ IIF(@fetchParticipationDetails = 1 , (IIF(@journeyId IS NOT NULL,',IIF(ModuleCount > 0,(CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2))),0) as '+@aliasParticipationAvg,''))+IIF(@journeyId IS  NULL,',ParticipationCount as ' + @aliasParticipationCount,'') ,'') 
+

case when @fetchCompletionDetails = 1 then
',AvgCompletionPercentage as ' + @aliasAvgCompletionPercentage + ',
CompletionCount as ' + @aliasCompletionCount +
CASE WHEN @journeyId IS NOT NULL THEN
''
ELSE 
',CompletionRatio as ' + @aliasCompletionRatio 
END
else
''
end
+
case when @fetchAssesmentDetail = 1 then
',' +
'AssesmentCount as ' + @aliasAssesmentCount +
IIF(@journeyId IS NULL,',PassCount as ' + @aliasPassCount,'') +','+
IIF(@journeyId IS NOT NULL,'CASE WHEN AssesmentCount > 0 THEN CAST((CAST(PassCount AS FLOAT) / CAST(AssesmentCount AS FLOAT)) * 100 AS DECIMAL(18,2)) ELSE 0 END as '+@aliasPassCountPercent+',','')
+'AverageScore as ' + @aliasAverageScore
+ IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,'')
else
''
end
+ IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') 
+ IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') 
+ ' FROM  #tblPaginatedUserIds
inner join Users on  #tblPaginatedUserIds.User_Id = Users.User_Id
inner join #tblModuleAudienceDetailsByUserId on Users.User_Id = #tblModuleAudienceDetailsByUserId.User_Id
' + IIF(@fetchSkillCount = 1, 'LEFT JOIN #tblUserSkillDetails on Users.User_Id = #tblUserSkillDetails.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on Users.User_Id = #tblUserManagerDetails.User_Id','') + '
' + IIF(@fetchUdfDetails = 1 , 'LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblUserAssesmentCount ON Users.User_Id = #tblUserAssesmentCount.User_Id','') + '
' + IIF(@fetchAssesmentDetail = 1 , 'LEFT JOIN #tblModuleAssesmentDetail ON Users.User_Id = #tblModuleAssesmentDetail.User_Id','') + '
' + IIF(@fetchAssesmentResult = 1 , 'LEFT JOIN #tblModuleAssesmentResult ON Users.User_Id = #tblModuleAssesmentResult.User_Id','') + '
' + IIF(@fetchParticipationDetails = 1 , 'LEFT JOIN #tblModuleParticipationCount ON Users.User_Id = #tblModuleParticipationCount.User_Id','') + '
'
+
'
order by ' + ISNULL(@orderBy,'UserName') + ' '  + ISNULL(@orderByType,'asc ') + '

'


EXEC(@Query)




END
GO



CREATE OR ALTER       PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Modules.Module_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
--SELECT
--#tblFilteredModuleIds.Module_Id,
--Journey_Name = STUFF(SELECT ',',Journey_Name FROM Learner_Journeys WHERE Journey_Id IN (SELECT JOURNEY_ID from JOURNEY_MODULES WHERE JOURNEY_MODULES.Module_Id = #tblFilteredModuleIds.Module_Id), 1, 2, '')
--FROM #tblFilteredModuleIds
--GROUP BY #tblFilteredModuleIds.Module_Id
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			case when ' + cast(ISNULL(@isReport,0) as varchar(1)) + ' = 0 then REPLACE(Manager_Type_Name,'' '',''_'') else Manager_Type_Name end as Manager_Type_Name,		
			(
				select (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable

	'

	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Module_Id,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0,'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ','
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,'Journey_Name as ' + @aliasJourneyName+',','') +
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+IIF(@journeyId IS NULL,'(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date
) batchDetails '

END


SET @Query = N'
insert into #tblFilteredModuleAndUserIdsWithDuplicates
select User_Id,Module_Id,TotalCount
from
(
	SELECT  
	Users.User_Id,
	Modules.Module_Id,
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
	' + (select TOP 1 Item from UTIL_SplitString(@SelectColumns,',') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id 
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
	(
		select
		COUNT
		(
			DISTINCT
			(
				case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
			)
		) as AssesmentCount,
		COUNT
		(
			DISTINCT
			(
				case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
			)
		) as PassCount,
		AVG(UserScorePercentage) as AverageScore
		' 
		+
			case when @fetchAssesmentResult = 1 then
			',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
				MAX(Result)
			else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			end'
			else
			',null'
			end
		 + ' as AssesmentResult
		from
		Module_Activities_Mapping 
		INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
		LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
		where Module_Id = Modules.Module_Id
		group by Module_Id
	) activityDetail '
	else
	' '
	end
	
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	@moduleAudienceFilter
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'

EXEC(@Query)

insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end






set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO


CREATE OR ALTER  PROCEDURE GetLoginAnalyticsByUser
@startTime DATETIME,
@endTime DATETIME,
@offset INT,
@fetchCount INT,
@isReport BIT,
@fetchTotalCount BIT,
@orderBy NVARCHAR(300),
@orderByType NVARCHAR(300),
@timezoneOffsetInMins INT,
@adminUserId int,
@managerId int,
@managerTypeId int,
@searchText NVARCHAR(150)
AS

BEGIN

DROP TABLE IF EXISTS #tblUserSessionDetails
DROP TABLE IF EXISTS #tblUserIds
DROP TABLE IF EXISTS #tblFilteredUserIds

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)
DECLARE @totalCount INT

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserSessionDetails
(
	User_Id INT,
	TimeSpent INT,
	Webcount INT,
	Appcount INT,
	LastLoginTime DATETIME
)

CREATE TABLE #tblUserIds
(
	User_Id INT
)
CREATE TABLE #tblFilteredUserIds
(
	User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds null,@managerId,@managerTypeId,null,null,@adminUserId,null,null,null,null,null,null,null,1,@searchText,null

IF @orderBy is null
	SET @orderBy = 'UserFullName'

IF @orderByType is null
	SET @orderByType = 'asc'

IF @isReport = 1
BEGIN
	SET @fetchCount = null
	SET @orderBy = 'User Name'
	SET @orderByType = 'asc'
	SET @fetchTotalCount = 0
END
IF @fetchTotalCount = 1 and @offset = 0
BEGIN
	SET @totalCount =
	(
		select COUNT(DISTINCT User_Sessions.User_Id) from Users
		inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
		inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= @startTime and Logout_Time <= @endTime
	)
END

-- Based on the order by we select the necessary userids and do the whole computation for the selected userIds only. This will avaoid doing all computations for all users.
IF @orderBy not in ('TimeSpent','Webcount','Appcount','LastLoginTime') and  ISNULL(@isReport,0) = 0
BEGIN
	IF @orderBy in ('UserId','UserName','UserFullName','UserStatus')
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select userId from
		(
			select
			distinct Users.User_Id as userId,
			User_Name as UserName,
			CONCAT(First_Name,'' '',Last_Name) as UserFullName,
			case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as UserStatus
			from
			Users
			inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
			inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
			where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'

		EXEC(@Query)
	END
	ELSE
	BEGIN
		SET @Query = N'
		insert into #tblUserIds
		select User_Id from
		(
			select
			distinct Users.User_Id,
			CONCAT(First_Name,'' '',Last_Name) as UserFullName,
			' + @UdfSummaryColumnName + '
			from
			Users
			inner join User_Sessions on Users.User_Id = User_Sessions.User_Id
			inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
			left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
			where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
			ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + ',UserFullName
			OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
			FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
		)a
		'
		EXEC(@Query)
	END
END
ELSE IF @orderBy in ('TimeSpent','Webcount','Appcount') and  ISNULL(@isReport,0) = 0
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select User_Id from
	(
		select
		User_Sessions.User_Id,'
		+ IIF(@orderBy = 'TimeSpent','SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)) as TimeSpent','') +
		+ IIF(@orderBy = 'Webcount','COUNT(case when LOWER(Browser_Details) not like ''%disprzapp%'' then 1 else null end) as Webcount','') +
		+ IIF(@orderBy = 'Appcount','COUNT(case when LOWER(Browser_Details) like ''%disprzapp%'' then 1 else null end) as Appcount','') + '
		from
		User_Sessions
		inner join Users on User_Sessions.User_Id = Users.User_Id
		inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
		where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
		group by User_Sessions.User_Id
		ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
	EXEC(@Query)
END
ELSE IF @orderBy = 'LastLoginTime'
BEGIN
	SET @Query = N'
	insert into #tblUserIds
	select
	User_Sessions.User_Id
	from
	User_Sessions
	inner join Users on User_Sessions.User_Id = Users.User_Id
	inner join #tblFilteredUserIds on User_Sessions.User_Id = #tblFilteredUserIds.User_Id
	where Login_Time >= ''' + cast(@startTime as varchar(100)) + ''' and Logout_Time <= ''' + cast(@endTime as varchar(100)) + '''
	group by User_Sessions.User_Id
	ORDER BY MAX(Login_Time) '  + ISNULL(@orderByType,'Asc')  + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	'
	EXEC(@Query)
END
ELSE
BEGIN
	insert into #tblUserIds
	select Users.User_Id from Users
	inner join #tblFilteredUserIds on Users.User_Id = #tblFilteredUserIds.User_Id
END

insert into #tblUserSessionDetails
select
User_Sessions.User_Id,
SUM(DATEDIFF(MINUTE,Login_Time,Logout_Time)),
COUNT(case when LOWER(Browser_Details) not like '%disprzapp%' then 1 else null end),
COUNT(case when LOWER(Browser_Details) like '%disprzapp%' then 1 else null end),
null
from
User_Sessions
inner join #tblUserIds on User_Sessions.User_Id = #tblUserIds.User_Id
where Login_Time >= @startTime and Logout_Time <= @endTime
group by User_Sessions.User_Id


update #tblUserSessionDetails set LastLoginTime =
(
	select MAX(Login_Time) from User_Sessions where User_Id = #tblUserSessionDetails.User_Id
)


SET @Query = N'
select '
+ IIF(ISNULL(@fetchTotalCount,0) = 1 and @offset = 0, cast(@totalCount as varchar(10)) + ' as TotalCount,','')
+ IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as userId,','') + '
CONCAT(First_Name,'' '',Last_Name) as ' + IIF(ISNULL(@isReport,0) = 0, 'userFullName','[User Name]') + ',
User_Name as ' + IIF(ISNULL(@isReport,0) = 0, 'userName','[User Id]') + ',
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + IIF(ISNULL(@isReport,0) = 0, 'userStatus','[User Status]') + ',
TimeSpent as ' + IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (in mins)]') + ',
Webcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Webcount','[# Web sign-ins]') + ',
Appcount as ' + IIF(ISNULL(@isReport,0) = 0, 'Appcount','[# App sign-ins]') + ',
CAST(SWITCHOFFSET(LastLoginTime,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as ' + IIF(ISNULL(@isReport,0) = 0, 'LastLoginTime','[Recent Login Date]') + ',
' + @UdfSummaryColumnName + '
from
Users
inner join #tblUserSessionDetails on Users.User_Id = #tblUserSessionDetails.User_Id
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
ORDER BY [' + ISNULL(@orderBy,'userFullName') + '] '  + ISNULL(@orderByType,'Asc')  + IIF(@orderBy not in ('userFullName','User Name'), ',userFullName ','')  


EXEC(@Query)

END

GO


CREATE OR ALTER PROCEDURE [dbo].[GetMetricSummaryForUser]
	@userId INT,
	@managerTypeId INT,
	@udfFilterJson NVARCHAR(MAX),
	@searchText NVARCHAR(150),
	@fetchPeerMetrics bit,
	@skipCount INT,
	@takeCount INT,
	@minMetric INT,
	@maxMetric INT,
	@fetchPriorityCoaching BIT,
	@count INT OUTPUT
AS
BEGIN

DECLARE @managerId INT

CREATE TABLE #tblTimeStampIDs
(
	TimeStamp_Id INT
);

CREATE TABLE #tblReporteeUserIds
(
	User_Id INT
);



IF ISNULL(@fetchPeerMetrics,0) = 1
BEGIN
		Select @managerId = Manager_Id from User_Managers where User_id = @userId
		IF ISNULL(@managerId,1) = 1
		BEGIN
			SET @managerId = @userId
		END

END 
ELSE
BEGIN
	SET @managerId = @userId
END


insert into #tblReporteeUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,1,null,null,null,null,null,null,null,null,null,null,@searchText,null


IF ISNULL(@fetchPeerMetrics,0) = 1 AND @userId <> @managerId
BEGIN

	delete from #tblReporteeUserIds where User_Id in (select User_Id from User_Managers where Manager_Id = @managerId)
END

insert into #tblTimeStampIDs
select top 1 Metric_TimeStamp_Id from Metrics_TimeStamps order By Metric_Date desc

Select @count= count(U.User_Id)   FROM
							users as U
							join 
						   #tblReporteeUserIds as TEMP_User_Ids
						   on U.User_Id = TEMP_User_Ids.User_Id
						   left outer join 
                          Metrics_Summary  AS MS 
						   ON TEMP_User_Ids.User_Id = MS.User_Id and  MS.Metric_Timestamp_Id in (select TimeStamp_Id from #tblTimeStampIDs)
                           left outer join
                              Metrics_TimeStamps AS Mt 
                              ON MT.Metric_TimeStamp_Id = MS.Metric_TimeStamp_Id 
							  left outer join
							  Coaching_Sessions as C 
							  ON C.Coaching_Id = MS.Action_Record_Id

							  WHERE (@minMetric IS NULL OR MS.Metric_Score >=@minMetric) AND (@maxMetric IS NULL OR MS.Metric_Score <= @maxMetric)
							  AND (@fetchPriorityCoaching = 0 OR ( @fetchPriorityCoaching = 1 AND MS.Metric_Target > MS.Metric_Score AND MS.Action_Record_Id = 0 ))
							  


							SELECT
							   TEMP_User_Ids.User_Id as userId,
						   U.User_Name as userName,
						   U.First_Name as firstName,
						   U.Last_Name as lastName,
                           MT.Metric_TimeStamp_Id as MetricTimeStampId,
                           MS.Metric_Summary_Id as MetricSummaryId,
                           MT.Metric_TimeStamp_Display as MetricTimeStampDisplay,
                           MS.Metric_Score as MetricScore,
                           MS.Metric_Target as MetricTarget,
                           MS.Is_Action_Taken as isActionTaken,
                           MS.Action_Type as actionType,
                         MS.Action_record_Id as actionRecordId,
                           MT.Metric_TimeStamp as MetricTimeStamp,
                           MT.Metric_Date as MetricDate,
						   C.Is_Coaching_Accepted as IsCoachingAccepted

                        FROM
							users as U
							join 
						   #tblReporteeUserIds as TEMP_User_Ids
						   on U.User_Id = TEMP_User_Ids.User_Id
						   left outer join 
                          Metrics_Summary  AS MS 
						   ON TEMP_User_Ids.User_Id = MS.User_Id and  MS.Metric_Timestamp_Id in (select TimeStamp_Id from #tblTimeStampIDs)
                           left outer join
                              Metrics_TimeStamps AS Mt 
                              ON MT.Metric_TimeStamp_Id = MS.Metric_TimeStamp_Id 
							  left outer join
							  Coaching_Sessions as C 
							  ON C.Coaching_Id = MS.Action_Record_Id

							  WHERE (@minMetric IS NULL OR MS.Metric_Score >=@minMetric) AND (@maxMetric IS NULL OR MS.Metric_Score <= @maxMetric)
							  AND (@fetchPriorityCoaching = 0 OR ( @fetchPriorityCoaching = 1 AND MS.Metric_Target > MS.Metric_Score ))
							  Order by IsNULL(ms.Metric_Score,99)
							  OFFSET @skipCount ROWS
							  FETCH NEXT @takeCount ROWS ONLY

END

GO


CREATE OR ALTER       PROCEDURE [dbo].[GetQuizAnalyticsByUser]
	@quizIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit,
	@adminUserId int,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT
AS
BEGIN

--DROP TABLE IF EXISTS #tblUserDetails
--DROP TABLE IF EXISTS #tblQuizIds

CREATE TABLE #tblQuizIds
(
	quizId int
);
if (@quizIds IS NOT NULL and LEN(@quizIds) > 0)
BEGIN
	insert into #tblQuizIds
	SELECT value FROM string_split(@quizIds,',');
END

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @FilterQuery AS NVARCHAR(MAX) = ''

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
User_Status INT
)


if @isUDFFilterToBeApplied = 1 and @udfFilterJson is not null
BEGIN
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,null,null,null,null,null,null,null,null,null,null
SET @FilterQuery = ' and Users.User_Id in
(
select User_Id from #tblFilteredUserIds
)'
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
 JOIN #tblFilteredUserIds on Quiz_Participants.Participant_User_Id = #tblFilteredUserIds.User_Id
where  Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
where Participant_Status = 2)
END

SET @Query =
N'
insert into #tblUserDetails
select 
Users.User_Id,
First_Name,
Last_Name,
User_Name,
Email,
User_Status
from Users
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants
JOIN #tblQuizIds on Quiz_Participants.Quiz_ID = #tblQuizIds.quizId
where Participant_Status = 2
)'+@FilterQuery+'
'
+
case when @isPaginated = 1
then
'
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
OFFSET '+cast(@offSet as varchar(20))+' ROWS 
FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
'
else '' end
+
''

EXEC(@Query)

SET @Query = 
N'
select 
qsv.ActivityId as quizId,
us.user_id as userId,
us.First_Name + us.Last_Name as fullName,
us.First_Name as firstName ,
us.Last_Name as lastName ,
us.user_name as userName,
us.User_Status as userStatus,
us.Email,
qp.Updated_On as completionDate,
qp.Timespent as timeSpent,
qsv.CorrectCount as correctQuestionCount,
qsv.UserScore as score,
qsv.UserScorePercentage as scorePercentage,
qsv.QuestionTotalScore as totalScore,
qsv.Result as status,
qsv.QuestionCount as totalQuestionCount,
JSON_VALUE(mam.Mapping_Meta_Data,''$.contentLanguage'') as contentLanguage,
(
select count(1)+1 from Quiz_Participants_Past_Attempts
JOIN #tblQuizIds on Quiz_Participants_Past_Attempts.Quiz_ID = #tblQuizIds.quizId
where Participant_User_Id = us.user_id
) as attemptCount,'
+
case when @fetchParticipantAnswers = 1
then
'(
select
Question_No as questionNo,
is_Correct as isCorrect, 
JSON_QUERY(Participant_Answer_Data,''$.answers'') as participantAnswerData
from
Quiz_Participant_Answers where Quiz_Id = qsv.ActivityId and Participant_User_Id = qp.Participant_User_Id
FOR JSON PATH
) as quizAnswerDetails,'
else '' end
+  @ColumnName + '
from #tblQuizIds
INNER JOIN QuizScore_View as qsv on #tblQuizIds.quizId = qsv.ActivityId
INNER JOIN Module_Activities_Mapping as mam on qsv.ActivityId = mam.Activity_ID
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
where qp.Participant_Status = 2
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'
EXEC(@Query)
END
GO


CREATE OR ALTER       PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Modules.Module_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
--SELECT
--#tblFilteredModuleIds.Module_Id,
--Journey_Name = STUFF(SELECT ',',Journey_Name FROM Learner_Journeys WHERE Journey_Id IN (SELECT JOURNEY_ID from JOURNEY_MODULES WHERE JOURNEY_MODULES.Module_Id = #tblFilteredModuleIds.Module_Id), 1, 2, '')
--FROM #tblFilteredModuleIds
--GROUP BY #tblFilteredModuleIds.Module_Id
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			case when ' + cast(ISNULL(@isReport,0) as varchar(1)) + ' = 0 then REPLACE(Manager_Type_Name,'' '',''_'') else Manager_Type_Name end as Manager_Type_Name,		
			(
				select (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable

	'

	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Module_Id,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0,'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ','
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,'Journey_Name as ' + @aliasJourneyName+',','') +
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+IIF(@journeyId IS NULL,'(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date
) batchDetails '

END


SET @Query = N'
insert into #tblFilteredModuleAndUserIdsWithDuplicates
select User_Id,Module_Id,TotalCount
from
(
	SELECT  
	Users.User_Id,
	Modules.Module_Id,
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
	' + (select TOP 1 Item from UTIL_SplitString(@SelectColumns,',') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id 
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
	(
		select
		COUNT
		(
			DISTINCT
			(
				case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
			)
		) as AssesmentCount,
		COUNT
		(
			DISTINCT
			(
				case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
			)
		) as PassCount,
		AVG(UserScorePercentage) as AverageScore
		' 
		+
			case when @fetchAssesmentResult = 1 then
			',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
				MAX(Result)
			else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			end'
			else
			',null'
			end
		 + ' as AssesmentResult
		from
		Module_Activities_Mapping 
		INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
		LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
		where Module_Id = Modules.Module_Id
		group by Module_Id
	) activityDetail '
	else
	' '
	end
	
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	@moduleAudienceFilter
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'

EXEC(@Query)

insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end






set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO


/****** Object:  Table [dbo].[User_Password_History]    Script Date: 12/28/2020 12:06:28 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[User_Password_History]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[User_Password_History](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_User_Password_History] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
END
GO
/****** Object:  Table [dbo].[User_Password_History_Deleted]    Script Date: 12/28/2020 12:06:28 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[User_Password_History_Deleted]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[User_Password_History_Deleted](
	[Global_Row_Id] [timestamp] NOT NULL,
	[User_Id] [int] NOT NULL,
	[Updated_On] [datetime] NOT NULL,
 CONSTRAINT [PK_User_Password_History_Deleted] PRIMARY KEY CLUSTERED 
(
	[Global_Row_Id] ASC
)WITH (STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
END
GO
IF NOT EXISTS (SELECT * FROM sys.foreign_keys WHERE object_id = OBJECT_ID(N'[dbo].[FK_User_Password_History_Users]') AND parent_object_id = OBJECT_ID(N'[dbo].[User_Password_History]'))
ALTER TABLE [dbo].[User_Password_History]  WITH CHECK ADD  CONSTRAINT [FK_User_Password_History_Users] FOREIGN KEY([User_Id])
REFERENCES [dbo].[Users] ([User_Id])
GO
IF  EXISTS (SELECT * FROM sys.foreign_keys WHERE object_id = OBJECT_ID(N'[dbo].[FK_User_Password_History_Users]') AND parent_object_id = OBJECT_ID(N'[dbo].[User_Password_History]'))
ALTER TABLE [dbo].[User_Password_History] CHECK CONSTRAINT [FK_User_Password_History_Users]
GO


/****** Object:  StoredProcedure [dbo].[DeleteUsers]    Script Date: 12/28/2020 12:51:16 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
Create or ALTER    PROCEDURE [dbo].[DeleteUsers]    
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
		
	  EXEC InsertToDeletedTable 'User_Password_History',@whereConditionForUser_Id;    
      DELETE FROM User_Password_History WHERE User_Id IN (SELECT UserId FROM @tblUserIds); 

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



ALTER TABLE File_Attachments 
ADD Uploaded_For int null

GO

ALTER TABLE File_Attachments_DELETED
ADD Uploaded_For int null

GO


CREATE OR ALTER PROCEDURE [dbo].[SelfPacedAudienceBulkReset]
	-- Add the parameters for the stored procedure here
	@userIdsJson NVARCHAR(MAX),
	@moduleId INT,
	@isAutoReset BIT = 0
AS
BEGIN
	DECLARE @now datetime = GETUTCDATE();
	DECLARE @error nvarchar(max) = NULL;
	DECLARE @resetDelayInDays int;
	
	SET @resetDelayInDays = (SELECT JSON_VALUE(Module_Metadata, '$.resetDelayInDays') FROM Modules WHERE Module_Id = @moduleId);
	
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
			IF @isAutoReset = 1
			BEGIN
				INSERT INTO Module_Audiences_Archive
					 ( Module_ID, User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, Archived_On )
				SELECT Module_ID, Module_Audiences.User_Id, Completion_Due_Date, Published_On, Is_Complete, Completed_On, Updated_On, Is_Replay_Accessible, Participant_Duration, Participation_Log, Audience_Metadata, Completion_Percentage, Cumulative_Time_Spent, Enrollment_Type, @now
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
				 ( Quiz_ID, Participant_User_Id, Participant_Status, Updated_On, Timespent )
			SELECT Quiz_ID, Participant_User_Id, Participant_Status, @now, Timespent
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

			--17. Mark Quizzes draft if there are no submissions post delete
			UPDATE Quizzes
			SET Quizzes.Quiz_Status = 1, -- DRAFT
				Quizzes.Is_Published = 0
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
				AND Assignment_Participants.Participant_Status = 2 -- Participant_Status 2 is for SUBMITTED
			) = 0


			--Update the module_audience table with changed due date
			UPDATE Module_Audiences
			SET Module_Audiences.Is_Complete = 0,
				Module_Audiences.Completed_On = null,
				Module_Audiences.Completion_Percentage = 0,
				Module_Audiences.Updated_On = @now,
				Module_Audiences.Cumulative_Time_Spent = 0,
				Module_Audiences.Completion_Due_Date = IIF(@isAutoReset = 1 and @resetDelayInDays is not null, DATEADD(DAY, @resetDelayInDays, @now), Module_Audiences.Completion_Due_Date)
			FROM Module_Audiences
			INNER JOIN #tblInputUserIds
				on #tblInputUserIds.User_Id = Module_Audiences.User_Id
			WHERE Module_Audiences.Module_ID = @moduleId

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
END
GO


CREATE OR ALTER       PROCEDURE [dbo].[GetAssignmentAnalytics]
	@assignmentIds NVARCHAR(MAX),
	@isPaginated bit = 0,
	@adminUserId INT,
	@offSet INT = 0,
	@rowCount INT = 100,
	@isUDFFilterToBeApplied bit = 0,
	@udfFilterJson NVARCHAR(MAX) = null,
	@totalUserCount INT = 0 OUTPUT,
	@viewType INT = 10,
	@isReport BIT = 0,
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@searchText NVARCHAR(150) = null
AS
BEGIN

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

	DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = (Select top 1 Activity_ID from #tblActivityIds));

	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)
	insert into #tblFilteredUserIds
	EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,null,null,@searchText,null

	CREATE TABLE #tblUserIds ( UserId INT )
	  
	INSERT INTO #tblUserIds  
	SELECT DISTINCT Module_Audiences.User_Id FROM Module_Audiences 
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Module_Audiences.User_Id
	WHERE Module_ID = @moduleId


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
	First_Name NVARCHAR(200),
	Last_Name NVARCHAR(200),
	User_Name NVARCHAR(300),
	Email NVARCHAR(300),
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
	First_Name,
	Last_Name,
	User_Name,
	Email,
	User_Status,
	Organisation_Meta_Data_Definitions.Field_Name as fieldName,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	from Users
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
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

	DECLARE @filterQuery NVARCHAR(MAX) = '';
	IF @viewType = 10
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores where Participant_Status =  @viewType)
		SET @filterQuery = ' where Participant_Status = '+cast(@viewType as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) = case when @isReport = 1 then '[User Id]' else '[User Name]' end


	SET @Query = 
	N'	
	select 
	participantUser.First_Name + '' '' + participantUser.Last_Name as '+@aliasForUserFullName+',
	participantUser.User_Name as '+@aliasForUserName+',
	'+case when @isReport = 0
	then
	'participantUser.User_Id,'
	else  '' end +'
	participantUser.Email as [User Email],
	Total_Score as [Total Score],
	case when Participant_Status = 3 then 0 else User_Score end as [User Score],
	case when Participant_Status = 0 then
	''Not Started''
	when Participant_Status = 1 then
	''In Progress''
	when Participant_Status = 3 then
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
	Learner_Activity_Completion.Completed_On as [Completed On],
	'+ @ColumnName + '
	from #tblAssignmentUserScores 
	LEFT JOIN Module_Audiences on #tblAssignmentUserScores.User_Id = Module_Audiences.User_Id and Module_Audiences.Module_ID = '+ (cast( @moduleId as varchar(10))) +'
	LEFT JOIN Learner_Activity_Completion on #tblAssignmentUserScores.User_Id = Learner_Activity_Completion.User_Id and Learner_Activity_Completion.Activity_Id IN ('+ @assignmentIds +')
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = #tblAssignmentUserScores.User_Id
	'+@filterQuery + case when @isPaginated = 1
	then
	'
	order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
	OFFSET '+cast(@offSet as varchar(20))+' ROWS 
	FETCH NEXT '+cast(@rowCount as varchar(20))+' ROWS ONLY
	'
	else '	order by participantUser.First_Name + '' '' + participantUser.Last_Name' end
	+
	''

	EXEC(@Query)

END


GO


CREATE OR ALTER   PROCEDURE [dbo].[GetJourneyUsers]
	@udfFilterJson NVARCHAR(MAX),
	@journeyId INT = null,
	@offset INT,
	@fetchCount INT,
	@adminUserId INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@searchText NVARCHAR(150),
	@includeInActiveUsers BIT

AS

BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds
CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,@journeyId,@includeInActiveUsers,@searchText,null

DECLARE @totalCount INT;

SET @totalCount = (Select count(1) from #tblFilteredUserIds);

select
users.User_id as dbId,
users.User_Name as userId,
users.User_Status as userStatus,
@totalCount as totalCount,
CONCAT(users.First_Name,' ',users.Last_Name) as userName
from users inner join #tblFilteredUserIds on users.User_Id = #tblFilteredUserIds.User_Id
ORDER BY userName ASC
OFFSET ISNULL(@offset,0) ROWS
FETCH NEXT ISNULL(@fetchCount,2000000000) ROWS ONLY





END
GO


CREATE OR ALTER       PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Modules.Module_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
--SELECT
--#tblFilteredModuleIds.Module_Id,
--Journey_Name = STUFF(SELECT ',',Journey_Name FROM Learner_Journeys WHERE Journey_Id IN (SELECT JOURNEY_ID from JOURNEY_MODULES WHERE JOURNEY_MODULES.Module_Id = #tblFilteredModuleIds.Module_Id), 1, 2, '')
--FROM #tblFilteredModuleIds
--GROUP BY #tblFilteredModuleIds.Module_Id
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			case when ' + cast(ISNULL(@isReport,0) as varchar(1)) + ' = 0 then REPLACE(Manager_Type_Name,'' '',''_'') else Manager_Type_Name end as Manager_Type_Name,		
			(
				select (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable

	'

	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Module_Id,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0,'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ','
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,'Journey_Name as ' + @aliasJourneyName+',','') +
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+IIF(@journeyId IS NULL,'(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date
) batchDetails '

END


SET @Query = N'
insert into #tblFilteredModuleAndUserIdsWithDuplicates
select User_Id,Module_Id,TotalCount
from
(
	SELECT  
	Users.User_Id,
	Modules.Module_Id,
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
	' + (select TOP 1 Item from UTIL_SplitString(@SelectColumns,',') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id 
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
	(
		select
		COUNT
		(
			DISTINCT
			(
				case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
			)
		) as AssesmentCount,
		COUNT
		(
			DISTINCT
			(
				case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
			)
		) as PassCount,
		AVG(UserScorePercentage) as AverageScore
		' 
		+
			case when @fetchAssesmentResult = 1 then
			',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
				MAX(Result)
			else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			end'
			else
			',null'
			end
		 + ' as AssesmentResult
		from
		Module_Activities_Mapping 
		INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
		LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
		where Module_Id = Modules.Module_Id
		group by Module_Id
	) activityDetail '
	else
	' '
	end
	
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	@moduleAudienceFilter
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'

EXEC(@Query)

insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end






set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO


/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
DROP VIEW [dbo].[Modules_View]
GO
/****** Object:  View [dbo].[Modules_View]    Script Date: 1/30/2020 2:44:02 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE VIEW [dbo].[Modules_View] AS      

SELECT 
  P.Program_Id,    
  P.Program_name,    
  M.Skill_Id,    
  S.Skill_Name,    
  M.Module_Id,    
  M.Module_Name,    
  Module_Description,    
  MT.Type_Name Module_Type,  
  M.Search_Keywords,
  M.Search_Priority,
  CASE
  when M.Module_Type=3  THEN     
	   (SELECT  Partner_Name FROM MOOC_PARTNERS     
	   WHERE Partner_Id in (SELECT Partner_Id from MOOC_Course_Catalog    
	   where MOOC_Course_ID = M.Module_LessonId))      
  WHEN M.Module_Type=1 and ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' THEN     
   isnull((Select Partner_Name from MOOC_Partners where Partner_Id = JSON_VALUE(M.Module_Metadata,'$.moduleCourseType')), isnull(MT.pluralForm, MT.type_name))
  ELSE isnull(MT.pluralForm, MT.type_name)
  END AS Partner_Name,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 THEN
	CASE 
	WHEN JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		null
	ELSE
		U.UDF_Associations
	END
  ELSE
	U.UDF_Associations
  END AS UDF_Associations,
  CASE
  WHEN  ISJSON(Module_Metadata) = 1 THEN
	CASE 
	WHEN JSON_VALUE(Module_Metadata, '$.targetAudienceFor') = 2 THEN
		null
	ELSE
		MF.UDF_Fields_With_Restriction
	END
  ELSE MF.UDF_Fields_With_Restriction
  END AS UDF_Fields_With_Restriction,
  MTAG.Module_Tags,
  MTAG.Primary_Module_Tags,
  MTAG.Secondary_Module_Tags,
  CASE
  --A Module is searchable provided
  --1. It is a published classroom module and Allow_Self_Enrollment is True and the classroom is self enrollable
  --	For a classroom to be self enrollable there should be a batch record in Module_Batches which
  --	should either be a nomination batch with future registrationClosingDate and having infinite waitlist or waitlistCapacity > current waitlistedUsersCount
  --	or for normal batch both batchEndDate and registrationClosingDate should be future date
  --	and either enrollment type is "always waitlist" having infinite waitlist or waitlistCapacity > current waitlistedUsersCount
  --	or if enrollment type is "enroll if capacity available" having infinite capacity or capacity > confirmed participant count
  --2. It is either a Live Module or published non-classroom Module having Allow_Self_Enrollment set to true
  WHEN M.Module_Type = 4 and M.Module_State in (2,4) and M.Allow_Self_Enrollment = 1 and 
	EXISTS (
		Select distinct moduleId from (
			Select Module_Id as moduleId,
			Batch_Id as batchId,
			Batch_MetaData as batchMeta,
			CASE
			WHEN JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') IS NOT NULL AND JSON_VALUE(Batch_MetaData,'$.registrationClosingDate') != ''
			THEN
			JSON_VALUE(Batch_MetaData,'$.registrationClosingDate')
			ELSE NULL END as registrationClosingDate,
			JSON_VALUE(Batch_MetaData,'$.allowedEnrollmentType') as allowedEnrollmentType,
			CAST(JSON_VALUE(Batch_MetaData,'$.allowWaitList') AS BIT) as allowWaitList,
			JSON_VALUE(Batch_MetaData,'$.capacity') AS capacity,
			JSON_VALUE(Batch_MetaData,'$.waitlistCapacity') AS waitlistCapacity,
			CAST(JSON_VALUE(Batch_MetaData,'$.isNominationBatch') AS BIT) AS isNominationBatch,
			Batch_End_Date as batchEndDate,
			ISNULL(waitlistedUsersCount, 0) waitlistedUsersCount,
			ISNULL(confirmedUsersCount, 0) confirmedUsersCount
			from Module_Batches 
			left join (
				Select Batch_Id as Classroom_Batch_Id, 
					SUM(
						CASE 
						WHEN Batch_user_status = 2 THEN 1
						ELSE 0
						END
					) as waitlistedUsersCount,
					SUM(
						CASE 
						WHEN Batch_user_status = 1 THEN 1
						ELSE 0
						END 
					) as confirmedUsersCount
				From Classroom_Module_Users
				Where Batch_user_status in (1, 2)
				Group By Batch_Id
			) as b on b.Classroom_Batch_Id = Batch_Id
			where Module_Id = M.Module_ID
			AND Batch_Status != 3
			AND Batch_MetaData IS NOT NULL 
			AND LEN(Batch_MetaData) > 0 
			AND ISJSON(Batch_MetaData) > 0
		  ) as module_batches
		  where 
		  (
				-- Nomination Batches--
			  (
				 isNominationBatch = 1
				 AND
				 ISNULL(registrationClosingDate, cast(0 as datetime)) > GETUTCDATE()
				 AND
				 (ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
			  )
			  OR
			  -- Normal Batches --
			  (
				  ISNULL(registrationClosingDate, cast(0 as datetime)) > GETUTCDATE()
				  AND 
				  ISNULL(batchEndDate, cast(0 as datetime)) > GETUTCDATE()
				  AND 
				  (
					 (
						  allowedEnrollmentType = 0
						  AND
						  (
							allowWaitList = 1
							AND 
							(
								(ISNULL(capacity, 0) = 0 OR capacity > confirmedUsersCount)
								OR
								(ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
							)
						  )	
						  OR
						  (
							allowWaitList = 0
							AND 
							(ISNULL(capacity, 0) = 0 OR capacity > confirmedUsersCount)
						  )
					)
					OR
					(
							allowedEnrollmentType = 1
							AND
							(ISNULL(waitlistCapacity, 0) = 0 OR waitlistCapacity > waitlistedUsersCount)
					)
				)
			)
		)
	) THEN
	1
  WHEN ( M.Module_Type = 2 or (M.Module_State in (2,4) AND M.Module_Type != 4)) and M.Allow_Self_Enrollment = 1 THEN
	1
  ELSE 0
  END AS Is_Learner_Searchable,
  CASE 
  WHEN M.Module_Type = 2 AND 
	   (M.Module_Metadata IS NOT NULL AND LEN(M.Module_Metadata) > 0) AND ISJSON(M.Module_Metadata) > 0  AND ISNULL(JSON_VALUE(M.Module_Metadata,'$.scheduledDate'), '') != ''
  THEN 1
  ELSE 
	CASE 
	WHEN M.Module_State in (2,4) THEN 
	1
	ELSE 0
	END
  END 	AS Is_Trainer_Searchable,		
  (
	select concat('[', string_agg(module_dates, ','), ']') from (
		select distinct  
			CASE
			WHEN Batch_Start_date is null and Batch_End_Date is not null THEN
				concat('"',FORMAT(Batch_End_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is not null and Batch_End_Date is null THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			WHEN Batch_Start_date is null and Batch_End_Date is null THEN
				null
			WHEN FORMAT(Batch_Start_date, 'yyyyMM') = FORMAT(Batch_End_date, 'yyyyMM') THEN
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM'),'"')
			ELSE
				concat('"',FORMAT(Batch_Start_date, 'yyyyMM') ,'"')
			END as Module_Dates,
			Module_Id
		from module_batches
		where module_id = M.module_id
	) MD group by module_id
  ) Module_Dates,
  M.Updated_On,
  CASE
  WHEN B.Batch_Count is null AND M.Module_Type = 4 THEN
	datefromparts(1970, 1, 1)
  WHEN B.Batch_End_Date_Count != B.Batch_Count AND M.Module_Type = 4 THEN
	null
  ELSE
	B.Batch_End_Date
  END AS Batch_End_Date,
  M.Module_Author,
  isnull(ma.Self_Enrollment_Count, 0) Self_Enrollment_Count,
  ma.Enrolled_User_Ids,
  CASE
  -- other than MOOC courses all will have multi lingual activities
  WHEN M.Module_Type != 3 THEN
	(
		select concat('[', ISNULL(string_agg(concat('"',ISNULL(ActivityLanguages.language_code, 'en'),'"'), ','), '"en"'), ']') from
		(
			select distinct JSON_VALUE(mapping_meta_data, '$.contentLanguage') language_code from Module_Activities_Mapping 
			where module_id = M.Module_ID
		) as ActivityLanguages
	)
  WHEN ltrim(rtrim(isnull(M.Module_Metadata, ''))) != '' AND ISJSON(ltrim(rtrim(isnull(M.Module_Metadata, '')))) = 1 THEN
	concat('["', isnull(JSON_VALUE(M.Module_Metadata, '$.language'), 'en'), '"]')
  ELSE
	'["en"]'
  END AS Languages,

  CASE 
  WHEN m.Module_Type = 1 or m.Module_Type = 3 THEN 
	cast(NULLIF(Module_Est_Time,0) as float)
  WHEN m.Module_Type = 4 THEN 
	cast(B.Estimated_Duration as float)
  WHEN m.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN 
	cast(NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,'$.actualSessionDuration'), JSON_VALUE(Module_Metadata,'$.sessionDuration')) as decimal(18,2)),0) as float)
  ELSE 
	null 
  END as Estimated_Duration,

  CASE 
  WHEN m.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN  -- for Live take the session scheduled date
	cast(JSON_VALUE(m.Module_Metadata, '$.scheduledDate') as datetime2)
  WHEN m.Module_Type = 4 THEN --for ILT module take the latest batch date
	ISNULL(B.Batch_Start_date, B.Batch_End_date)
  ELSE
	m.Module_Publish_Date
  END as Module_Publish_Date,

  CASE
  WHEN m.Module_Type = 1 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 THEN
	--check if lock due date is enabled
	IIF(CAST(ISNULL(JSON_VALUE(m.Module_Metadata, '$.isFixedDueDate'), 0) as bit) = 1, m.Module_Due_date, null)
  ELSE
	null
  END as Fixed_Due_Date

FROM Modules M
inner join Skills S on S.Skill_ID = m.Skill_Id
inner join Programs p on S.Program_Id = P.Program_Id
left join (
	select module_id,
	concat('[', string_agg(CONCAT('"',field_id,':', list_item_id,'"'), ','), ']') UDF_Associations
	from Module_User_Defined_Field_Associations
	group by module_id
) U on M.Module_ID = U.Module_Id 
LEFT JOIN (
	select module_id, concat('[', string_agg(concat('"',field_id,'"'), ','), ']') UDF_Fields_With_Restriction from 
	(
		select distinct field_id, module_id from Module_User_Defined_Field_Associations
	) Module_Field_With_Restriction
	group by module_id
) MF on M.Module_Id = MF.Module_id
LEFT JOIN (
	select	module_id, 
			concat('[', string_agg(CONCAT('"', MT.Tag_Id,'"'), ','), ']') Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, CONCAT('"', MT.Tag_Name,'"'), null), ','), ']') Primary_Module_Tags,
			concat('[', string_agg(IIF(MT.Is_Primary = 1, null, CONCAT('"', MT.Tag_Name,'"')), ','), ']') Secondary_Module_Tags
	from Module_Tag_Mapping MTM
	join Module_Tags MT on MT.Tag_Id = MTM.Tag_id
	group by module_id
) MTAG on M.Module_Id = MTAG.Module_Id
LEFT JOIN (
	select modules.Module_Id, 
		max(batch_end_date) Batch_End_Date, 
		max(batch_start_date) Batch_Start_Date,
		count(*) batch_count,
		count(batch_end_date) batch_end_date_count,
		(sum(NULLIF(dbo.GetEstimatedDurationForClassroom(modules.Module_Id, batch_id, tzone.[value],cast(fdhrs.[value] as varchar(10))),0)) / count(1)) Estimated_Duration
	from module_batches, modules 
	left join (
		select setting_value [value] from Application_Settings where Setting_Id = 13
	) tzone on 1 = 1
	left join (
		select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) [value] from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0
	) as fdhrs on 1 = 1
	where module_batches.module_id = modules.module_id
	and module_type = 4
	and Batch_Status in (
		2, --published
		3, --completed
		4 --republished
	)
	group by modules.Module_Id
) B on M.Module_Id = B.Module_Id
inner join (
	select en_terminology.*, MT.* from (
		select Type_Id, Type_Name,
		CASE
			WHEN TYPE_ID = 1 THEN
				'term_selfpaced_module'
			WHEN TYPE_ID = 2 THEN
				'term_live_module'
			WHEN TYPE_ID = 3 THEN
				'term_mooc_module'
			WHEN TYPE_ID = 4 THEN
				'term_classroom_module'
			END as item_identifier
		from constants_module_types ) MT
	left join (
		select en_terminology.* from Organization_Information O
		cross apply
		openjson(O.terminology_information) as terminologies
		cross apply 
		openjson(terminologies.[value]) 
		with (
			itemIdentifier nvarchar(200),
			itemName nvarchar(200),
			pluralForm nvarchar(200)
		) as en_terminology
		where [key] = 'en'
	) as en_terminology on MT.item_identifier = en_terminology.itemIdentifier
) MT on M.Module_Type = Mt.Type_Id
left join (
	select sum(
			 case 
			 when Enrollment_Type = 2 then
				1
			 else 0 end
			) Self_Enrollment_Count, 
		   Module_Id,
		   -- casting has to be done if not then 
		   -- EntityFramework takes the maximum length of column values
		   -- instead of taking varchar(MAX)
		   concat('[', string_agg(concat('"', cast(User_Id as nvarchar(max)), '"'), ','), ']') Enrolled_User_Ids,
		   max(Audience_Metadata) Audience_Metadata
	from Module_Audiences
	group by Module_ID
) ma on m.Module_ID = ma.Module_ID
GO


CREATE OR ALTER       PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Modules.Module_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
--SELECT
--#tblFilteredModuleIds.Module_Id,
--Journey_Name = STUFF(SELECT ',',Journey_Name FROM Learner_Journeys WHERE Journey_Id IN (SELECT JOURNEY_ID from JOURNEY_MODULES WHERE JOURNEY_MODULES.Module_Id = #tblFilteredModuleIds.Module_Id), 1, 2, '')
--FROM #tblFilteredModuleIds
--GROUP BY #tblFilteredModuleIds.Module_Id
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			case when ' + cast(ISNULL(@isReport,0) as varchar(1)) + ' = 0 then REPLACE(Manager_Type_Name,'' '',''_'') else Manager_Type_Name end as Manager_Type_Name,		
			(
				select (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable

	'

	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Module_Id,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0,'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ','
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,'Journey_Name as ' + @aliasJourneyName+',','') +
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+IIF(@journeyId IS NULL,'(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date
) batchDetails '

END


SET @Query = N'
insert into #tblFilteredModuleAndUserIdsWithDuplicates
select User_Id,Module_Id,TotalCount
from
(
	SELECT  
	Users.User_Id,
	Modules.Module_Id,
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
	' + (select TOP 1 Item from UTIL_SplitString(@SelectColumns,',') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id 
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
	(
		select
		COUNT
		(
			DISTINCT
			(
				case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
			)
		) as AssesmentCount,
		COUNT
		(
			DISTINCT
			(
				case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
			)
		) as PassCount,
		AVG(UserScorePercentage) as AverageScore
		' 
		+
			case when @fetchAssesmentResult = 1 then
			',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
				MAX(Result)
			else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			end'
			else
			',null'
			end
		 + ' as AssesmentResult
		from
		Module_Activities_Mapping 
		INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
		LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
		where Module_Id = Modules.Module_Id
		group by Module_Id
	) activityDetail '
	else
	' '
	end
	
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	@moduleAudienceFilter
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'

EXEC(@Query)

insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end






set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO


CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByUser]
	@managerId INT,
	@managerTypeId INT
AS
BEGIN

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery1 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery2 AS NVARCHAR(MAX)
DECLARE @DynamicPivotQuery3 AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Id)
FROM (SELECT DISTINCT Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Id) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames
ORDER BY Field_Id


--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL
--    DROP TABLE #tblUserIds

--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL
--    DROP TABLE #tblUdfDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView

CREATE TABLE #tblUserIds
(
User_Id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL,
Result NVARCHAR(10)
)

CREATE TABLE #tblUdfDetails
(
User_Id INT
)


SET @Query = 'ALTER TABLE #tblUdfDetails ADD ' + @TableColumns

EXEC(@Query)

insert into #tblUserIds
select User_Managers.User_Id from User_Managers
INNER JOIN Users on User_Managers.User_Id = Users.User_Id 
where manager_id = @managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)

SET @Query =
N'
	insert into #tblUdfDetails
	select * from
	(
		select Users.User_Id,
		Organisation_Meta_Data_Definitions.Field_Id as fieldId,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where  User_Status in (1,3) and Users.User_Id in
		(
			select User_Id from #tblUserIds
		)
	) as sourcetable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
	) as PivotTable

'
EXEC(@Query)

insert into #tblActivityScoresView
select * from ActivityScores_View
where UserId in
(
	select User_Id from #tblUserIds
)



select Users.User_Id as UserId,
Users.User_Name as UserName,
(First_Name + ' ' + Last_Name) as UserFullName,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where 
	User_Id = Users.User_Id AND User_Context_Id = 2
) as SkillCount,
(
	select count(distinct Module_Audiences.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where User_Id = Users.User_Id AND (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State in (1,2))) 
) as ModuleCount,
(
	select COUNT(Module_ID) from
	(
		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 1 and Module_Audiences.User_Id = Users.User_Id 
			
		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
		AND Module_Audiences.Completion_Percentage > 0
		AND User_Id = Users.User_Id 

		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 4
		AND Module_Audiences.Is_Complete = 1
		AND User_Id = Users.User_Id 
	)a
) as ParticipationCount,
(
	SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id = Users.User_Id 
) as CompletionCount,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where User_Id = Users.User_Id 
	and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
) as AssesmentCount,
1 as AssesmentUserCount,
ISNULL
(
(
	SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Result = 'Pass'
	AND Module_Audiences.User_Id = Users.User_Id 
),0) as PassCount,
ISNULL
(
(
	SELECT AVG(UserScorePercentage) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	AND Module_Audiences.User_Id = Users.User_Id 
),0) as AverageScore,
#tblUdfDetails.*,
(
	select First_Name + ' ' + Last_Name from Users where User_Id = User_Managers.Manager_Id
) as ReporteeOf,
Manager_Type_Name as ReporteeType,
User_Managers.Manager_Type_Id as ManagerTypeId,
cast
(
	(
		case when exists(select user_Id from User_Managers where manager_id=Users.User_Id  and Manager_Type_Id = @managerTypeId)
		then 1
		else 0
		end
	)
as bit) as HasReportees,
( 
	select 
	distinct User_Managers.Manager_Type_Id as ManagerTypeId,
	Manager_Type_Name as ManagerTypeName
	from User_Managers
	inner join Manager_Type_Definitions
	on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
	where Manager_Id = Users.User_Id 
	FOR JSON PATH
) as ManagerTypesEligible
from Users
left join #tblUdfDetails on Users.User_Id = #tblUdfDetails.User_Id
left join User_Managers on Users.User_Id = User_Managers.User_Id
left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
where Users.User_Id in
(
	select User_Id from #tblUserIds
)
and Manager_Id = @managerId and User_Managers.Manager_Type_Id = @managerTypeId
order by (First_Name + ' ' + Last_Name) 

END


GO


CREATE OR ALTER       PROCEDURE [dbo].[GetLearnerModuleAnalytics]
	@udfFilterJson NVARCHAR(MAX),
	@managerId INT,
	@managerTypeId INT,
	@fetchNestedReportees BIT,
	@userId INT,
	@moduleFromDate DATETIME,
	@moduleToDate DATETIME,
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleIds VARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fetchUdfDetails BIT,
	@fetchManagerDetails BIT,
	@fetchAssesmentDetail BIT,
	@fetchActivityAnalytics BIT,
	@fetchModuleSpecificDetails BIT,
	@adminUserId INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@fetchTotalCount BIT,
	@isReport BIT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@timezoneOffsetInMins INT,
	@firstName NVARCHAR(100),
	@lastName NVARCHAR(100),
	@userName NVARCHAR(150),
	@email NVARCHAR(150),
	@userContexts NVARCHAR(50),
	@userStatus INT,
	@fetchAssesmentResult BIT,
	@fetchIltDetails BIT,
	@fromTimePeriod DATETIME = null,
	@toTimePeriod DATETIME = null,
	@fetchCompletionDetails BIT = 1,
	@fetchLastAccessedOn BIT = 1,
	@journeyId INT = null,
	@journeyIds VARCHAR(MAX),
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150),
	@fetchJourneySpecificDetails BIT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''
DECLARE @moduleAudienceFilter NVARCHAR(MAX) = ''
DECLARE @timeZone VARCHAR(50) = (select Setting_Value from Application_Settings where Setting_Id = 13)
DECLARE @fullDayHours DECIMAL = 8;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

DECLARE @moduleTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_module' and Language = 'en')
DECLARE @skillTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_skill_short' and Language = 'en')
DECLARE @programTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_program' and Language = 'en')
DECLARE @journeyTerminology VARCHAR(300) = (select SingularForm from Terminology_View where ItemIdentifier = 'term_journey' and Language = 'en')

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasUserStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserStatus','[User Status]')
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[' + @moduleTerminology + ' Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[' + @moduleTerminology + ' Type]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
declare @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')
declare @aliasPreRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PreRead','[Pre Read]')
declare @aliasInclassMaterial varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InclassMaterial','[Inclass Material]')
declare @aliasPostRead varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PostRead','[Post Read]')
declare @aliasBatchName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchName','[Batch Name]')
declare @aliasBatchStartDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchStartDate','[Batch Start Date]')
declare @aliasBatchEndDate varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'BatchEndDate','[Batch End Date]')
declare @aliasILTModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ILTModuleType','[Training Type]')
declare @aliasTotalSessions varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalSessions','[Total Sessions]')
declare @aliasSessionsAttended varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SessionsAttended','[Sessions Attended]')
declare @aliasInstructorUserIds varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'InstructorIds','[Instructor User Ids]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

IF @fetchManagerDetails = 1
BEGIN
	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT DISTINCT case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
		   + columnName
	FROM (SELECT DISTINCT QUOTENAME(case when ISNULL(@isReport,0) = 0 then REPLACE(Manager_Type_Name,' ','_') else Manager_Type_Name end) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames
END

IF @fetchIltDetails = 1
BEGIN
	select 
	@enableSessionsForBatches = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.enableSessionsForBatches'), 
	@externalTrainingEnabled = JSON_VALUE(Setting_Value,'$.classroomModuleConfig.externalTrainingEnabled') 
	from Application_Settings where Setting_Id = 44
END

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblUserManagerDetails
(
User_Id INT
)


CREATE TABLE #tblFilteredUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblFilteredUserIds ON #tblFilteredUserIds (User_Id);


CREATE TABLE #tblFilteredModuleIds
(
Module_Id INT
)

CREATE TABLE #tblFilteredModuleAndUserIdsWithDuplicates
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)


insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Modules.Module_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Modules ON Journey_Modules.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Modules.Module_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,','))
--SELECT
--#tblFilteredModuleIds.Module_Id,
--Journey_Name = STUFF(SELECT ',',Journey_Name FROM Learner_Journeys WHERE Journey_Id IN (SELECT JOURNEY_ID from JOURNEY_MODULES WHERE JOURNEY_MODULES.Module_Id = #tblFilteredModuleIds.Module_Id), 1, 2, '')
--FROM #tblFilteredModuleIds
--GROUP BY #tblFilteredModuleIds.Module_Id
END


IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			case when ' + cast(ISNULL(@isReport,0) as varchar(1)) + ' = 0 then REPLACE(Manager_Type_Name,'' '',''_'') else Manager_Type_Name end as Manager_Type_Name,		
			(
				select (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblFilteredUserIds
			inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable

	'

	EXEC(@Query)
END

IF @fetchAssesmentDetail = 1 and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult')
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleIds.Module_Id
	inner join #tblFilteredUserIds on ActivityScores_View.UserId = #tblFilteredUserIds.User_Id
END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Module_Id,
	(
		case when Partner_Name is not null then Partner_Name	 
		when Module_Type != 3 then Type_Name 
		else 
		(
			SELECT  Partner_Name FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Module_Type],
	Module_Type as [Module_Type_Id],
	(
		case when Partner_Id is not null then Partner_Id
		when Module_Type != 3 then null 
		else
		(
			SELECT  Partner_Id FROM MOOC_PARTNERS WHERE Partner_Id in 
			(
				SELECT Partner_Id from MOOC_Course_Catalog where MOOC_Course_ID = Module_LessonId
			)
		)
		end
	)
	as [Partner_Id],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1
	) as [Primary_Tag],
	(
		select TOP 1 Tag_Name from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0
	) as [Secondary_Tag]
	from Modules
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0,'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ','
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,'Journey_Name as ' + @aliasJourneyName+',','') +
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN (2 * Module_Est_Time)    
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
 when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null),0)
 when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then Cumulative_Time_Spent 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then cast((Module_Est_Time * Completion_Percentage) / 100 as int)
 else null end as ' + @aliasTimeSpent + ',','') 
 + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',','')
+IIF(@journeyId IS NULL,'(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',','')
 + IIF(@fetchCompletionDetails = 1, 'Completion_Percentage as ' + @aliasCompletionPercentage + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) when Modules.Module_Type = 1 and Is_Complete = 0 and Completion_Percentage = 0 then null else Started_On end as ' + @aliasStartedOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1, 'Completed_On as ' + @aliasCompletedOn + ',','') + '
' + IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Latest_Activity_On,Completed_On) else Latest_Activity_On end as ' + @aliasLatestActivityOn + ',','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ','),'') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
' + IIF(@journeyId IS NULL,'Program_Name as ' + @aliasProgramName+',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',Instructors,InstructorIds as '+@aliasInstructorUserIds,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
'

SET @moduleAudienceFilter = 
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	SessionsAttended,
	case when  isSurveyAvailable = 1
	then
		case when isSurveyAttended = 1 then ''Submitted'' else ''Not Submitted'' end
	else 
		''NA'' 
	end as survey,
	case when Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.trainingType''),'''') <> '''' 
			then
				case when JSON_VALUE(Module_Metadata,''$.trainingType'') = 1 then ''Internal''
				when JSON_VALUE(Module_Metadata,''$.trainingType'') = 2 then ''External''
				end
			else
				null
			end
		else 
			null
		end 
	end as ILTModuleType
	from
	Classroom_Module_Users where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id
) iltDetails '
SET @iltActivityDetailsQuery = 'OUTER APPLY
(
	select
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id = Module_Audiences.Module_Id and User_Id = Module_Audiences.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id = Module_Audiences.Module_Id and Mapping_Type = 3
	) then ''Not Started''
	else ''NA''
	end as PostRead
	where  Modules.Module_Type = 4

) iltActivityDetails '
SET @batchDetailsQuery = N'OUTER APPLY
(
	select 
	Module_Batches.Batch_Id,
	Batch_Name,
	Batch_Start_Date,
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors,
	STRING_AGG(User_Name,'','') as InstructorIds
	from Module_Batches
	inner join Classroom_Module_Users on Module_Batches.Module_Id = Classroom_Module_Users.Module_Id and Module_Batches.Batch_Id = Classroom_Module_Users.Batch_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Classroom_Module_Users.Module_Id = Module_Audiences.Module_Id and Classroom_Module_Users.User_Id = Module_Audiences.User_Id and Classroom_Module_Users.Batch_Id = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date
) batchDetails '

END


SET @Query = N'
insert into #tblFilteredModuleAndUserIdsWithDuplicates
select User_Id,Module_Id,TotalCount
from
(
	SELECT  
	Users.User_Id,
	Modules.Module_Id,
	' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
	' + (select TOP 1 Item from UTIL_SplitString(@SelectColumns,',') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	inner join Module_Audiences on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id 
	INNER JOIN #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
	(
		select
		COUNT
		(
			DISTINCT
			(
				case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
			)
		) as AssesmentCount,
		COUNT
		(
			DISTINCT
			(
				case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
			)
		) as PassCount,
		AVG(UserScorePercentage) as AverageScore
		' 
		+
			case when @fetchAssesmentResult = 1 then
			',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
				MAX(Result)
			else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			end'
			else
			',null'
			end
		 + ' as AssesmentResult
		from
		Module_Activities_Mapping 
		INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
		LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
		where Module_Id = Modules.Module_Id
		group by Module_Id
	) activityDetail '
	else
	' '
	end
	
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	@moduleAudienceFilter
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'

EXEC(@Query)

insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF @fetchAssesmentDetail = 1 and (@orderBy is null or @orderBy not in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
BEGIN
	insert into #tblActivityScoresView
	select 
	ActivityId,
	UserId,
	(
		case when UserScorePercentage < - 100 then -100
		when UserScorePercentage > 100 then 100
		else UserScorePercentage
		end
	) as UserScorePercentage,
	Result 
	from ActivityScores_View
	inner join Module_Activities_Mapping on ActivityScores_View.ActivityId = Module_Activities_Mapping.Activity_Id
	inner join #tblFilteredModuleAndUserIds on Module_Activities_Mapping.Module_Id = #tblFilteredModuleAndUserIds.Module_Id and ActivityScores_View.UserId = #tblFilteredModuleAndUserIds.User_Id
END

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')
SET @SelectColumns = REPLACE(@SelectColumns,'Latest_Activity_On','CAST(SWITCHOFFSET(Latest_Activity_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
left join Module_AccessDetails_View on Module_Audiences.Module_Id = Module_AccessDetails_View.Module_Id and Module_Audiences.User_Id = Module_AccessDetails_View.User_Id
' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
		)
	) as AssesmentCount,
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	AVG(UserScorePercentage) as AverageScore
	' 
	+ 
	case when @fetchAssesmentResult = 1 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end






set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)



END

GO
