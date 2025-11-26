

CREATE OR ALTER   PROCEDURE [dbo].[GetDocumentAnalyticsByUser]
  @activityIds NVARCHAR(MAX),
  @adminUserId INT,
  @offset INT = 0,
  @rowCount INT = 0,
 @totalUserCount INT = 0 OUTPUT
AS
BEGIN

DECLARE @UdfColumnName AS NVARCHAR(MAX);
DECLARE @Query AS NVARCHAR(MAX)

CREATE TABLE #tblActivityIds
(
  Activity_ID INT
);

CREATE TABLE #analyticDetails
(
  userId INT,
  userName NVARCHAR(200),
  firstName NVARCHAR(200),
  lastName NVARCHAR(200),
  userStatus INT,
  viewedPageCount INT,
  endDate DATETIME,
  completedOn DATETIME,
  mappingMetaData NVARCHAR(MAX),
  activityId INT
);

INSERT INTO #tblActivityIds
   SELECT VALUE from string_split(@activityIds,',');

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

CREATE TABLE #tblUserIds 
( 
	UserId INT 
);

CREATE TABLE #tblActivityUsers
(
  Activity_ID INT,
  User_Id INT
);


INSERT INTO #tblActivityUsers
Select Distinct #tblActivityIds.Activity_ID,User_ID from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID
JOIN #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId

INSERT INTO #tblUserIds
Select Distinct User_ID from #tblActivityUsers

