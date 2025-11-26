

CREATE OR ALTER   PROCEDURE [dbo].[GetAssignmentParticipantResponses]
 @assignmentId INT,  
 @adminUserId INT  
AS  
BEGIN  
  
--DROP TABLE IF EXISTS #tblUserIds  
  
DECLARE @QuestionColumnName AS NVARCHAR(MAX)  
DECLARE @UdfColumnName AS NVARCHAR(MAX)  
DECLARE @UdfSelectColumnName AS NVARCHAR(MAX)  
DECLARE @Query AS NVARCHAR(MAX)  
DECLARE @QuestionSelectColumnName AS NVARCHAR(MAX)  
DECLARE @totalGrading DECIMAL(18,2)   
DECLARE @allowGrading BIT  
DECLARE @hasMultipleEvaluators BIT  
  
SET @allowGrading =   
(  
 select cast(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) from Assignments   
 where   
 Assignment_Id = @assignmentId and  
 Grading_Settings is not null and  
 Grading_Settings <> '' and  
 ISJSON(Grading_Settings) > 0  
)  
  
IF @allowGrading = 1  
BEGIN  
 DECLARE @evaluatorsCount INT  
 DECLARE @activityMetaInformation NVARCHAR(MAX) = (select Activity_Meta_Information from Activities where Activity_Id = @assignmentId)  
 IF @activityMetaInformation is not null and @activityMetaInformation <> '' and ISJSON(@activityMetaInformation) > 0  
 BEGIN  
  SET @evaluatorsCount =  
  (  
   select  
   COUNT(1)  
   from  
   OPENJSON(@activityMetaInformation,'$.evaluators')  
  )  
  IF @evaluatorsCount > 0  
  BEGIN  
   SET @hasMultipleEvaluators = 1  
  END  
 END  
END  
  
DECLARE @moduleId INT = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping  
      WHERE Activity_ID = @assignmentId);  
  
CREATE TABLE #tblUserIds ( UserId INT )    
  
INSERT INTO #tblUserIds    
SELECT User_Id FROM Module_Audiences WHERE Module_ID = @moduleId  
and User_Id in (SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId))    
    
IF NOT EXISTS (SELECT 1 FROM #tblUserIds)    
BEGIN    
 INSERT INTO #tblUserIds    
 SELECT User_Id FROM Module_Audiences    
 WHERE Module_Id = @moduleId;  
END  
  
SELECT @QuestionColumnName= ISNULL(@QuestionColumnName + ',','')   
       + '[' + QuestionText + ']'  
FROM   
(  
select  cast(Question_Id as varchar(128))  as QuestionText from   
Question_Collection   
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1  
  
) AS columnNames  
  
SELECT @QuestionSelectColumnName= ISNULL(@QuestionSelectColumnName + ',','')   
        + QuestionText   
FROM   
(  
select    
'MAX([' + cast(Question_Id as varchar(128))  + '])'  
+ ' AS '  
+ '[' +   
case when len(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(JSON_VALUE(value,'$.text'),'')as NVARCHAR(MAX)), ' ')) > 128  
then  
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'')as NVARCHAR(MAX)), ' ') as nvarchar(123))+' ...]'   
else   
cast(cast(ROW_NUMBER() OVER(ORDER BY Question_Id ASC) as varchar(50)) + '. ' + STRING_AGG(cast(ISNULL(REPLACE(JSON_VALUE(value,'$.text'),']',']]'),'')as NVARCHAR(MAX)), ' ') as nvarchar(128))  + ']'  
end  
as QuestionText from   
Question_Collection   
CROSS APPLY OPENJSON(Question_Collection.Question_Definition, '$.blocks') as Questions  
where Question_Context_Id = @assignmentId and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1  
group by Question_Context_Id,Question_Id  
) AS columnNames  
  
  
SELECT @UdfSelectColumnName= ISNULL(@UdfSelectColumnName + ',','')   
       + CONCAT('MAX(',QUOTENAME(Field_Name),')',' as ',QUOTENAME(Field_Name))  
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
SELECT @UdfColumnName= ISNULL(@UdfColumnName + ',','')   
       + QUOTENAME(Field_Name)  
