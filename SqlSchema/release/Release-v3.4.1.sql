

CREATE OR ALTER PROCEDURE [dbo].[GetVideoAnalyticsDetails]
	@activityId INT,
	@offset INT,
	@fetchCount INT,
	@orderBy NVARCHAR(300),
	@orderByType NVARCHAR(300),
	@activityStatus NVARCHAR(300),
	@timezoneOffsetInMins INT,
	@isReport BIT
AS

BEGIN

--drop table if exists #tblQuestionUserResponses        
--drop table if exists #tblResponseDetails                
--drop table if exists #tblBaseQuestionIds 
--drop table if exists #tblQuestionIds        
--drop table if exists #tblQuestionResponseUserIds        
--drop table if exists #tblInterActiveQuestionDetails
--drop table if exists #tblUserQuestionAnalytics
--drop table if exists #tblActivities
--drop table if exists #tblModuleUsers
--drop table if exists #tblActivityViewDetail
--drop table if exists #tblActivityCompletionDetail
--drop table if exists #tblUserQuestionAttemptAnalytics

DECLARE @interActiveQuestionsAvailable BIT
DECLARE @QuestionColumnHeaders NVARCHAR(MAX)
DECLARE @QuestionTableColumns NVARCHAR(MAX)
DECLARE @Query NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

CREATE TABLE #tblActivities
(
    Activity_Id INT,
    language varchar(10)
)

CREATE TABLE #tblModuleUsers
(
    User_Id INT
)

CREATE TABLE #tblActivityViewDetail
(
    Activity_Id INT,
    User_Id INT,
    No_Of_Views INT,
    Last_Viewed_Date DATETIME,
    Duration INT,
	Completed_On DATETIME
)

CREATE TABLE #tblActivityCompletionDetail
(
    Activity_Id INT,
    User_Id INT,
    Completed_On DATETIME
)

declare @groupId varchar(max) = (select JSON_VALUE(Mapping_Meta_Data,'$.groupId') from Module_Activities_Mapping where Activity_Id = @activityId and Mapping_Meta_Data is not null and Mapping_Meta_Data <> '' and ISJSON(Mapping_Meta_Data) > 0)
SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

DECLARE @columnEncryptionEnabled BIT = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') from Application_Settings WHERE Setting_Id = 41);

insert into #tblActivities(Activity_Id,language)
select 
Activity_Id as activityId,
JSON_VALUE(Mapping_Meta_Data,'$.contentLanguage') as contentLanguage 
from Module_Activities_Mapping 
where 
JSON_VALUE(Mapping_Meta_Data,'$.groupId') = @groupId 
or Activity_Id = @activityId

