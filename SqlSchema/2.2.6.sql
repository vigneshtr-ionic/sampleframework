-- The below procedure change is part of performance improvement task on QA listing.

ALTER   PROCEDURE [dbo].[GetActivitityDetailsForModule]
	@moduleId INT,
	@adminUserId INT = 0
AS

BEGIN

--DROP TABLE IF EXISTS #tblAllowedUserIds

DECLARE @allowedUserIdsForAdminAccessCount INT 

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

SET @allowedUserIdsForAdminAccessCount = (SELECT Count(User_Id) FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId));

IF @allowedUserIdsForAdminAccessCount > 0
BEGIN

	insert into #tblAllowedUserIds
	SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)

END

select
Activities.Activity_Id as ActivityId,
Activity_Name as ActivityName,
Activity_Type_Id as ActivityTypeId,
Activity_Volume as volume,
COUNT(DISTINCT Module_Audiences.User_Id) as UserCount,
COUNT(DISTINCT Learner_Activity_Completion.User_Id) as CompletionCount,
COUNT(DISTINCT case when Learner_Activity_Completion.User_Id is null and Learner_Activity_Analytics.User_Id is not null then Learner_Activity_Analytics.User_Id else null end) as InProgressCount,
COUNT(DISTINCT case when Learner_Activity_Analytics.User_Id is null then Learner_Activity_Analytics.User_Id else null end) as NotStartedCount
from
Module_Audiences 
inner join Module_Activities_Mapping on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id
inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID
left join Learner_Activity_Analytics on Activities.Activity_ID = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_Id
left join Learner_Activity_Completion on Activities.Activity_ID = Learner_Activity_Completion.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Completion.User_Id
where Module_Audiences.Module_Id = @moduleId
AND
(
	@allowedUserIdsForAdminAccessCount = 0
	OR
	Module_Audiences.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
)
group by Activities.Activity_Id,Activity_Name,Activity_Type_Id,Activity_Volume

END

GO

-- The below procedure change is part of performance improvement task on QA listing.

ALTER   PROCEDURE [dbo].[GetContentEngagementAnalytics]
	@startDate DATETIME,
	@endDate DATETIME,
	@userId INT
AS
BEGIN

--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblActivityData
--DROP TABLE IF EXISTS #tblActivityDataModuleType1
--DROP TABLE IF EXISTS #tblActivityDataModuleType4
--DROP TABLE IF EXISTS #tblLiveClassData
--DROP TABLE IF EXISTS #tblLiveClassPrograms
--DROP TABLE IF EXISTS #tblMOOCData

DECLARE @allowedUserIdsForAdminAccessCount INT 

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from dbo.GetAllowedUserIdsForAdminAccess(@userId));

IF @allowedUserIdsForAdminAccessCount > 0
BEGIN

	INSERT INTO #tblAllowedUserIds
	SELECT User_Id from GetAllowedUserIdsForAdminAccess(@userId)

END

CREATE TABLE #tblActivityData
(
	Activity_Type_ID INT,
	Module_Type INT,
	Start_Time DATETIME,
	End_Time DATETIME,
	Activity_ID INT,
	Activity_Name NVARCHAR(1000),
	User_Id INT,
	averageTimeSpent INT,
	Is_Complete BIT
)

CREATE TABLE #tblActivityDataModuleType1
(
	Activity_Type_ID INT,
	Module_Type INT,
	Start_Time DATETIME,
	End_Time DATETIME,
	Activity_ID INT,
	Activity_Name NVARCHAR(1000),
	User_Id INT,
	averageTimeSpent INT,
	Is_Complete BIT
)

CREATE TABLE #tblActivityDataModuleType4
(
	Activity_Type_ID INT,
	Module_Type INT,
	Start_Time DATETIME,
	End_Time DATETIME,
	Activity_ID INT,
	Activity_Name NVARCHAR(1000),
	User_Id INT,
	averageTimeSpent INT,
	Is_Complete BIT
)

CREATE TABLE #tblLiveClassData
(
	Cumulative_Time_Spent INT,
	Program_Name NVARCHAR(300),
	Is_Complete BIT,
	Program_Id INT,
	Module_ID INT,
	User_Id INT
)

CREATE TABLE #tblLiveClassPrograms
(
	Program_Id INT,
	Program_Name NVARCHAR(300)
)

CREATE TABLE #tblMOOCData
(
	Cumulative_Time_Spent INT,
	Partner_ID INT,
	Is_Complete BIT,
	Partner_Name NVARCHAR(500),
	Module_ID INT,
	User_Id INT
)

