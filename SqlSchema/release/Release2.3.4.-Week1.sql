

CREATE OR ALTER PROCEDURE [dbo].[SkillScoring_ArchiveAndRecomputeRoleScore]    
@UserId INT      
AS        
BEGIN        
        
	 DECLARE @ArchivedRoleScore DECIMAL(18,2) =         
	  (SELECT Role_Fitment_Score from User_Role_Scores WHERE User_Id = @UserId);       
    
	 -- Check if record exists in User_Role_Scores_History         
	 IF EXISTS (SELECT 1 FROM User_Role_Scores_History         
		  WHERE USER_Id = @UserId AND CONVERT(DATE, Updated_On) = CONVERT(DATE, GETUTCDATE()))      
	 BEGIN        
		   -- Update User_Role_Scores_History with new values        
		   UPDATE User_Role_Scores_History         
		   SET        
		   Role_Fitment_Score = @ArchivedRoleScore,        
		   Updated_On = GETUTCDATE()        
		   WHERE  USER_Id = @UserId AND CONVERT(DATE, Updated_On) = CONVERT(DATE, GETUTCDATE())       
	 END        
	 ELSE -- Else if no User_Role_Scores_History record exists        
	 BEGIN       
		  -- INSERT INTO User_Role_Scores_History        
		  INSERT INTO [dbo].[User_Role_Scores_History]        
			   ([User_Id]        
			   ,[Role_Fitment_Score]        
			   ,[Updated_On])        
			VALUES        
			   (@UserId    
			,@ArchivedRoleScore           
			   ,GETUTCDATE())        
	 END     
		 
	 --Execute stored procedure to recompute the RoleScore    
	 EXEC SkillScoring_CheckAndUpdateRoleScoreForUser @UserId    
		
	 DECLARE @NewRoleScore DECIMAL(18,2) =     
	  (select Role_Fitment_Score from User_Role_Scores where User_Id = @userId)    
		
	 Select @ArchivedRoleScore as archivedRoleScore,@NewRoleScore as newRoleScore    
        
END 

GO


CREATE OR ALTER PROCEDURE [dbo].[SkillScoring_ArchiveAndRecomputeSkillScore]       
@UserId INT,        
@SkillId INT       
AS        
BEGIN        
        
	 DECLARE @ArchivedSkillScore DECIMAL(18,2) =         
	        (SELECT Current_Skill_Score from Skill_Users_Mapping WHERE User_Id = @UserId AND Skill_ID = @SkillId AND User_Context_Id = 2);       
		
	 DECLARE @New360AssessmentsScore DECIMAL(18,2) = 0;        
	 DECLARE @NewLearningDisciplineScore DECIMAL(18,2) = 0;        
	 DECLARE @NewLearningCuriosityScore DECIMAL(18,2) = 0;        
	 DECLARE @NewLearningEffectivenessScore DECIMAL(18,2) = 0;    
	 DECLARE @NewLearningAgilityScore DECIMAL(18,2) = 0;    
		
	 SELECT @New360AssessmentsScore = Deg_360_Assessments_Score,         
			@NewLearningDisciplineScore = Learning_Discipline_Score,         
	        @NewLearningCuriosityScore = Learning_Curiosity_Score,              
			@NewLearningEffectivenessScore = Learning_Effectiveness_Score,    
	        @NewLearningAgilityScore = Learning_Agility_Score    
	 FROM User_Skill_Scoring_Components WHERE User_Id = @UserId AND Skill_ID = @SkillId;    
		
	 -- Check if record exists in User_Skill_Scoring_History         
	 IF EXISTS (SELECT 1 FROM User_Skill_Scoring_History         
		    WHERE USER_Id = @UserId AND SKill_Id = @SkillId AND CONVERT(DATE, Updated_On) = CONVERT(DATE, GETUTCDATE()))      
	 BEGIN        
		   -- Update User_Skill_Scoring_History with new values        
		   UPDATE User_Skill_Scoring_History         
		   SET        
		   Skill_Score = @ArchivedSkillScore,    
		   Deg_360_Assessments_Score = @New360AssessmentsScore,        
		   Learning_Discipline_Score = @NewLearningDisciplineScore,        
		   Learning_Curiosity_Score = @NewLearningCuriosityScore,        
		   Learning_Effectiveness_Score = @NewLearningEffectivenessScore,        
		   Learning_Agility_Score = @NewLearningAgilityScore,        
		   Updated_On = GETUTCDATE()        
		   WHERE  USER_Id = @UserId AND SKill_Id = @SkillId AND CONVERT(DATE, Updated_On) = CONVERT(DATE, GETUTCDATE())       
	 END        
	 ELSE -- Else if no User_Skill_Scoring_History record exists        
	 BEGIN       
	       -- INSERT INTO User_Skill_Scoring_History        
		   INSERT INTO [dbo].[User_Skill_Scoring_History]        
			   ([User_Id]        
			   ,[Skill_Id]      
			   ,[Skill_Score]    
			   ,[Deg_360_Assessments_Score]        
			   ,[Learning_Discipline_Score]        
			   ,[Learning_Curiosity_Score]        
			   ,[Learning_Effectiveness_Score]        
			   ,[Learning_Agility_Score]        
			   ,[Updated_On])        
		   VALUES        
			   (@UserId        
			   ,@SkillId    
			   ,@ArchivedSkillScore    
			   ,@New360AssessmentsScore        
			   ,@NewLearningDisciplineScore        
			   ,@NewLearningCuriosityScore        
			   ,@NewLearningEffectivenessScore        
			   ,@NewLearningAgilityScore        
			   ,GETUTCDATE())        
	 END       
		 
	 --Execute stored procedure to recompute the skillScore    
	 EXEC SkillScoring_CheckAndUpdateSkillScoreForUser @UserId = @UserId,@SkillId = @SkillId    
		
	 DECLARE @NewSkillScore DECIMAL(18,2) =     
	       (select Current_Skill_Score from Skill_Users_Mapping    
		    where User_Context_Id = 2 and User_Id = @UserId and skill_Id = @SkillId)    
		
	 Select @ArchivedSkillScore as archivedSkillScore,@NewSkillScore as newSkillScore    
        