select Question_Id, 
dbo.StripHTML(JSON_VALUE(REPLACE(REPLACE(REPLACE(Question_Definition,'\',''),'"{','{'),'}"','}'),'$.questionObject.question.itemText')) as Question_Text,
ROW_NUMBER() OVER(PARTITION BY Question_Context_Id ORDER BY QUESTION_ID,Question_Context_Id) Sl_No 
into #tblBaseQuestionIds 
from Question_Collection 
where 
Question_Context_Id = @activityId
and Question_Context_Type = 1 
and Question_Definition is not null and Question_Definition <> '' and ISJSON(Question_Definition) > 0


select Question_Id, 
Activity_Id,
dbo.StripHTML(JSON_VALUE(REPLACE(REPLACE(REPLACE(Question_Definition,'\',''),'"{','{'),'}"','}'),'$.questionObject.question.itemText')) as Question_Text,
ROW_NUMBER() OVER(PARTITION BY Question_Context_Id ORDER BY QUESTION_ID,Question_Context_Id) Sl_No 
into #tblQuestionIds 
from Question_Collection 
inner join #tblActivities on #tblActivities.Activity_Id = Question_Collection.Question_Context_Id
where 
Question_Context_Type = 1 
and Question_Definition is not null 
and Question_Definition <> '' and ISJSON(Question_Definition) > 0

UPDATE 
    #tblQuestionIds
SET 
    #tblQuestionIds.Question_Text = #tblBaseQuestionIds.Question_Text
FROM 
    #tblBaseQuestionIds
    INNER JOIN #tblQuestionIds ON #tblBaseQuestionIds.Sl_No = #tblQuestionIds.Sl_No


IF EXISTS (select 1 from #tblQuestionIds)
BEGIN
		SET @interActiveQuestionsAvailable = 1

		SELECT @QuestionColumnHeaders= ISNULL(@QuestionColumnHeaders + ',','') 
			   + questionText
		FROM (SELECT QUOTENAME(CONCAT(SL_No,'. ',SUBSTRING(Question_Text,1,118),' ...')) as questionText FROM #tblBaseQuestionIds) AS columnNames

		SELECT @QuestionTableColumns= ISNULL(@QuestionTableColumns + ', ','') 
			+ columnName 
		FROM (SELECT QUOTENAME(CONCAT(SL_No,'. ',SUBSTRING(Question_Text,1,118),' ...')) + ' INT' as columnName FROM #tblBaseQuestionIds) AS columnNames

		CREATE TABLE #tblUserQuestionAttemptAnalytics
		(
			Activity_Id INT,
			User_Id INT
		)

		SET @Query = 'ALTER TABLE #tblUserQuestionAttemptAnalytics ADD ' + @QuestionTableColumns

		EXEC(@Query)

		SELECT 
		QUESTION_ID,
		USER_ID,
		USER_RESPONSE,
		UPDATED_ON,
		B.answer,
		B.isCorrect,
		B.isRewatched,
		ROW_NUMBER() OVER(PARTITION BY QUESTION_ID,USER_ID ORDER BY QUESTION_ID,USER_ID) ROW_NUM 
		INTO #tblQuestionUserResponses
		FROM Question_User_Responses A 
		OUTER APPLY OPENJSON(A.USER_RESPONSE_METADATA)
		with
		(
   			answer nvarchar(max) '$.answer',
   			isCorrect BIT '$.isCorrect',
   			isRewatched BIT '$.isRewatched'
		) B
		where User_Response_MetaData is not null and User_Response_MetaData != '' and ISJSON(User_Response_MetaData) > 0
 		and Question_Id IN
		(
   			select Question_Id from #tblQuestionIds --Question_Collection where Question_Context_Id = @activityId
		)
		OPTION (MAXDOP 1)

		select distinct USER_ID into #tblQuestionResponseUserIds from #tblQuestionUserResponses

		select * into #tblResponseDetails from #tblQuestionResponseUserIds 
		cross apply(select * from #tblQuestionIds) AQ

		select 
		#tblResponseDetails.Question_Id,
		CONCAT(SL_No,'. ',SUBSTRING(#tblResponseDetails.Question_Text,1,118),' ...') as Question_Text,
		#tblResponseDetails.Activity_Id,
		#tblResponseDetails.User_Id,
		USER_RESPONSE,
		UPDATED_ON,
		case when #tblQuestionUserResponses.Question_Id is null then 0 else COUNT(*) end as NoOfAttempts,
		min(CASE WHEN isCorrect=1 and ROW_NUM = 1 THEN 1 ELSE 0 END) IsCorrectedInFirstAttempts,
		case when #tblQuestionUserResponses.Question_Id is null then 0 else min(CASE WHEN isCorrect=1 and ROW_NUM = 1 THEN 0 ELSE 1 END) end as CorrectedInRepeatedAttempts,
		MAX(CASE WHEN isCorrect=1 THEN ROW_NUM ELSE 0 END) CorrectAttempts,
		case when #tblQuestionUserResponses.Question_Id is null then 1 else 0 end as NotAttempted 
		into #tblInterActiveQuestionDetails
		from #tblResponseDetails 
		left outer join #tblQuestionUserResponses on #tblQuestionUserResponses.Question_Id = #tblResponseDetails.Question_Id and #tblQuestionUserResponses.User_Id = #tblResponseDetails.User_Id
		GROUP BY #tblResponseDetails.QUESTION_ID,#tblResponseDetails.Question_Text,#tblResponseDetails.Activity_Id,
		#tblResponseDetails.User_Id,USER_RESPONSE,#tblQuestionUserResponses.UPDATED_ON,
		#tblQuestionUserResponses.Question_Id,SL_No
		order by #tblResponseDetails.User_Id

		select 
		User_Id,
		Activity_Id,
		sum(IsCorrectedInFirstAttempts) as CorrectInFirstAttempt,
		sum(CorrectedInRepeatedAttempts) as CorrectInRepeatedAttempt,
		sum(NotAttempted) as NotAttempted
		into #tblUserQuestionAnalytics
		from #tblInterActiveQuestionDetails group by User_Id,Activity_Id

		SET @Query = N'
		SELECT Activity_Id,User_Id, ' + @QuestionColumnHeaders + '
		FROM  
		(
		  SELECT Activity_Id,User_Id,NoOfAttempts,Question_Text
		  FROM #tblInterActiveQuestionDetails
		) AS SourceTable  
		PIVOT  
		(  
		  MAX(NoOfAttempts)  
		  FOR Question_Text IN (' + @QuestionColumnHeaders + ')  
		) AS PivotTable;
		'

		insert into #tblUserQuestionAttemptAnalytics EXEC(@Query)

END

insert into #tblModuleUsers
select
User_Id
from
Module_Activities_Mapping
inner join Module_Audiences on Module_Activities_Mapping.Module_Id =  Module_Audiences.Module_Id
where
Activity_Id = @activityId

insert into #tblActivityViewDetail
	select 
		laa.Activity_Id,
		User_Id,
		COUNT(1),
		MAX(Start_Time),
		SUM(DATEDIFF(second,Start_Time,End_Time)),
		null
	from Learner_Activity_Analytics laa
		inner join #tblActivities on laa.Activity_Id = #tblActivities.Activity_Id
	where laa.meta_data <> '' AND ISJSON(laa.Meta_Data) > 0
	group by laa.Activity_Id,User_Id

insert into #tblActivityCompletionDetail
select
Learner_Activity_Completion.Activity_Id,
User_Id,
MAX(Completed_On)
from
Learner_Activity_Completion
inner join #tblActivities on Learner_Activity_Completion.Activity_Id = #tblActivities.Activity_Id
group by
Learner_Activity_Completion.Activity_Id,User_Id


UPDATE 
    #tblActivityViewDetail
SET 
    #tblActivityViewDetail.Completed_On = #tblActivityCompletionDetail.Completed_On
FROM 
    #tblActivityViewDetail
    INNER JOIN #tblActivityCompletionDetail ON #tblActivityViewDetail.Activity_Id = #tblActivityCompletionDetail.Activity_Id and #tblActivityViewDetail.User_Id = #tblActivityCompletionDetail.User_Id

set @activityStatus =  case 
when @activityStatus = 'completed' then 'Completed'
when @activityStatus = 'started' then 'In Progress'
when @activityStatus = 'notStarted' then 'Not Started'
end

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + columnName
FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' + Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames


SET @Query = N'select 
' + IIF(@isReport = 0,'#tblModuleUsers.User_Id as Id,','') + '
' + IIF(@isReport = 0,'COUNT(1) OVER() as TotalCount,','') + '
Users.User_Name as UserId,
Users.Display_Name as UserName,
case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' when User_Status = 4 then ''Guest'' else ''Active'' end as UserStatus,
Users.Email as Email,
Language_Name as Language,
case 
when #tblActivityViewDetail.Activity_Id is not null and #tblActivityViewDetail.Completed_On is not null then ''Completed''
when #tblActivityViewDetail.Activity_Id is not null then ''In Progress''
else ''Not Started''
end as ActivityStatus,
' + IIF(@isReport = 0,'#tblActivities.Activity_Id as ActivityId,','') + '
CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as CompletedOn,
No_Of_Views as NoOfViews,
CAST(SWITCHOFFSET(Last_Viewed_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as LastViewedDate,
' + IIF(@isReport = 0,'Duration as Duration,','Duration as DurationInSeconds,') + '
' + + IIF(@interActiveQuestionsAvailable = 1 ,'CorrectInFirstAttempt,CorrectInRepeatedAttempt,NotAttempted,' + @QuestionColumnHeaders + ',','') + '
' + @ColumnName +'
from 
#tblModuleUsers
left join #tblActivityViewDetail on #tblModuleUsers.User_Id = #tblActivityViewDetail.User_Id
' + + IIF(@interActiveQuestionsAvailable = 1 ,'left join #tblUserQuestionAnalytics on #tblActivityViewDetail.User_Id = #tblUserQuestionAnalytics.User_Id and #tblActivityViewDetail.Activity_Id = #tblUserQuestionAnalytics.Activity_Id','') + '
' + + IIF(@interActiveQuestionsAvailable = 1 ,'left join #tblUserQuestionAttemptAnalytics on #tblActivityViewDetail.User_Id = #tblUserQuestionAttemptAnalytics.User_Id and #tblActivityViewDetail.Activity_Id = #tblUserQuestionAttemptAnalytics.Activity_Id','') + '
left join #tblActivities on #tblActivityViewDetail.Activity_Id = #tblActivities.Activity_Id 
left join Constants_Language on #tblActivities.language = Constants_Language.Disprz_Language_Code
left join Users on #tblModuleUsers.User_Id = Users.User_Id
left join UDF_Summary on #tblModuleUsers.User_Id = UDF_Summary.User_Id
' + + IIF(@activityStatus = 'Completed' ,'where #tblActivityViewDetail.Activity_Id is not null and #tblActivityViewDetail.Completed_On is not null','') + '
' + + IIF(@activityStatus = 'In Progress' ,'where #tblActivityViewDetail.Activity_Id is not null and #tblActivityViewDetail.Completed_On is null','') + '
' + + IIF(@activityStatus = 'Not Started' ,'where #tblActivityViewDetail.Activity_Id is null ','') + '
' + +IIF(ISNULL(@columnEncryptionEnabled,0) = 1,'order by #tblActivityViewDetail.Completed_On' + ' ','order by [' + ISNULL(NULLIF (@orderBy, ''), 'UserName') + '] ' ) + 
+ ISNULL(@orderByType, 'Asc') + '
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY'

EXEC (@Query)

END

GO
---- End of Script 1


CREATE or ALTER  PROCEDURE BulkBatchImport  
 @batchDetails VARCHAR(MAX) , @userId INT   
AS   
BEGIN  
DROP TABLE IF EXISTS #TempTable  
CREATE TABLE #TempTable  
       (  
       batchId INT,  
       moduleId INT,  
       sessionDetails NVARCHAR(max)                               
       );  
  
BEGIN TRAN [Trans1]  
                              
BEGIN TRY  
    MERGE Module_Batches AS MB    
    USING     
    (  
        SELECT * FROM OPENJSON(@batchDetails)   
        WITH   
          (  
            Batch_Id INT,  
         Module_Id INT,  
         Created_By NVARCHAR(max),  
         Batch_Start_Date DateTime,  
         Batch_End_Date DateTime,  
         Batch_Name NVARCHAR(max),  
         Batch_Status INT,  
         Batch_MetaData NVARCHAR(MAX),  
         Session_Details  NVARCHAR(MAX)  
           )  
         ) AS INPUT    
        ON (MB.Batch_Id = INPUT.Batch_Id)    
        WHEN NOT MATCHED THEN    
          INSERT   
          (  
          Module_Id, Updated_On, Created_By, Created_On, Batch_Start_Date, Batch_End_Date,   
          Batch_Name, Batch_Status, Batch_MetaData  
          )  
		 VALUES  
            (  
            INPUT.Module_Id, GETUTCDATE(), INPUT.Created_By, GETUTCDATE(),   
            INPUT.Batch_Start_Date, INPUT.Batch_End_Date, INPUT.Batch_Name, INPUT.Batch_Status, INPUT.Batch_MetaData   
            )  
                              
		OUTPUT INSERTED.Batch_Id, INSERTED.Module_Id,INPUT.Session_Details  
		INTO #TempTable;  
  
		IF((Select Count(1) FROM #TempTable Where  sessionDetails is not null AND sessionDetails <>'' ) > 0  )  
        BEGIN  
			 INSERT INTO Batch_Sessions (Module_Id, Session_Name, Session_Start_Date, Session_End_Date, Updated_On, Batch_id, Session_metadata)  
			 SELECT   
			 sessionTable.moduleId,  
			 sessionName,  
			 sessionStartDate,  
			 sessionEndDate,  
			 GETUTCDATE(),  
			 batchId,  
			 sessionMetaData  
			 From  
			 #TempTable  
			 CROSS APPLY   
			 (  
			   SELECT moduleId, sessionName,sessionStartDate,sessionEndDate,sessionMetaData  
			   From OpenJson(sessionDetails)  
			   WITH (  
			   moduleId INT '$.moduleId',  
			   sessionName nvarchar(max) '$.sessionName',  
			   sessionStartDate dateTime '$.sessionStartDate',  
			   sessionEndDate dateTime '$.sessionEndDate',  
			   sessionMetaData nvarchar(max) '$.iltBatchSessionMeta'  
			   )  
			 )  as sessionTable  
         END  
          
         IF((Select Count(1) FROM #TempTable) > 0 )  
         BEGIN  
			 INSERT INTO Module_Batch_Instructors  
			 (Module_Id,Batch_Id,Instructor_User_Id,Updated_On,Instructor_Rating)  
			 Select  
			 moduleId,  
			 batchId,  
			 @userId,  
			 GETUTCDATE(),  
			 0  
			 FROM   
			 #TempTable  
  
          END  
  
       COMMIT TRANSACTION [Trans1]  
      END TRY  
      BEGIN CATCH  
         ROLLBACK TRANSACTION [Trans1]  
      END CATCH  
	
	Select batchId from #TempTable
END                       
GO
---- End of Script 2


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
	
  DECLARE @Module_Type INT;
  SELECT  @Module_Type = Module_Type FROM Modules WHERE Module_ID = @ModuleId;

  IF(@Module_Type = 4)
  BEGIN
		UPDATE Module_Audiences SET Last_Accessed_On = GETUTCDATE() 
		WHERE Module_ID = @ModuleId AND User_Id = @UserId;
		RETURN;
  END

  DECLARE @tblModuleActivityIds TABLE(Activity_Id INT, Is_Mandatory BIT,groupId varchar(100));
  INSERT INTO @tblModuleActivityIds
  SELECT      MAP.Activity_ID, ACT.Is_Mandatory,JSON_VALUE(Mapping_Meta_Data,'$.groupId') as groupId
  FROM        Module_Activities_Mapping MAP
  INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
  WHERE       MAP.Module_ID = @ModuleId;

  DECLARE @TotalActivitiesCount INT 
  SET @TotalActivitiesCount = 0;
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
		Completed_Mandatory_Activities_Count INT,
		Started_On DATETIME,
		Last_Accessed_On DATETIME
	)
	INSERT INTO @UserActivitiesCompletionMetrics
	SELECT DISTINCT MA.User_ID,
		   ISNULL(ACT_ACCESS_DATA.Accessed_Activities_Count, 0),
		   ISNULL(ACT_ACCESS_DATA.Activities_Total_Time_Spent_Mins, 0),
		   ACT_COMP_DATA.Recent_Activity_Completed_On,
		   ISNULL(ACT_COMP_DATA.Completed_Activities_Count, 0),
		   ISNULL(ACT_COMP_MANDANT_DATA.Completed_Mandatory_Activities_Count, 0),
		   ACT_ACCESS_DATA.Started_On,
		   ACT_ACCESS_DATA.Last_Accessed_On
	FROM   Module_Audiences MA
	LEFT OUTER JOIN (
	  	  SELECT      COMP.User_Id, 
	              	  MAX(COMP.Completed_On) AS Recent_Activity_Completed_On,
				  	  COUNT(DISTINCT IDS.groupId) AS Completed_Activities_Count
	  	  FROM        Learner_Activity_Completion COMP
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	  	  WHERE       COMP.Is_Complete = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	  	  GROUP BY    COMP.User_Id
	) ACT_COMP_DATA ON MA.User_Id = ACT_COMP_DATA.User_id
	LEFT OUTER JOIN (
	  	  SELECT      COMP.User_Id, 
				  	  COUNT(Distinct IDS.groupId) AS Completed_Mandatory_Activities_Count				  	  
	  	  FROM        Learner_Activity_Completion COMP
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	  	  WHERE       COMP.Is_Complete = 1 AND IDS.Is_Mandatory = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	  	  GROUP BY    COMP.User_Id
	) ACT_COMP_MANDANT_DATA ON MA.User_Id = ACT_COMP_MANDANT_DATA.User_id
	LEFT OUTER JOIN (
	  	  SELECT      ANALS.User_Id, 
				  	  COUNT (DISTINCT IDS.groupId) AS Accessed_Activities_Count,
					  CASE WHEN (SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) = 0)
					  THEN 1 ELSE SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) END AS Activities_Total_Time_Spent_Mins,
					  MIN(Start_Time) as Started_On,
					  MAX(Start_Time) as Last_Accessed_On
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
		   Module_Audiences.Started_On = ACT.Started_On,
		   Module_Audiences.Last_Accessed_On =  ACT.Last_Accessed_On,
		   Module_Audiences.Completed_On = 
		   (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount <= ACT.Completed_Mandatory_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount <= ACT.Completed_Activities_Count THEN ACT.Recent_Activity_Completed_On ELSE NULL
						END
				END
	  	   ),
	  	   Updated_On = GETUTCDATE()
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
		   Started_On = null,
		   Last_Accessed_On = null,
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
---- End of Script 3


CREATE OR ALTER PROCEDURE [dbo].[GetModuleActivityAnalytics]
(
    @moduleId INT
)
AS

BEGIN

    -- DROP TABLE IF EXISTS #tblActivityScore
    -- DROP TABLE IF EXISTS #tblActityGroup
    -- DROP TABLE IF EXISTS #tblFilterActivityGroup
	DECLARE @ColumnEncrytpionEnabled NVARCHAR(50)
	SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

    DECLARE @Query AS NVARCHAR(MAX)
    DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX)
    DECLARE @includeScoreColumn AS BIT
	DECLARE @includeResultColumn AS BIT

    SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ',','')
    + columnName
    FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  Field_Name + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames

    CREATE TABLE #tblActivityScore
	(
		User_Id INT,
		Activity_Id INT,
		Activity_Score NVARCHAR(50),
		Activity_Result NVARCHAR(50)
	)

    CREATE TABLE #tblActityGroup
	(
		User_Id int,
		Activity_Id INT,
		groupId nvarchar(50),
		languageCode nvarchar(50),
		status nvarchar(50),
		priority int
	)

	CREATE TABLE #tblFilterActivityGroup
	(
		User_Id int,
		groupId nvarchar(50),
		activityStatus nvarchar(50),
		Activity_Id INT,
		languageCode nvarchar(50)

	)

    INSERT INTO #tblActivityScore
		SELECT Module_Audiences.User_Id,
		Module_Activities_Mapping.Activity_Id,
		GREATEST(Activity_Score,0),
		IIF(Activity_Type_ID = 2,null,Activity_Result) from Module_Audiences join Module_Activities_Mapping 
		on Module_Audiences.Module_Id = Module_Activities_Mapping.Module_Id 
		join Activities on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
		join Learner_Activity_Completion on Learner_Activity_Completion.Activity_ID = Module_Activities_Mapping.Activity_ID and Module_Audiences.User_Id = Learner_Activity_Completion.User_Id
		where (Activity_Score is not null or Activity_Result is not null) and Module_Audiences.Module_ID = @moduleId

    IF(select count(Activity_Result) from #tblActivityScore) > 0
	BEGIN
		set @includeResultColumn = 1
	END

	IF(select count(Activity_Score) from #tblActivityScore) > 0
	BEGIN
		set @includeScoreColumn = 1
	END

  	DECLARE @totalTimeSpent As Nvarchar(max) 
	SET @totalTimeSpent = 'sum(DATEDIFF(second, Learner_Activity_Analytics.start_time, Learner_Activity_Analytics.end_time))'

    
    INSERT INTO #tblActityGroup
		SELECT ma.User_Id, mam.Activity_Id,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId') as groupId,
		JSON_VALUE(mam.Mapping_Meta_Data,'$.contentLanguage') as languageCode,
		CASE 
			WHEN lac.User_Id IS NOT NULL
				THEN 
				'Completed'
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL
				THEN 'In-Progress'
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL
				THEN 'Not Started' 
			end as status,
			CASE 
			WHEN lac.User_Id IS NOT NULL THEN 1
			WHEN lac.User_Id IS NULL AND laa.User_Id IS NOT NULL THEN 2
			WHEN lac.User_Id IS NULL and laa.User_Id IS NULL THEN 3 
			end as priority
		from Module_Audiences ma
		JOIN Module_Activities_Mapping mam on ma.Module_ID = mam.Module_ID
		LEFT JOIN Learner_Activity_Completion lac on mam.Activity_ID = lac.Activity_Id and ma.User_Id = lac.User_Id
		LEFT JOIN Learner_Activity_Analytics laa on mam.Activity_ID = laa.Activity_Id and ma.User_Id = laa.User_Id
		AND lac.User_Id IS NULL
		WHERE ma.Module_ID = @moduleId
		order by ma.User_Id

	INSERT INTO #tblFilterActivityGroup
		SELECT User_Id,groupId,
	(
		select top 1 status from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		) 
		as activityStatus,
		(
		select top 1 Activity_Id from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		)
		AS Activity_Id,
		(
		select top 1 languageCode from #tblActityGroup where User_Id = ta.User_Id and groupId = ta.groupId order by priority
		)AS languageCode
		FROM #tblActityGroup ta
		GROUP BY User_Id, groupId

    SET @Query = N'
        WITH cteAllowedDurationForActivity AS(
            SELECT Activity_Id,allowedDuration
            FROM Activities
            CROSS APPLY OPENJSON(Activity_Meta_Information, '+ '''$''' +') 
            WITH (allowedDuration int ' + '''$.allowedDuration'''+')
            WHERE Activity_Type_Id = 3 and Activity_Meta_Information != ''''
		)
        select 
        Display_Name as [userFullName],
        User_Name as [userName],
        Users.User_Id as [userId],
        Activity_Name as [activityName],
		(CASE WHEN Users.User_Status = 1 THEN ''Active'' WHEN Users.User_Status = 2 THEN ''Inactive'' when Users.User_Status = 3 THEN ''Locked'' ELSE ''Active'' END) as [userStatus],
        Activity_Type_ID as [activityType],
        activityStatus as [status],
        Module_Activities_Mapping.Activity_Id,
         (
            select MIN(Start_Time)
            from Learner_Activity_Analytics 
            where Learner_Activity_Analytics.Activity_Id = Learner_Activity_Completion.Activity_Id and Learner_Activity_Analytics.User_Id = Learner_Activity_Completion.User_Id 
        ) as [startedon],
        Learner_Activity_Completion.Completed_On as [completedon],
        Learner_Activity_Completion.Is_Complete as [iscomplete],
        cast(Estimated_Duration / 60.0 as decimal(18,2)) as [activityDuration],
        (select cast(
            case when Activity_Type_Id = 3 and ' + @totalTimeSpent + ' != '''' and (select allowedDuration from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id) != -1
                then dbo.MinOfTwo(
                    (select allowedDuration * 60.0 from cteAllowedDurationForActivity where Activity_Id = Module_Activities_Mapping.Activity_Id),
                    dbo.MinOfTwo(
                        ' + @totalTimeSpent + ', 
                        (2 * Estimated_Duration)
                        )
                    ) / 60.0
            when ' + @totalTimeSpent + ' != ''''
                then dbo.MinOfTwo(
                    ' + @totalTimeSpent + ', 
                    (2 * Estimated_Duration)
                ) / 60.0
            else
                null
            end
            as decimal(18,2)) from Learner_Activity_Analytics
            WHERE Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
            AND  Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id)  
        as timeSpent,
        JSON_VALUE(Mapping_Meta_Data,''$.contentLanguage'') as languageCode,
        ' + IIF(@includeScoreColumn = 1 ,'#tblActivityScore.Activity_Score as score,','') + '
        ' + IIF(@includeResultColumn = 1,'#tblActivityScore.Activity_Result as result,','') + '
        ' + @UdfSummaryColumnName + '
        from Module_Audiences 
        join Users on Module_Audiences.User_Id = Users.User_Id
        join Module_Activities_Mapping on Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
        join #tblFilterActivityGroup on #tblFilterActivityGroup.User_Id = Module_Audiences.User_Id and #tblFilterActivityGroup.Activity_Id = Module_Activities_Mapping.Activity_Id
        join Activities on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
        left join Learner_Activity_Completion on Learner_Activity_Completion.Activity_ID = Module_Activities_Mapping.Activity_ID and  Learner_Activity_Completion.User_Id = Users.User_Id
        left join #tblActivityScore on #tblActivityScore.Activity_ID = Module_Activities_Mapping.Activity_ID and #tblActivityScore.User_Id = Users.User_Id
        left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
        where Module_Audiences.Module_ID = ' + cast(@moduleId as nvarchar(max))+ ' order by '+IIF('true'=@ColumnEncrytpionEnabled,'',' [UserFullName], ')+' [activityName]'

    EXEC(@Query)

END
Go

---- End of Script 4
CREATE OR ALTER PROCEDURE [dbo].[GetAssignmentAnalytics]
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
	@searchText NVARCHAR(150) = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null
AS
BEGIN

DECLARE @ColumnEncrytpionEnabled BIT
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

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

	DECLARE @moduleId INT 
	SET @moduleId = (SELECT TOP 1 Module_Id FROM Module_Activities_Mapping
							WHERE Activity_ID = (Select top 1 Activity_ID from #tblActivityIds));

	CREATE TABLE #tblFilteredUserIds
	(
	User_Id INT
	)
	IF (ISNULL(@columnEncrytpionEnabled, 0) = 1)
	BEGIN
		INSERT INTO #tblFilteredUserIds
		EXEC FilterUserIdsForEncryptedDB @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,null,null,null,null,@searchStringForEncryption,null,null,null
	END
	ELSE
	BEGIN		
		insert into #tblFilteredUserIds
		EXEC FilterUserIds @udfFilterJson,null,null,null,null,@adminUserId,@firstName,@lastName,@userName,@email,null,null,null,null,@searchText,null,null,null
	END
	CREATE TABLE #tblUserIds ( UserId INT, DisplayName NVARCHAR(MAX), UpdatedOn Datetime )
	
	Declare @paginatedQuery nvarchar(max)
	Set @paginatedQuery = '	INSERT INTO #tblUserIds  
							SELECT DISTINCT Module_Audiences.User_Id,U.Display_Name,U.Updated_On
							FROM Module_Audiences 
							INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = Module_Audiences.User_Id
							Inner Join Users U on Module_Audiences.User_Id= U.User_Id
							WHERE Module_ID = ' + cast(@moduleId as nvarchar(20)) +'
							'+case when @isPaginated = 1
							then
							+' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' U.Updated_On',' U.Display_Name') 
							+' OFFSET '+cast(@offSet as nvarchar(20))+' ROWS 
							FETCH NEXT '+cast(@rowCount as nvarchar(20))+' ROWS ONLY
							'
							else ' ORDER BY '+IIF('true' = @ColumnEncrytpionEnabled,' U.Updated_On',' U.Display_Name') end
							+
							'
	'
	EXEC(@paginatedQuery)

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
	User_Status,
	Organisation_Meta_Data_Definitions.Field_Name as fieldName,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	from Users
	INNER JOIN #tblUserIds USER_IDS ON USER_IDS.UserId = Users.User_Id
	left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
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

	DECLARE @filterQuery NVARCHAR(MAX) 
	SET @filterQuery = '';
	IF @viewType = 10
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores)
	End
	ELSE 
	Begin
		SET @totalUserCount =  (SELECT COUNT(User_Id) FROM #tblAssignmentUserScores where Participant_Status =  @viewType)
		SET @filterQuery = ' where Participant_Status = '+cast(@viewType as varchar(10))+' '
	END

	DECLARE @aliasForUserFullName NVARCHAR(100) 
	SET @aliasForUserFullName = case when @isReport = 1 then '[User Name]' else '[User Full Name]' end
	DECLARE @aliasForUserName NVARCHAR(100) 
	SET @aliasForUserName = case when @isReport = 1 then '[User Id]' else '[User Name]' end

	--Mark Score as NULL if not completed--
	DECLARE @activityId int = (select top 1 Activity_ID from #tblActivityIds)
	DECLARE @json NvarChar(MAX) = (select Activity_Meta_Information from Activities where Activity_ID=@activityId)
	Declare @minEvaluators int = (select minEvaluatorCount
	from openjson(@json)
	with (minEvaluatorCount int))
	print (@minEvaluators)
	DECLARE @passPercentage int = (select passPercentage
	from openjson(@json)
	with (passPercentage int)) 
	Declare @isPassNeeded bit = (select isPassNeeded
	from openjson(@json)
	with (isPassNeeded bit))
	print (@isPassNeeded)
	if (@isPassNeeded=1)
	begin
		--drop table #gradedByEvaluators
		create table #gradedByEvaluators (User_Id int, Graded_By_Evaluators_Count int)
		--drop table #evaluatorMapping
		create table #evaluatorMapping (User_Id int, jsonValue nvarchar(max))
		insert into #evaluatorMapping select u.UserId, User_Response_MetaData from Question_User_Responses q
		join #tblUserIds u on q.User_Id=u.UserId
		where Question_Id = (select top 1 Question_Id from Question_Collection where Question_Context_Id=@ActivityId)
	
		insert into #gradedByEvaluators 
		select user_id, 0 from #evaluatorMapping where jsonValue=''

		delete from #evaluatorMapping
		where jsonValue=''

		insert into #gradedByEvaluators
		SELECT e.User_Id, 
		count(additionalEvaluations.gradedByUserId)
		FROM #tblUserIds u
		join #evaluatorMapping e on u.UserId=e.User_Id
		OUTER APPLY OPENJSON (jsonValue, N'$.additionalEvaluations')
		  WITH (
			gradedByUserId int)
			  AS additionalEvaluations		
		group by e.User_Id
		
		update #gradedByEvaluators
		set Graded_By_Evaluators_Count = Graded_By_Evaluators_Count+(select count(gradedByUserId) from openjson(jsonValue)
		with (gradedByUserId varchar(20) '$.gradedByUserId')) from #evaluatorMapping e join #tblUserIds u on e.User_Id=u.UserId
		where #gradedByEvaluators.User_id=e.User_Id

		update #tblAssignmentUserScores
		set User_Score = null where User_Id in 
		(Select User_Id from #gradedByEvaluators where Graded_By_Evaluators_Count < @minEvaluators)
	end

	SET @Query = 
	N'	
	select 
	participantUserDetails.Display_Name as '+@aliasForUserFullName+',
	participantUserDetails.User_Name as '+@aliasForUserName+',
	'+case when @isReport = 0
	then
	'participantUser.User_Id,'
	else  '' end +'
	participantUserDetails.Email as [User Email],
	Total_Score as [Total Score],
	case when Participant_Status = 3 then null else User_Score end as [User Score],
	case when User_Score is not null then cast((User_Score/Total_Score*100) as decimal(18,2)) else null end as [Score Percentage],
	'+case when @passPercentage > 0
	then+
		'case when User_Score is not null then 
		case when cast((User_Score/Total_Score*100) as int)>='+CAST(@passPercentage AS varchar)+' then ''PASS''
		else ''FAIL'' end
		else null end'
	else  +
		' case when User_Score is not null then
		''PASS''
		else null end' end +' as [Result],'+
	' case when User_Score is not null then (select count(Attempt_Number)+1 from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id)
	else null end
	as [AttemptCount],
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
	(select count(Attempt_Number) from Assignment_Participants_Past_Attempts 
	where Assignment_Id = Learner_Activity_Completion.Activity_Id and Participant_User_Id = participantUser.User_Id) as [ReattemptCount],
	Learner_Activity_Completion.Completed_On as [Completed On],
	'+ @ColumnName + '
	from #tblAssignmentUserScores 
	LEFT JOIN Module_Audiences on #tblAssignmentUserScores.User_Id = Module_Audiences.User_Id and Module_Audiences.Module_ID = '+ (cast( @moduleId as varchar(10))) +'
	LEFT JOIN Learner_Activity_Completion on #tblAssignmentUserScores.User_Id = Learner_Activity_Completion.User_Id and Learner_Activity_Completion.Activity_Id IN ('+ @assignmentIds +')
	INNER JOIN #tblUserDetails as participantUser ON participantUser.User_Id = #tblAssignmentUserScores.User_Id
	INNER JOIN Users as participantUserDetails on participantUserDetails.User_Id = participantUser.User_Id 
	'+@filterQuery + 
	''

	EXEC(@Query)

END


GO

---- End of Script 5


SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
-- =============================================
-- Create Date: <Create Date, October 5 2022, >
-- Description: <Description, SP For Calculating Scorecard Points, >
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[CalculateScorecardPoints]
	@scorecardId INT
AS
BEGIN

--DROP Table If exists #tmpJourneyEvaluationInfo
--DROP Table If exists #tblChildElements
--DROP Table If exists #tblChildElementScore
--DROP Table If exists #tblParentScore
--DROP Table If exists #tblParentScore
--DROP Table If exists #tblJourneyScore
--Declare @scorecardId int = 175

Declare @journeyId int 
Declare @canCheckThreshold nvarchar(10)
Declare @assignmentFlow int
Declare @query nvarchar(max)
Declare @durationDays int
Declare @subjectiveAssementElementType int = 6
Declare @quizElementType int = 7

CREATE TABLE #tmpJourneyEvaluationInfo  
(  
	Journey_Id INT,  
	Evaluation_Id INT,  
	Evaluation_Run_Id INT,  
	User_Id INT  
)
CREATE TABLE #tblChildElements
(
	scorecardId int,
	userId int,
	componentId int,
	componentType int,
	parentComponentId int,
	userPercentage float null,
	weightage float,
	threshold float
)
CREATE TABLE #tblChildElementScore
(
	userId int,
	componentId int,
	componentType int,
	parentComponentId int,
	score float null,
	result nvarchar(100)
)
CREATE TABLE #tblParentScore
(
	userId int,
	componentId int,
	componentType int,
	score float,
	result nvarchar(100)
)
CREATE TABLE #tblJourneyScore
(
	userId int,
	journeyScore float,
	isFinal int,
	result nvarchar(100)
)
Set @journeyId = (Select Entity_Id from scorecards where Entity_type = 2 and Scorecard_Id = @scorecardId)
Set @canCheckThreshold = (Select Json_Value(ScoreCard_MetaData,'$.includeElementPassCriteria') From scorecards where Entity_type = 2 and Scorecard_Id = @scorecardId
							and ScoreCard_MetaData is not null and ISJSON(ScoreCard_MetaData) > 0)
Set @assignmentFlow = (Select Cast(ISNULL(JSON_VALUE(Journey_MetaData,'$.assignmentFlow'),0) as int) From Learner_Journeys where Journey_Id = @journeyId and ISJSON(Journey_MetaData)>0)
Set @durationDays = (Select ISNULL(max(Launch_Day),0) From Journey_Mandatory_Learning where Journey_Id = @journeyId)

BEGIN
	Insert Into #tmpJourneyEvaluationInfo
	Select  
	jm.Journey_Id,  
	Evaluation_Id,  
	Evaluation_Run_Id,  
	ju.User_Id  
	From   
	Journey_Mandatory_Learning jm  
	INNER JOIN Journey_Users ju on jm.Journey_Id = ju.Journey_Id  
	CROSS APPLY OPENJSON(ju.Journey_User_Meta)  
	WITH(  
	EvaluationRuns nvarchar(MAX)  '$.evaluationRuns' AS JSON  
	)  
	CROSS APPLY OPENJSON(EvaluationRuns) WITH (  
	LaunchDay INT '$.launchDay',  
	Evaluation nvarchar(max) '$.evaluations' AS JSON  
	)  
	CROSS APPLY OPENJSON(Evaluation) WITH (  
	Evaluation_Id INT '$.evaluationId',  
	Evaluation_Run_Id INT '$.evaluationRunId'  
	)  
	where jm.Journey_Id = @journeyId
	GROUP BY jm.Journey_Id, Evaluation_Id, Evaluation_Run_Id, ju.User_Id  
END
--(Activity_Type_Id + 4) For Checking Subjective element type and quiz element type in Scorecard
BEGIN
	SET @query = '
	Insert Into #tblChildElements
	Select '+Cast(@scorecardId as nvarchar(10))+',sucs.User_Id,sc.Component_Id,sucs.component_Type,sc.Parent_Component_Id,
	case when sucs.component_Type = 3 then (Select Case When Completion_Percentage = 0 then NULL else Completion_Percentage End From Module_Audiences Where user_Id = sucs.user_Id and module_Id = sucs.component_Id)
		when sucs.component_Type = 4 then (Select Case When Percentage_Completion = 0 then NULL else Percentage_Completion End From Artifact_Audiences Where user_Id = sucs.user_Id and Artifact_Id = (Select Artifact_Id from Artifacts where id = sucs.component_Id))
		when sucs.component_Type = 5 then 
			case when (Select Evaluation_Status From Evaluation_Audiences where Evaluation_Id = sucs.component_Id and Evaluatee_user_Id = sucs.user_Id and Evaluation_Run_Id =
			(Select top 1 Evaluation_Run_Id from #tmpJourneyEvaluationInfo where User_Id = sucs.user_Id and Evaluation_Id = sucs.component_Id and Journey_Id='+Cast(@journeyId as nvarchar(10))+')) = 1
			then 100 else NULL end
		when sucs.component_Type = 6 then (Select Case When ISNULL(User_Score,0) = 0 then NULL else User_Score End From ScoreCard_Custom_Component_User_Scores where User_Id = sucs.user_Id and custom_Component_Id = sucs.component_Id and ScoreCard_Id = sucs.Scorecard_Id)
		When sucs.component_Type = 2 and (Select (Activity_Type_ID + 4) from Activities where activity_Id = sucs.Component_Id) = '+Cast(@subjectiveAssementElementType as nvarchar(10))+' then 
			case when (select Json_Value(Grading_Settings,''$.allowGrading'') From Assignments Where Assignment_Id = sucs.Component_Id) = ''true''
				then (Select UserScorePercentage From Assignment_grades_View where userId = sucs.user_Id and ActivityId = sucs.Component_Id) else (Select ISNULL(Is_Complete,0)*100 From Learner_Activity_Completion where User_Id = sucs.user_Id and Activity_Id = sucs.Component_Id) End
		When sucs.component_Type = 2 
			and (Select (Activity_Type_ID + 4) from Activities 
			where activity_Id = sucs.Component_Id) = '+Cast(@quizElementType as nvarchar(10))+' then
			(Select 
				max(Activity_Score) 
				From Learner_Activity_Completion 
				where user_Id = sucs.user_Id 
				and Activity_Id 
					in (select 
							mam2.Activity_Id 
							from Module_Activities_Mapping mam1 
							join Module_Activities_Mapping mam2 
							on JSON_VALUE(mam1.Mapping_Meta_Data,''$.groupId'') = JSON_VALUE(mam2.Mapping_Meta_Data,''$.groupId'')
							where mam1.Activity_Id = sucs.component_Id)
					) 
		when sucs.component_Type = 2 
			and (Select COUNT(Is_Complete) From Learner_Activity_Completion 
			where user_Id = sucs.user_Id 
				and Activity_Id 
				in (select 
						mam2.Activity_Id 
						from Module_Activities_Mapping mam1 
						join Module_Activities_Mapping mam2 
						on JSON_VALUE(mam1.Mapping_Meta_Data,''$.groupId'') = JSON_VALUE(mam2.Mapping_Meta_Data,''$.groupId'')
						where mam1.Activity_Id = sucs.component_Id)
					) > 0 then 100 else NULL
	end as userPercentage,
	sc.Weightage,sc.Threshold 
	From Scorecard_Components sc
	Inner Join Scorecard_user_component_score sucs on sc.component_Id = sucs.component_Id and sc.ScoreCard_Id = sucs.ScoreCard_Id'+
	IIF(@assignmentFlow = 3,'Inner Join Journey_Users ju on ju.user_Id = sucs.user_Id','')+'
	Where sc.scorecard_Id ='+ Cast(@scorecardId as nvarchar(10)) +'and sc.component_Type <> 1 '+
	IIF(@assignmentFlow = 3, 'and DATEDIFF(DAY,ju.Launched_Date,GETUTCDATE()) <= '+Cast(@durationDays as nvarchar(10))+'', '')+''
	--print(@query)
	EXEC(@query)
END

BEGIN
	Insert Into #tblChildElementScore
	Select userId,componentId,componentType,parentComponentId,
	case when userPercentage is null then null else (ISNULL(userPercentage,0)*(ISNULL(weightage,0)/100)) end as userScore,
	Case When ISNULL(userPercentage,0) >= threshold then 'pass' else 'fail' end as result
	From #tblChildElements
END

BEGIN
	Insert Into #tblParentScore
	Select sucs.user_Id,sucs.Component_Id,sucs.Component_Type,
	(Sum(ISNULL(eleScore.Score,0))*(ISNULL(sc.Weightage,0)/100)) as parentScore,
	Case When (Sum(ISNULL(eleScore.Score,0))) >= sc.Threshold then 'pass' else 'fail' end as Result 
	From Scorecard_user_Component_Score sucs
	Inner Join scorecard_Components sc on sc.Component_Id = sucs.component_Id and sc.ScoreCard_Id = sucs.Scorecard_Id
	Inner Join #tblChildElements ele on ele.parentComponentId = sucs.Component_Id and ele.userId = sucs.User_Id
	Inner Join #tblChildElementScore eleScore on eleScore.componentId = ele.componentId and eleScore.userId = ele.userId 
	where sucs.Scorecard_Id = @scorecardId and sucs.Component_Type = 1 
	group by sucs.user_Id,sucs.Component_Id,sucs.Component_Type,sc.Weightage,sc.Threshold
END

BEGIN
	Update sucs
	Set sucs.Score = eleScore.Score,
	sucs.Pass_Result = eleScore.result,
	sucs.Updated_On = GETUTCDATE()
	From Scorecard_user_component_score sucs
	Inner Join #tblChildElementScore eleScore on eleScore.componentId = sucs.Component_Id and eleScore.userId = sucs.user_Id
	Where sucs.ScoreCard_Id = @scorecardId

	Update sucs
	Set sucs.Score = parentScore.score,
	sucs.Pass_Result = parentScore.result,
	sucs.Updated_On = GETUTCDATE()
	From Scorecard_user_component_score sucs
	Inner Join #tblParentScore parentScore on sucs.user_Id = parentScore.userId and sucs.Component_Id = parentScore.componentId
	Where sucs.ScoreCard_Id = @scorecardId and sucs.Component_Type = 1
END

IF EXISTS(Select componentId From #tblChildElements)
BEGIN
	Insert Into #tblJourneyScore
	Select sucs.user_Id,sum(ISNULL(sucs.Score,0)) as journeyScore,
	Case When (Select Cast(Is_Complete as int)  from Journey_user_Summary where journey_Id = @journeyId  and user_Id = sucs.user_Id) = 1 then 1 else 0 end,
	Case when @canCheckThreshold = 'false' then
		Case when (Select Pass_Criteria_Score From Scorecards where Scorecard_Id = @scorecardId) <= (sum(ISNULL(sucs.Score,0))) then 'pass' else 'fail' end else MIN(sucs.Pass_Result) end
	From scorecard_user_component_score sucs
	where sucs.scorecard_Id = @scorecardId and sucs.Component_Id in (Select Component_Id From ScoreCard_Components where ScoreCard_Id = @scorecardId and Parent_Component_Id = 0)
	group by sucs.user_Id
END

Update sus 
Set sus.Score = #tblJourneyScore.journeyScore,
sus.Is_Final = #tblJourneyScore.isFinal,
sus.Pass_Result = #tblJourneyScore.result,
sus.Updated_On = GETUTCDATE()
From scorecard_user_score sus
Inner join #tblJourneyScore on #tblJourneyScore.userId = sus.user_Id
Where sus.ScoreCard_Id = @scorecardId

END

GO
---- End of Script 6


/****** Object:  StoredProcedure [dbo].[GetUserDetails]    Script Date: 22-08-2022 5.37.54 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER PROCEDURE [dbo].[GetUserDetails]
	@userIds NVARCHAR(max),
	@adminUserId INT,
	@fetchAllowedViews BIT = 0,
	@userStatus NVARCHAR(max) = '[1,2,3,4]',
	@includeDeletedUser BIT = 0,
	@includeManagerDetail BIT = 1,
	@includeDates BIT = 1,
	@includePreferredLanguage BIT = 1,
	@timezoneOffsetInMins INT = 0
AS
BEGIN

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1

--DROP TABLE IF EXISTS #tblUserContext
--DROP TABLE IF EXISTS #tblDeletedUserContext
--DROP TABLE IF EXISTS #tblAllowedUserIds
--DROP TABLE IF EXISTS #tblUserStatusLog
--DROP TABLE IF EXISTS #tblUserManagerSummary
--DROP TABLE IF EXISTS #tblUserIds
--DROP TABLE IF EXISTS #tblUserManagers
--DROP TABLE IF EXISTS #tblUserSessions

CREATE TABLE #tblUserContext
(
User_Id INT,
User_Context_Names NVARCHAR(200)
)

CREATE TABLE #tblAllowedUserIds
(
	User_Id INT
)

CREATE TABLE #tblUserStatusLog
(
User_Id INT,
Deactivation_on DATETIME
)

CREATE TABLE #tblUserManagerSummary
(
User_Id INT
)

CREATE TABLE #tblUserIds
(
User_Id INT
)
CREATE CLUSTERED INDEX clIndx_tblUserIds ON #tblUserIds (User_Id);

CREATE TABLE #tblUserManagers
(
User_Id INT,
Manager_Id INT,
Manager_Type_Id INT,
Updated_On DateTime
)

CREATE TABLE #tblUserSessions
(
User_Id INT,
Login_Time NVARCHAR(50)
)
    DECLARE @UdfHeaderColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerHeaderColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerHeaderColumnUserName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerColumnName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerColumnUserName AS NVARCHAR (MAX) = NULL;
    DECLARE @ManagerTableColumns AS NVARCHAR (MAX) = NULL;
    DECLARE @Query AS NVARCHAR (MAX) = NULL;
    DECLARE @DeletedUsersQuery AS NVARCHAR (MAX) = NULL;
    DECLARE @includeDeactivatedOn AS BIT = NULL;
    DECLARE @capturePreferredLanguage AS NVARCHAR (10) = NULL;
    DECLARE @columnEncryptionEnabled AS BIT = NULL;
    SET @columnEncryptionEnabled = (SELECT CAST (JSON_VALUE(Setting_Value, '$.piiDataEncyrpted') AS BIT)
                                    FROM   Application_Settings
                                    WHERE  Setting_Id = 41);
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


IF @includeDeletedUser = 1
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id FROM Users_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserManagers
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	UNION 
	SELECT User_Id, Manager_Id, Manager_Type_Id, Updated_On FROM User_Managers_Deleted
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id 
	UNION
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions_DELETED 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'

	EXEC(@Query)
END
ELSE
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserIds
	SELECT User_Id FROM Users
	'
	+ IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','')

	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserSessions
	SELECT User_Id, CAST(MAX(Login_Time) AS DATETIME) AS Login_Time FROM User_Sessions 
	' + IIF(@userIds is not null,' Where User_Id in (' + @userIds + ')','') + '
	GROUP BY User_Id
	'
	

	EXEC(@Query)
END
    SET @capturePreferredLanguage = (SELECT JSON_VALUE(Setting_Value, '$.clientDefaults.capturePreferredLanguage')
                                     FROM   Application_settings
                                     WHERE  Setting_Id = 42);
    SELECT @UdfHeaderColumnName = ISNULL(@UdfHeaderColumnName + ',', '') + udfHeaderColumnName
    FROM   (SELECT Field_Id,
                   CASE WHEN Field_Type = 'String' THEN 'Field_Value_' + CAST (Field_ID AS VARCHAR (10)) ELSE 'List_Item_Value_' + CAST (Field_ID AS VARCHAR (10)) END + ' as [' + Field_Name + ']' AS udfHeaderColumnName
            FROM   Organisation_Meta_Data_Definitions) AS columnNames;
    IF (@includeManagerDetail = 1)
        BEGIN
            SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerSummary.[' + Manager_Type_Name + ' User_Id]) as [' + Manager_Type_Name + ' (Manager Type)]' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerSummary.[' + Manager_Type_Name + ' User_Id]) as [' + Manager_Type_Name + ' User Id (Manager Type)]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerColumnName = ISNULL(@ManagerColumnName + ', ', '') + QUOTENAME(Manager_Type_Name)
            FROM   (SELECT DISTINCT Manager_Type_Name AS Manager_Type_Name,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnNames;
            SELECT @ManagerColumnUserName = ISNULL(@ManagerColumnUserName + ', ', '') + QUOTENAME(Manager_Type_Name)
            FROM   (SELECT DISTINCT CONCAT(Manager_Type_Name, ' ', 'User Id') AS Manager_Type_Name,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnUserIds;
            SELECT @ManagerTableColumns = ISNULL(@ManagerTableColumns + ', ', '') + columnName
            FROM   (SELECT DISTINCT QUOTENAME(Manager_Type_Name + ' User_Id') + ' VARCHAR(1000)' AS columnName,
                                    Manager_Type_Id
                    FROM   Manager_Type_Definitions) AS columnNames;
            SET @Query = 'ALTER TABLE #tblUserManagerSummary ADD ' + @ManagerTableColumns;
            EXECUTE (@Query);
            SET @Query = N'
		insert into #tblUserManagerSummary
		Select p1.User_Id, ' + @ManagerColumnName + ' from
		(select * from
		(
			select 
			Users.User_Id,
			Manager_Type_Name as Manager_Type_Name,		
			(
				select top 1 User_Id from Users
				where User_Id = User_Managers.Manager_Id
			) as Manager_Name
			from #tblUserIds
			inner join Users on #tblUserIds.User_Id = Users.User_Id 
			left join User_Managers on Users.User_Id = User_Managers.User_Id
			left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
		) as sourcetable
		PIVOT 
		(
			MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
		) as PivotTable) as p1
		';
EXEC(@Query)

IF @includeDeletedUser = 1
BEGIN
	SET @Query =
		N'
			insert into #tblUserManagerSummary
			Select p1.User_Id, ' + @ManagerColumnName + ' from
			(select * from
			(
				select 
				Users_Deleted.User_Id,
				Manager_Type_Name as Manager_Type_Name,		
				(
					select top 1 User_Id from Users
					where User_Id = #tblUserManagers.Manager_Id
				) as Manager_Name
				from #tblUserIds
				inner join Users_Deleted on #tblUserIds.User_Id = Users_Deleted.User_Id 
				left join #tblUserManagers on Users_Deleted.User_Id = #tblUserManagers.User_Id
				left join Manager_Type_Definitions on #tblUserManagers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Name) FOR Manager_Type_Name in (' + @ManagerColumnName + ')
			) as PivotTable) as p1
			';
                    EXECUTE (@Query);
                END
        END
    DECLARE @allowedUserIdsForAdminAccessCount AS INT = NULL;
    SET @allowedUserIdsForAdminAccessCount = (SELECT COUNT(User_Id)
                                              FROM   GetAllowedUserIdsForAdminAccess(@adminUserId));
    IF @allowedUserIdsForAdminAccessCount > 0
        BEGIN
            INSERT INTO #tblAllowedUserIds
            SELECT User_Id
            FROM   GetAllowedUserIdsForAdminAccess(@adminUserId);
            IF NOT EXISTS (SELECT User_Id
                           FROM   #tblAllowedUserIds
                           WHERE  User_Id = @adminUserId)
                BEGIN
                    INSERT  INTO #tblAllowedUserIds (User_Id)
                    VALUES                         (@adminUserId);
                END
        END
    IF EXISTS (SELECT value
               FROM   OPENJSON (@userStatus)
               WHERE  value IN (2, 3))
        BEGIN
            SET @Query = N'
	insert into #tblUserStatusLog 
	select User_Id,max(Changed_On) from users_status_log 
	where New_User_Status in (2,3) 
	' + IIF (@userIds IS NOT NULL, ' and User_Id in (' + @userIds + ')', '') + '
	group by User_Id
	';
            EXECUTE (@Query);
            SET @includeDeactivatedOn = 1;
        END
    IF @includeDeletedUser = 1
        BEGIN
            SET @includeDeactivatedOn = 1;
            CREATE TABLE #tblDeletedUserContext (
                User_Id            INT           ,
                User_Context_Names NVARCHAR (200)
            );
            IF @fetchAllowedViews = 1
                BEGIN
                    SET @DeletedUsersQuery = N'
			insert into #tblDeletedUserContext
			select	
			Users_Deleted.User_Id,
			STUFF((SELECT '', '' + ISNULL(User_Context_Terminology_Name,'''') + '' View''
			from OPENJSON(User_Contexts,''$'') 
			inner join UserContext_View on value = User_Context_Id
			FOR XML PATH('''')), 1, 1, '''')
			FROM Users_Deleted
			where ISJSON(User_Contexts) = 1 ' + IIF (@userIds IS NOT NULL, ' and User_Id in (' + @userIds + ')', '');
                    EXECUTE (@DeletedUsersQuery);
                END
            SET @DeletedUsersQuery = N'
	select 
	Display_Name as [User Name],
	First_Name as [First Name],
	Last_Name as [Last Name],
	Users_Deleted.User_Name as [User Id],
	Email as [User Email],
	Mobile_Number as [Mobile Number],
	''Deleted'' as Status,
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Created On],
	CAST(SWITCHOFFSET(Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Modified Date],
	CAST(SWITCHOFFSET(Login_Time,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Login Date],', '') + '
	' + IIF (@capturePreferredLanguage = 'true'
                                                                                                                                                                                                                                                                                                                                                                                       AND @includePreferredLanguage = 1, 'case when User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],', '') + '
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Deleted On / Deactivated on],', '') + '
	' + IIF (@fetchAllowedViews = 1, 'User_Context_Names as [Allowed Views],', '') + '
	' + IIF (@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName + ',', '') + '
	' + IIF (@ManagerHeaderColumnUserName <> '', @ManagerHeaderColumnUserName + ',', '') + '
	' + @UdfHeaderColumnName + '
	from Users_Deleted
	' + IIF (@fetchAllowedViews = 1, 'inner join #tblDeletedUserContext on Users_Deleted.User_Id = #tblDeletedUserContext.User_Id', '') + '
	' + IIF (@includeManagerDetail = 1, ' left join #tblUserManagerSummary on Users_Deleted.User_Id = #tblUserManagerSummary.User_Id ', '') + 'left join UDF_Summary on Users_Deleted.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users_Deleted.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users_Deleted.User_Preferred_language = Constants_Language.Disprz_Language_code
	where Users_Deleted.User_Id in (' + ISNULL(@userIds, 'Users_Deleted.User_Id') + ') and 
	(
		' + CAST (@allowedUserIdsForAdminAccessCount AS VARCHAR (20)) + ' = 0
		OR
		Users_Deleted.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) ';
        END
    IF @userStatus IS NOT NULL
        BEGIN
            SET @Query = N'
	select
	Users.Display_Name as [User Name],
	Users.First_Name as [First Name],
	Users.Last_Name as [Last Name],
	Users.User_Name as [User Id],
	Users.Email as [User Email],
	Users.Mobile_Number as [Mobile Number],
	case when Users.User_Status = 1 then ''Active'' when Users.User_Status = 2 then ''Inactive'' when Users.User_Status = 3 then ''Locked'' when Users.User_Status = 4 then ''Guest'' else ''Active'' end as Status,
	' + IIF (@includeDates = 1, 'CAST(SWITCHOFFSET(Users.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Created On],
	CAST(SWITCHOFFSET(Users.Updated_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Modified Date],
	CAST(SWITCHOFFSET(Login_Time,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Last Login Date],', '') + '
	' + IIF (@capturePreferredLanguage = 'true'
			AND @includePreferredLanguage = 1, 'case when Users.User_Preferred_Language is null then ''English'' else Language_Name end as [User Preferred Language],', '') + '
	' + IIF (@includeDeactivatedOn = 1
            AND @includeDates = 1, 'case when Users.User_Status = 1 OR Users.User_Status = 4 then null when Users.User_Status = 2 OR Users.User_Status = 3 then Isnull(CAST(SWITCHOFFSET(Deactivation_on,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME), CAST(SWITCHOFFSET(Users.Updated_on,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)) else null end as [Deleted On / Deactivated on],', '') + '
	' + IIF (@fetchAllowedViews = 1, 'User_Context_Names as [Allowed Views],', '') + '
	' + IIF (@ManagerHeaderColumnName <> '', @ManagerHeaderColumnName + ',', '') + '
	' + IIF (@ManagerHeaderColumnUserName <> '', @ManagerHeaderColumnUserName + ',', '') + '
	' + @UdfHeaderColumnName + '
	from Users
	' + IIF (@fetchAllowedViews = 1, 'inner join #tblUserContext on Users.User_Id = #tblUserContext.User_Id', '') + '
	left join #tblUserManagerSummary on Users.User_Id = #tblUserManagerSummary.User_Id
	left join UDF_Summary on Users.User_Id = UDF_Summary.User_Id
	left join #tblUserSessions on Users.User_Id = #tblUserSessions.User_Id
	left join Constants_Language on Users.User_Preferred_language = Constants_Language.Disprz_Language_code
	left join #tblUserStatusLog on  Users.User_Id = #tblUserStatusLog.User_Id
	where Users.User_Id in (' + ISNULL(@userIds,'Users.User_Id') + ') and
	(
	' + cast(@allowedUserIdsForAdminAccessCount as varchar(20)) + ' = 0
	OR
	Users.User_Id IN (SELECT User_Id from  #tblAllowedUserIds)
	) AND Users.User_Status in ( select value from openjson(''' + @userStatus + '''))
	' + IIF (@includeDeletedUser = 1, 'union ' + @DeletedUsersQuery + '', '') + '
	order by ' + IIF (@columnEncryptionEnabled = 1, 'CAST(SWITCHOFFSET(Users.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)', 'Users.Display_Name ');
            EXECUTE (@Query);
        END
    ELSE
        BEGIN
            IF @includeDeletedUser = 1
                BEGIN
                    SET @DeletedUsersQuery = @DeletedUsersQuery + ' order by ' + IIF (@columnEncryptionEnabled = 1, 'CAST(SWITCHOFFSET(Users_DELETED.Created_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME)', 'Users_Deleted.Display_Name ');
		    EXEC(@DeletedUsersQuery)
                END
        END
END

GO
---- End of Script 7


/****** Object:  StoredProcedure [dbo].[GetAssessmentPendingFeedbackCount]    Script Date: 03/04/2023 10:45:56 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER PROCEDURE [dbo].[GetAssessmentPendingFeedbackCount]
(
	@EvaluatorId INT
)
AS
BEGIN
    CREATE TABLE #tblAllowedUserIds
    (
        User_Id INT
    )

    CREATE TABLE #tblAssignmentSubmission
    (
        Activity_Id INT,
        Submitted BIT
    )

    INSERT INTO #tblAllowedUserIds
    SELECT User_Id FROM dbo.GetAllowedUserIdsForAdminAccess(@EvaluatorId)

    INSERT INTO #tblAssignmentSubmission
    SELECT
        Activity_Id,
        CASE WHEN
        EXISTS
        (
            SELECT 1 FROM Question_User_Responses
            WHERE Question_Id IN
            (
                SELECT 
                    Question_Id 
                FROM Question_Collection qc 
                WHERE qc.Question_Context_Type = 2 and qc.Question_Context_Id = Activities.Activity_ID
            )
        )
        THEN 1
        ELSE 0 END
    FROM Activities
    WHERE
    Activity_Type_ID = 2

    DECLARE @allowedUserIdsForAdminAccessCount INT = (SELECT COUNT(*) FROM #tblAllowedUserIds)

    DECLARE @TotalAssessmentCountQuery  NVARCHAR(MAX)=N'
    DECLARE @TotalAssessmentCount INT = 0, @CompletedAssessmentCount INT = 0
    SELECT
        @TotalAssessmentCount = COUNT(DISTINCT a.Activity_ID)
    FROM Activities a
    JOIN Module_Activities_Mapping mam ON mam.Activity_ID =a.Activity_ID
    JOIN Assignments ass ON ass.Assignment_Id = a.Activity_Id
    JOIN Modules m ON m.Module_ID = mam.Module_ID
    JOIN #tblAssignmentSubmission subm ON a.Activity_ID = subm.Activity_Id '+
    IIF(@allowedUserIdsForAdminAccessCount > 0,N' JOIN #tblAllowedUserIds aui on qur.User_Id = aui.User_Id ',' ')+'
    OUTER APPLY OPENJSON (Activity_Meta_Information, N''$.evaluators'') e
    WHERE 
    a.Activity_Type_ID = 2 
    AND (e.value ='+CAST(@EvaluatorId as VARCHAR(10))+N' or m.Module_Author='+CAST(@EvaluatorId as VARCHAR(10))+N')
    AND ISJSON(Activity_Meta_Information) = 1					
    AND ISJSON(ass.Grading_Settings) = 1
    AND CAST(JSON_VALUE(ass.Grading_Settings,N''$.allowGrading'')AS BIT) = 1
    AND subm.Submitted = 1'
    DECLARE @CompletedAssessmentCountQuery NVARCHAR(MAX)=N' SELECT 
    @CompletedAssessmentCount = COUNT(DISTINCT(a.Activity_Id))
    FROM
    (SELECT 
        a.Activity_ID, COUNT(qur.User_Id) AS CompletedUser
    FROM Activities a
    JOIN Module_Activities_Mapping mam ON mam.Activity_ID =a.Activity_ID
    JOIN Assignments ass ON ass.Assignment_Id = a.Activity_Id
    JOIN Modules m ON m.Module_ID = mam.Module_ID
    JOIN Question_Collection qc ON a.Activity_Id=qc.Question_Context_Id AND qc.Question_Context_Type = 2
    JOIN Question_User_Responses qur ON qur.Question_Id=qc.Question_Id
    OUTER APPLY 
    (
        SELECT 
            gradedByUserId 
        FROM OPENJSON(IIF(ISNULL(qur.User_Response_MetaData, '''') = '''',''{}'',IIF(ISJSON(qur.User_Response_MetaData) = 1,qur.User_Response_MetaData,''{}'' )),N''$.additionalEvaluations'')WITH(gradedByUserId int) 
        UNION
        SELECT JSON_VALUE(IIF(ISJSON(qur.User_Response_MetaData) = 1,qur.User_Response_MetaData,''{}''),''$.gradedByUserId'')
    )AS additionalEvaluations                      
    WHERE 
    ISJSON(Activity_Meta_Information) = 1 
    AND ISJSON(ass.Grading_Settings) = 1
    AND CAST(JSON_VALUE(ass.Grading_Settings,N''$.allowGrading'')AS BIT) = 1 AND
    (EXISTS (SELECT 1 FROM OPENJSON(Activity_Meta_Information,''$.evaluators'') WHERE value = '+CAST(@EvaluatorId as VARCHAR(10))+N') 
    OR
    (m.Module_Author = '+CAST(@EvaluatorId as VARCHAR(10))+N'))
    AND ISNULL(additionalEvaluations.gradedByUserId,0) = '+CAST(@EvaluatorId as VARCHAR(10))+N' 
    AND ISJSON(qur.User_Response_MetaData) = 1
    GROUP BY a.Activity_ID
    ) A
    OUTER APPLY
    (
        SELECT COUNT(qur.User_Id) AS totalUserCount
        FROM Question_Collection qc 
        JOIN Question_User_Responses qur ON qur.Question_Id=qc.Question_Id'+
        IIF(@allowedUserIdsForAdminAccessCount > 0,N' JOIN #tblAllowedUserIds aui on qur.User_Id = aui.User_Id ',' ')+N'
        WHERE qc.Question_Context_Id=A.Activity_ID 
        AND qc.Question_Context_Type = 2  
    ) T
    WHERE T.totalUserCount = A.CompletedUser'
    DECLARE @PendingAssessmentCountQuery NVARCHAR(MAX)=N' SELECT 
        (@TotalAssessmentCount - @CompletedAssessmentCount)
        +
        (SELECT 
            COUNT(DISTINCT(a.Assignment_Id)) 
        FROM Assignment_Participants a 
        JOIN Activities act ON act.Activity_ID = a.Assignment_Id
        JOIN Module_Activities_Mapping mam ON mam.Activity_ID =act.Activity_ID
        JOIN Modules mo ON mo.Module_ID = mam.Module_ID
        LEFT JOIN User_Managers m ON a.Participant_User_Id = m.User_Id
        WHERE  a.Participant_Status IN (2, 3, 5, 6) AND
        ((Manager_Id = '+CAST(@EvaluatorId as VARCHAR(10))+' AND (IIF(ISJSON(Activity_Meta_Information) = 1,JSON_VALUE(Activity_Meta_Information,''$.evaluatorType''),0) > 0) AND JSON_VALUE(Activity_Meta_Information,''$.evaluatorType'') = m.Manager_Type_Id)) AND ISJSON(Activity_Meta_Information) =1
        AND Manager_Id <> mo.Module_Author)'
    EXEC (@TotalAssessmentCountQuery+@CompletedAssessmentCountQuery+@PendingAssessmentCountQuery)
END
GO
---- End of Script 8


UPDATE Application_Settings SET Setting_Value = JSON_MODIFY(Setting_Value,'$.clientDefaults.allowActivityDownload',CAST(0 AS BIT)) WHERE Setting_Id = 42
GO
---- End of Script 9


DROP TABLE IF EXISTS #tblUserGrade
DROP TABLE IF EXISTS #minEvaluatorCountForQuestion
DROP TABLE IF EXISTS #averageQuestionGrade

CREATE TABLE #tblUserGrade
(
    gradedByUserId INT,
    gradedOn NVARCHAR(max),
    grade DECIMAL(18,2),
	questionId INT,
	userId INT,
    rowNumber INT
);

CREATE TABLE #minEvaluatorCountForQuestion
(
	minEvaluatorCount INT,
	questionId INT,
	activityId INT
);

CREATE TABLE #averageQuestionGrade
(
	averageGrade DECIMAL(18,2),
	questionId INT,
	userId INT
);

INSERT INTO #minEvaluatorCountForQuestion
	SELECT 
		JSON_VALUE(a.Activity_Meta_Information,'$.minEvaluatorCount'),
		qc.Question_Id AS questionId,a.Activity_ID AS activityId
    FROM Activities a
    JOIN Question_Collection qc ON a.Activity_Id = qc.Question_Context_Id
    JOIN Question_User_Responses qur ON qc.Question_Id = qur.Question_Id
	WHERE a.Activity_Type_Id=2
	AND ISJSON(a.Activity_Meta_Information)=1
	GROUP BY JSON_VALUE(a.Activity_Meta_Information,'$.minEvaluatorCount'),qc.Question_Id,a.Activity_ID

INSERT INTO #tblUserGrade
	SELECT 
		gradedByUserId,gradedOn,grade,qur.Question_Id AS questionId,qur.User_Id AS userId,
		ROW_NUMBER() OVER(PARTITION BY mc.activityId,qur.Question_Id,qur.User_Id ORDER BY gradedOn,gradedByUserId) AS rowNumber
	FROM Question_User_Responses qur
	JOIN #minEvaluatorCountForQuestion mc ON mc.questionId=qur.Question_Id
	OUTER APPLY 
	(
   		SELECT 
       		gradedByUserId,gradedOn,grade
   		FROM OPENJSON(qur.User_Response_MetaData,N'$.additionalEvaluations')
   		WITH
   		(
       		gradedByUserId INT,
       		gradedOn NVARCHAR(max),
       		grade DECIMAL(18,2)
   		) 
   		UNION
   		SELECT JSON_VALUE(qur.User_Response_MetaData,'$.gradedByUserId'),
   		JSON_VALUE(qur.User_Response_MetaData,'$.gradedOn'),
   		JSON_VALUE(qur.User_Response_MetaData,'$.grade')
	)AS additionalEvaluations
	WHERE grade IS NOT NULL
	AND ISJSON(qur.User_Response_MetaData) = 1

INSERT INTO #averageQuestionGrade
SELECT 
	CAST(AVG(grade) AS decimal(18, 2)) AS averageGrade , tug.questionId AS questionId,tug.userId AS userId
FROM #tblUserGrade tug 
JOIN #minEvaluatorCountForQuestion mc ON mc.questionId = tug.questionId 
WHERE rowNumber <= mc.minEvaluatorCount
GROUP BY tug.questionId,tug.userId

UPDATE qur SET qur.User_Response_MetaData = JSON_MODIFY(qur.User_Response_MetaData,'$.averageGrade',ag.averageGrade)
FROM Question_User_Responses qur
JOIN #averageQuestionGrade ag ON qur.Question_Id=ag.questionId and qur.User_Id=ag.userId
WHERE ISJSON(qur.User_Response_MetaData) = 1

GO
---- End of Script 10