INSERT INTO #tblActivityData
select 
Activity_Type_ID,
Module_Type,
Start_Time,
End_Time,
Activities.Activity_ID,
Activity_Name,
Learner_Activity_Analytics.User_Id,
DATEDIFF(millisecond,Start_Time,End_Time) as averageTimeSpent,
Is_Complete
from Modules
inner join Module_Activities_Mapping on Modules.Module_ID = Module_Activities_Mapping.Module_ID
inner join Activities on Module_Activities_Mapping.Activity_ID = Activities.Activity_ID
inner join Learner_Activity_Analytics on Activities.Activity_ID = Learner_Activity_Analytics.Activity_ID
left join Learner_Activity_Completion on Learner_Activity_Analytics.Activity_ID = Learner_Activity_Completion.Activity_ID and Learner_Activity_Analytics.User_Id = Learner_Activity_Completion.User_Id
where Module_Type in (1,4) and Start_Time >= @startDate and Start_Time <= @endDate and
(
	@allowedUserIdsForAdminAccessCount = 0
	OR
	Learner_Activity_Analytics.User_Id IN (SELECT User_Id from #tblAllowedUserIds)
)

INSERT INTO #tblActivityDataModuleType1
select * from #tblActivityData where Module_Type = 1

INSERT INTO #tblActivityDataModuleType4
select * from #tblActivityData where Module_Type = 4

INSERT INTO #tblLiveClassData
select 
Cumulative_Time_Spent,
Program_Name,
Is_Complete,
Programs.Program_Id,
Modules.Module_ID,
User_Id
from Module_Audiences
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
inner join Skills on Modules.Skill_Id = Skills.Skill_Id
inner join Programs on Skills.Program_Id = Programs.Program_Id
where Module_Type = 2 and Completed_On >= @startDate and Completed_On <= @endDate and
(
	@allowedUserIdsForAdminAccessCount = 0
	OR
	User_Id IN (SELECT User_Id from #tblAllowedUserIds)
)

INSERT INTO #tblLiveClassPrograms
select distinct Program_Id,Program_Name from #tblLiveClassData

INSERT INTO #tblMOOCData
select 
Cumulative_Time_Spent,
MOOC_Partners.Partner_ID,
Is_Complete,
Partner_Name,
Modules.Module_ID,
User_Id
from Module_Audiences
inner join Modules on Module_Audiences.Module_Id = Modules.Module_Id
inner join MOOC_Course_Catalog on Modules.Module_LessonId = MOOC_Course_Catalog.MOOC_Course_ID
inner join MOOC_Partners on MOOC_Course_Catalog.Partner_Id = MOOC_Partners.Partner_Id
where Module_Type = 3 and Module_Audiences.Updated_On >= @startDate and Module_Audiences.Updated_On <= @endDate and
(
	@allowedUserIdsForAdminAccessCount = 0
	OR
	User_Id IN (SELECT User_Id from #tblAllowedUserIds)
)

select 
1 as moduleType,
Type_Id as activityType,
Type_Name as activityTypeName,
ISNULL(cast((
	select AVG(cast(averageTimeSpent as bigint)) from #tblActivityDataModuleType1 where Activity_Type_ID = Type_Id
)  as float)
/ (1000 * 60),0)
as averageTimeSpent,
(
	select COUNT(DISTINCT Activity_ID) from #tblActivityDataModuleType1 where Activity_Type_ID = Type_Id
) as numberOfActivities,
(
	select COUNT(DISTINCT User_Id) from #tblActivityDataModuleType1 where Activity_Type_ID = Type_Id
) as numberOfEnrolledUsers,
(
	case 
	when (select COUNT(DISTINCT User_Id) from #tblActivityDataModuleType1 where Activity_Type_ID = Type_Id) > 0
	then
	(cast((select COUNT(DISTINCT User_Id) from #tblActivityDataModuleType1 where Activity_Type_ID = Type_Id and Is_Complete = 1) as float)/
	cast((select COUNT(DISTINCT User_Id) from #tblActivityDataModuleType1 where Activity_Type_ID = Type_Id) as float)) * 100
	else 0
	end
) as completionRatio,
0 as numberOfModules,
null as programName,
0 as programId,
null as partnerName,
0 as partnerId
from Constants_Activity_Types where (select count(Activity_Type_ID) from #tblActivityDataModuleType1) > 0


UNION ALL

select 
4 as moduleType,
Type_Id as activityType,
Type_Name as activityTypeName,
ISNULL(cast((
	select AVG(cast(averageTimeSpent as bigint)) from #tblActivityDataModuleType4 where Activity_Type_ID = Type_Id
)  as float)
/ (1000 * 60),0)
as averageTimeSpent,
(
	select COUNT(DISTINCT Activity_ID) from #tblActivityDataModuleType4 where Activity_Type_ID = Type_Id
) as numberOfActivities,
(
	select COUNT(DISTINCT User_Id) from #tblActivityDataModuleType4 where Activity_Type_ID = Type_Id
) as numberOfEnrolledUsers,
(
	case 
	when (select COUNT(DISTINCT User_Id) from #tblActivityDataModuleType4 where Activity_Type_ID = Type_Id) > 0
	then
	(cast((select COUNT(DISTINCT User_Id) from #tblActivityDataModuleType4 where Activity_Type_ID = Type_Id and Is_Complete = 1) as float)/
	cast((select COUNT(DISTINCT User_Id) from #tblActivityDataModuleType4 where Activity_Type_ID = Type_Id) as float)) * 100
	else 0
	end
) as completionRatio,
0 as numberOfModules,
null as programName,
0 as programId,
null as partnerName,
0 as partnerId
from Constants_Activity_Types where (select count(Activity_Type_ID) from #tblActivityDataModuleType4) > 0

UNION ALL

select 
2 as moduleType,
0 as activityType,
null as activityTypeName,
ISNULL(
(
	select AVG(cast(Cumulative_Time_Spent as float)) from #tblLiveClassData where Program_Id = #tblLiveClassPrograms.Program_Id
),0)
as averageTimeSpent,
0 as numberOfActivities,
(
	select COUNT(DISTINCT User_Id) from #tblLiveClassData where Program_Id = #tblLiveClassPrograms.Program_Id
) as numberOfEnrolledUsers,
(
	case 
	when (select COUNT(DISTINCT User_Id) from #tblLiveClassData where Program_Id = #tblLiveClassPrograms.Program_Id) > 0
	then
	(cast((select COUNT(DISTINCT User_Id) from #tblLiveClassData where Program_Id = #tblLiveClassPrograms.Program_Id and Is_Complete = 1) as float)/
	cast((select COUNT(DISTINCT User_Id) from #tblLiveClassData where Program_Id = #tblLiveClassPrograms.Program_Id) as float)) * 100
	else 0
	end
) as completionRatio,
(
	select COUNT(DISTINCT Module_Id) from #tblLiveClassData where Program_Id = #tblLiveClassPrograms.Program_Id
)
as numberOfModules,
Program_Name as programName,
Program_Id as programId,
null as partnerName,
0 as partnerId
from #tblLiveClassPrograms

union all

select 
3 as moduleType,
0 as activityType,
null as activityTypeName,
ISNULL(
(
	select AVG(cast(Cumulative_Time_Spent as float)) from #tblMOOCData where Partner_Id = MOOC_Partners.Partner_Id
),0) as averageTimeSpent,
0 as numberOfActivities,
(
	select COUNT(DISTINCT User_Id) from #tblMOOCData where Partner_Id = MOOC_Partners.Partner_Id
) as numberOfEnrolledUsers,
(
	case 
	when (select COUNT(DISTINCT User_Id) from #tblMOOCData where Partner_Id = MOOC_Partners.Partner_Id) > 0
	then
	(cast((select COUNT(DISTINCT User_Id) from #tblMOOCData where Partner_Id = MOOC_Partners.Partner_Id and Is_Complete = 1) as float)/
	cast((select COUNT(DISTINCT User_Id) from #tblMOOCData where Partner_Id = MOOC_Partners.Partner_Id) as float)) * 100
	else 0
	end
) as completionRatio,
(
	select COUNT(DISTINCT Module_Id) from #tblMOOCData where Partner_Id = MOOC_Partners.Partner_Id
) as numberOfModules,
null as programName,
0 as programId,
Partner_Name as partnerName,
Partner_Id as partnerId
from MOOC_Partners where (select count(Partner_ID) from #tblMOOCData  where Partner_Id = MOOC_Partners.Partner_Id) > 0
OPTION (RECOMPILE)

END

GO

-- New procedure to filter Modules for differnet types of input

CREATE OR ALTER PROCEDURE [dbo].[FilterModuleIds]
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleType INT,
	@partnerId INT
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


select * from #tblFilteredModuleIds

END

GO

-- New procedure to filter Users for differnet types of input

CREATE OR ALTER  PROCEDURE [dbo].[FilterUserIds]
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
	@userStatus INT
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
IF @managerId is not null and @managerTypeId is not null
BEGIN
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) 
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id from User_Managers
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			UNION ALL
			select User_Managers.User_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerId is not null
BEGIN
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Id = ' + cast(@managerId as varchar(10)) 
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			where Manager_Id = ' + cast(@managerId as varchar(10)) + ' 
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Type_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id  and User_Managers.Manager_Type_Id = cteUserManager.Manager_Type_Id
			WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(10)) + '
		)
		{insertQuery}
		select DISTINCT User_Id from cteUserManager'
	END
END
ELSE IF @managerTypeId is not null
BEGIN
	IF ISNULL(@fetchNestedReportees,0) = 0
	BEGIN
		SET @Query = @Query + N'{insertQuery}
		select DISTINCT User_Id from User_Managers where  Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) 
	END
	ELSE
	BEGIN
		SET @Query = @Query + N'
		WITH cteUserManager
		AS 
		(
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			where Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
			UNION ALL
			select User_Managers.User_Id,User_Managers.Manager_Id from User_Managers
			INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
			WHERE User_Managers.manager_id != cteUserManager.Manager_Id and Manager_Type_Id = ' + cast(@managerTypeId as varchar(10)) + '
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
		)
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


select #tblFilteredUserIds.User_Id from #tblFilteredUserIds
inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id
where User_Status != 2 

END

GO

-- Part of new analytics screen with additional filters

CREATE OR ALTER PROCEDURE [dbo].[GetCompletionRatioForUserDefinedField]
	@fieldId INT,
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
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@userContexts NVARCHAR(50) = null,
	@userStatus INT  = null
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
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,null,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId


SET @fieldType = (select Field_Type from Organisation_Meta_Data_Definitions where Field_Id = @fieldId);

SET @Query = N'select 
ISNULL(' + case when @fieldType = 'String' then 'Field_Value_' + cast(@fieldId as varchar(10)) else 'List_Item_Value_' + cast(@fieldId as varchar(10)) end + ','''') as UDFName,
ISNULL(Field_Value_' + cast(@fieldId as varchar(10)) + ','''') as UDFId,
COUNT(Distinct Module_Audiences.User_Id) as LearnersCount,
COUNT(Distinct Module_Audiences.Module_ID) as CoursesCount,
AVG(Completion_Percentage) as AvgCompletionPercentage,
AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as completionRatio
from Module_Audiences
inner join Modules on Module_Audiences.Module_ID = Modules.Module_ID
inner join #tblFilteredUserIds on Module_Audiences.User_Id = #tblFilteredUserIds.User_Id
inner join #tblFilteredModuleIds on Module_Audiences.Module_ID = #tblFilteredModuleIds.Module_ID
inner join UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id 
'
+
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On > ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On < ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
)
else
''
end
+
' group by Field_Value_' + cast(@fieldId as varchar(10)) + case when @fieldType = 'List' then ',List_Item_Value_' + cast(@fieldId as varchar(10)) else '' end + '
order by Field_Value_' + cast(@fieldId as varchar(10))

print @Query
EXEC(@Query)

END

GO

-- Part of new analytics screen with additional filters

ALTER   PROCEDURE [dbo].[GetCompletionRatioByPrograms]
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
	@firstName NVARCHAR(100) = null,
	@lastName NVARCHAR(100) = null,
	@userName NVARCHAR(150) = null,
	@email NVARCHAR(150) = null,
	@userContexts NVARCHAR(50) = null,
	@userStatus INT  = null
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
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,null,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId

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
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On > ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On < ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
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

-- Part of new analytics screen with additional filters

CREATE OR ALTER  PROCEDURE [dbo].[GetCompletionRatioByModuleTypes]

@adminUserId INT,
@udfFilterJson NVARCHAR(MAX) = null,
@managerId INT = null,
@managerTypeId INT = null,
@fetchNestedReportees BIT = null,
@userId INT = null, 
@programId INT = null,
@skillId INT = null,
@moduleId INT = null,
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
@moduleToDate DATETIME = null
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
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId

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
	case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null then
	TRIM
	('and ' FROM
		' where '
		+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
		+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
		+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
		+ IIF(@moduleFromDate is not null, 'Published_On > ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
		+ IIF(@moduleToDate is not null, 'Published_On < ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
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

-- Performance improvement after seeing issue in MNM Dealership DB

ALTER VIEW [dbo].[QuizScore_View] AS      

WITH ctePassCriteriaForActivity AS
(
	SELECT Activity_Id,
	passCriteria
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$' ) 
	WITH (passCriteria int '$.passCriteria')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuizPointsForDifficultyLevel AS
(
	SELECT Activity_Id,
	difficultyLevelId,
	positivePoints,
	negativePoints
	FROM Activities
	CROSS APPLY OPENJSON(Activity_Meta_Information, '$.markingScheme' )
	WITH (difficultyLevelId int '$.difficultyLevelId',positivePoints decimal '$.positivePoints',negativePoints decimal '$.negativePoints')
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteQuestionScore AS
(
	SELECT Activity_Id,
	(select positivePoints from cteQuizPointsForDifficultyLevel where cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id
	and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level) as Score
	FROM Activities
	INNER JOIN Quiz_Question_Objects on Activities.Activity_Id = Quiz_Question_Objects.Quiz_Id
	WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''
),
cteAggregateScore AS
(
	select Activity_Id,SUM(score) as score from cteQuestionScore group by Activity_Id
),
cteQuizDetails AS 
(
	SELECT 
	Activities.Activity_Id,
	Participant_User_Id as User_Id,
	Quiz_Participant_Answers.Question_No,
	positivePoints as QuestionScore,
	CASE WHEN Is_Correct = 1
	THEN 
	positivePoints
	ELSE
	negativePoints
	END as score,
	Is_Correct

	FROM Activities  
	INNER JOIN Quiz_Question_Objects ON Activities.Activity_ID = Quiz_Question_Objects.Quiz_Id
	INNER JOIN Quiz_Participant_Answers ON Activities.Activity_ID = Quiz_Participant_Answers.Quiz_Id and Quiz_Question_Objects.Question_No = Quiz_Participant_Answers.Question_No 
	INNER JOIN cteQuizPointsForDifficultyLevel ON cteQuizPointsForDifficultyLevel.Activity_Id = Activities.Activity_Id and difficultyLevelId = Quiz_Question_Objects.Difficulty_Level
	WHERE Activities.Activity_Type_ID = 3
)
SELECT Activity_Id  as ActivityId,
User_Id as UserId,
SUM(Score) as UserScore,
SUM(QuestionScore) as QuestionTotalScore,
CASE WHEN SUM(QuestionScore) > 0
THEN
	SUM(Score)/SUM(QuestionScore)*100 
ELSE
	SUM(Score)
END AS UserScorePercentage,
CASE WHEN SUM(QuestionScore) > 0
THEN
(
	CASE WHEN (SUM(Score)/SUM(QuestionScore)*100) >=
	(
		select passCriteria from ctePassCriteriaForActivity where Activity_Id = cteQuizDetails.Activity_Id
	)
	THEN 'Pass' ELSE 'Fail' END 
)
ELSE
	'Pass'
END
as Result,
SUM(cast(Is_Correct as int)) as CorrectCount,
(
	select Count(Question_No) from Quiz_Question_Objects where Quiz_Id = cteQuizDetails.Activity_Id
) as QuestionCount
FROM
cteQuizDetails 
group by Activity_Id,User_Id 




GO


ALTER PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT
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


insert into #tblUserContext
select	
User_Id,
STUFF((SELECT ', ' + ISNULL(User_Context_Terminology_Name,'') + ' View'
from OPENJSON(User_Contexts,'$') 
inner join UserContext_View on value = User_Context_Id

FOR XML PATH('')), 1, 1, '')
FROM Users
where ISJSON(User_Contexts) = 1 



DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)



SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


DECLARE @allowedUserIdsForAdminAccessCount INT 

SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id) from GetAllowedUserIdsForAdminAccess(@adminUserId));

IF @allowedUserIdsForAdminAccessCount > 0
BEGIN

	insert into #tblAllowedUserIds
	SELECT User_Id from GetAllowedUserIdsForAdminAccess(@adminUserId)

END


SET @Query = N'
select 
(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as [User Name],
Users.User_Name as [User Id],
Email as [User Email],
Mobile_Number as [Mobile Number],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as Status,
Created_On as [Created On],
User_Context_Names as [Allowed Views],
' + @ColumnName + '
from Users
inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id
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

-- DIS-3503 When a udf name is renamed all the values are coming as empty in user dump

ALTER TRIGGER [dbo].[TrgAfterUpdate_Organisation_Meta_Data_Definitions] ON [dbo].[Organisation_Meta_Data_Definitions]
FOR UPDATE  
AS  

DECLARE @fieldId INT;  
DECLARE @fieldType NVARCHAR(50);  
DECLARE @oldFieldId INT;  
DECLARE @oldFieldType NVARCHAR(50);  
DECLARE @Query NVARCHAR(MAX);

select @fieldId = Field_ID,@fieldType = Field_Type  from INSERTED
select @oldFieldId = Field_ID,@oldFieldType = Field_Type  from DELETED

IF @fieldType <> @oldFieldType
BEGIN

	SET @Query = 'DROP INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary'
	EXEC(@Query)

	SET @Query = 'ALTER TABLE UDF_Summary DROP COLUMN Field_Value_' + cast(@fieldId as varchar(10)) + ',List_Item_Value_' + cast(@fieldId as varchar(10))
	EXEC(@Query)

	DECLARE @ColumnName VARCHAR(MAX)

	SET @ColumnName = 'Field_Value_' + cast(@fieldId as varchar(10)) + case when @fieldType = 'String' then ' NVARCHAR(150)' else ' INT' end + ',List_Item_Value_' + cast(@fieldId as varchar(10)) +' NVARCHAR(500)' 

	SET @Query = N'
				ALTER TABLE UDF_Summary
				ADD
				'
				+ @ColumnName

	EXEC(@Query)

	SET @Query = 'CREATE NONCLUSTERED INDEX NonCl_Index_UDF_Summary_Field_Value_' + cast(@fieldId as varchar(10)) + ' ON UDF_Summary (' + 'Field_Value_' + cast(@fieldId as varchar(10)) + ') INCLUDE(List_Item_Value_' + cast(@fieldId as varchar(10)) + ')'
	EXEC(@Query)

END

GO

-- DIS-3502 String Udf changed to empty is not reflecting in user dump

ALTER TRIGGER [dbo].[TrgAfterInsertAndUpdate_User_Meta_Data] ON [dbo].[User_Meta_Data]
FOR INSERT,UPDATE  
AS  

DECLARE @userId INT;  
DECLARE @fieldId INT; 
DECLARE @fieldType NVARCHAR(5); 
DECLARE @fieldValue NVARCHAR(300); 
DECLARE @Query AS NVARCHAR(MAX);

DECLARE umd_trg_cursor CURSOR LOCAL FOR 
SELECT User_Id,INSERTED.Field_Id,Field_Type,Field_Value from Organisation_Meta_Data_Definitions inner join INSERTED  on Organisation_Meta_Data_Definitions.Field_ID = INSERTED.Field_Id

OPEN umd_trg_cursor  
FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF NOT EXISTS (select User_Id from UDF_Summary where User_Id = @userId)
	BEGIN
	
		SET @Query = 'INSERT INTO UDF_Summary(User_Id) values (' + cast(@userId as varchar(10)) + ')'
		EXEC(@Query)
	END

	IF @fieldValue <> ''
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = ''' + @fieldValue + ''' where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = (
					select NULLIF(User_Defined_Fields_List_Master.List_Item_Value,'''') from User_Defined_Fields_List_Master
					where Field_Id = ' + cast(@fieldId as varchar(10)) + 
					' and List_Item_Id = ' + @fieldValue + '
				) where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END
	ELSE
	BEGIN
		SET @Query = 'update UDF_Summary set Field_Value_' + cast(@fieldId as varchar(10)) + 
			  ' = null where User_Id = ' + cast(@userId as varchar(10)) 

		EXEC(@Query)

		IF @fieldType = 'List'
		BEGIN
			SET @Query = 'update UDF_Summary set List_Item_Value_' + cast(@fieldId as varchar(10)) + 
			' = null where User_Id = ' + cast(@userId as varchar(10)) 
	  
			EXEC(@Query)
		END
	END

	FETCH NEXT FROM umd_trg_cursor INTO @userId,@fieldId,@fieldType,@fieldValue
END

CLOSE umd_trg_cursor  
DEALLOCATE umd_trg_cursor 

GO


-- DIS-3563 - Learner navigation to skill modules pages should default to Explore as needed

  
  
CREATE OR ALTER PROCEDURE [dbo].[GetEnrollableModuleIdsUnderSkillForLearner]      
 @userId INT,      
 @skillId INT     
AS     
BEGIN    
  
  DECLARE @UnenrolledModuleIds NVARCHAR(MAX) = '';  
  SELECT  @UnenrolledModuleIds = STRING_AGG(CAST(Modules.Module_Id AS NVARCHAR(MAX)), ',') FROM Modules  
  WHERE   Skill_ID = ISNULL(@skillId, Skill_ID)  
  AND     Modules.Module_Id NOT IN (SELECT Module_ID FROM Module_Audiences WHERE User_Id = @userId);  
  
  CREATE TABLE #tblExplorableModuleIds (Module_Id INT NOT NULL);  
  IF LEN(@UnenrolledModuleIds) > 0  
  BEGIN  
    INSERT INTO #tblExplorableModuleIds (Module_Id)  
    EXEC [AssessModuleAccessibilityForLearners] @UnenrolledModuleIds, @userId;    
  END  
  
  SELECT Module_Id FROM #tblExplorableModuleIds;

END      
    
GO

    
ALTER PROCEDURE [dbo].[AssessModuleAccessibilityForLearners]      
@moduleIds NVARCHAR(max),    
@userId int    
AS    
BEGIN    
    
 --IF OBJECT_ID('tempdb..#tblModuleIds') IS NOT NULL    
 --    DROP TABLE #tblModuleIds    
    
 CREATE TABLE #tblModuleIds (Module_Id INT NOT NULL)    
    
 INSERT INTO #tblModuleIds SELECT cast(Item as INT) FROM  UTIL_SplitString(@moduleIds, ',')    
    
 select Module_ID as moduleId from Modules where Module_Id in ( select Module_Id from #tblModuleIds )
 AND (
       (Module_Type = 1 AND Module_State IN (2, 4)) OR -- Only Published/Republished SP Modules should be included  
       (Module_Type IN (3, 4) AND Module_State > 1) OR -- Published MOOC, Published/Completed ILT
	   (Module_Type = 2) -- Both Scheduled/Concluded Live modules should be included  
     )
 AND Allow_Self_Enrollment = 1       
 AND (      
  Strictly_Enforce_Discoverability_Targets = 0 OR       
  (Module_Metadata IS NULL OR LEN(Module_Metadata) = 0) OR      
  (JSON_VALUE(Module_Metadata, '$.targetAudienceFor') NOT IN (1,3)) OR  -- SELF_ONLY = 1, PUSH_ONLY = 2, BOTH = 3     
  (      
   -- Means UDF criteria should be checked    
   (select COUNT(Distinct Field_Id)       
   from Module_User_Defined_Field_Associations       
   where Module_Id = Modules.Module_Id) =       
   ( select COUNT(Distinct Module_User_Defined_Field_Associations.Field_Id)       
   from Module_User_Defined_Field_Associations       
   inner join User_Meta_Data on Module_User_Defined_Field_Associations.Field_Id = User_Meta_Data.Field_Id       
   and cast(Module_User_Defined_Field_Associations.List_Item_Id as varchar(300)) = User_Meta_Data.Field_Value       
   where User_Id = @userId and Module_Id = Modules.Module_Id)      
  )    
 )    
END

/* DIS-3362 Learning Hours data capture and display on learner landing page */

Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.classroomModuleConfig.fullDayHours',8.0) where Setting_Id = 44
GO

CREATE OR ALTER FUNCTION GetCumulativeTimeSpent(@Module_Id int,@Batch_Id int,@User_Id int)
RETURNS INT
AS BEGIN
	DECLARE @timeSpent INT=0;
	DECLARE @sessionCount INT=0;
	DECLARE @daysDiff INT=0;
	SELECT @sessionCount=COUNT(*) FROM Batch_Sessions WHERE Batch_id=@Batch_Id and Module_Id=@Module_Id;
	SELECT @daysDiff=(DATEDIFF(DAY,Batch_Start_Date,Batch_End_Date)) FROM  Module_Batches;
	IF(@sessionCount>1)
	BEGIN
		DECLARE @participationLog NVARCHAR(MAX);
		DECLARE @sessionAttendance table(sessionId int,attendance int);

		SELECT @participationLog=Participation_Log 
		FROM Module_Audiences as ma inner join Modules as m 
		on m.Module_ID=ma.Module_ID 
		where User_ID=@User_Id AND ma.Is_Complete=1 AND m.Module_Type=4 ;

		INSERT INTO @sessionAttendance(sessionId,attendance)
		select sessionId,attendance from openjson(@participationLog,'$.sessionParticipationLog')
		WITH (attendance int,sessionId int)
		WHERE attendance=0;

		SELECT @timeSpent=COALESCE(SUM(DATEDIFF(MINUTE,Session_Start_Date,Session_End_Date)),0) FROM Batch_Sessions as bs
		INNER JOIN @sessionAttendance as sa on bs.Module_SessionRecord_Id=sa.sessionId
		WHERE Module_Id=@Module_Id and Batch_Id=@Batch_Id
		GROUP BY Module_Id,Batch_Id;
	END
	ELSE
		BEGIN
			IF(@daysDiff=0)
				BEGIN
					SELECT @timeSpent=COALESCE(DATEDIFF(MINUTE,Batch_Start_Date,Batch_End_Date),0) FROM Module_Batches
					WHERE Module_Id=@Module_Id and Batch_Id=@Batch_Id;
				END
			ELSE
				BEGIN
					SET @timeSpent=@daysDiff* 8; --Hard coding 8 since we are doing the update for platform config in same script
				END
		END
	RETURN @timeSpent;
END
GO

UPDATE 
	Module_Audiences
	SET Cumulative_Time_Spent=[dbo].[GetCumulativeTimeSpent](m.Module_ID,cmu.batch_id,cmu.User_Id)
	FROM Module_Audiences as ma
	INNER JOIN Modules as m 
	on ma.Module_Id=m.Module_Id	
	INNER JOIN Classroom_Module_Users as cmu
	on cmu.Module_Id=m.Module_ID
	AND ma.User_Id=cmu.User_Id
	WHERE Is_Complete=1 AND cmu.Attendance_status='present' AND m.Module_Type=4 AND Cumulative_Time_Spent<=0;

DROP FUNCTION GetCumulativeTimeSpent;

/* END-- DIS-3362 */    

GO

-- New procedure for learner analytics DIS-3404
CREATE OR ALTER   PROCEDURE [dbo].[GetLearnerAnalytics]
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
	@isReport BIT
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
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus


insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId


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
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null then
TRIM
('and ' FROM
	' where '
	+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
	+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
	+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
	+ IIF(@moduleFromDate is not null, 'Published_On > ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
	+ IIF(@moduleToDate is not null, 'Published_On < ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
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
' + @moduleAudienceFilter + ' 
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
' + @moduleAudienceFilter + ' 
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
' + @moduleAudienceFilter + ' 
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
' + @moduleAudienceFilter + ' 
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
' + @moduleAudienceFilter + ' 
group by Module_Audiences.User_Id
'

SET @ModuleAssesmentResultQuery  = N'
select 
Module_Audiences.User_Id,'
+ IIF(@fetchTotalUserCount = 1 , 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
case when COUNT(case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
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
' + @moduleAudienceFilter + ' 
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
			case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) then Module_Activities_Mapping.Activity_Id else null end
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

IF @orderBy = 'UserName' or @orderBy = 'UserId' or @orderBy = 'Email' or @orderBy = 'MobileNumber' or @UdfSummaryColumnName like '%' + @orderBy + '%' or @ManagerColumnName like '%' + @orderBy + '%'
BEGIN

		IF @orderBy = 'UserName'
		BEGIN
			SET @orderBy = '(First_Name + '' '' + Last_Name)'
		END
		ELSE IF @orderBy = 'UserId'
		BEGIN
			SET @orderBy = 'User_Name'
		END
		ELSE IF @orderBy = 'MobileNumber'
		BEGIN
			SET @orderBy = 'Mobile_Number'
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

DECLARE @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]')
DECLARE @aliasUserId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserId','[User Id]')
DECLARE @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Name]')
DECLARE @aliasMobileNumber varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'MobileNumber','[Mobile Number]')
DECLARE @aliasModuleCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleCount','[Module Count]')
DECLARE @aliasSkillCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillCount','[Skill Count]')
DECLARE @aliasParticipationCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ParticipationCount','[Participation Count]')
DECLARE @aliasCompletionCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionCount','[Completion Count]')
DECLARE @aliasAvgCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AvgCompletionPercentage','[Avg Completion Percentage]')
DECLARE @aliasCompletionRatio varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionRatio','[Completion Ratio]')
DECLARE @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assesment Count]')
DECLARE @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
DECLARE @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score]')
DECLARE @aliasAssesmentResult varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentResult','[Assesment Result]')

SET @Query = N'
SELECT  
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as DbId,','') + '
User_Name as ' + @aliasUserId + ',(First_Name + '' '' + Last_Name) as ' + @aliasUserName + ',Email,Mobile_Number as ' + @aliasMobileNumber + ',ModuleCount as ' + @aliasModuleCount 
+ IIF(@fetchTotalUserCount = 1 , ',#tblPaginatedUserIds.TotalCount as ' + @aliasTotalCount ,'') 
+ IIF(@fetchSkillCount = 1, ',SkillCount as ' + @aliasSkillCount,'') 
+ IIF(@fetchParticipationDetails = 1 , ',ParticipationCount as ' + @aliasParticipationCount,'') 
+
case when @fetchCompletionDetails = 1 then
',' +
'
CompletionCount as ' + @aliasCompletionCount + ',
AvgCompletionPercentage as ' + @aliasAvgCompletionPercentage + ',
CompletionRatio as ' + @aliasCompletionRatio
else
''
end
+
case when @fetchAssesmentDetail = 1 then
',' +
'AssesmentCount as ' + @aliasAssesmentCount + ',
PassCount as ' + @aliasPassCount + ',
AverageScore as ' + @aliasAverageScore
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

-- New procedure for learner module analytics DIS-3404
CREATE OR ALTER  	PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
	@fetchIltDetails BIT
AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds


DECLARE @Query AS NVARCHAR(MAX)
DECLARE @iltDetailsQuery NVARCHAR(MAX) = ''
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = ''
DECLARE @batchDetailsQuery NVARCHAR(MAX) = ''
DECLARE @sessionDetailsQuery NVARCHAR(MAX) = ''
DECLARE @OrderByQuery AS NVARCHAR(MAX) = ''

DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)

DECLARE @ManagerColumnName AS NVARCHAR(MAX)
DECLARE @ManagerTableColumns AS NVARCHAR(MAX)
DECLARE @SelectColumns NVARCHAR(MAX) 

DECLARE @enableSessionsForBatches BIT
DECLARE @externalTrainingEnabled BIT

declare @aliasTotalCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TotalCount','[Total Count]') 
declare @aliasUserName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserName','[User Id]') 
DECLARE @aliasMobileNumber varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'MobileNumber','[Mobile Number]')
declare @aliasUserDisplayName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'UserDisplayName','[User Name]') 
declare @aliasModuleName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleName','[Module Name]') 
declare @aliasModuleType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleType','[Module Type]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[Module Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Published On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[Program Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[Skill Name]')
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
Estimated_Duration DECIMAL(18,2),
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

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
TotalCount INT
)

insert into #tblFilteredUserIds
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId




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
END



SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Users.User_Id as UserId,','') + '
User_Name as ' + @aliasUserName + ',
(First_Name + '' '' + Last_Name) as ' + @aliasUserDisplayName + ',
Email,
Mobile_Number as ' + @aliasMobileNumber + ',
' + IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, 'Partner_Id as PartnerId,','') + 'Estimated_Duration as ' + @aliasEstimatedDuration + ',Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',','') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Enrollment_Type as EnrollmentType,','') + '
(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ',
(
	case when (Is_Complete = 1 and Completion_Percentage > 0)
	then ''Completed''
	when (Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100)
	then ''In Progress''
	else
	''Not Started''
	end
) 
as ' + @aliasModuleStatus + ',
Completion_Percentage as ' + @aliasCompletionPercentage + ',
' + IIF(ISNULL(@isReport,0) = 0, 'Module_LessonId as ModuleLessonId,','') + '
Published_On as ' + @aliasPublishedOn + ',
' + IIF(@fetchActivityAnalytics = 1, 'Started_On as ' + @aliasStartedOn + ',Time_Spent as ' + @aliasTimeSpent + ',','') + '
Completed_On as ' + @aliasCompletedOn + ',
' + IIF(ISNULL(@isReport,0) = 0, 'Is_Complete as ' + @aliasIsComplete + ',','case when Is_Complete = 1 then ''Yes'' else ''No'' end as ' + @aliasIsComplete + ',') + '
' + IIF(ISNULL(@isReport,0) = 0, 'Programs.Program_Id as ProgramId,','') + '
Program_Name as ' + @aliasProgramName + ',
' + IIF(ISNULL(@isReport,0) = 0, 'Skills.Skill_Id as SkillId,','') + '
Skill_Name as ' + @aliasSkillName + '
' + IIF(@fetchAssesmentDetail = 1, ',AssesmentCount as ' + @aliasAssesmentCount + ',PassCount as ' + @aliasPassCount + ',AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ',AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ',Attendance,Comments,PreRead as ' + @aliasPreRead + ',InclassMaterial as ' + @aliasInclassMaterial + ',PostRead as ' + @aliasPostRead + ',Survey,Batch_Name as ' + @aliasBatchName + ',Batch_Start_Date as ' + @aliasBatchStartDate + ',Batch_End_Date as ' + @aliasBatchEndDate + ',Instructors','') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ',ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ',TotalSessions as ' + @aliasTotalSessions + ',SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ',' + @UdfSummaryColumnName,'') + '
' + IIF(@ManagerColumnName is not null, ',' + @ManagerColumnName,'') + '
'

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	TotalSessions,
	case when TotalSessions is null
	then
		case 
		when Participation_Log is not null and Participation_Log <> '''' 
		then 
			case when JSON_VALUE(Participation_Log,''$.attendance'') = 0 then ''Present'' else ''Absent'' end
		else 
			null 
		end
	else
		case 
		when Participation_Log is not null and Participation_Log <> '''' 
		then 
			case 
			when 
				exists
				(
					select 1 from OPENJSON(Participation_Log,''$.sessionParticipationLog'')
					with
					(
						attendance int ''$.attendance''
					)
					where attendance = 0
				)
			then 
				''Present'' 
			else 
				''Absent''
			end
		else 
			null 
		end
	end
	as attendance,
	case when TotalSessions is null
	then
		case 
		when Participation_Log is not null and Participation_Log <> '''' 
		then 
			JSON_VALUE(Participation_Log,''$.comments'')
		else 
			null 
		end
	else
		case 
		when Participation_Log is not null and Participation_Log <> '''' 
		then 
		(
			select STRING_AGG(NULLIF(comments,''''),'','') from OPENJSON(Participation_Log,''$.sessionParticipationLog'')
			with
			(
				comments NVARCHAR(1000) ''$.comments''
			)
		)
		else 
			null 
		end
	end
	as comments,
	case when TotalSessions is not null
	then
		case 
		when Participation_Log is not null and Participation_Log <> '''' 
		then 
		(
			select COUNT(1) from OPENJSON(Participation_Log,''$.sessionParticipationLog'')
			with
			(
				attendance int ''$.attendance''
			)
			where attendance = 0
		)
		else 
			null 
		end
	end
	as SessionsAttended,
	case when  Modules.Module_Type = 4
	then
		case when Module_Metadata is not null and Module_Metadata <> ''''
		then 
			case when ISNULL(JSON_VALUE(Module_Metadata,''$.surveyId''),'''') <> '''' 
			then
				case when Audience_Metadata is not null and Audience_Metadata <> '''' and ISNULL(JSON_VALUE(Audience_Metadata,''$.webhookResponse''),'''') <> '''' then ''Submitted''
				else ''Not Submitted''
				end
			else
				''NA''
			end
		else 
			''NA''
		end 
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
	(
		select
		COUNT(1) as TotalSessions
		from Batch_Sessions
		where 
		Audience_Metadata is not null and Audience_Metadata <> ''''
		and Module_Id = Module_Audiences.Module_Id and Batch_Id = cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int)
		group by Module_Id,Batch_Id
		union
		select null as TotalSessions
		where not exists
		(
			select
			COUNT(1) as TotalSessions
			from Batch_Sessions
			where 
			Audience_Metadata is not null and Audience_Metadata <> ''''
			and Module_Id = Module_Audiences.Module_Id and Batch_Id = cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int)
			group by Module_Id,Batch_Id
		)
	) batchSessionDetails 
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
	Batch_Name,
	Batch_Start_Date,
	Batch_End_Date,
	STRING_AGG(First_Name + '' '' + Last_Name,'','') as Instructors
	from Module_Batches
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	Audience_Metadata is not null and Audience_Metadata <> ''''
	and Module_Batches.Batch_Id = cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int)
	group by Batch_Name,Batch_Start_Date,Batch_End_Date
) batchDetails '
SET @sessionDetailsQuery = N'OUTER APPLY
(
	select
	COUNT(1) as TotalSessions
	from Batch_Sessions
	where 
	Audience_Metadata is not null and Audience_Metadata <> ''''
	and Module_Id = Module_Audiences.Module_Id and Batch_Id = cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int)
	group by Module_Id,Batch_Id
) batchSessionDetails '
END


SET @Query = N'
insert into #tblFilteredModuleAndUserIds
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
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + '
	' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
	' + case when @fetchAssesmentDetail = 1 then
	'OUTER APPLY
	(
		select
		COUNT
		(
			DISTINCT
			(
				case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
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
			',case when COUNT(case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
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
	case when @fetchActivityAnalytics = 1 then
	'OUTER APPLY
	(
		select
		MIN(Start_Time) as Started_On,
		SUM(DATEDIFF(MINUTE,Start_Time,End_Time)) as Time_Spent
		from Module_Activities_Mapping
		INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
		where Module_Id = Modules.Module_Id
	) learnerActivityAnalytics 
	'
	else
	''
	end
	+
	@iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery
	+
	case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null then
	TRIM
	('and ' FROM
		' where '
		+ IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','') 
		+ IIF(@inProgress is not null, '(Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) and','') 
		+ IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0) and','')
		+ IIF(@moduleFromDate is not null, 'Published_On > ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
		+ IIF(@moduleToDate is not null, 'Published_On < ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
	)
	else
	''
	end
	+
	' order by [' + ISNULL(@orderBy,'User_Name') + '] '  + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') + '
	OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
)a
'
EXEC(@Query)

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

SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
inner join Module_Audiences on #tblFilteredModuleAndUserIds.User_Id = Module_Audiences.User_Id  and #tblFilteredModuleAndUserIds.Module_ID = Module_Audiences.Module_Id
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@ManagerColumnName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + '
' + case when @fetchAssesmentDetail = 1 then
'OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end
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
	',case when COUNT(case when (Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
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
+ 
case when @fetchActivityAnalytics = 1 then
'OUTER APPLY
(
	select
	MIN(Start_Time) as Started_On,
	SUM(DATEDIFF(MINUTE,Start_Time,End_Time)) as Time_Spent
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Modules.Module_Id
) learnerActivityAnalytics 
'
else
''
end





set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 


EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @OrderByQuery)
END

GO


-- Below Procedure change is for including attempt count in Quiz Analytics 
-- By Amrit 

ALTER     PROCEDURE [dbo].[GetQuizAnalyticsByUser]
	@quizId int,
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblUserDetails') IS NOT NULL
--    DROP TABLE #tblUserDetails


DECLARE @Query AS NVARCHAR(MAX)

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
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants where Quiz_ID = ' + cast(@quizId as varchar(20)) + '
)
) as sourcetable
PIVOT 
(
MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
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
(
select ISNULL(MAX(Attempt_Number), 0)+1 from Quiz_Participant_Answers_Past_Attempts where Quiz_Id =' + cast(@quizId as varchar(20)) + ' and  Participant_User_Id = us.user_id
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
+
+ @ColumnName + '
from QuizScore_View as qsv
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
where qp.Participant_Status = 2 and qsv.ActivityId = ' + cast(@quizId as varchar(20)) + '
'
EXEC(@Query)
END

GO


-- Below Procedure change is for including attempt count in Quiz Analytics 
-- By Amrit 

ALTER     PROCEDURE [dbo].[GetQuizAnalyticsByUser]
	@quizId int,
	@isPaginated bit = 0,
	@offSet INT = 0,
	@rowCount INT = 0,
	@fetchParticipantAnswers bit
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblUserDetails') IS NOT NULL
--    DROP TABLE #tblUserDetails


DECLARE @Query AS NVARCHAR(MAX)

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
where Users.User_Id in
(
select Participant_User_Id from Quiz_Participants where Quiz_ID = ' + cast(@quizId as varchar(20)) + '
)
) as sourcetable
PIVOT 
(
MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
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
(
select ISNULL(MAX(Attempt_Number), 0)+1 from Quiz_Participant_Answers_Past_Attempts where Quiz_Id =' + cast(@quizId as varchar(20)) + ' and  Participant_User_Id = us.user_id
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
+
+ @ColumnName + '
from QuizScore_View as qsv
left join Quiz_Participants as qp on qsv.UserId = qp.Participant_User_Id and qsv.ActivityId = qp.Quiz_ID
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
where qp.Participant_Status = 2 and qsv.ActivityId = ' + cast(@quizId as varchar(20)) + '
'
EXEC(@Query)
END


GO

--Below Update is for the updated Classroom invite email template
--By Amrit  
UPDATE Constants_Email_Types
SET Email_Header_Text = 'Dear {{learnerFirstName}} {{learnerLastName}}<br/><br/>A new {{moduleTypeName}} titled <b>"{{classroomModuleName}}"</b> has been created under the {{skillTerminology}} - <b>"{{skillName}}"</b>. <br/><br/> Go to the module below to know more and enroll.
',Template_File_Path = 'https://heuristixapac.blob.core.windows.net/clientcontents/EmailAssets/skilltron/TemplateFiles/ClassRoomPublishNotification.html'
WHERE Email_Type_Id = 31;
GO