IF NOT EXISTS (SELECT 1 FROM #tblUserIds)  
BEGIN  
	INSERT INTO #tblActivityUsers
	Select Distinct #tblActivityIds.Activity_ID,User_ID from Learner_Activity_Analytics
	JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID

	INSERT INTO #tblUserIds
	Select Distinct User_ID from #tblActivityUsers
END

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

INSERT INTO #analyticDetails
Select u.user_Id as userId,
u.User_Name as userName,
u.First_Name as firstName,
u.Last_Name as lastName,
u.User_Status as userStatus,
(
	select COUNT(distinct [key]) from
	(
		select [key]
		from Learner_Activity_Analytics 
		inner join #tblActivityIds
		on #tblActivityIds.Activity_ID = Learner_Activity_Analytics.Activity_Id
		JOIN #tblUserDetails u on u.User_Id = Learner_Activity_Analytics.User_Id
		CROSS APPLY 
		(
			select
			[key]
			from
			OPENJSON(Meta_data)
			where value > 0
		)
		as pageViews
		where Learner_Activity_Analytics.Activity_Id = actUsers.Activity_Id and Learner_Activity_Analytics.User_Id = u.User_Id and Meta_data is not null and Meta_data <> '' and ISJSON(Meta_data) > 0
	)a
) as viewedPageCount,
(
	select max(End_Time)
	from Learner_Activity_Analytics 
	where Activity_Id = actUsers.Activity_Id and User_Id = u.User_Id 
) as endDate,
lac.Completed_On as completedOn,
mam.Mapping_Meta_Data as mappingMetaData,
actUsers.Activity_Id as activityId
from #tblActivityUsers actUsers
JOIN Module_Activities_Mapping mam on actUsers.Activity_Id = mam.Activity_ID
LEFT JOIN Learner_Activity_Completion lac on actUsers.Activity_Id = lac.Activity_Id AND actUsers.User_Id = lac.User_Id
JOIN #tblUserDetails u on actUsers.User_Id = u.User_Id
JOIN #tblActivityIds on actUsers.Activity_Id = #tblActivityIds.Activity_ID		
group by u.User_Id,u.User_Name,u.First_Name,u.Last_Name,u.User_Status,mam.Mapping_Meta_Data,actUsers.Activity_Id,lac.Completed_On

		
SET @totalUserCount = (Select count(*) from #analyticDetails)

IF(@rowCount > 0)
BEGIN
SET @Query =
N'
Select 
userId,
userName,
firstName,
lastName,
firstName +''''+ lastName as userFullName,
userStatus,
viewedPageCount,
endDate,
completedOn,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id
ORDER BY CONCAT(firstName,'' '',lastName)
OFFSET '+ (cast(@offset as varchar(10))) +
' Rows FETCH NEXT '+ (cast(@rowCount as varchar(10))) +' ROWS ONLY'

EXEC(@Query)

END
ELSE
BEGIN
SET @Query =
N'
Select 
userId,
userName,
firstName,
firstName +''''+ lastName as userFullName,
lastName,
userStatus,
viewedPageCount,
endDate,
completedOn,
mappingMetaData,
activityId,
'+ @ColumnName + '
from #analyticDetails ad
join #tblUserDetails u on ad.userId = u.User_Id'

EXEC(@Query)
END
END
GO


CREATE OR ALTER       PROCEDURE GetScormReportByUser
	@activityIds NVARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fieldId INT,
	@fieldValue NVARCHAR(300),
	@userFilter NVARCHAR(300),
	@orderBy NVARCHAR(200),
	@orderByType NVARCHAR(200),
	@isReport BIT,
	@getTotalUserCount BIT,
	@totalUserCount INT OUTPUT
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL
--    DROP TABLE #tblUserIds

--IF OBJECT_ID('tempdb..#tblFilteredUserIds') IS NOT NULL
--    DROP TABLE #tblFilteredUserIds

--IF OBJECT_ID('tempdb..#tblUserCount') IS NOT NULL
--    DROP TABLE #tblUserCount

--IF OBJECT_ID('tempdb..#tblScormDetails') IS NOT NULL
--    DROP TABLE #tblScormDetails


--IF OBJECT_ID('tempdb..#tblQuestionInteractions') IS NOT NULL
--    DROP TABLE #tblQuestionInteractions

--IF OBJECT_ID('tempdb..#tblCompletedAnalytics') IS NOT NULL
--    DROP TABLE #tblCompletedAnalytics


--IF OBJECT_ID('tempdb..#tblNotCompletedAnalytics') IS NOT NULL
--    DROP TABLE #tblNotCompletedAnalytics

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @TotalCountQuery AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

DECLARE @OrderByUsers AS NVARCHAR(MAX)
DECLARE @OrderByResult AS NVARCHAR(MAX)
DECLARE @offsetUsers INT
DECLARE @fetchCountUsers INT


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(FieldName)
FROM (SELECT DISTINCT Field_Id as FieldName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblActivityIds
(
  Activity_Id INT
);

CREATE TABLE #tblUserIds
(
	User_Id INT
)

CREATE TABLE #tblUserCount
(
	UserCount INT
)

CREATE TABLE #tblActivityUserIds
(
	User_Id INT,
	Activity_Id INT
)


CREATE TABLE #tblCompletedAnalytics
(
Analytics_Id INT,
User_Id INT,
activityId INT,
RowNumber INT
)

CREATE TABLE #tblNotCompletedAnalytics
(
Analytics_Id INT,
activityId INT,
RowNumber INT
)

CREATE TABLE #tblScormDetails
(
User_Id INT,
activityId INT,
CompletionStatus nvarchar(50),
SuccessStatus nvarchar(50),
RawScore DECIMAL(5,2),
--MinScore DECIMAL(5,2),
MaxScore DECIMAL(5,2),
StartTime DATETIME,
EndTime DATETIME,
contentLanguage nvarchar(50)
)

CREATE TABLE #tblQuestionInteractions
(
User_Id INT,
Activity_Id INT,
Question_Id nvarchar(MAX),
Result nvarchar(50)
)

INSERT INTO #tblActivityIds
  SELECT value from string_split(@activityIds,',');

IF  @isReport = 1 
BEGIN
	SET @offset = null
	SET @fetchCount = null
END



IF @orderBy is not null and @orderBy in ('[quizResult]','[score]')
BEGIN
	SET @OrderByResult = 'cast(left(' + @orderBy + ',charindex(''/'', ' + @orderBy + ')-1 ) as decimal)'
END
ELSE
BEGIN
	SET @OrderByResult = @orderBy
END



IF @fieldId is not null or @orderBy not in ('[userName]','[userDisplayName]','[userStatus]','[startDate]','[endDate]','[quizResult]','[isCompleted]','[score]')
BEGIN
	SET @OrderByUsers = @orderBy
	SET @offsetUsers = @offset
	SET @fetchCountUsers = @fetchCount
	
	CREATE TABLE #tblFilteredUserIds
	(
		User_Id INT
	)

	
	insert into #tblActivityUserIds 

	select 
	distinct Learner_Activity_Analytics.User_Id,
	Learner_Activity_Analytics.ACtivity_Id
	from Learner_Activity_Analytics
	inner join User_Meta_Data on Learner_Activity_Analytics.User_Id = User_Meta_Data.User_Id
	inner join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	inner join #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
	where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0
	and  (@fieldId  is null or (User_Meta_Data.Field_Id = ISNULL(@fieldId,User_Meta_Data.Field_Id) and 
	(
		@fieldValue is null 
		or 
		Field_Value like case when Field_Type = 'String' then '%' + @fieldValue + '%' else @fieldValue end
	)
	))


	insert into #tblFilteredUserIds
	select User_Id from #tblActivityUserIds





	SET @Query = 
	N'
	select UserId from
	(
		select 
		Users.User_Id as UserId,
		User_Name as userName,
		User_Status as userStatus,
		(ISNULL(First_Name,'') + ISNULL(Last_Name,'')) as userDisplayName,
		Organisation_Meta_Data_Definitions.Field_Id as fieldName,
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from Users 
		inner join #tblFilteredUserIds on #tblFilteredUserIds.user_Id = Users.User_Id 
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where 
		(
			' + ISNULL('''' + @userFilter + '''','''null''') + ' = ''null''
			or
			First_Name like ''%' + ISNULL(@userFilter,'') + '%''
			or
			Last_Name like ''%' + ISNULL(@userFilter,'') + '%''
		)
	) as SourceTable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable

	order by ' + ISNULL(@OrderByUsers,'userDisplayName') + ' ' + ISNULL(@orderByType,'ASC') + '
	OFFSET ' + ISNULL(cast(@offsetUsers as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' + ISNULL(cast(@fetchCountUsers as varchar(20)),'2000000000') + ' ROWS ONLY'

	SET @TotalCountQuery = 
	N'
		select 
		COUNT(User_Id)
		from Users 
		inner join #tblFilteredUserIds on #tblFilteredUserIds.user_Id = Users.User_Id 
		where 
		(
			' + ISNULL('''' + @userFilter + '''','''null''') + ' = ''null''
			or
			First_Name like ''%' + ISNULL(@userFilter,'') + '%''
			or
			Last_Name like ''%' + ISNULL(@userFilter,'') + '%''
		)
	'
END
ELSE
BEGIN
	IF @orderBy in ('[userStatus]','[startDate]','[endDate]','[quizResult]','[isCompleted]','[score]')
	BEGIN
		SET @OrderByUsers = '(ISNULL(First_Name,'''') + ISNULL(Last_Name,''''))'
	END
	ELSE
	BEGIN
		IF @orderBy = '[userDisplayName]'
		BEGIN
			SET @OrderByUsers = '(ISNULL(First_Name,'''') + ISNULL(Last_Name,''''))'
		END
		ELSE IF @orderBy = '[userName]'
		BEGIN
			SET @OrderByUsers = '[User_Name]'
		END
		SET @offsetUsers = @offset
		SET @fetchCountUsers = @fetchCount
	END
	
	CREATE TABLE #tblFilteredUserId
	(
		User_Id INT
	)


	insert into #tblActivityUserIds 
	select 
		distinct Learner_Activity_Analytics.User_Id,
		Learner_Activity_Analytics.Activity_Id
		from Learner_Activity_Analytics
		JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
		where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0


	insert into #tblFilteredUserId
	select User_Id from #tblActivityUserIds

	SET @Query = 
	N'
	select 
	Users.User_Id as UserId
	from Users 
	inner join #tblFilteredUserId on #tblFilteredUserId.user_Id = Users.User_Id 
	where  
	(
		' + ISNULL('''' + @userFilter + '''','''null''') + ' = ''null''
		or
		First_Name like ''%' + ISNULL(@userFilter,'') + '%''
		or
		Last_Name like ''%' + ISNULL(@userFilter,'') + '%''
	)
	order by ' + ISNULL(@OrderByUsers,'(ISNULL(First_Name,'''') + ISNULL(Last_Name,''''))') + ' ' + ISNULL(@orderByType,'ASC') + '
	OFFSET ' + ISNULL(cast(@offsetUsers as varchar(20)),'0') + ' ROWS 
	FETCH NEXT ' + ISNULL(cast(@fetchCountUsers as varchar(20)),'2000000000') + ' ROWS ONLY'

	SET @TotalCountQuery = 
	N'
	select 
	COUNT(Users.User_Id)
	from Users 
	inner join #tblFilteredUserId on #tblFilteredUserId.user_Id = Users.User_Id 
	where  	 
	(
		' + ISNULL('''' + @userFilter + '''','''null''') + ' = ''null''
		or
		First_Name like ''%' + ISNULL(@userFilter,'') + '%''
		or
		Last_Name like ''%' + ISNULL(@userFilter,'') + '%''
	)
	'

END

insert into #tblUserIds
EXEC(@Query)


IF @getTotalUserCount = 1 
BEGIN

	insert into #tblUserCount
	EXEC(@TotalCountQuery)

	SET @totalUserCount = (select UserCount from #tblUserCount)
END




insert into #tblCompletedAnalytics
select 
Analytics_Id,
User_Id,
Learner_Activity_Analytics.activity_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id,Learner_Activity_Analytics.activity_Id ORDER BY Start_Time ASC) AS Row_Number
from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and (JSON_VALUE(Meta_Data,'$.cmi.completion_status') in ('completed','passed') or JSON_VALUE(Meta_Data,'$.cmi.success_status') in ('completed','passed'))
and User_Id in
(
	select User_Id from #tblUserIds
)


insert into #tblNotCompletedAnalytics
select 
Analytics_Id,
Learner_Activity_Analytics.activity_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id,Learner_Activity_Analytics.activity_Id ORDER BY Start_Time DESC) AS Row_Number
from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and (JSON_VALUE(Meta_Data,'$.cmi.completion_status') not in ('completed','passed') or JSON_VALUE(Meta_Data,'$.cmi.success_status') not in ('completed','passed'))
and User_Id in
(
	select User_Id from #tblUserIds
)

insert into #tblScormDetails 
select 
Learner_Activity_Analytics.User_Id,
Learner_Activity_Analytics.Activity_Id,
JSON_VALUE(Learner_Activity_Analytics.Meta_Data,'$.cmi.completion_status') as completionstatus,
JSON_VALUE(Learner_Activity_Analytics.Meta_Data,'$.cmi.success_status') as successStatus,
JSON_VALUE(Learner_Activity_Analytics.Meta_Data,'$.cmi.score.raw') as rawScore,
--JSON_VALUE(Meta_Data,'$.cmi.score.min') as minScore,
JSON_VALUE(Learner_Activity_Analytics.Meta_Data,'$.cmi.score.max') as maxScore,
Learner_Activity_Analytics.Start_Time,
Learner_Activity_Analytics.End_Time,
JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as contentLanguage
from Learner_Activity_Analytics 
INNER JOIN Module_Activities_Mapping as mam on Learner_Activity_Analytics.Activity_Id = mam.Activity_ID
where Analytics_Id in
(
	select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
	union 
	select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1
) and ISJSON(Learner_Activity_Analytics.Meta_Data) > 0  



insert into #tblQuestionInteractions  

select 
User_Id,
ActivitY_ID,
JSON_VALUE(value,'$.id') as id,
JSON_VALUE(value,'$.result') as result
from Learner_Activity_Analytics 
CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
where Analytics_Id in
(
	select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
	union 
	select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1
) and ISJSON(Meta_Data) > 0   and  ISJSON(value) > 0 and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or JSON_VALUE(value,'$.id') like '%_0_0');


SET @ColumnName = null
SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(FieldName)
FROM (SELECT DISTINCT case when @isReport = 1 then Field_Name else cast(Field_Id as varchar(10)) end as FieldName FROM Organisation_Meta_Data_Definitions) AS columnNames


SET @Query = 
N'
select * from
(
		select 
		'
		+ case when @isReport = 0
		then
		'Users.User_Id as userId,'
		else
		''
		end
		+
		'User_Name as ' + case when @isReport = 0 then 'userName,' else '[User Id],' end +
		case when @isReport = 0
		then
		'Users.User_Status as userStatus'
		else
		'case when Users.User_Status = 1 then ''Active'' when Users.User_Status = 2 then ''Inactive'' when Users.User_Status = 3 then ''Locked'' else ''Active'' end as [User Status]'
		end
		+ ',
		(ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,'''')) as ' + case when @isReport = 0 then 'userDisplayName' else '[User Name]' end + ',
		(
			select MIN(StartTime) from #tblScormDetails 
			where User_Id = Users.User_Id and activityId = #tblActivityUserIds.activity_id
		) as ' + case when @isReport = 0 then 'startDate' else '[Start Date]' end + ',
		(
			select top(1) contentLanguage from #tblScormDetails 
			where User_Id = Users.User_Id  and activityId = #tblActivityUserIds.activity_id
		) as [Language],
		(
			case when exists
			(
				select Completed_On from Learner_Activity_Completion 
				JOIN #tblActivityIds on Learner_Activity_Completion.Activity_Id = #tblActivityIds.Activity_Id
				where User_Id = Users.User_Id and Learner_Activity_Completion.Activity_Id = #tblActivityUserIds.activity_id
			)
			then
			(
				select MAX(Completed_On) from Learner_Activity_Completion 
				JOIN #tblActivityIds on Learner_Activity_Completion.Activity_Id = #tblActivityIds.Activity_Id
				where User_Id = Users.User_Id and Learner_Activity_Completion.Activity_Id = #tblActivityUserIds.activity_id
			)
			else
			(
				select MAX(EndTime) from #tblScormDetails 
				where User_Id = Users.User_Id  and activityId = #tblActivityUserIds.activity_id
			)
			end
		) as ' + case when @isReport = 0 then 'endDate' else '[End Date]' end + ',
		(

			(
				select
				cast(COUNT(distinct Question_Id) as varchar(10))
				from #tblQuestionInteractions where User_Id = Users.User_Id and result = ''correct''  and Activity_Id = #tblActivityUserIds.activity_id
			)
			+ ''/''
			+ 
			(
				select
				cast(COUNT(distinct Question_Id) as varchar(10))
				from #tblQuestionInteractions where User_Id = Users.User_Id  and Activity_Id = #tblActivityUserIds.activity_id
			)
	
		) as ' + case when @isReport = 0 then 'quizResult' else '[Quiz Result]' end + ',
		(
			case when exists
			(
				select User_Id from #tblScormDetails where User_Id = Users.User_Id and 
				(CompletionStatus in(''completed'',''passed'') or SuccessStatus in(''completed'',''passed'')) and activityId = #tblActivityUserIds.activity_id
			)
			then
			cast(1 as bit)
			else
			cast(0 as bit)
			end
		) as ' + case when @isReport = 0 then 'isCompleted' else '[Is Completed]' end + ',
		(
			case when ISNULL
			(
				(
					select top 1 RTRIM(REPLACE(maxScore, ''.00'','' '')) from #tblScormDetails 
					where User_Id = Users.User_Id and activityId = #tblActivityUserIds.activity_id
					order by StartTime desc
				)
			,''0'') > 0 then
				(
					ISNULL
					(
						(
							select top 1 RTRIM(REPLACE(rawScore, ''.00'','' '')) from #tblScormDetails 
							where User_Id = Users.User_Id and activityId = #tblActivityUserIds.activity_id
							order by StartTime desc
						)
					,''0'')
					+ ''/''
					+
					ISNULL
					(
						(
							select top 1 RTRIM(REPLACE(maxScore, ''.00'','' '')) from #tblScormDetails 
							where User_Id = Users.User_Id and activityId = #tblActivityUserIds.activity_id
							order by StartTime desc
						)
					,''0'')
				)
			else
				(
					ISNULL
					(
						(
							select top 1 RTRIM(REPLACE(rawScore, ''.00'','' '')) from #tblScormDetails 
							where User_Id = Users.User_Id and activityId = #tblActivityUserIds.activity_id
							order by StartTime desc
						)
					,''0'')
				)
			end
		) as ' + case when @isReport = 0 then 'score' else '[Score]' end + ',
		' + case when @isReport = 1 then
		'Organisation_Meta_Data_Definitions.Field_Name as fieldName,'
		else
		'Organisation_Meta_Data_Definitions.Field_Id as fieldName,'
		end
		+ 
		'
		case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from 
		Users 
		inner join #tblActivityUserIds on #tblActivityUserIds.User_Id =  Users.User_Id
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		
) as SourceTable'

DECLARE @secondaryQuery NVARCHAR(MAX);
SET @secondaryQuery = N' PIVOT 
(
	MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
order by ' + case when @isReport = 0 then 
ISNULL(@OrderByResult,'[userDisplayName]') 
else '[User Name]' end  + ' '  + 
case when @isReport = 0 then ISNULL(@orderByType,'ASC') else 'ASC' end +
case when @isReport = 0 
then
'
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' + ISNULL(cast(@fetchCount as varchar(20)),'2000000000') + ' ROWS ONLY'
else
''
end

EXEC (@query + @secondaryQuery)



END

GO


UPDATE Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.restrictedUserFields',JSON_QUERY('[]')) WHERE Setting_Id = 42
GO


IF COL_LENGTH('Activities', 'Is_Downloadable') IS NULL
BEGIN
ALTER TABLE Activities
ADD Is_Downloadable BIT NOT NULL
CONSTRAINT defaultdownload DEFAULT CAST(0 AS BIT)
WITH VALUES
END
GO

IF COL_LENGTH('Activities_DELETED', 'Is_Downloadable') IS NULL
BEGIN
Alter Table Activities_DELETED
Add Is_Downloadable BIT
END
GO

UPDATE Activities SET Is_Downloadable = docDetail.Is_Downloadable
FROM Activities activity JOIN Document_Activity_Details docDetail on activity.Activity_ID = docDetail.Activity_Id
AND activity.Activity_Type_ID IN (1,8)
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

   UPDATE Activities SET Is_Mandatory = @isMandatory, Estimated_Duration = @estimatedDuration,
   Updated_On = GETUTCDATE() WHERE Activity_ID IN 
   (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)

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

   UPDATE Quizzes SET Is_Revealed = @isRevealed, Updated_On = GETUTCDATE()
	 WHERE Quiz_ID IN (SELECT Activity_ID from Module_Activities_Mapping where JSON_VALUE(Mapping_Meta_data,'$.groupId') = @groupId)
   END
END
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

ALTER TABLE evaluation_responses ALTER COLUMN Choice NVARCHAR(MAX);
GO


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluteesForEvaluationCategory
@userId INT,
@evaluationId INT,
@evaluationRunId INT,
@evaluationCategory INT
AS

BEGIN

select
Evaluatee_User_Id as EvaluteeUserId,
User_Name as EvaluteeUserName,
CONCAT(First_Name,' ',Last_Name) as EvaluteeName,
Profile_Pic as EvaluteeImage,
(
	select
	Evaluation_Response_Id as EvaluationResponseId,
	Evaluation_Responses.Evaluation_Id as EvaluationId,
	Evaluation_Run_Id as EvaluationRunId,
	Evaluator_User_Id as EvaluatorUserId,
	Evaluatee_User_Id as EvaluteeUserId,
	Evaluation_Responses.Evaluation_Question_Id as EvaluationQuestionId,
	Evaluation_Responses.Points,
	Evaluation_Questions.Points as TotalPoints,
	Yes_Or_No as YesOrNo,
	Choice,
	Response_Text as ResponseText,
	Evaluation_Skill_Id as SkillId
	from
	Evaluation_Responses
	inner join Evaluation_Questions on Evaluation_Responses.Evaluation_Id = Evaluation_Questions.Evaluation_Id and Evaluation_Responses.Evaluation_Question_Id = Evaluation_Questions.Evaluation_Question_Id
	where Evaluation_Responses.Evaluation_Id = @evaluationId
	and Evaluation_Run_Id = @evaluationRunId
	and Evaluator_User_Id = @userId
	and Evaluatee_User_Id = Evaluation_Audiences.Evaluatee_User_Id
	FOR JSON PATH
) as Responses
from
Evaluations
inner join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id
inner join Users on Evaluation_Audiences.Evaluatee_User_Id = Users.User_Id
where 
Evaluations.Evaluation_Id = @evaluationId and 
Evaluation_Audiences.Evaluation_Run_Id = @evaluationRunId and
Evaluator_User_Id = @userId and 
Evaluation_Type = 2
and Evaluation_Category = @evaluationCategory

END

GO


CREATE OR ALTER  PROCEDURE [dbo].[UpdateLeaderboardPointsFromSettings]
AS
BEGIN

-- Disabling trigger since trigger update is taking long time.
ALTER TABLE Leaderboard_Log DISABLE TRIGGER TrgAfterUpdate_Leaderboard_Log

-- updating Leaderboard_Log with the latest configured points.
UPDATE Leaderboard_Log SET
Points_Earned = 
ISNULL
(
(
	select 
	cast(value as DECIMAL(18,2))
	from Application_Settings 
	CROSS APPLY
	OPENJSON(Setting_Value,'$.pointsTable')
	where Setting_Id = 18 and
	CASE
	WHEN [key] =  'login' THEN 'onUserLogin'
	WHEN [key] =  'selfPacedModuleCompletion' THEN 'onSelfPacedModuleCompleted'
	WHEN [key] =  'earlySelfPacedModuleCompletion' THEN 'onearlySelfPacedModuleCompletion'
	WHEN [key] =  'maxScoreCredit' THEN 'onMaxScoreCredit'
	WHEN [key] =  'selfPacedModuleActivityCompletion' THEN 'onSelfPacedModuleActivityCompleted'
	WHEN [key] =  'classroomModuleCompletion' THEN 'onClassroomModuleCompletion'
	WHEN [key] =  'buzzPostCreation' THEN 'onBuzzPostCreated'
	WHEN [key] =  'firstLogin' THEN 'onUserFirstLogin'
	WHEN [key] =  'buzzPostCommentCreation' THEN 'onBuzzPostCommentCreated'
	WHEN [key] =  'documentActivityCompletion' THEN 'onDocumentActivityCompleted'
	WHEN [key] =  'assignmentActivityCompletion' THEN 'onAssignmentActivityCompleted'
	WHEN [key] =  'quizActivityPassCompletion' THEN 'onQuizActivityPassCompleted'
	WHEN [key] =  'quizActivityFailCompletion' THEN 'onQuizActivityFailCompleted'
	WHEN [key] =  'webLinkActivityCompletion' THEN 'onWebLinkActivityCompleted'
	WHEN [key] =  'videoActivityCompletion' THEN 'onVideoActivityCompleted'
	WHEN [key] =  'interactiveActivityCompletion' THEN 'onInteractiveActivityCompleted'
	WHEN [key] =  'youTubeActivityCompletion' THEN 'onYouTubeActivityCompleted'
	WHEN [key] =  'flashCardActivityCompletion' THEN 'onFlashCardActivityCompleted'
	WHEN [key] =  'attendLiveClass' THEN 'onAttendLiveClass'
	WHEN [key] =  'watchRecordingReplay' THEN 'onWatchRecordingReplay'
	WHEN [key] =  'attendLiveClassAndWatchRecordingReplay' THEN 'onAttendLiveClassAndWatchRecordingReplay'
	WHEN [key] =  'selfPacedModuleSurveySubmission' THEN 'onSelfPacedModuleSurveySubmitted'
	WHEN [key] =  'classroomModuleSurveySubmission' THEN 'onClassroomSurveySubmitted'
	WHEN [key] =  'artifactArticleCompletion' THEN 'onArtifactArticleCompleted'
	WHEN [key] =  'artifactVideoCompletion' THEN 'onArtifactVideoCompleted'
	END
	= Event_Identifier
)
,Points_Earned)

-- Enabling the trigger back
ALTER TABLE Leaderboard_Log ENABLE TRIGGER TrgAfterUpdate_Leaderboard_Log


-- Updating Leaderboard_Monthly_Summary table with the latest leaderboard log values
UPDATE Leaderboard_Monthly_Summary SET
Points_Earned = 
(
	select 
	SUM(Points_Earned) 
	from 
	Leaderboard_Log 
	where
	DATEPART(YEAR, Event_Date) = Year
	and DATEPART(MONTH, Event_Date) = Month
	and User_Id = Leaderboard_Monthly_Summary.User_Id
),
Skill_Aggregates = 
(
	select 
	Skill_Id as skillId,
	SUM(Points_Earned) as pointsEarned
	from 
	Leaderboard_Log 
	where
	DATEPART(YEAR, Event_Date) = Year
	and DATEPART(MONTH, Event_Date) = Month
	and User_Id = Leaderboard_Monthly_Summary.User_Id
	and Skill_Id is not null
	group by Skill_Id
	FOR JSON PATH
)

-- Updating Leaderboard table with the latest leaderboard log values
UPDATE Leaderboard SET 
Score = 
ISNULL
(
(
	select SUM(Points_Earned) from Leaderboard_Log
	where User_Id = Leaderboard.User_Id
)
,0)

END

GO


/* To prevent any potential data loss issues, you should review this script in detail before running it outside the context of the database designer.*/
IF COL_LENGTH('MOOC_Course_Catalog', 'Course_Duration') IS NULL
BEGIN
ALTER TABLE dbo.MOOC_Course_Catalog ADD
	Course_Duration int NOT NULL CONSTRAINT DF_MOOC_Course_Catalog_Course_Duration DEFAULT 0

ALTER TABLE dbo.MOOC_Course_Catalog SET (LOCK_ESCALATION = TABLE)
END
GO