END

GO


CREATE OR ALTER  PROCEDURE [dbo].[GetDocumentAnalyticsByUser]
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

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_ID from Learner_Activity_Analytics
	JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_ID
END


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




CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants
	 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
END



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
 JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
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
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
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
JOIN #tblAllowedUserIds on Quiz_Participants_Past_Attempts.Participant_User_Id = #tblAllowedUserIds.userId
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
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
inner join #tblUserDetails as us on qsv.UserId = us.User_Id
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
where qp.Participant_Status = 2
order by (ISNULL(First_Name,'''') + '' '' + ISNULL(Last_Name,''''))
'
EXEC(@Query)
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
	@adminUserId INT,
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




CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_Id from Learner_Activity_Analytics
	 JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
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
	inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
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
		inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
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
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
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
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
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

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants
	 JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
END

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
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
where Participant_Status = 2)
END
ELSE 
BEGIn
SET @totalUserCount = (select COUNT(DISTINCT Participant_User_Id) from Quiz_Participants
JOIN #tblQuizIds on Quiz_participants.Quiz_ID = #tblQuizIds.quizId
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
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
JOIN #tblAllowedUserIds on Quiz_Participants.Participant_User_Id = #tblAllowedUserIds.userId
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
JOIN #tblAllowedUserIds on Participant_User_Id = #tblAllowedUserIds.userId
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
JOIN #tblAllowedUserIds on qsv.UserId = #tblAllowedUserIds.userId
left join UDF_Summary on us.User_Id = UDF_Summary.User_Id
where qp.Participant_Status = 2 order by us.user_name,attemptCount
'
EXEC(@Query)
END

GO


/****** Object:  UserDefinedFunction [dbo].[SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill]    Script Date: 22/11/20 7:03:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER FUNCTION [dbo].[SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill]
( @UserId INT, @SkillId INT, @EvaluationCategory INT )          
RETURNS DECIMAL(18,2)          
AS          
BEGIN          
	DECLARE @appraisalScore DECIMAL(18,2);
			
	--table for calculating guided scale score        
	DECLARE @tblEvaluationQuestionsWithChoices table        
	(        
	 points decimal(18,2),        
	 Evaluation_QuestionId INT,        
	 Evaluation_Skill_Id INT,        
	 Evaluation_Category INT,        
	 label nvarchar(300),        
	 TargetChoice bit      
	 )        
			
	INSERT INTO @tblEvaluationQuestionsWithChoices        
	SELECT         
	a.points,      
	Evaluation_Question_Id,        
	Evaluation_Skill_Id,        
	Evaluation_Category,        
	a.label,        
	CASE WHEN isTarget='true' THEN cast(1 AS BIT) ELSE cast(0 AS BIT) END      
	FROM Evaluation_Questions        
	CROSS APPLY        
	OPENJSON(Choices)        
	WITH        
	 (       
	  points decimal(18,2) '$.points',      
	  label  NVARCHAR(2000) '$.label',        
	  isTarget NVARCHAR(100) '$.isTarget'        
	 ) a        
	WHERE Evaluation_Skill_Id = @SkillId   
	AND   Evaluation_Category = @evaluationCategory        
	AND   (Evaluation_Question_Sub_Type = 1 AND Evaluation_Question_Type = 3) 

	SET @appraisalScore = (   
		SELECT AVG(score) FROM (  
		    --points for rating 10, yes/no and LIKERT questions            
		    SELECT (r.Points/8) as score           
		    FROM Evaluation_Responses r           
		    INNER JOIN Evaluation_Questions q on r.Evaluation_Id=q.Evaluation_Id
		    AND r.Evaluation_Question_Id=q.Evaluation_Question_Id                
		    INNER JOIN Evaluations e on e.Evaluation_Id=r.Evaluation_Id                
		    WHERE Evaluation_Skill_Id = @skillId AND Evaluatee_User_Id=@userId           
		    AND e.Evaluation_Type=2 AND q.Evaluation_Category=@EvaluationCategory 
			AND Evaluation_Question_Type != 4--ignore text
		    AND (
				Evaluation_Question_Type = 2 --yes/no
				OR (Evaluation_Question_Type = 1 AND q.Points = 10)--rating 10		    
				OR (Evaluation_Question_Type = 3 AND Evaluation_Question_Sub_Type != 1)--ignore guided scale 
				)

		    UNION ALL 
		   
		    --points for rating 5
		    SELECT (r.Points/4) as score           
		    FROM Evaluation_Responses r           
		    INNER JOIN Evaluation_Questions q on r.Evaluation_Id=q.Evaluation_Id             
		    AND r.Evaluation_Question_Id=q.Evaluation_Question_Id                
		    INNER JOIN Evaluations e on e.Evaluation_Id=r.Evaluation_Id                
		    WHERE Evaluation_Skill_Id = @skillId AND Evaluatee_User_Id=@userId           
		    AND e.Evaluation_Type=2 AND q.Evaluation_Category=@EvaluationCategory   
		    AND (Evaluation_Question_Type = 1 AND q.Points = 5)
		   
		    UNION ALL  
		  
		    --points for guided scale            
		    SELECT (CASE WHEN points/Target <= 1.25 THEN points/Target ELSE 1.25 END) as score 
		    FROM (      
				SELECT c.points,        
				(        
				 SELECT points FROM @tblEvaluationQuestionsWithChoices   
				 WHERE TargetChoice = 1 AND Evaluation_QuestionId = Evaluation_Question_Id  
				) AS Target  
				FROM Evaluation_Responses r  
				INNER JOIN @tblEvaluationQuestionsWithChoices c ON r.Evaluation_Question_Id = Evaluation_QuestionId        
				AND r.Choice = label  
				WHERE Evaluation_Skill_Id = @SkillId   
				AND   Evaluatee_User_Id = @UserId   
				AND   Evaluation_Category = @evaluationCategory  
		   ) AS t 
		) AS t1  
	)                
                     
    RETURN @appraisalScore * 100;          
                
END    

Go


/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestions]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetScormReportByQuestions]
GO
/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestions]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE   PROCEDURE [dbo].[GetScormReportByQuestions]
	@activityIds NVARCHAR(MAX),
	@adminUserId INT
AS
BEGIN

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

INSERT INTO #tblActivityIds
  SELECT value from string_split(@activityIds,',');


CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_Id from Learner_Activity_Analytics
	 JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
END

insert into #tblCompletedAnalytics
select 
Analytics_Id,
User_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time ASC) AS Row_Number
from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and (JSON_VALUE(Meta_Data,'$.cmi.completion_status') in ('completed','passed') or JSON_VALUE(Meta_Data,'$.cmi.success_status') in ('completed','passed'))


insert into #tblNotCompletedAnalytics
select 
Analytics_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time DESC) AS Row_Number
from Learner_Activity_Analytics 
JOIN #tblActivityIds on Learner_Activity_Analytics.Activity_Id = #tblActivityIds.Activity_Id
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
where Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and User_Id not in
(
	select User_Id from #tblCompletedAnalytics
)


insert into #tblQuestionInteractions  

select 
Analytics_Id,
User_Id,
JSON_VALUE(value,'$.id') as id,
JSON_VALUE(value,'$.result') as result,
Start_Time
from Learner_Activity_Analytics 
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
where Analytics_Id in
(
	select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
	union 
	select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1
) and ISJSON(Meta_Data) > 0   and  ISJSON(value) > 0 and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or JSON_VALUE(value,'$.id') like '%_0_0');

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


/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestionsByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetScormReportByQuestionsByUser]
GO
/****** Object:  StoredProcedure [dbo].[GetScormReportByQuestionsByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE   PROCEDURE [dbo].[GetScormReportByQuestionsByUser]
	@activityId INT,
	@isReport BIT,
	@adminUserId INT
AS
BEGIN

--IF OBJECT_ID('tempdb..#tblQuestionInteractions') IS NOT NULL
--    DROP TABLE #tblQuestionInteractions

--IF OBJECT_ID('tempdb..#tblQuestionsIds') IS NOT NULL
--DROP TABLE #tblQuestionsIds

--IF OBJECT_ID('tempdb..#tblCompletedAnalytics') IS NOT NULL
--DROP TABLE #tblCompletedAnalytics


--IF OBJECT_ID('tempdb..#tblNotCompletedAnalytics') IS NOT NULL
--    DROP TABLE #tblNotCompletedAnalytics

--IF OBJECT_ID('tempdb..#tblUserQuestionDetails') IS NOT NULL
--    DROP TABLE #tblUserQuestionDetails

	
DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @Query AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(FieldName)
FROM (SELECT DISTINCT case when @isReport = 1 then Field_Name else cast(Field_Id as varchar(10)) end as FieldName FROM Organisation_Meta_Data_Definitions) AS columnNames

CREATE TABLE #tblQuestionInteractions
(
Id INT IDENTITY(1,1),
Analytics_Id INT,
User_Id INT,
Question_Id nvarchar(100),
Result nvarchar(50),
Start_Time DATETIME
)

CREATE TABLE #tblQuestionsIds
(
Question_Id nvarchar(100)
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

CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct User_Id from Learner_Activity_Analytics where Activity_ID = @activityId	 
END

insert into #tblCompletedAnalytics
select 
Analytics_Id,
User_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time ASC) AS Row_Number
from Learner_Activity_Analytics 
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
where Activity_ID = @activityId 
and Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and (JSON_VALUE(Meta_Data,'$.cmi.completion_status') in ('completed','passed') or JSON_VALUE(Meta_Data,'$.cmi.success_status') in ('completed','passed'))


insert into #tblNotCompletedAnalytics
select 
Analytics_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time DESC) AS Row_Number
from Learner_Activity_Analytics 
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
where Activity_ID = @activityId 
and Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and User_Id not in
(
	select User_Id from #tblCompletedAnalytics
)

insert into #tblQuestionInteractions  

select 
Analytics_Id,
User_Id,
JSON_VALUE(value,'$.id') as id,
JSON_VALUE(value,'$.result') as result,
Start_Time
from Learner_Activity_Analytics 
inner join #tblAllowedUserIds on Learner_Activity_Analytics.User_Id = #tblAllowedUserIds.userId
CROSS APPLY  OPENJSON(Meta_Data,'$.cmi.interactions') 
where Analytics_Id in
(
	select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
	union 
	select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1
) and ISJSON(Meta_Data) > 0   and  ISJSON(value) > 0 and (DB_NAME() ! = 'Skilltron_DelhiveryV2' or JSON_VALUE(value,'$.id') like '%_0_0');

insert into #tblQuestionsIds

select 
distinct Question_Id 
from #tblQuestionInteractions
order by Question_Id;

CREATE TABLE #tblUserQuestionDetails
(
Question_Id nvarchar(100),
User_Id INT,
attempts INT,
result nvarchar(20)
)

insert into #tblUserQuestionDetails

select
Question_Id,
User_Id,
COUNT(1) as attempts,
(
	case when exists
	(
		select 1 from #tblQuestionInteractions where 
		User_Id = groupedInteractions.User_Id and 
		Question_Id = groupedInteractions.Question_Id and
		Result = 'correct'
	)
	then 'Correct'
	when exists
	(
		select 1 from #tblQuestionInteractions where 
		User_Id = groupedInteractions.User_Id and 
		Question_Id = groupedInteractions.Question_Id and
		Result <> 'correct'
	)
	then 'Wrong'
	else
	'N/A'
	end
) as result
from #tblQuestionInteractions groupedInteractions 
where Question_Id in
(
	select Question_Id from #tblQuestionInteractions
)
group by Question_Id,User_Id

--select * from tblUserQuestionDetails

SET @Query = 
N'
select 
''Question '' + cast(ROW_NUMBER() OVER (ORDER BY Question_Id ASC) as varchar(4)) AS Question,
(
	select * from
	(
		select 
		'
		+ case when @isReport = 0
		then
		'#tblUserQuestionDetails.User_Id as userId,'
		else
		''
		end
		+
		'User_Name as ' + case when @isReport = 0 then 'userName' else '[User Id]' end + ',
		First_Name as ' + case when @isReport = 0 then 'firstName' else '[First Name]' end + ',
		Last_Name as ' + case when @isReport = 0 then 'lastName' else '[Last Name]' end + ',
		attempts as ' + case when @isReport = 0 then 'attempts' else '[Attempts]' end + ',
		result as ' + case when @isReport = 0 then 'result' else '[Result]' end + ',
		' + case when @isReport = 1 then
		'Organisation_Meta_Data_Definitions.Field_Name as fieldName,'
		else
		'Organisation_Meta_Data_Definitions.Field_Id as fieldName,'
		end
		+ 
		'case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from
		#tblUserQuestionDetails
		inner join Users on #tblUserQuestionDetails.User_Id = Users.User_Id
		inner join #tblAllowedUserIds on #tblUserQuestionDetails.User_Id = #tblAllowedUserIds.userId
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where #tblUserQuestionDetails.Question_Id = #tblQuestionsIds.Question_Id
	) as sourcetable
	PIVOT 
	(
		MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
	) as PivotTable
	order by ' + case when @isReport = 0 then 
	'(ISNULL(firstName,'''') + ISNULL(lastName,'''')) '
	else
	'(ISNULL([First Name],'''') + ISNULL([Last Name],'''')) '
	end
	+
	'FOR JSON PATH
) as userDetailJson
from
#tblQuestionsIds 
order by Question_Id
'

EXEC(@Query)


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


IF COL_LENGTH('UDFS_Mapping_Skill_Associations', 'Skill_Criticality') IS NULL
BEGIN
Alter Table UDFS_Mapping_Skill_Associations
Add Skill_Criticality INT;


DECLARE @v sql_variant
SET @v = N'1 - LOW, 2 - MEDIUM, 3 - HIGH, Default - NULL'
EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'UDFS_Mapping_Skill_Associations', N'COLUMN', N'Skill_Criticality'

END
GO

IF COL_LENGTH('UDFS_Mapping_Skill_Associations_DELETED', 'Skill_Criticality') IS NULL
BEGIN
Alter Table UDFS_Mapping_Skill_Associations_DELETED
Add Skill_Criticality INT;

DECLARE @v sql_variant
SET @v = N'1 - LOW, 2 - MEDIUM, 3 - HIGH, Default - NULL'
EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'UDFS_Mapping_Skill_Associations_DELETED', N'COLUMN', N'Skill_Criticality'

END
GO


CREATE OR ALTER PROCEDURE [dbo].[GetQuizAnalyticsByUsersReport]
		@quizId int,
		@adminUserId int

AS
BEGIN

DECLARE @Query AS NVARCHAR(MAX)

DECLARE @ColumnName AS NVARCHAR(MAX)
DECLARE @TableColumns AS NVARCHAR(MAX)


SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


CREATE TABLE #tblAllowedUserIds
(
  userId INT
);

INSERT INTO #tblAllowedUserIds
   SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@adminUserId)

DECLARE @allowedUserCount INT = (SELECT COUNT(userId) FROM #tblAllowedUserIds);

IF(@allowedUserCount = 0)
BEGIN
INSERT INTO #tblAllowedUserIds
  Select Distinct Participant_User_Id from Quiz_Participants Where Quiz_ID = @quizId
END

Create table #tmpParticipantResponses
(
quizId int,
questionNo int,
userId int,
participantAnswer int,
isCorrect bit,
attemptNo int,
participantAnswerData nvarchar(max)
)

Create table #tmpParticipantResponsesCurrent
(
quizId int,
questionNo int,
userId int,
participantAnswer int,
isCorrect bit,
attemptNo int,
participantAnswerData nvarchar(max)
)

insert into #tmpParticipantResponses
select 
Quiz_Id as quizId,
Question_No as questionNo,
Participant_User_Id as userId,
Participant_Answer as participantAnswer,
Is_Correct as isCorrect,
Attempt_Number as attemptNo,
Participant_Answer_Data as participantAnswerData
from Quiz_Participant_Answers_Past_Attempts as qpapa
join #tblAllowedUserIds on qpapa.Participant_User_Id = #tblAllowedUserIds.userId
where qpapa.Quiz_Id = @quizId


insert into #tmpParticipantResponsesCurrent
select 
Quiz_Id as quizId,
Question_No as questionNo,
Participant_User_Id as userId,
Participant_Answer as participantAnswer,
Is_Correct as isCorrect,
case when (select  MAX(attemptNo) FROM #tmpParticipantResponses where userId = Participant_User_Id) is null then 1 else (select  MAX(attemptNo) FROM #tmpParticipantResponses where userId = participant_user_Id)+1 end as attemptNo,
Participant_Answer_Data as participantAnswerData
from Quiz_Participant_Answers as qpapa
join #tblAllowedUserIds on qpapa.Participant_User_Id = #tblAllowedUserIds.userId
where qpapa.Quiz_Id = @quizId

insert into #tmpParticipantResponses
select * from #tmpParticipantResponsesCurrent


SET @Query =
N'
select 
tud.user_id as userId,
tud.First_Name + tud.Last_Name as fullName,
tud.First_Name as firstName ,
tud.Last_Name as lastName ,
tud.user_name as userName,
tud.User_Status as userStatus,
tud.Email,
tpr.quizId,
tpr.questionNo,
tpr.participantAnswer,
CASE when tpr.isCorrect = 1 THEN ''Yes'' ELSE ''No'' END as isCorrect,
tpr.attemptNo,
tpr.participantAnswerData,'
+ @ColumnName + '
from 
#tmpParticipantResponses as tpr
join UDF_Summary as us on  tpr.userId = us.User_Id
join Users as tud on tud.user_id = tpr.userId'

EXEC(@Query)

END 
GO


update Application_Settings  
		SET setting_value = JSON_MODIFY(setting_value, '$.appEntitlements.gameinarWebUrl', N'https://gameinar.disprz.com/') 
		WHERE Setting_Id = 33

GO


CREATE OR ALTER PROCEDURE Evaluations_AddEvaluationResponseFromTypeFormResponse
	@entityId INT,
	@runEntityId INT,
	@userId INT,
	@answerJSON NVARCHAR(MAX)
AS
BEGIN

DECLARE @evaluationId INT = (select Evaluation_Id from Evaluations where Evaluation_Entity_Id = @entityId)
DECLARE @evaluationRunId INT = (select Evaluation_Run_Id from Evaluation_Runs where Evaluation_Id = @evaluationId and (Evaluation_Run_Entity_Id = @runEntityId or Evaluation_Run_Entity_Id is null))

IF @evaluationId is not null and @evaluationRunId is not null
BEGIN
	DELETE FROM Evaluation_Responses where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId and Evaluator_User_Id = @userId;

	IF NOT EXISTS (select Evaluation_Audience_Id from Evaluation_Audiences where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId and Evaluator_User_Id = @userId)
	BEGIN
		INSERT INTO Evaluation_Audiences
		(
			Evaluation_Id,
			Evaluation_Run_Id,
			Evaluator_User_Id,
			Evaluatee_User_Id,
			Evaluation_Category,
			Evaluation_Status,
			Updated_On
		)
		VALUES
		(
			@evaluationId,
			@evaluationRunId,
			@userId,
			@userId,
			1,
			0,
			GETUTCDATE()
		)
	END

	INSERT INTO Evaluation_Responses
	(
		Evaluation_Id,
		Evaluation_Run_Id,
		Evaluator_User_Id,
		Evaluatee_User_Id,
		Evaluation_Question_Id,
		External_Question_Id,
		Points,
		Yes_Or_No,
		Choice,
		Response_Text,
		Updated_On
	)
	select
	@evaluationId,
	@evaluationRunId,
	@userId,
	@userId,
	null,
	id,
	points,
	YesOrNo,
	choice,
	text,
	GETUTCDATE()
	FROM OPENJSON (@answerJSON)  
	WITH    
	(   
		id VARCHAR(200) '$.field.id',  
		type VARCHAR(100) '$.field.type',
		points INT '$.number',
		YesOrNo BIT '$.boolean',
		choice NVARCHAR(100) '$.choice.label',
		text NVARCHAR(MAX) '$.text'
	);

	UPDATE Evaluation_Responses SET Evaluation_Question_Id = 
	(
		select Evaluation_Question_Id from Evaluation_Questions 
		where Evaluation_Id = @evaluationId and External_Question_Id = Evaluation_Responses.External_Question_Id
	)
	where
	Evaluation_Id = @evaluationId and
	Evaluation_Run_Id = @evaluationRunId and
	Evaluator_User_Id = @userId
                            
	UPDATE Evaluation_Audiences SET Evaluation_Status = 1, Updated_On = GETUTCDATE()
	where Evaluator_User_Id = @userId and Evaluation_Run_Id = @evaluationRunId and Evaluation_Status = 0
	select @evaluationId as EvaluationId,@evaluationRunId as EvaluationRunId
END

END
GO


CREATE OR ALTER PROCEDURE Evaluations_GetEvaluationResponsesByUserForEntity
	@entityId INT,
	@runEntityId INT,
	@timezoneOffsetInMins INT
AS
BEGIN

--DROP TABLE IF EXISTS #tblResponses

DECLARE @Questions NVARCHAR(MAX)
DECLARE @QuestionsAlias NVARCHAR(MAX)
DECLARE @QuestionsColumn NVARCHAR(MAX)
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
DECLARE @Query NVARCHAR(MAX)
DECLARE @evaluationId INT
DECLARE @evaluationRunId INT
DECLARE @moduleHasBatch BIT

CREATE TABLE #tblResponses
(
	User_Id INT,
	Evaluation_Run_Id INT,
	SubmittedOn DATETIME
)

SET @evaluationId = (select Evaluation_Id from Evaluations where Evaluation_Entity_Id = @entityId)
SET @evaluationRunId = (select Evaluation_Run_Id from Evaluation_Runs where Evaluation_Id = @evaluationId and Evaluation_Run_Entity_Id = @runEntityId)
SET @moduleHasBatch = 
(
	select TOP 1 cast(1 as BIT) from Evaluations
	inner join Module_Batches on Evaluations.Evaluation_Entity_Id = Module_Batches.Module_Id
	where Evaluation_Entity_Id = @entityId and Evaluation_Type = 1
)
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','') 
+ columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


SELECT @Questions= ISNULL(@Questions + ',','') 
+ QUOTENAME(Evaluation_Question_Id)
FROM (SELECT DISTINCT Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id;

SELECT @QuestionsAlias= ISNULL(@QuestionsAlias + ',','') 
+ EvaluationQuestion			
FROM (SELECT DISTINCT CONCAT(QUOTENAME(Evaluation_Question_Id),' as ',QUOTENAME(CONCAT(ROW_NUMBER() OVER (ORDER BY Evaluation_Question_Id),'. ',cast(Evaluation_Question as nvarchar(100))))) as EvaluationQuestion,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id;

SELECT @QuestionsColumn= ISNULL(@QuestionsColumn + ',','') 
+ columnName
FROM (SELECT DISTINCT QUOTENAME(Evaluation_Question_Id) + ' NVARCHAR(MAX)' as columnName,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id

SET @Query = 'ALTER TABLE #tblResponses ADD ' + @QuestionsColumn

EXEC(@Query)

SET @Query = 
N'
insert into #tblResponses
select
*
from
(
select 
Evaluation_Responses.Evaluator_User_Id,
Evaluation_Responses.Evaluation_Run_Id,
Question.Evaluation_Question_Id as Question,
case
when Question.Evaluation_Question_Type = 1 then convert(nvarchar,convert(DOUBLE PRECISION,Evaluation_Responses.Points))
when Question.Evaluation_Question_Type = 2 then case when Yes_Or_No = 1 then ''Yes'' else ''No'' end
when Question.Evaluation_Question_Type = 3 then 
case when ISJSON(Choice) > 0 THEN
CASE WHEN ''Others'' IN ( SELECT value FROM OPENJSON(Choice,''$''))  
	THEN
	(select STRING_AGG([value],'','') from OPENJSON(Choice)) +'' - '' + [Response_Text]
	ELSE
	(select STRING_AGG([value],'','') from OPENJSON(Choice))
	END
ELSE
	Choice
END
when Question.Evaluation_Question_Type = 4 then Response_Text
end
as UserResponse,
Evaluation_Audiences.Updated_on as SubmittedOn
from Evaluations
inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
left join Evaluation_Responses on Evaluations.Evaluation_Id = Evaluation_Responses.Evaluation_Id and Question.Evaluation_Question_Id = Evaluation_Responses.Evaluation_Question_Id
left join Evaluation_Audiences on Evaluations.Evaluation_Id = Evaluation_Audiences.Evaluation_Id
AND Evaluation_Responses.Evaluator_User_Id = Evaluation_Audiences.Evaluator_User_ID

where 
Evaluation_Entity_Id = ' + cast(@entityId as VARCHAR(50)) + ' 
' + IIF(@runEntityId is not null, ' and Evaluation_Responses.Evaluation_Run_Id = ' + cast(@evaluationRunId as VARCHAR(50)) ,'') + '

)sourceTable
PIVOT
(
	MAX(UserResponse) FOR Question in (' + @Questions + ')
)pivotTable
'

EXEC(@Query)


SET @Query = 
N'
select 
User_Name as [User Id],
CONCAT(First_Name,'' '',Last_Name) as [User Name],
' + IIF(ISNULL(@moduleHasBatch,0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch End Date],Instructors,' ,'') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10),''),CHAR(13),'') + ',
CAST(SWITCHOFFSET(SubmittedOn,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Submitted On],
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as [User Status],
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id
' + 

case when ISNULL(@moduleHasBatch,0) = 1
then
'inner join Evaluation_Runs on  #tblResponses.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id
inner join Module_Batches on Evaluation_Runs.Evaluation_Run_Entity_Id = Module_Batches.Batch_Id and Module_Batches.Module_Id = ' + cast(@entityId as VARCHAR(50)) + '
cross apply
(
	select
	STRING_AGG(First_Name + '' '' + Last_Name,'','') Instructors
	from Module_Batch_Instructors
	inner join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where Module_Id = Module_Batches.Module_Id and
	Batch_Id = Module_Batches.Batch_Id
)  as Instructors
'
else
''
end
 + '
left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
ORDER BY CONCAT(First_Name,'' '',Last_Name)
'

EXEC(@Query)


END

GO


/****** Object:  UserDefinedFunction [dbo].[SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill]    Script Date: 22/11/20 7:03:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER FUNCTION [dbo].[SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill]
( @UserId INT, @SkillId INT, @EvaluationCategory INT )          
RETURNS DECIMAL(18,2)          
AS          
BEGIN          
	DECLARE @appraisalScore DECIMAL(18,2);
			
	--table for calculating guided scale score        
	DECLARE @tblEvaluationQuestionsWithChoices table        
	(        
	 points decimal(18,2),        
	 Evaluation_QuestionId INT,        
	 Evaluation_Skill_Id INT,        
	 Evaluation_Category INT,        
	 label nvarchar(300),        
	 TargetChoice bit      
	 )        
			
	INSERT INTO @tblEvaluationQuestionsWithChoices        
	SELECT         
	a.points,      
	Evaluation_Question_Id,        
	Evaluation_Skill_Id,        
	Evaluation_Category,        
	a.label,        
	CASE WHEN isTarget='true' THEN cast(1 AS BIT) ELSE cast(0 AS BIT) END      
	FROM Evaluation_Questions        
	CROSS APPLY        
	OPENJSON(Choices)        
	WITH        
	 (       
	  points decimal(18,2) '$.points',      
	  label  NVARCHAR(2000) '$.label',        
	  isTarget NVARCHAR(100) '$.isTarget'        
	 ) a        
	WHERE Evaluation_Skill_Id = @SkillId   
	AND   Evaluation_Category = @evaluationCategory        
	AND   (Evaluation_Question_Sub_Type = 1 AND Evaluation_Question_Type = 3) 

	SET @appraisalScore = (   
		SELECT AVG(score) FROM (  
		    --points for rating 10, yes/no and LIKERT questions            
		    SELECT (r.Points/8) as score           
		    FROM Evaluation_Responses r           
		    INNER JOIN Evaluation_Questions q on r.Evaluation_Id=q.Evaluation_Id
		    AND r.Evaluation_Question_Id=q.Evaluation_Question_Id                
		    INNER JOIN Evaluations e on e.Evaluation_Id=r.Evaluation_Id                
		    WHERE Evaluation_Skill_Id = @skillId AND Evaluatee_User_Id=@userId           
		    AND e.Evaluation_Type=2 AND q.Evaluation_Category=@EvaluationCategory 
			AND Evaluation_Question_Type != 4--ignore text
		    AND (
				Evaluation_Question_Type = 2 --yes/no
				OR (Evaluation_Question_Type = 1 AND q.Points = 10)--rating 10		    
				OR (Evaluation_Question_Type = 3 AND Evaluation_Question_Sub_Type != 1)--ignore guided scale 
				)

		    UNION ALL 
		   
		    --points for rating 5
		    SELECT (r.Points/4) as score           
		    FROM Evaluation_Responses r           
		    INNER JOIN Evaluation_Questions q on r.Evaluation_Id=q.Evaluation_Id             
		    AND r.Evaluation_Question_Id=q.Evaluation_Question_Id                
		    INNER JOIN Evaluations e on e.Evaluation_Id=r.Evaluation_Id                
		    WHERE Evaluation_Skill_Id = @skillId AND Evaluatee_User_Id=@userId           
		    AND e.Evaluation_Type=2 AND q.Evaluation_Category=@EvaluationCategory   
		    AND (Evaluation_Question_Type = 1 AND q.Points = 5)
		   
		    UNION ALL  
		  
		    --points for guided scale            
		    SELECT (CASE WHEN points/Target <= 1.25 THEN points/Target ELSE 1.25 END) as score 
		    FROM (      
				SELECT c.points,        
				(        
				 SELECT points FROM @tblEvaluationQuestionsWithChoices   
				 WHERE TargetChoice = 1 AND Evaluation_QuestionId = Evaluation_Question_Id  
				) AS Target  
				FROM Evaluation_Responses r  
				INNER JOIN @tblEvaluationQuestionsWithChoices c ON r.Evaluation_Question_Id = Evaluation_QuestionId        
				AND r.Choice = label  
				WHERE Evaluation_Skill_Id = @SkillId   
				AND   Evaluatee_User_Id = @UserId   
				AND   Evaluation_Category = @evaluationCategory  
		   ) AS t 
		) AS t1  
	)                
                     
    RETURN @appraisalScore * 100;          
                
END    

Go


IF OBJECT_ID ('User_General_Data', 'U') IS NULL
BEGIN

CREATE TABLE User_General_Data
(
	User_Id INT NOT NULL,
	[Key] NVARCHAR(150) NOT NULL,
	[Value] NVARCHAR(MAX),
	Created_On DATETIME DEFAULT GETUTCDATE(),
	Updated_On DATETIME DEFAULT GETUTCDATE()
)

ALTER TABLE User_General_Data ADD PRIMARY KEY (User_Id,[Key])


END

GO



-- Add new webhook for moduleBeforeEnrolEvent
IF EXISTS (select Setting_Value FROM Application_Settings where Setting_Id  = 21 AND Setting_Value IS NOT NULL AND LEN(Setting_Value) > 0 AND ISJSON(Setting_Value) = 1)
BEGIN
	Update Application_Settings 
	set Setting_Value = JSON_MODIFY(Setting_Value,'$.moduleBeforeEnrolEvent', '') 
	where Setting_Id = 21
END
GO


DECLARE @v sql_variant
SET @v = N'1 - LOW, 2 - MODERATE, 3 - HIGH,NULL - Default'
EXECUTE sp_updateextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'UDFS_Mapping_Skill_Associations', N'COLUMN', N'Skill_Criticality'
GO

DECLARE @v sql_variant
SET @v = N'1 - LOW, 2 - MODERATE, 3 - HIGH,NULL - Default'
EXECUTE sp_updateextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'UDFS_Mapping_Skill_Associations_DELETED', N'COLUMN', N'Skill_Criticality'
GO



-- Add new webhook for moduleBeforeEnrolEvent
IF EXISTS (select Setting_Value FROM Application_Settings where Setting_Id  = 21 AND Setting_Value IS NOT NULL AND LEN(Setting_Value) > 0 AND ISJSON(Setting_Value) = 1)
BEGIN
	Update Application_Settings 
	set Setting_Value = JSON_MODIFY(Setting_Value,'$.moduleBeforeEnrolEvent', '') 
	where Setting_Id = 21
END
GO