FROM (SELECT DISTINCT Field_Name FROM Organisation_Meta_Data_Definitions) AS columnNames  
  
IF @allowGrading =  1  
BEGIN  
 SET @totalGrading =   
 (  
  select SUM(cast(maxPoint as DECIMAL(18,2))) from Assignments   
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
  ISNULL(maxPoint,'') <> '' and Assignment_Id = @assignmentId  
 )  
END  
  
SET @Query =   
N'  
select   
[User Name],  
[User Id],  
[User Status],  
[User Email],  
' + IIF(@allowGrading = 1, 'CAST(ROUND(SUM(averageGrade),2) as DECIMAL(18,2)) as [' + IIF(@hasMultipleEvaluators = 1,'Average Score','Score') + ' (out of ' + ISNULL(cast(@totalGrading as varchar(10)),'') + ')],', '') + '  
' + IIF(@allowGrading = 1 and @hasMultipleEvaluators = 1, 'CAST(ROUND(SUM(myGrade),2) as DECIMAL(18,2)) as [My Score (out of ' + ISNULL(cast(@totalGrading as varchar(10)),'') + ')],', '') + '  
' + @QuestionSelectColumnName + ',  
' + @UdfSelectColumnName + '  
from  
(  
 select   
 Question_Collection.Question_Id,  
 (First_Name + '' '' + Last_Name) as [User Name],  
 Users.User_Name as [User Id],  
 case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as [User Status],  
 Email as [User Email],  
 cast(Question_Collection.Question_Id as varchar(128))  AS QuestionText,  
 (  
  select STRING_AGG(cast(ISNULL(JSON_VALUE(value,''$.text''),'''')as NVARCHAR(MAX)),'' '')  
  from   
  OPENJSON(User_Response, ''$.blocks'')  
 )  
 AS UserResponseText,  
 Organisation_Meta_Data_Definitions.Field_Name as fieldName,  
 case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue'  
 +  
  IIF  
  (  
   @allowGrading = 1,   
   ',(  
    case when User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
    then   
     cast(JSON_VALUE(User_Response_MetaData,''$.averageGrade'') as DECIMAL(18,2))  
    end  
   ) as averageGrade'  
   +  
    IIF  
    (  
     @hasMultipleEvaluators = 1,  
     '  
     ,(  
      case when  User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
	    AND JSON_VALUE(User_Response_MetaData,''$.gradedByUserId'') = ' + cast(@adminUserId as varchar(10)) + '   
      then  
       JSON_VALUE(User_Response_MetaData,''$.grade'')  
      else  
	  Case When  User_Response_MetaData is not null and User_Response_MetaData <> '''' and ISJSON(User_Response_MetaData) > 0  
	  then
       (  
        select  
        grade  
        from  
        OPENJSON (User_Response_MetaData,''$.additionalEvaluations'')  
        WITH  
        (  
         grade DECIMAL(18,2) ''$.grade'',  
         gradedByUserId INT ''$.gradedByUserId''  
        )  
        where gradedByUserId = ' + cast(@adminUserId as varchar(10)) + '  
       )  
	   else
	   null
      end  
	end
     ) as myGrade'  
    ,'')  
   , ''  
  )  
 +  
 '  
 from Question_Collection   
 inner join Question_User_Responses on Question_Collection.Question_Id = Question_User_Responses.Question_Id  
 inner join Users on Question_User_Responses.User_Id = Users.User_Id  
 left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id  
 left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id  
 left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))  
 inner join #tblUserIds USER_IDS ON USER_IDS.UserId = Question_User_Responses.User_Id  
 where Question_Context_Id = ' + cast(@assignmentId as varchar(20)) + ' and Question_Context_Type = 2 and ISJSON(Question_Definition) = 1 and ISJSON(User_Response) = 1  
 and exists  
 (  
  select Participant_User_Id from Assignment_Participants  
  where Assignment_Id = ' + cast(@assignmentId as varchar(20)) + '   
  and Participant_User_Id = Question_User_Responses.User_Id  
  and Participant_Status = 2  
 )  
 ) as sourcetable  
PIVOT   
(  
 MAX(UserResponseText) FOR QuestionText in (' + @QuestionColumnName + ')  
) as PivotTable  
PIVOT   
(  
 MAX(fieldValue) FOR fieldName in (' + @UdfColumnName + ')  
) as PivotTable1  
group by  
[User Name],  
[User Id],  
[User Status],  
[User Email]  
'  
  
