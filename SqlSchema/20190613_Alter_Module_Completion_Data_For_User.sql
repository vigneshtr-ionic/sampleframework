GO
/****** Object:  StoredProcedure [dbo].[GetModuleCompletionDataForUser]    Script Date: 13-06-2019 16:15:04 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER    PROCEDURE [dbo].[GetModuleCompletionDataForUser]
	@userId INT,
	@programId INT,
	@skillId INT,
	@moduleType INT,
	@partnerId INT,
	@isComplete INT,
	@inProgress INT,
	@notStarted INT,
	@moduleUserId NVARCHAR(300),
	@fieldId INT,
	@fieldValue NVARCHAR(300),
	@offset INT,
	@fetchCount INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@getTotalUserCount BIT,
	@returnRows BIT,
	@totalUserCount INT OUTPUT

AS

BEGIN

--IF OBJECT_ID('tempdb..#tblUserDetails') IS NOT NULL
--    DROP TABLE #tblUserDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView

--IF OBJECT_ID('tempdb..#tblUserCount') IS NOT NULL
--    DROP TABLE #tblUserCount

--IF OBJECT_ID('tempdb..#tblModuleDetails') IS NOT NULL
--    DROP TABLE #tblModuleDetails

--IF OBJECT_ID('tempdb..#tblModuleDetailsForUser') IS NOT NULL
--    DROP TABLE #tblModuleDetailsForUser

--IF OBJECT_ID('tempdb..#tblUserManagerDetails') IS NOT NULL
--    DROP TABLE #tblUserManagerDetails

DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@userId));

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @TotalCountQuery AS NVARCHAR(MAX)

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Name)
FROM (SELECT DISTINCT Field_Name,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames;


SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Field_Name) + ' VARCHAR(1000)' as columnName,Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ',','') 
       + QUOTENAME(Manager_Type_Name)
FROM (SELECT DISTINCT Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;


SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames

CREATE TABLE #tblUserDetails
(
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
Email NVARCHAR(300),
Status NVARCHAR(20)
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL(5,2),
Result NVARCHAR(10)
)

CREATE TABLE #tblUserCount
(
	UserCount INT
)

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Estimated_Duration DECIMAL(18,2),
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000)
)

CREATE TABLE #tblModuleDetailsForUser
(
Module_Id INT,
User_Id INT,
First_Name NVARCHAR(200),
Last_Name NVARCHAR(200),
User_Name NVARCHAR(300),
[User Status] NVARCHAR(20),
Program_Name NVARCHAR(300),
Skill_Name NVARCHAR(300),
Skill_Id NVARCHAR(300),
Module_Name NVARCHAR(300),
Module_Type INT,
Type_Name NVARCHAR(300),
Enrollment_Type INT,
Completion_Percentage FLOAT,
Module_LessonId INT,
Published_On DATETIME,
Started_On DATETIME,
Completed_On DATETIME,
Is_Complete BIT,
Program_Id INT,
[Assesment Count] INT,
[Assesment Passed] INT,
AverageScore DECIMAL(5,2),
[Actual Time Spent]  DECIMAL(18,2)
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
		case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as Status,
		Organisation_Meta_Data_Definitions.Field_Name as fieldName,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where User_Status != 2
	) as sourcetable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable

'
EXEC(@Query)

IF @ManagerColumnName IS NOT NULL
BEGIN

	CREATE TABLE #tblUserManagerDetails
	(
	User_Id INT
	)

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns

	EXEC(@Query)

	SET @Query =
	N'
		insert into #tblUserManagerDetails
		select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name,
		
			(
				select (First_Name + '' '' + Last_Name) from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from Users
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
	case when Module_Type = 1 then
	(
		select cast(cast(SUM(Estimated_Duration) as decimal)/60 as decimal(18,2)) from Activities
		where Activity_Id in
		(
			select Activity_Id from Module_Activities_Mapping where Module_Id = Modules.Module_Id
		)
	)
	else null
	end
) as [Estimated_Duration],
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


IF @ManagerColumnName IS NOT NULL
BEGIN
	SET @Query = 'ALTER TABLE #tblModuleDetailsForUser ADD ' + @ManagerTableColumns
	EXEC(@Query)
END



SET @Query = 'ALTER TABLE #tblModuleDetailsForUser ADD ' + @TableColumns

EXEC(@Query)

IF @returnRows = 1
BEGIN 
	SET @Query =
	N'
		insert into #tblModuleDetailsForUser
		select 
		Modules.Module_ID,
		Module_Audiences.User_Id,
		First_Name,
		Last_Name,
		User_Name,
		Status,
		Program_Name,
		Skill_Name,
		Skills.SKill_Id,
		Module_Name,
		Modules.Module_Type,
		Type_Name,
		Enrollment_Type, 
		Completion_Percentage ,
		Module_LessonId,
		Published_On,
		(
			case when Modules.Module_Type = 1 then
				(
					select MIN(Start_Time) from Learner_Activity_Analytics
					INNER JOIN Module_Activities_Mapping ON Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
					WHERE Module_Activities_Mapping.Module_Id = Modules.Module_Id
					AND Learner_Activity_Analytics.User_Id = #tblUserDetails.User_Id 
				)
			else
			null
			end
		) as Started_On,
		Completed_On,
		Is_Complete,
		Programs.Program_Id,
		(
			SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
			INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
			INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
			INNER JOIN Modules M on Module_Audiences.Module_ID = M.Module_ID
			where User_Id = #tblUserDetails.User_Id 
			AND M.Module_ID = Modules.Module_ID
			and (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
		) as [Assesment Count],
		(
			SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
			INNER JOIN Modules M On Module_Audiences.Module_ID = M.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
			INNER JOIN #tblModuleDetails on  M.Module_ID = #tblModuleDetails.Module_ID
			WHERE M.Module_State in (2,4,3) 
			AND #tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + '
			AND ISNULL(#tblModuleDetails.Partner_Id,0) = ' + ISNULL( cast(@partnerId as varchar(50)),'ISNULL(#tblModuleDetails.Partner_Id,0)') + '
			AND M.Module_Type = ' + ISNULL( cast(@moduleType as varchar(50)),'M.Module_Type') + '
			AND #tblActivityScoresView.Result = ''Pass''
			AND Module_Audiences.User_Id = #tblUserDetails.User_Id 
			AND M.Module_ID = Modules.Module_ID
		)as [Assesment Passed],
		(
			SELECT AVG(UserScorePercentage) FROM Module_Audiences
			INNER JOIN Modules M On Module_Audiences.Module_ID = M.Module_ID
			INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
			INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
			INNER JOIN #tblModuleDetails on  M.Module_ID = #tblModuleDetails.Module_ID
			WHERE M.Module_State in (2,4,3) 
			AND #tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + '
			AND ISNULL(#tblModuleDetails.Partner_Id,0) = ' + ISNULL( cast(@partnerId as varchar(50)),'ISNULL(#tblModuleDetails.Partner_Id,0)') + '
			AND M.Module_Type = ' + ISNULL( cast(@moduleType as varchar(50)),'M.Module_Type') + '
			AND Module_Audiences.User_Id = #tblUserDetails.User_Id
			AND M.Module_ID = Modules.Module_ID 
		)  as AverageScore,
		(
			case when Modules.Module_Type = 1 then
			(
				select cast(SUM(DATEDIFF(MINUTE,Start_Time,End_Time)) as decimal(18,2)) from Learner_Activity_Analytics
				where Activity_Id in
				(
					select Activity_Id from Module_Activities_Mapping where Module_Id = Modules.Module_Id
				) and User_Id = #tblUserDetails.User_Id
			)
			else null
			end
		)
		as [Actual Time Spent],
		' + IIF(@ManagerColumnName is not null,@ManagerColumnName + ',','') + '
		' + @ColumnName + '
		from Module_Audiences
		inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
		inner join Skills on Modules.Skill_Id = Skills.Skill_Id
		inner join Programs on Skills.Program_Id = Programs.Program_Id
		inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
		inner join #tblUserDetails on Module_Audiences.User_Id = #tblUserDetails.User_Id
		inner join #tblModuleDetails on Modules.Module_Id = #tblModuleDetails.Module_Id
		' + IIF(@ManagerColumnName is not null,'inner join #tblUserManagerDetails on Module_Audiences.User_Id = #tblUserManagerDetails.User_Id','') + '
		where
		(Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3))) and
		#tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + ' and
		(
			' + ISNULL( cast(@partnerId as varchar(20)),'0') + ' = 0
			or
			#tblModuleDetails.Partner_Id = ' + ISNULL( cast(@partnerId as varchar(50)),'#tblModuleDetails.Partner_Id') + '
		) and
	(
		' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
		OR
		Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@userId as varchar(20)) + '))
	) and
	(
		' + ISNULL( cast(@programId as varchar(20)),'0') + ' = 0
		or
		Programs.Program_Id = ' + ISNULL( cast(@programId as varchar(20)),'0') + '
	) and
	(
		' + ISNULL( cast(@skillId as varchar(20)),'0') + ' = 0
		or
		SKills.Skill_Id = ' + ISNULL( cast(@skillId as varchar(20)),'0') + '
	) and
	(
		' + ISNULL( cast(@isComplete as varchar(20)),'0') + ' = 0
		or
		(Is_Complete = 1 and Completion_Percentage > 0)
	) and
	(
		' + ISNULL( cast(@inProgress as varchar(20)),'0') + ' = 0
		or
		(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	) and
	(
		' + ISNULL( cast(@notStarted as varchar(20)),'0') + ' = 0
		or
		(Is_Complete = 0 and Completion_Percentage = 0)
	) and 
	(
		' + ISNULL( cast(@fieldId as varchar(20)),'0') + ' = 0
		or
		Module_Audiences.User_Id in 
		(
			select distinct User_Id as userId from User_Meta_Data 
			where Field_Id = ' + ISNULL(cast(@fieldId as varchar(100)),'0') + ' and
			 Field_Value = ''' + ISNULL(@fieldValue,'0') + '''
		)
	)
	and 
	(
		''' + ISNULL( cast(@moduleUserId as varchar(300)),'0') + ''' = ''0''
		or
		User_Name =  ''' + ISNULL( cast(@moduleUserId as varchar(300)),'0') + '''
	) 
		order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + '
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	' 
	print @Query

	EXEC(@Query)

	SET @Query = 
	N'
	select 
	(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Name],
	User_Name as [User Id],
	[User Status],
	Program_Name as [Program Name],
	Skill_Name as [Skill Name],
	Module_Name as [Module],
	#tblModuleDetails.Module_Type as [Module Type],
	(
		case
			when Enrollment_Type = 1 then ''Push Enrollment''
			when Enrollment_Type = 2 then ''Self Enrolled''
			when Enrollment_Type = 3 then ''Manager Enrolled''
		end
	) as [Enrollment Type],
	(
		case when (Is_Complete = 1 and Completion_Percentage > 0)
		then ''Completed''
		when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
		then ''In Progress''
		else
		''Not Started''
		end
	) 
	as [Module Status],
	Published_On as [Enrolled On],
	Started_On as [Started On],
	[Actual Time Spent] as [Actual Time Spent (in minutes)],
	Completion_Percentage as [Completion Level],
	Completed_On as [Completed On],
	[Assesment Count],
	[Assesment Passed],
	AverageScore,
	Primary_Tag as [Primary Tag],
	Secondary_Tag as [Secondary Tag],
	' + IIF(@ManagerColumnName is not null,@ManagerColumnName + ',','') + '
	' + @ColumnName + '
	from #tblModuleDetailsForUser
	inner join #tblModuleDetails on #tblModuleDetailsForUser.Module_Id = #tblModuleDetails.Module_Id 
	order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')),Module_Name
	'

	EXEC(@Query)
END




SET @TotalCountQuery =  
N' 
 select 
	Count(1) moduleCount
	from Module_Audiences
	inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id 
	inner join Skills on Modules.Skill_Id = Skills.Skill_Id
	inner join Programs on Skills.Program_Id = Programs.Program_Id
	inner join #tblUserDetails on Module_Audiences.User_Id = #tblUserDetails.User_Id
	inner join #tblModuleDetails on Modules.Module_Id = #tblModuleDetails.Module_Id
	' + IIF(@ManagerColumnName is not null,'inner join #tblUserManagerDetails on Module_Audiences.User_Id = #tblUserManagerDetails.User_Id','') + '
	where 
(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Module_Audiences.User_Id IN (SELECT User_Id from GetAllowedUserIdsForAdminAccess(' + cast(@userId as varchar(20)) + '))
) and
(
	' + ISNULL( cast(@programId as varchar(20)),'0') + ' = 0
	or
	Programs.Program_Id = ' + ISNULL( cast(@programId as varchar(20)),'0') + '
) and
(
	' + ISNULL( cast(@skillId as varchar(20)),'0') + ' = 0
	or
	SKills.Skill_Id = ' + ISNULL( cast(@skillId as varchar(20)),'0') + '
) and 
(
	' + ISNULL( cast(@isComplete as varchar(20)),'0') + ' = 0
	or
	(Is_Complete = 1 and Completion_Percentage > 0)
) and
(
	' + ISNULL( cast(@inProgress as varchar(20)),'0') + ' = 0
	or
	(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
) and
(
	' + ISNULL( cast(@notStarted as varchar(20)),'0') + ' = 0
	or
	(Is_Complete = 0 and Completion_Percentage = 0)
) and 
(
	' + ISNULL( cast(@fieldId as varchar(20)),'0') + ' = 0
	or
	Module_Audiences.User_Id in 
	(
		select distinct User_Id as userId from User_Meta_Data 
		where Field_Id = ' + ISNULL(cast(@fieldId as varchar(100)),'0') + ' and
		 Field_Value = ''' + ISNULL(@fieldValue,'0') + '''
	) 
) and 
(
	''' + ISNULL( cast(@moduleUserId as varchar(20)),'0') + ''' = ''0''
	or
	User_Name =  ''' + ISNULL( cast(@moduleUserId as varchar(20)),'0') + '''
) and
	(Module_State in (2,4)  or (Modules.Module_Type = 4 and Module_State in (2,3))) and
	#tblModuleDetails.Module_Type_Id = ' + ISNULL( cast(@moduleType as varchar(50)),'#tblModuleDetails.Module_Type_Id') + ' and
	(
		' + ISNULL( cast(@partnerId as varchar(20)),'0') + ' = 0
		or
		#tblModuleDetails.Partner_Id = ' + ISNULL( cast(@partnerId as varchar(50)),'#tblModuleDetails.Partner_Id') + '
	)'

IF @getTotalUserCount = 1 
BEGIN

	insert into #tblUserCount
	EXEC(@TotalCountQuery)

	SET @totalUserCount = (select UserCount from #tblUserCount)
END

print @totalUserCount




END