EXEC(@Query)  
  
END  
GO 
  
---- End of Script 1


/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestions]    Script Date: 7/30/2022 6:51:23 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE OR ALTER PROCEDURE [dbo].[GetScormReportByQuestions]
	@activityIds NVARCHAR(MAX),
	@adminUserId INT
AS
BEGIN

--Declare @activityIds nvarchar(max) = '97450'
--Declare @adminUserId INT = 1

--DROP TABLE if exists #tblQuestionInteractions
--DROP TABLE if exists #tblQuestionsIds
--DROP TABLE if exists #tblCompletedAnalytics
--DROP TABLE if exists #tblNotCompletedAnalytics
--DROP TABLE if exists #tblActivityIds
--DROP TABLE if exists #tblAllowedUSerIds
--DROP TABLE if exists #tblActivityStatus
--DROP TABLE if exists #tblAnalyticsIds

--IF OBJECT_ID('tempdb..#tblQuestionInteractions') IS NOT NULL
--    DROP TABLE #tblQuestionInteractions

--IF OBJECT_ID('tempdb..#tblQuestionsIds') IS NOT NULL
--    DROP TABLE #tblQuestionsIds

--IF OBJECT_ID('tempdb..#tblCompletedAnalytics') IS NOT NULL
--DROP TABLE #tblCompletedAnalytics


--IF OBJECT_ID('tempdb..#tblNotCompletedAnalytics') IS NOT NULL
--    DROP TABLE #tblNotCompletedAnalytics


CREATE TABLE #tblQuestionInteractions
(
Id INT IDENTITY(1,1),
Analytics_Id INT,
User_Id INT,
Question_Id nvarchar(MAX),
Result nvarchar(50),
Start_Time DATETIME
)

CREATE TABLE #tblActivityIds
(
  Activity_Id INT
);

CREATE TABLE #tblQuestionsIds
(
Question_Id nvarchar(MAX)
)

CREATE TABLE #tblCompletedAnalytics
(
Analytics_Id INT,
User_Id INT,
RowNumber INT
)

CREATE TABLE #tblNotCompletedAnalytics
(
Analytics_Id INT,
RowNumber INT
)
create table #tblActivityStatus
(
	AnalyticsId int,
	userId int,
	activityId int,
	completionStatus nvarchar(max),
	successStatus nvarchar(max)
)

INSERT INTO #tblActivityIds
  SELECT value from string_split(@activityIds,',');


CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

Drop table if exists #learnerActivityAnalytics
CREATE TABLE #learnerActivityAnalytics
(
	Analytics_Id INT,
	Activity_Id INT,
	User_Id INT,
	Start_Time DATETIME,
	End_Time DATETIME,
	Meta_Data NVARCHAR(MAX)
)

Create NonClustered Index NclIndx_#learnerActivityAnalytics_Activity_Id_User_Id On #learnerActivityAnalytics
(Activity_Id , User_Id)

insert into #learnerActivityAnalytics
select
Analytics_Id,
Learner_Activity_Analytics.Activity_Id,
User_Id,
Start_Time,
End_Time,
Meta_Data
from #tblActivityIds
inner join Learner_Activity_Analytics on #tblActivityIds.Activity_Id = Learner_Activity_Analytics.Activity_Id

delete from #learnerActivityAnalytics where Meta_Data is null or Meta_Data = '' or ISJSON(Meta_Data) < 1


IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_Id from #learnerActivityAnalytics
	 JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
END

Insert into #tblActivityStatus
Select Analytics_Id,User_Id, #learnerActivityAnalytics.Activity_Id, Json_Value(Meta_Data,'$.cmi.completion_status') as completionStatus, Json_Value(Meta_Data,'$.cmi.success_status') as successStatus
from #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0 

insert into #tblCompletedAnalytics
select distinct
Analytics_Id,
User_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time ASC) AS Row_Number
From #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
Inner Join #tblActivityStatus on #learnerActivityAnalytics.User_Id = #tblActivityStatus.userId and #learnerActivityAnalytics.Analytics_Id = #tblActivityStatus.AnalyticsId and
(#tblActivityStatus.completionStatus =  'completed' or #tblActivityStatus.completionStatus = 'passed' or #tblActivityStatus.successStatus = 'completed' or #tblActivityStatus.successStatus = 'passed' )


insert into #tblNotCompletedAnalytics
select distinct 
#learnerActivityAnalytics.Analytics_Id,
ROW_NUMBER() OVER (PARTITION BY #learnerActivityAnalytics.User_Id ORDER BY Start_Time DESC) AS Row_Number
from #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
inner join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
Inner Join #tblActivityStatus on #learnerActivityAnalytics.User_Id = #tblActivityStatus.userId 
Left Join #tblCompletedAnalytics on #tblCompletedAnalytics.User_Id = #tblAllowedUserIds.userId
where #tblCompletedAnalytics.User_Id is null


Create table #tblAnalyticsIds(analyticsId int)

Insert into #tblAnalyticsIds
select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
union 
select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1

insert into #tblQuestionInteractions  

select 
#learnerActivityAnalytics.Analytics_Id,
User_Id,
JSON_VALUE(value,'$.id') as id,
JSON_VALUE(value,'$.result') as result,
Start_Time
from #learnerActivityAnalytics 
inner join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
Inner Join #tblAnalyticsIds on #learnerActivityAnalytics.Analytics_Id = #tblAnalyticsIds.analyticsId
CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0 and  value is not null and value <> '' and ISJSON(value) > 0  and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or JSON_VALUE(value,'$.id') like '%_0_0')


insert into #tblQuestionsIds

select 
distinct Question_Id 
from #tblQuestionInteractions
order by Question_Id

select
'Question ' + cast(ROW_NUMBER() OVER (ORDER BY Question_Id ASC) as varchar(4)) AS Question,
(
	select COUNT(DISTINCT User_Id) from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
) as numberOfUsersAnswered,
(
	select COUNT(DISTINCT User_Id) from
	(
		select 
		User_Id,
		Result,
		ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
		from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
	)a where result = 'correct' and Row_Number = 1
) as numberAnsweredFirst,
(
	select COUNT(DISTINCT User_Id) from
	(
		select 
		User_Id,
		Result,
		ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
		from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
	)a where result = 'correct' and Row_Number > 1 and User_Id in
	(
		select User_Id from
		(
			select 
			User_Id,
			Result,
			ROW_NUMBER() OVER (PARTITION BY Question_Id,Analytics_Id ORDER BY Id ASC) AS Row_Number
			from #tblQuestionInteractions where Question_Id = #tblQuestionsIds.Question_Id
		)a where result <> 'correct' and Row_Number = 1
	)
) as numberAnsweredInSecondOrMore
from
#tblQuestionsIds 
order by Question_Id
END
GO
---- End of Script 2


/****** Object:  StoredProcedure [dbo].[GetScormReportByUser]    Script Date: 7/30/2022 6:51:35 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE OR ALTER PROCEDURE [dbo].[GetScormReportByUser]
	@activityIds NVARCHAR(MAX),
	@offset INT,
	@fetchCount INT,
	@fieldId INT,
	@fieldValue NVARCHAR(300),
	@userFilter NVARCHAR(300),
	@orderBy NVARCHAR(200),
	@orderByType NVARCHAR(200),
	@adminUserId INT,
	@isReport BIT,
	@getTotalUserCount BIT,
	@totalUserCount INT OUTPUT
AS
BEGIN

 --Declare @activityIds NVARCHAR(MAX) = '97450'
 --Declare @offset INT = 0
 --Declare @fetchCount INT = 10
 --Declare @fieldId INT
 --Declare @fieldValue NVARCHAR(300)
 --Declare @userFilter NVARCHAR(300)
 --Declare @orderBy NVARCHAR(200)
 --Declare @orderByType NVARCHAR(200)
 --Declare @adminUserId INT = 1
 --Declare @isReport BIT = 0
 --Declare @getTotalUserCount BIT = 1
 --Declare @totalUserCount INT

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

 --DROP TABLE if exists #tblActivityIds
 --DROP TABLE if exists #tblActivityUserIds
 --DROP TABLE if exists #tblAllowedUserIds
 --DROP TABLE if exists #tblFilteredUserId
 --DROP TABLE if exists #tblQuestionInteractionResults
 --DROP TABLE if exists #tblActivityStatus
 --Drop Table if exists #tblAnalyticsIds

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

Create Table #tblActivityStatus
(
	AnalyticsId int,
	userId int,
	activityId int,
	completionStatus nvarchar(max),
	successStatus nvarchar(max)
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




CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

drop table if exists #learnerActivityAnalytics
CREATE TABLE #learnerActivityAnalytics
(
	Analytics_Id INT,
	Activity_Id INT,
	User_Id INT,
	Start_Time DATETIME,
	End_Time DATETIME,
	Meta_Data NVARCHAR(MAX)
)

Create NonClustered Index NclIndx_#learnerActivityAnalytics_Activity_Id_User_Id On #learnerActivityAnalytics
(Activity_Id , User_Id)



insert into #learnerActivityAnalytics
select
Analytics_Id,
Learner_Activity_Analytics.Activity_Id,
User_Id,
Start_Time,
End_Time,
Meta_Data
from #tblActivityIds
inner join Learner_Activity_Analytics on #tblActivityIds.Activity_Id = Learner_Activity_Analytics.Activity_Id

delete from #learnerActivityAnalytics where Meta_Data is null or Meta_Data = '' or ISJSON(Meta_Data) < 1

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_Id from #learnerActivityAnalytics
	 JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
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
	distinct #learnerActivityAnalytics.User_Id,
	#learnerActivityAnalytics.ACtivity_Id
	from #learnerActivityAnalytics
	inner join User_Meta_Data on #learnerActivityAnalytics.User_Id = User_Meta_Data.User_Id
	inner join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	inner join #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
	inner join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
	where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0  and Meta_Data like '{"cmi%'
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
		 distinct #learnerActivityAnalytics.User_Id,
		#learnerActivityAnalytics.Activity_Id
		from #learnerActivityAnalytics
		JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
		inner join #tblAllowedUserIds on #learnerActivityAnalytics.User_Id = #tblAllowedUserIds.userId
		where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0  and Meta_Data like '{"cmi%' 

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

Insert into #tblActivityStatus
Select Analytics_Id,#learnerActivityAnalytics.User_Id, #learnerActivityAnalytics.Activity_Id, Json_Value(Meta_Data,'$.cmi.completion_status') as completionStatus, Json_Value(Meta_Data,'$.cmi.success_status') as successStatus
from #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblUserIds on #learnerActivityAnalytics.User_Id = #tblUserIds.User_Id
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0 


insert into #tblCompletedAnalytics
select distinct
Analytics_Id,
#learnerActivityAnalytics.User_Id,
#learnerActivityAnalytics.activity_Id,
ROW_NUMBER() OVER (PARTITION BY #learnerActivityAnalytics.User_Id,#learnerActivityAnalytics.activity_Id ORDER BY Start_Time ASC) AS Row_Number
from #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblUserIds on #learnerActivityAnalytics.User_Id = #tblUserIds.User_Id
Inner Join #tblActivityStatus on #learnerActivityAnalytics.User_Id = #tblActivityStatus.userId and #learnerActivityAnalytics.Analytics_Id = #tblActivityStatus.AnalyticsId
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0  and Meta_Data like '{"cmi%'
and (#tblActivityStatus.completionStatus =  'completed' or #tblActivityStatus.successStatus = 'passed')


insert into #tblNotCompletedAnalytics
select distinct
Analytics_Id,
#learnerActivityAnalytics.activity_Id,
ROW_NUMBER() OVER (PARTITION BY #learnerActivityAnalytics.User_Id,#learnerActivityAnalytics.activity_Id ORDER BY Start_Time DESC) AS Row_Number
from #learnerActivityAnalytics 
JOIN #tblActivityIds on #learnerActivityAnalytics.Activity_Id = #tblActivityIds.Activity_Id
Inner Join #tblUserIds on #learnerActivityAnalytics.User_Id = #tblUserIds.User_Id
Inner Join #tblActivityStatus on #learnerActivityAnalytics.User_Id = #tblActivityStatus.userId and #learnerActivityAnalytics.Analytics_Id = #tblActivityStatus.AnalyticsId
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0  and Meta_Data like '{"cmi%'
and (#tblActivityStatus.completionStatus !=  'completed' or #tblActivityStatus.successStatus != 'passed')

Create table #tblAnalyticsIds(analyticsId int)

Insert into #tblAnalyticsIds
select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
union 
select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1


insert into #tblScormDetails 
select
#learnerActivityAnalytics.User_Id,
#learnerActivityAnalytics.Activity_Id,
JSON_VALUE(#learnerActivityAnalytics.Meta_Data,'$.cmi.completion_status') as completionstatus,
JSON_VALUE(#learnerActivityAnalytics.Meta_Data,'$.cmi.success_status') as successStatus,
JSON_VALUE(#learnerActivityAnalytics.Meta_Data,'$.cmi.score.raw') as rawScore,
JSON_VALUE(#learnerActivityAnalytics.Meta_Data,'$.cmi.score.max') as maxScore,
#learnerActivityAnalytics.Start_Time,
#learnerActivityAnalytics.End_Time,
JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as contentLanguage
from #learnerActivityAnalytics 
INNER JOIN Module_Activities_Mapping as mam on #learnerActivityAnalytics.Activity_Id = mam.Activity_ID
Inner Join #tblAnalyticsIds on #learnerActivityAnalytics.Analytics_Id = #tblAnalyticsIds.analyticsId
where #learnerActivityAnalytics.Meta_Data is not null and #learnerActivityAnalytics.Meta_Data <> '' and ISJSON(#learnerActivityAnalytics.Meta_Data) > 0


insert into #tblQuestionInteractions  

select 
#learnerActivityAnalytics.User_Id,
ActivitY_ID,
case when ISJSON(value) > 0 then JSON_VALUE(value,'$.id') end as id,
case when ISJSON(value) > 0 then JSON_VALUE(value,'$.result') end as result
from #learnerActivityAnalytics 
Inner Join #tblAnalyticsIds on #learnerActivityAnalytics.Analytics_Id = #tblAnalyticsIds.analyticsId
Inner Join #tblFilteredUserId on #learnerActivityAnalytics.User_Id = #tblFilteredUserId.User_Id
CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
where Meta_Data is not null and Meta_Data <> '' and ISJSON(Meta_Data) > 0
and value is not null and value <> '' and ISJSON(value) > 0
and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or case when ISJSON(value) > 0 then JSON_VALUE(value,'$.id') end like '%_0_0')



DECLARE @udfSummaryColumnWithAlias NVARCHAR(MAX);

SELECT @udfSummaryColumnWithAlias = ISNULL(@udfSummaryColumnWithAlias + ',','')
+ columnName
FROM (SELECT Field_Id, CASE WHEN Field_Type = 'String' THEN 'Field_Value_' 
+ cast(Field_ID AS VARCHAR(10)) ELSE 'List_Item_Value_' + cast(Field_ID AS VARCHAR(10)) END 
+ ' as [' + REPLACE(Field_Name,' ','_') + ']' 
AS columnName 
FROM Organisation_Meta_Data_Definitions) AS columnNames

SET @Query = 
N'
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
) as ' + case when @isReport = 0 then 'score' else '[Score]' end + ','
+ @udfSummaryColumnWithAlias + '
from 
Users 
inner join #tblActivityUserIds on #tblActivityUserIds.User_Id =  Users.User_Id 
LEFT JOIN UDF_Summary on Users.User_Id = UDF_Summary.User_Id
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

EXEC (@query )

END
GO
---- End of Script 3


IF NOT EXISTS(Select User_Role_Permission_Id From Constants_Role_Permissions where User_Role_Permission_Id in (33,34,35,36,37))
BEGIN
    SET IDENTITY_INSERT Constants_Role_Permissions ON
    Insert Into Constants_Role_Permissions(User_Role_Permission_Id,User_Role_Permission_Name, User_Role_Permission_Segment,User_Role_Permission_Level,User_Role_Permission_Context_Id,Locale_Settings) 
    Values 
    (
        33,
        'Create a Standard {term_journey_1}',
        'Corporate',
        'Product',
        1,
        '{"User_Role_Permission_Name": {"bh-ind": "Tambahkan {term_journey_1*}","th": ""}}'
    ), 
    (
        34,
        'Configure and Sequence',
        'Corporate',
        'Product',
        1,
        '{"User_Role_Permission_Name": {"bh-ind": "Tambahkan {term_journey_1*}","th": ""}}'
    ),
    (
        35,
        'Manage {term_learner_n}',
        'Corporate',
        'Product',
        1,
        '{"User_Role_Permission_Name": {"bh-ind": "Tambahkan {term_journey_1*}","th": ""}}'
    ),
    (
        36,
        'View or Download Analytics',
        'Corporate',
        'Product',
        1,
        '{"User_Role_Permission_Name": {"bh-ind": "Tambahkan {term_journey_1*}","th": ""}}'
    ),
    (
        37,
        'Delete',
        'Corporate',
        'Product',
        1,
        '{"User_Role_Permission_Name": {"bh-ind": "Tambahkan {term_journey_1*}","th": ""}}'
    )

    SET IDENTITY_INSERT Constants_Role_Permissions OFF

END
GO

Drop Table if exists #tblTrainers
Drop Table if exists #tblSubAdmins
Drop Table if exists #tblSuperAdmins

Create Table #tblTrainers (UserId INT)
Create Table #tblSubAdmins (UserId INT)
Create Table #tblSuperAdmins (UserId INT)

Insert Into #tblTrainers
Select User_Id From users Where user_Contexts = '[1]' or User_Contexts = '[1,2]'

Insert Into #tblSuperAdmins
Select User_Id from users 
LEFT JOIN Admin_User_Data_Access_Restrictions on Users.User_Id = Admin_User_Data_Access_Restrictions.Admin_User_Id
Where user_Contexts LIKE '%3%' AND User_Contexts LIKE '%1%' AND Admin_User_Data_Access_Restrictions.Admin_User_Id IS NULL
Order by user_Id

Insert Into #tblSubAdmins
Select User_Id From Users
Inner Join Admin_User_Data_Access_Restrictions on Users.User_Id = Admin_User_Data_Access_Restrictions.Admin_User_Id
Where user_Contexts LIKE '%3%' AND User_Contexts LIKE '%1%'

Insert Into User_Product_Permissions(User_Id, User_Role_Permission_Id,Updated_On)
Select UserId,33,GETUTCDATE() from #tblTrainers where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 33)
union all
Select UserId,33,GETUTCDATE() from #tblSuperAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 33)
union all
Select UserId,33,GETUTCDATE() from #tblSubAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 33)

Insert Into User_Product_Permissions(User_Id, User_Role_Permission_Id,Updated_On)
Select UserId,34,GETUTCDATE() from #tblSuperAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 34)

Insert Into User_Product_Permissions(User_Id, User_Role_Permission_Id,Updated_On)
Select UserId,35,GETUTCDATE() from #tblSuperAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 35)
union all
Select UserId,35,GETUTCDATE() from #tblSubAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 35)

Insert Into User_Product_Permissions(User_Id, User_Role_Permission_Id,Updated_On)
Select UserId,36,GETUTCDATE() from #tblSuperAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 36)
union all
Select UserId,36,GETUTCDATE() from #tblSubAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 36)

Insert Into User_Product_Permissions(User_Id, User_Role_Permission_Id,Updated_On)
Select UserId,37,GETUTCDATE() from #tblSuperAdmins where UserId not in (Select User_Id from User_Product_Permissions where User_Role_Permission_Id = 37)
GO
---- End of Script 4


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
	For all users in a module
	*/

  DECLARE @tblModuleActivityIds TABLE(Activity_Id INT, Is_Mandatory BIT,groupId varchar(100));
  INSERT INTO @tblModuleActivityIds
  SELECT      MAP.Activity_ID, ACT.Is_Mandatory,JSON_VALUE(Mapping_Meta_Data,'$.groupId') as groupId
  FROM        Module_Activities_Mapping MAP
  INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
  WHERE       MAP.Module_ID = @ModuleId;

  DECLARE @TotalActivitiesCount INT = 0;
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
		Activities_Total_Time_Spent_Mins INT,
		Recent_Activity_Completed_On DATETIME NULL,
		Completed_Activities_Count INT,
		Completed_Mandatory_Activities_Count INT
	)
	INSERT INTO @UserActivitiesCompletionMetrics
	SELECT DISTINCT MA.User_ID,
		   ISNULL(ACT_ACCESS_DATA.Accessed_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_DATA.Activities_Total_Time_Spent_Mins, 0),
		   ACT_COMP_DATA.Recent_Activity_Completed_On,
		   ISNULL(ACT_COMP_DATA.Completed_Activities_Count, 0),
		   ISNULL(ACT_COMP_DATA.Completed_Mandatory_Activities_Count, 0)
	FROM   Module_Audiences MA
	LEFT OUTER JOIN (
	  	  SELECT      COMP.User_Id, 
	              	  MAX(COMP.Completed_On) AS Recent_Activity_Completed_On,
				  	  COUNT(IDS.groupId) AS Completed_Activities_Count,
				  	  SUM (CASE WHEN IDS.Is_Mandatory = 1 THEN 1 ELSE 0 END) AS Completed_Mandatory_Activities_Count
	  	  FROM        Learner_Activity_Completion COMP
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	  	  WHERE       COMP.Is_Complete = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	  	  GROUP BY    COMP.User_Id
	) ACT_COMP_DATA ON MA.User_Id = ACT_COMP_DATA.User_id
	LEFT OUTER JOIN (
	  	  SELECT      ANALS.User_Id, 
				  	  COUNT (DISTINCT IDS.groupId) AS Accessed_Activities_Count,
					  CASE WHEN (SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) = 0)
					  THEN 1 ELSE SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) END AS Activities_Total_Time_Spent_Mins
	  	  FROM        Learner_Activity_Analytics ANALS
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = ANALS.Activity_Id
	      WHERE       (@UserId IS NULL OR ANALS.User_Id = @UserId)
	  	  GROUP BY    ANALS.User_Id
	) ACT_ACCESS_DATA ON MA.User_Id = ACT_ACCESS_DATA.User_Id 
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

	-- Update all MOdule_Audience Records
	-- Use @UserActivitiesCompletionMetrics to update Module_Audiences records
	UPDATE Module_Audiences
	SET    Module_Audiences.Completion_Percentage = (
				CASE 
					WHEN (ACT.Completed_Activities_Count > 0 AND @MandatoryActivitiesCount > 0) THEN 
						CASE WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count
						THEN
							100
						ELSE
							100 * (CAST (ACT.Completed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)
						END
					WHEN ACT.Completed_Activities_Count > 0 
						THEN
							100 * (CAST (ACT.Completed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)					
					WHEN ACT.Accessed_Activities_Count > 0 
						THEN -- Each accessed activity gets 50% completion
							50 * (CAST (ACT.Accessed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)
					ELSE 0
				END
	  	   ),
       	   Module_Audiences.Is_Complete = (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count THEN 1 ELSE 0
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN 1 ELSE 0
						END
				END
	  	   ),
		   Module_Audiences.Cumulative_Time_Spent = ACT.Activities_Total_Time_Spent_Mins,
	  	   Updated_On = GETUTCDATE()
	FROM   Module_Audiences
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Module_Audiences.User_Id
	WHERE  Module_Audiences.Module_Id = @ModuleId
	AND    (@UserId IS NULL OR Module_Audiences.User_Id = @UserId);

	-- Update Completed_On based on Is_Complete, in Module_Audiences
	UPDATE Module_Audiences
	SET    Module_Audiences.Completed_On = (
				CASE 
					WHEN Is_Complete = 1 THEN ACT.Recent_Activity_Completed_On
					ELSE NULL
				END
	  	   )
	FROM   Module_Audiences
	INNER JOIN @UserActivitiesCompletionMetrics ACT ON ACT.User_ID = Module_Audiences.User_Id
	WHERE  Module_Audiences.Module_Id = @ModuleId
	AND    (@UserId IS NULL OR Module_Audiences.User_Id = @UserId);

  END

  ELSE
  BEGIN

	-- Update all MOdule_Audience Records
	UPDATE Module_Audiences
	SET    Completion_Percentage = 0,
		   Is_Complete = 0,
		   Completed_On = NULL,
		   Cumulative_Time_Spent = 0,
		   Updated_On = GETUTCDATE()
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
---- End of Script 5
