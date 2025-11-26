

CREATE OR ALTER PROCEDURE Evaluations_AddTypeFormQuestionsFromResponseJson
	@evaluationId INT,
	@json NVARCHAR(MAX)
AS
BEGIN

		WITH cteGroups 
		AS
		(
			select
			Title as groupName,
			type,
			fields
			FROM OPENJSON (@json,'$.fields')  
			WITH 
			(   
				title NVARCHAR(4000) '$.title',
				type VARCHAR(100) '$.type',
				fields NVARCHAR(MAX) '$.properties.fields' AS JSON
			)
			where type = 'group'
		)
		INSERT INTO Evaluation_Questions
		(
			Evaluation_Id,
			External_Question_Id,
			Evaluation_Category,
			Evaluation_Question,
			Evaluation_Question_Type,
			Points,
			Choices,
			Group_Name,
			Updated_On
		)
		select 
		@evaluationId,
		id,
		1,
		Title,
		case 
			when type = 'rating' then 1
			when type = 'yes_no' then 2
			when type = 'multiple_choice' then 3
			when type = 'long_text' then 4
			when type = 'short_text' then 4
		end,
		steps,
		choices,
		null as groupName,
		GETUTCDATE()
		FROM OPENJSON (@json,'$.fields')  
		WITH 
		(   
			id VARCHAR(200) '$.id',  
			title NVARCHAR(4000) '$.title',  
			type VARCHAR(100) '$.type',
			steps INT '$.properties.steps',
			choices NVARCHAR(MAX) '$.properties.choices' AS JSON
		)
		where type <> 'group'
		UNION ALL
		select 
		@evaluationId,
		id,
		1,
		Title,
		case 
			when groupFields.type = 'rating' then 1
			when groupFields.type = 'yes_no' then 2
			when groupFields.type = 'multiple_choice' then 3
			when groupFields.type = 'long_text' then 4
			when groupFields.type = 'short_text' then 4
		end,	
		steps,
		choices,
		groupName,
		GETUTCDATE()
		FROM 
		cteGroups CROSS APPLY
		OPENJSON (fields,'$')  
		WITH 
		(   
			id VARCHAR(200) '$.id',  
			title NVARCHAR(4000) '$.title',  
			type VARCHAR(100) '$.type',
			steps INT '$.properties.steps',
			choices NVARCHAR(MAX) '$.properties.choices' AS JSON
		)groupFields


		-- To update value property in Choices JSON --
			UPDATE eq set Choices =
			(
				select 
				id,
				ref,
				label,
				value
				from
				OPENJSON(Choices)
				WITH
				(
					id nvarchar(1000) '$.id',
					ref nvarchar(1000) '$.ref',
					label nvarchar(1000) '$.label',
					value nvarchar(1000) '$.label'
				)
				FOR JSON PATH
			) 
			FROM Evaluation_Questions eq
			JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
			eq.Evaluation_Question_Type = 3 AND ev.Evaluation_Type IN (1,4) AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND ev.Evaluation_Id = @evaluationId

			-- To update choices for Yes/No Type Question --
			UPDATE eq set Choices = N'[{"label":"No","value":2,"isSelected":false},{"label":"Yes","value":8,"isSelected":false}]'
			FROM Evaluation_Questions eq
			JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
			eq.Evaluation_Question_Type = 2 AND ev.Evaluation_Type IN (1,4) AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND eq.Choices IS NULL AND ev.Evaluation_Id = @evaluationId


			UPDATE eq set Group_Name = N'Section 1'
			FROM Evaluation_Questions eq
			JOIN Evaluations ev on eq.Evaluation_Id = ev.Evaluation_Id WHERE
			ev.Evaluation_Type IN (1,4) AND ev.TypeFormId IS NOT NULL AND ev.TypeFormId <> '' AND eq.Group_Name IS NULL
			 AND ev.Evaluation_Id = @evaluationId

		-- Insert Aggregates For Evaluation level
		DECLARE @loopCounter INT = 1
		WHILE @loopCounter <= 3
		BEGIN
			INSERT INTO Evaluation_Aggregations
			(
				Evaluation_Id,
				Evaluation_Run_Id,
				Evaluation_Question_Id,
				External_Question_Id,
				Aggregation_Type,
				Aggregation_Value,
				Choices,
				Updated_On
			)
			select
			Evaluation_Id,
			null,
			Evaluation_Question_Id,
			External_Question_Id,
			@loopCounter,
			0,
			case 
			when Evaluation_Question_Type = 1 and @loopCounter in (1,3) then 
			(
				(
					select cast(n as varchar(3)) as label,0 as aggregateValue 
					from (values(1),(2),(3),(4),(5),(6),(7),(8),(9),(10))a(n) where n < = Points
					FOR JSON PATH
				)
			) 
			when Evaluation_Question_Type = 2 and @loopCounter in (1,3) then 
			(
				(
					select * from
					(
						select 'yes' as label,0 as aggregateValue
						UNION
						select 'no' as label,0 as aggregateValue
					)a
					FOR JSON PATH
				)
			)
			when Evaluation_Question_Type = 3 and @loopCounter in (1,3) then
			(
				select label, 0 as aggregateValue

				from OPENJSON(Choices)
				WITH
				(
					label NVARCHAR(500) '$.label'
				)

				FOR JSON PATH
			)

			end,
			GETUTCDATE()
			from Evaluation_Questions
			WHERE Evaluation_Id =  @evaluationId

			SET @loopCounter = @loopCounter + 1
		END
END
GO
---- End of Script 1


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
	@datePeriodType INT = null,
	@teamFilterIds nvarchar(MAX)= null

AS

BEGIN

--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds

DECLARE @Query AS NVARCHAR(MAX)
DECLARE @applyDateFilterOn NVARCHAR(MAX) = ''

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
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,null,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,null,null,null,null,null,null,@teamFilterIds


insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId


SET @fieldType = (select Field_Type from Organisation_Meta_Data_Definitions where Field_Id = @fieldId);

IF ISNULL(@datePeriodType, 0) = 1
BEGIN
	SET @applyDateFilterOn = 'Completed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 2
BEGIN
	SET @applyDateFilterOn = 'Last_Accessed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 3
BEGIN
	SET @applyDateFilterOn = 'Published_On'
END

SET @Query = N'select 
ISNULL(' + case when @fieldType = 'String' then 'Field_Value_' + cast(@fieldId as varchar(10)) else 'List_Item_Value_' + cast(@fieldId as varchar(10)) end + ','''') as UDFName,
ISNULL(Field_Value_' + cast(@fieldId as varchar(10)) + ','''') as UDFId,
COUNT(Distinct Module_Audiences_Copy.User_Id) as LearnersCount,
COUNT(Distinct Module_Audiences_Copy.Module_ID) as CoursesCount,
AVG(Completion_Percentage) as AvgCompletionPercentage,
AVG(case when Is_Complete = 1 then Completion_Percentage else 0 end) as completionRatio
from Module_Audiences_Copy
inner join Modules on Module_Audiences_Copy.Module_ID = Modules.Module_ID
inner join #tblFilteredUserIds on Module_Audiences_Copy.User_Id = #tblFilteredUserIds.User_Id
inner join #tblFilteredModuleIds on Module_Audiences_Copy.Module_ID = #tblFilteredModuleIds.Module_ID
inner join UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id 
'
+ 
case when @fromTimePeriod is not null or @toTimePeriod is not null then
'OUTER APPLY
(
	select
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences_Copy.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Module_Audiences_Copy.Module_Id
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
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) = 0, '
	(
		(Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
		or 
		(Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
		or 
		Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' 
		or 
		Latest_Activity_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
	(
		Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
		or 
		Latest_Activity_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) != 0, '
	(
		( ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
	) 
	and ','')
	+ IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
	) 
	and ','')
	+ IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
	(
		' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + '''
	) and ','')
)
else
''
end
+
' group by Field_Value_' + cast(@fieldId as varchar(10)) + case when @fieldType = 'List' then ',List_Item_Value_' + cast(@fieldId as varchar(10)) else '' end + '
order by Field_Value_' + cast(@fieldId as varchar(10))


EXEC(@Query)

END


GO
---- End of Script 2


CREATE OR ALTER PROCEDURE Evaluations_UpdateEvaluationAggregations
	@evaluationId INT,
	@evaluationRunId INT,
	@evaluatorUserId INT
AS
BEGIN

DROP TABLE IF EXISTS  #tbl_Responses;
DECLARE @EVALUATION_TYPE__MODULE INT = 1,
        @EVALUATION_TYPE__360 INT = 2,
        @EVALUATION_TYPE__STANDALONE INT = 3,
        @EVALUATION_TYPE__OJT INT = 5;
DECLARE @AGGREGATION_TYPE__COUNT INT = 1,
    @AGGREGATION_TYPE__SUM INT = 2,
    @AGGREGATION_TYPE__AVG INT = 3;


--Fetching responses for the audience record
CREATE TABLE #tbl_Responses 
(
	Evaluation_Id int null,
	Evaluation_Run_Id int null,
	Evaluator_User_Id int null,
	Evaluation_Question_Id int null, 
	Evaluation_Question_Type int null,
	External_Question_Id NVARCHAR(100) null,
	Points int null,
    Yes_Or_No int null, 
	Choice nvarchar(max)  
)

INSERT into #tbl_Responses
  SELECT
    ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, EQ.Evaluation_Question_Type, ER.External_Question_Id, ER.Points,
    ER.Yes_Or_No, ER.Choice
  FROM Evaluation_Responses ER
  INNER JOIN Evaluation_Audiences EA
    ON ER.Evaluation_Id = EA.Evaluation_Id 
    AND ER.Evaluation_Run_Id = EA.Evaluation_Run_Id
    AND ER.Evaluator_User_Id = EA.Evaluator_User_Id
	AND EA.Evaluation_Id = @evaluationId
	AND EA.Evaluation_Run_Id = @evaluationRunId
	AND EA.Evaluator_User_Id = @evaluatorUserId

  INNER JOIN Evaluations E
    ON E.Evaluation_Id = EA.Evaluation_Id
  INNER JOIN Evaluation_Questions EQ
	ON ER.Evaluation_Question_Id = EQ.Evaluation_Question_Id
  WHERE
    -- including OJT type also to support partial save
    -- including 360 feedback for lxp essentials(only for proficiency scale questions)
     (E.Evaluation_Type = @EVALUATION_TYPE__OJT
      AND EA.Evaluation_Status = 7)
    OR (E.Evaluation_Type IN (@EVALUATION_TYPE__MODULE, @EVALUATION_TYPE__STANDALONE)
      AND EA.Evaluation_Status = 1 )
    OR (E.Evaluation_Type = @EVALUATION_TYPE__360
      AND EA.Evaluation_Status = 1 
      AND EXISTS (SELECT 1 FROM [dbo].[Evaluation_Questions]
        WHERE Evaluation_Question_Type = 3 AND Evaluation_Question_Sub_Type = 10));



--Update Aggregate_Value for each question
with ResponsesCTE
as
(
SELECT
    ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, ER.External_Question_Id,
	Count(ER.Evaluation_Id) as NewEvaluationCount,  Sum(ER.Points) as NewEvaluationSum
  FROM #tbl_Responses ER
  		group by ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, ER.External_Question_Id
),
ExistingAggregationValuesCTE
as
(
	SELECT 
		Evaluation_Id,
		Evaluation_Question_Id,
		External_Question_Id,
		Evaluation_Run_Id,
		isnull(sum([1]),0) as ExistingCount, 
		isnull(sum([2]),0) as ExistingSum
	FROM Evaluation_Aggregations 
	PIVOT (Sum(Aggregation_Value) 
		   FOR Aggregation_Type in ([1],[2])) AS pvt
    WHERE Evaluation_Id = @evaluationId
	group by Evaluation_Id, Evaluation_Question_Id,  External_Question_Id, Evaluation_Run_Id
),
FinalAggregationCTE
as
(
select 
	eavCTE.Evaluation_Id,
	eavCTE.Evaluation_Question_Id,
	eavCTE.External_Question_Id,
	eavCTE.Evaluation_Run_Id,
	eavCTE.ExistingCount + rCTE.NewEvaluationCount as FinalEvaluationCount,
	eavCTE.ExistingSum + rCTE.NewEvaluationSum as FinalEvaluationSum,
	(case 
	when (eavCTE.ExistingCount + rCTE.NewEvaluationCount) = 0 then 0
	else (eavCTE.ExistingSum + rCTE.NewEvaluationSum)/(eavCTE.ExistingCount + rCTE.NewEvaluationCount) 
	end) as FinalEvaluationAvg
FROM ExistingAggregationValuesCTE eavCTE
join ResponsesCTE rCTE on rCTE.Evaluation_Id  = eavCTE.Evaluation_Id
    AND (eavCTE.Evaluation_Run_Id = rCTE.Evaluation_Run_Id  OR rCTE.Evaluation_Run_Id IS NULL)
    AND (eavCTE.Evaluation_Question_Id = rCTE.Evaluation_Question_Id OR rCTE.Evaluation_Question_Id IS NULL)
    AND (eavCTE.External_Question_Id = rCTE.External_Question_Id OR rCTE.External_Question_Id IS NULL)
)

UPDATE EA
    SET Updated_On = GETUTCDATE(),
    Aggregation_Value =  (case 
		when EA.Aggregation_Type = @AGGREGATION_TYPE__COUNT then aggCTE.FinalEvaluationCount
		when EA.Aggregation_Type = @AGGREGATION_TYPE__SUM then aggCTE.FinalEvaluationSum
		when EA.Aggregation_Type = @AGGREGATION_TYPE__AVG then aggCTE.FinalEvaluationAvg
		end) 
	from Evaluation_Aggregations EA
	join FinalAggregationCTE aggCTE on EA.Evaluation_Id  = aggCTE.Evaluation_Id
    AND ((EA.Evaluation_Run_Id = aggCTE.Evaluation_Run_Id)  OR aggCTE.Evaluation_Run_Id IS NULL)
    AND ((EA.Evaluation_Question_Id = aggCTE.Evaluation_Question_Id) OR aggCTE.Evaluation_Question_Id IS NULL)
    AND ((EA.External_Question_Id = aggCTE.External_Question_Id) OR aggCTE.External_Question_Id IS NULL)
	


--Update Choices column for analytics 
UPDATE EA
SET Choices = (
  SELECT [label],
    CASE 
      WHEN Evaluation_Question_Type = 1 AND [label] = CAST(tbr.Points AS VARCHAR(5)) THEN aggregateValue + 1
      WHEN Evaluation_Question_Type = 2 AND [label] = 'yes' AND tbr.Yes_Or_No = 1 THEN aggregateValue + 1
      WHEN Evaluation_Question_Type = 2 AND [label] = 'no' AND tbr.Yes_Or_No = 0 THEN aggregateValue + 1
      WHEN Evaluation_Question_Type = 3 AND (
            ([label] = tbr.Choice)
            OR (LEN(tbr.Choice) > 0 AND ISJSON(tbr.Choice) = 1 AND EXISTS
                ( SELECT [value]
                  FROM OPENJSON(tbr.Choice)
                  WHERE [value] = [label]
                )
            )
          ) THEN aggregateValue + 1
      ELSE aggregateValue
    END AS aggregateValue
  FROM OPENJSON(ea.Choices)
  WITH
  (
    [label] NVARCHAR(300) '$.label',
    aggregateValue DECIMAL '$.aggregateValue'
  )
  FOR JSON PATH
)
FROM Evaluation_Aggregations EA
JOIN #tbl_Responses tbr ON 
	   (ea.Evaluation_Question_Id = tbr.Evaluation_Question_Id OR tbr.Evaluation_Question_Id IS NULL)
      AND (ea.External_Question_Id = tbr.External_Question_Id OR tbr.External_Question_Id IS NULL)
WHERE
  ea.Evaluation_Id = @evaluationId
  AND (ea.Evaluation_Run_Id = @evaluationRunId OR ea.Evaluation_Run_Id IS NULL)
  AND ea.Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)

END
---- End of Script 3


CREATE OR ALTER PROCEDURE Evaluations_AddEvaluationResponseFromTypeFormResponse
	@entityId INT,
	@runEntityId INT,
	@userId INT,
	@evaluationType INT,
	@answerJSON NVARCHAR(MAX)
AS
BEGIN
DECLARE @evaluationId INT = (select Evaluation_Id from Evaluations where Evaluation_Entity_Id = @entityId and Evaluation_Type = @evaluationType)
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
	CASE 
        WHEN ISNULL(choice, '') = '' THEN NULL 
        ELSE '[' + STRING_AGG('"' + choiceLabels.value + '"', ',') + ']'
    END,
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
	)
	OUTER APPLY STRING_SPLIT(choice, ',') AS choiceLabels
	GROUP BY 
    id, points, YesOrNo, choice, text;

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
---- End of Script 4


CREATE OR ALTER PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
	@fetchJourneySpecificDetails BIT = 0,
	@fetchCountByStatus BIT = 0,
	@primaryTags NVARCHAR(MAX) = null,
	@secondaryTags NVARCHAR(MAX) = null,
	@userIds NVARCHAR(MAX) = null,
	@datePeriodType INT = null,
	@searchStringForEncryption NVARCHAR (150)=null,
	@userNameForEncryption NVARCHAR (150)=null,
	@emailForEncryption NVARCHAR (150)=null,
	@isMyPeopleReport BIT = 0,
	@fetchDistinctBatchUsersCount BIT = 0,
	@teamFilterIds nvarchar(MAX)= null,
	@isLearnerLevelReport BIT = 0,
	@skillIds NVARCHAR(MAX) = null,
	@isExternalApi bit = 0,
	@versionFilterNumbers NVARCHAR(MAX) = null,
	@fetchLatestVersions bit = 0,
	@fetchModuleAttributes bit = 0,
	@excludeTimeSpentColumn BIT = 0

AS

BEGIN

--DROP TABLE IF EXISTS #tblUserManagerDetails
--DROP TABLE IF EXISTS #tblFilteredUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleIds
--DROP TABLE IF EXISTS #tblUserBatches
--DROP TABLE IF EXISTS #tblActivityScoresView
--DROP TABLE IF EXISTS #tblModuleDetails
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIds
--DROP TABLE IF EXISTS #tblFilteredModuleAndUserIdsWithDuplicates
--DROP TABLE IF EXISTS #tblModuleAttributes
--DROP TABLE IF EXISTS #tblStatusCounts
--DROP TABLE IF EXISTS #tblModuleJourneyNames
--DROP TABLE IF EXISTS #tblModuleAssesmentCount
--DROP TABLE IF EXISTS #tblModuleAudienceBatchMeta
-- DROP TABLE IF EXISTS #tblMaxModuleVersionIds
-- DROP TABLE IF EXISTS #tblModuleVersions

DECLARE @Query AS NVARCHAR(MAX) = null
DECLARE @iltDetailsQuery NVARCHAR(MAX) = null 
DECLARE @iltActivityDetailsQuery NVARCHAR(MAX) = null 
DECLARE @batchDetailsQuery NVARCHAR(MAX)  = null
DECLARE @OrderByQuery AS NVARCHAR(MAX)  = null
DECLARE @moduleAudienceFilter NVARCHAR(MAX)  = null
DECLARE @timeZone VARCHAR(50)  = null
DECLARE @fullDayHours DECIMAL = null
DECLARE @dateType NVARCHAR(30) = null
DECLARE @moduleDetails NVARCHAR(MAX)  = null
DECLARE @timeSpentDetails NVARCHAR(MAX) = null

DECLARE @ColumnEncrytpionEnabled BIT = null
SET @ColumnEncrytpionEnabled = (SELECT JSON_VALUE(Setting_Value,'$.piiDataEncyrpted') From Application_Settings Where Setting_Id = 41)

DECLARE @isContentRetirementEnabled BIT = ISNULL((
	SELECT 
		1 
	FROM Application_Settings
	Where setting_id = 33 AND JSON_VALUE(setting_value, '$.webEntitlements.enableContentRetirementView') = CAST(1 AS BIT)
), 0)


DECLARE @isLXPEssentialsClient BIT = CASE 
	WHEN EXISTS (
        SELECT 1 
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42
        AND value = 'lxp'
    ) 
    THEN 1 
    ELSE 0 
END

DECLARE @isLXPClient BIT = CASE 
    WHEN EXISTS (
        SELECT 1 
        FROM Application_Settings
        CROSS APPLY OPENJSON(Setting_Value, '$.clientProducts')
        WHERE Setting_Id = 42
        AND value LIKE 'lxp%'
    ) 
    THEN 1 
    ELSE 0 
END

DECLARE @isJourneyFlow BIT = 0
IF @journeyId is not null
BEGIN
	SET @isJourneyFlow = 1
END

SET @iltDetailsQuery  = ''
SET @iltActivityDetailsQuery  = ''
SET @batchDetailsQuery  = ''
SET @OrderByQuery   = ''
SET @moduleAudienceFilter  = ''
SET @timeZone  = (select Setting_Value from Application_Settings where Setting_Id = 13)
SET @fullDayHours  = 8;
SET @moduleDetails  = ''

DECLARE @selfpaced_Module INT = 1,
		@Live_Module INT = 2,
		@Mooc_Module INT = 3,
		@Classroom_Module INT = 4;

SET @fullDayHours = (select cast(JSON_Value(Setting_Value,'$.classroomModuleConfig.fullDayHours') as DECIMAL) from Application_Settings where Setting_Id = 44 and Setting_Value is not null and Setting_Value <> '' and ISJSON(Setting_Value) > 0)
DECLARE @displayTime BIT  = null
SET @displayTime = (Select JSON_VALUE(Setting_Value, '$.clientDefaults.displayTimeInCompletionReport')  from Application_Settings where Setting_Id = 42);
DECLARE @UdfSummaryColumnName AS NVARCHAR(MAX) = null
DECLARE @ModuleAttributes AS NVARCHAR(MAX) = null
DECLARE @applyDateFilterOn NVARCHAR(MAX)  = null
SET @applyDateFilterOn  = ''

DECLARE @ManagerHeaderColumnName AS NVARCHAR(MAX) = null
DECLARE @ManagerHeaderColumnUserName AS NVARCHAR(MAX) = null
DECLARE @ManagerColumnName AS NVARCHAR(MAX) = null
DECLARE @ManagerColumnUserName AS NVARCHAR(MAX) = null
DECLARE @ManagerTableColumns AS NVARCHAR(MAX) = null
DECLARE @SelectColumns NVARCHAR(MAX)  = null

DECLARE @enableSessionsForBatches BIT = null
DECLARE @externalTrainingEnabled BIT = null
DECLARE @displayProgramCategory BIT  = null
DECLARE @isClassroomModulesExists BIT = null;
DECLARE @isVersionEnabled BIT = null;
SET @displayProgramCategory = 0
SET @isClassroomModulesExists = 0;
SET @isVersionEnabled = 0;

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
declare @aliasModuleTypeId varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleTypeId','[' + @moduleTerminology + ' Type Id]') 
declare @aliasModuleAuthorId varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorId','[' + @moduleTerminology + ' Author Id]') 
declare @aliasModuleAuthorName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ModuleAuthorName','[' + @moduleTerminology + ' Author Name]') 
declare @aliasEstimatedDuration varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EstimatedDuration','[Estimated Duration (mins)]') 
declare @aliasPrimaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PrimaryTag','[Primary Tag]') 
declare @aliasSecondaryTag varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SecondaryTag','[Secondary Tag]') 
declare @aliasEnrollmentTypeDescription varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'EnrollmentTypeDescription','[Enrollment Type]')
declare @aliasModuleStatus varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ModuleStatus','[' + @moduleTerminology + ' Status]')
declare @aliasCompletionPercentage varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletionPercentage','[Completion Percentage]')
declare @aliasPublishedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PublishedOn','[Enrolled On]')
declare @aliasStartedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'StartedOn','[Started On]')
declare @aliasTimeSpent varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'TimeSpent','[Time Spent (mins)]')
declare @aliasCompletedOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'CompletedOn','[Completed On]')
declare @aliasLatestActivityOn varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'LastAccessedOn','[Last Accessed On]')
declare @aliasIsComplete varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsComplete','[Is Complete]')
declare @aliasProgramName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'ProgramName','[' + @programTerminology + ' Name]')
declare @aliasProgramCategoryName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'ProgramCategoryName','[' + @programTerminology + ' Category Name]')
declare @aliasSkillName varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillName','[' + @skillTerminology + ' Name]')
declare @aliasAssesmentCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AssesmentCount','[Assessment Count]')
declare @aliasPassCount varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'PassCount','[Pass Count]')
declare @aliasAverageScore varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'AverageScore','[Average Score Percentage]')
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
declare @aliasModuleDueDate varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleDueDate','[Due Date]')
declare @aliasJourneyName varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'JourneyName','[' + @journeyTerminology + ' Name]')
declare @aliasCostPerLearner varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'CostPerLearner','[Batch Cost]')
declare @aliasVenuedetails varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'Venue','[Venue]')
declare @aliasModuleCost varchar(50) = IIF(ISNULL(@isReport,0) = 0, 'moduleCost','[Module Cost]')
declare @aliasIsRetired varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'IsRetired','[Retirement Status]')
declare @aliasVersionNumber varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'VersionNumber','[Version Number]')
declare @aliasSkillType varchar(30) = IIF(ISNULL(@isReport,0) = 0, 'SkillType', '[' + @skillTerminology + ' Type]')

SET @timezoneOffsetInMins = @timezoneOffsetInMins * -1
SET @applyDateFilterOn = ''
IF ISNULL(@datePeriodType, 0) = 1
BEGIN
	SET @applyDateFilterOn = 'Completed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 2
BEGIN
	SET @applyDateFilterOn = 'Last_Accessed_On'
END
ELSE IF ISNULL(@datePeriodType, 0) = 3
BEGIN
	SET @applyDateFilterOn = 'Published_On'
END

DECLARE @ModuleAudiencesTable NVARCHAR(30) = null
SET @ModuleAudiencesTable =  'Module_Audiences'

IF(@moduleId is null and @moduleIds is null) AND ISNULL(@isReport, 0) = 0
BEGIN
	SET @ModuleAudiencesTable = 'Module_Audiences_Copy'
END

IF @fetchUdfDetails = 1
BEGIN
	SELECT @UdfSummaryColumnName = ISNULL(@UdfSummaryColumnName + ', ','') 
		   + columnName
	FROM (SELECT Field_Id, case when Field_Type = 'String' then 'Field_Value_' + cast(Field_ID as varchar(10)) else 'List_Item_Value_' + cast(Field_ID as varchar(10)) end + ' as [' +  IIF(ISNULL(@isReport,0) = 0, REPLACE(Field_Name,' ','_'),Field_Name) + ']' as columnName FROM Organisation_Meta_Data_Definitions) AS columnNames
END

CREATE TABLE #tblModuleAttributes
(
  Module_Id INT
)

CREATE TABLE #tblStatusCounts
(
	moduleId INT,
	totalUserCount INT,
	completedCount INT,
	inprogressCount INT,
	notStartedCount INT	
)

IF @isReport = 1 OR @fetchModuleAttributes = 1
BEGIN 

DECLARE @ModuleAttributeColumns as VARCHAR(MAX) = null
IF @isLearnerLevelReport = 0
BEGIN
    SELECT @ModuleAttributeColumns = COALESCE(@ModuleAttributeColumns + ', ','') + QUOTENAME(Attribute_Name)
    FROM
        (SELECT DISTINCT Attribute_Name
         FROM Module_Attribute_Definitions
        ) AS B
END

DECLARE @TableColumns NVARCHAR(MAX) = null
SELECT @TableColumns= ISNULL(@TableColumns + ',','') 
       + columnName
FROM (SELECT DISTINCT QUOTENAME(Attribute_Name) + ' VARCHAR(1000)' as columnName,Attribute_Name FROM Module_Attribute_Definitions) AS columnNames
ORDER BY Attribute_Name

SET @Query = 'ALTER TABLE #tblModuleAttributes ADD ' + @TableColumns
EXEC(@query)



IF @ModuleAttributeColumns <> '' AND @isLearnerLevelReport = 0
	BEGIN
		SET @Query = 'INSERT INTO #tblModuleAttributes 
					SELECT  *
				 FROM 
				 (SELECT Module_Attribute_Values.Module_Id,
				 Module_Attribute_Definitions.Attribute_Name,
				 Module_Attribute_Values.Attribute_Value
				  FROM Module_Attribute_Definitions
				  join Module_Attribute_Values on Module_Attribute_Values.Attribute_Id = Module_Attribute_Definitions.Attribute_Id
				 ) as PivotData
				 PIVOT
				 (
					MIN(Attribute_Value)
					FOR Attribute_Name IN (' + @ModuleAttributeColumns + ')
				 ) AS PivotResult'
		EXEC(@Query)
	END
END

IF @fetchManagerDetails = 1 AND @isLearnerLevelReport = 0
BEGIN
	SELECT @ManagerHeaderColumnName = ISNULL(@ManagerHeaderColumnName + ',', '') + managerHeaderColumnName
            FROM   (SELECT '(select Display_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ']' AS managerHeaderColumnName
                    FROM   Manager_Type_Definitions) AS columnNames;

    SELECT @ManagerHeaderColumnUserName = ISNULL(@ManagerHeaderColumnUserName + ',', '') + managerColumnUserName
            FROM   (SELECT '(select User_Name from Users where User_Id = #tblUserManagerDetails.[' + Manager_Type_Name + ' User Id]) as [' + Manager_Type_Name + ' User Id]' AS managerColumnUserName
                    FROM   Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnName= ISNULL(@ManagerColumnName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT Manager_Type_Name as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnNames;

	SELECT @ManagerColumnUserName= ISNULL(@ManagerColumnUserName + ', ','') 
		   + QUOTENAME(Manager_Type_Name)
	FROM (SELECT 
	DISTINCT CONCAT(Manager_Type_Name,' ','User Id') as Manager_Type_Name,Manager_Type_Id FROM Manager_Type_Definitions) AS columnUserIds;

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnName 
	FROM (SELECT DISTINCT QUOTENAME(Manager_Type_Name) + ' VARCHAR(1000)' as columnName,
	Manager_Type_Id FROM Manager_Type_Definitions)
	AS columnNames

	SELECT @ManagerTableColumns= ISNULL(@ManagerTableColumns + ', ','') 
		   + columnUserId 
	FROM (SELECT QUOTENAME(Manager_Type_Name + ' User Id') + ' VARCHAR(1000)' as columnUserId
	FROM Manager_Type_Definitions)
	AS columnUserIds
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
Result NVARCHAR(20)
)

CREATE CLUSTERED INDEX clIndx_#tblActivityScoresView ON #tblActivityScoresView (ActivityId,UserId);

CREATE TABLE #tblModuleDetails
(
Module_Id INT,
Module_Type NVARCHAR(500),
Module_Type_Id INT,
Partner_Id INT,
Primary_Tag NVARCHAR(1000),
Secondary_Tag NVARCHAR(1000),
IsRetired bit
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
Batch_Id INT,
TotalCount INT
)

CREATE TABLE #tblFilteredModuleAndUserIds
(
User_Id INT,
Module_Id INT,
Batch_Id INT,
TotalCount INT
)

CREATE TABLE #tblMaxModuleVersionIds
(
	moduleId INT
)

CREATE TABLE #tblModuleVersions
(
	versionNumber INT
)

IF (SELECT CAST(JSON_QUERY(Setting_Value, '$.selfpacedModuleConfig.versionConfig') AS NVARCHAR(MAX)) FROM Application_settings WHERE Setting_Id = 44) IS NOT NULL
BEGIN
	SELECT 
		@isVersionEnabled = ISNULL(JSON_VALUE(Setting_Value,'$.selfpacedModuleConfig.versionConfig.isVersionEnabled'),CAST(0 AS BIT))
	FROM Application_Settings 
	WHERE Setting_Id = 44
END


IF @journeyId = 0 AND @fetchJourneySpecificDetails = CAST(1 AS bit)
BEGIN
select @journeyIds = coalesce(@journeyIds + ', ', '') + cast(Journey_Id as nvarchar(5))
from Learner_Journeys WHERE Journey_Type != 2
SET @journeyId = null
END


if(ISNULL(@ColumnEncrytpionEnabled,0) = 1)
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIdsForEncryptedDB @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userNameForEncryption,@emailForEncryption,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchStringForEncryption,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
ELSE
BEGIN
	insert into #tblFilteredUserIds
	exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText,@journeyIds,null,@userIds,null,@skillId,@moduleId,@teamFilterIds
END
insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId,@journeyIds,@primaryTags,@secondaryTags,@skillIds

IF(@fetchLatestVersions = 1)
BEGIN
	INSERT INTO #tblMaxModuleVersionIds
	SELECT
		M.Module_Id AS moduleId
	FROM #tblFilteredModuleIds fmi
	INNER JOIN Modules M ON fmi.Module_Id = M.Module_ID
	INNER JOIN (
		SELECT
			MAX(Md.Version_Number) AS versionNumber,
			ISNULL(Md.Parent_Module_Id, Md.Module_Id) AS moduleId
		FROM Modules Md
		WHERE Md.Module_State IN (2, 4)
		GROUP BY ISNULL(Md.Parent_Module_Id, Md.Module_Id)
	) maxVersion ON (ISNULL(M.Parent_Module_Id, M.Module_Id) = maxVersion.moduleId) AND (maxVersion.versionNumber IS NULL OR M.Version_Number = maxVersion.versionNumber)
END

IF(@versionFilterNumbers IS NOT NULL)
BEGIN
	INSERT INTO #tblModuleVersions
	SELECT VALUE FROM STRING_SPLIT(@versionFilterNumbers,',')
END



CREATE TABLE #tblModuleAssesmentCount
(
	Module_Id INT,
	Assesment_Count INT
)

IF EXISTS (Select 1 from Modules m JOIN #tblFilteredModuleIds on m.Module_ID = #tblFilteredModuleIds.Module_Id 
WHERE m.Module_Type = 4) AND (ISNULL(@fetchIltDetails, 0) = 0 OR ISNULL(@isExternalApi, 0 ) = 1)
BEGIN
	SET @isClassroomModulesExists = 1;
END
	
CREATE TABLE #tblUserBatches
(
	User_Id INT,
	Module_Id INT,
	Batch_Id INT,
	Batch_Status INT
)

CREATE TABLE #tblModuleJourneyNames
(
Module_Id INT,
Journey_Name NVARCHAR(MAX),
User_Id INT 
)

SET @moduleAudienceFilter =
case when @isComplete is not null or @inProgress is not null or @notStarted is not null or @moduleFromDate is not null or @moduleToDate is not null or @fromTimePeriod is not null or @toTimePeriod is not null then
TRIM
('and ' FROM
        ' where '
        + IIF(@isComplete is not null, '(Is_Complete = 1 and Completion_Percentage > 0) and','')
        + IIF(@inProgress is not null, '(Is_Complete = 0 and ((Completion_Percentage > 0 and  Completion_Percentage < 100) or started_on is not null)) and','')
        + IIF(@notStarted is not null, '(Is_Complete = 0 and Completion_Percentage = 0 and started_on is null) and','')
        + IIF(@moduleFromDate is not null, 'Published_On >= ''' + cast(@moduleFromDate as varchar(100)) + ''' and ','')
        + IIF(@moduleToDate is not null, 'Published_On <= ''' + cast(@moduleToDate as varchar(100)) + ''' and ','')
        + IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) = 0, '
        (
                (Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
                or
                (Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
                or
                (Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
        )
        and ','')
        + IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
        (
                Published_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                or
                Completed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
                or
                Last_Accessed_On >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        )
        and ','')
        + IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) = 0, '
        (
                Published_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                or
                Completed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
                or
                Last_Accessed_On <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        ) and ','')
        + IIF(@fromTimePeriod is not null and @toTimePeriod is not null and isnull(@datePeriodType, 0) != 0, '
        (
                ( ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + ''' and ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + ''')
        )
        and ','')
        + IIF(@fromTimePeriod is not null and @toTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
        (
                ' + @applyDateFilterOn + ' >= ''' + cast(@fromTimePeriod as varchar(100)) + '''
        )
        and ','')
        + IIF(@toTimePeriod is not null and @fromTimePeriod is null and isnull(@datePeriodType, 0) != 0, '
        (
                ' + @applyDateFilterOn + ' <= ''' + cast(@toTimePeriod as varchar(100)) + '''
        ) and ','')
)
else
''
end

IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 1)
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	' + @moduleAudienceFilter + ' and mb.Batch_Status <> 1
	'
	EXEC(@Query)
END


IF(@isClassroomModulesExists = 1 AND ISNULL(@fetchDistinctBatchUsersCount,0) = 0)
BEGIN
	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT 
		ma.User_Id, ma.Module_Id,ma.Audience_Batch_Id,mb.Batch_Status 
	FROM Module_Audiences ma	
	JOIN #tblFilteredModuleIds ON ma.Module_ID = #tblFilteredModuleIds.Module_Id
	JOIN #tblFilteredUserIds ON ma.User_Id = #tblFilteredUserIds.User_Id
	JOIN Module_Batches mb ON ma.Module_ID = mb.Module_Id and mb.Batch_Id = ma.Audience_Batch_Id 
	' + @moduleAudienceFilter + ' and mb.Batch_Status <> 1
	'
	EXEC(@Query)

	SET @Query = N'
	INSERT INTO #tblUserBatches
	SELECT
		#tblUserBatches.User_Id,
		#tblUserBatches.Module_Id,
		batchId,
		Batch_Status
	FROM #tblUserBatches
	JOIN  ' + @ModuleAudiencesTable + ' ON  ' + @ModuleAudiencesTable + '.Module_ID = #tblUserBatches.Module_Id AND  ' + @ModuleAudiencesTable + '.User_Id = #tblUserBatches.User_Id
	CROSS APPLY 
	OPENJSON(Audience_Metadata,''$.additionalBatches'')
	WITH (
		batchId int ''$.batchId''
	)
	'
	EXEC(@Query)
END

IF @journeyIds IS NOT NULL
BEGIN
insert into #tblModuleJourneyNames
SELECT 
Journey_Mandatory_Learning.Learning_Item_Id,
Journey_Name,
JOURNEY_USERS.User_Id
from Learner_Journeys
INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
where Learner_Journeys.Journey_Id in (SELECT value FROM STRING_SPLIT( @journeyIds,',')) and Journey_Mandatory_Learning.Learning_Item_Type = 1
END 
ELSE IF @journeyId IS NOT NULL
BEGIN
	insert into #tblModuleJourneyNames
	SELECT 
	Journey_Mandatory_Learning.Learning_Item_Id,
	Journey_Name,
	JOURNEY_USERS.User_Id
	from Learner_Journeys
	INNER JOIN Journey_Mandatory_Learning ON Journey_Mandatory_Learning.Journey_Id =  Learner_Journeys.Journey_Id
	INNER JOIN JOURNEY_USERS ON  Learner_Journeys.Journey_Id = JOURNEY_USERS.Journey_Id
	INNER JOIN #tblFilteredModuleIds ON #tblFilteredModuleIds.Module_Id = Journey_Mandatory_Learning.Learning_Item_Id
	INNER JOIN #tblFilteredUserIds ON #tblFilteredUserIds.User_Id = JOURNEY_USERS.User_Id
	where Learner_Journeys.Journey_Id = @journeyId and Journey_Mandatory_Learning.Learning_Item_Type = 1
END

IF @fetchAssesmentDetail = 1 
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
	inner join #tblFilteredUserIds on  ActivityScores_View.UserId = #tblFilteredUserIds.User_Id

	Insert Into #tblModuleAssesmentCount
	Select distinct
			tblIds.Module_Id,Count(1) over(Partition by tblIds.Module_Id)
			From #tblFilteredModuleIds tblIds
			Join Module_Activities_Mapping mam on mam.Module_ID = tblIds.Module_Id
			Join Activities a on a.Activity_ID = mam.Activity_ID 
			Where
			(a.Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(mam.Activity_Id) = 1
			or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
			group by JSON_VALUE(mam.Mapping_Meta_Data,'$.groupId'),tblIds.Module_Id
			order by tblIds.Module_Id

END


IF @fetchModuleSpecificDetails = 1
BEGIN
	insert into #tblModuleDetails
	select 
	Modules.Module_ID,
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
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 1 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Primary_Tag],
	(
		select STRING_AGG(Tag_Name,'|') from Module_Tag_Mapping
		inner join Module_Tags on 
		Module_Tag_Mapping.Tag_Id = Module_Tags.Tag_Id
		where Module_Id = Modules.Module_ID
		and Is_Primary = 0 AND Tag_Name IS NOT NULL AND Tag_Name <> ''
	) as [Secondary_Tag],
    CASE 
            WHEN Modules.Is_Retired = 1 AND (DATEDIFF(SECOND,GETUTCDATE(), Modules.Removed_On) ) < 0 THEN 1 
            ELSE 0 
    END AS [IsRetired]
	from Modules
	inner join #tblFilteredModuleIds on Modules.Module_ID = #tblFilteredModuleIds.Module_Id
	inner join Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	left join MOOC_PARTNERS on Module_Type = 1 and IIF(Module_Metadata = '',0,cast(JSON_VALUE(Module_Metadata,'$.moduleCourseType') as int)) = Partner_Id
	where
	(Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
END

IF EXISTS (Select top 1 * from Program_Categories)
BEGIN
	SET @displayProgramCategory = 1
END

SET @moduleDetails = N''+ IIF(@fetchIltDetails = 1, ' CASE WHEN Modules.Module_Type = 4 THEN Batch_Start_Date ELSE Completion_Due_Date end as ', '
Completion_Due_Date as ')+ @aliasModuleDueDate +
', case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
'+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)') +
'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',
'

SET @timeSpentDetails = 
    CASE 
        WHEN ISNULL(@excludeTimeSpentColumn,0) = 0 
        THEN 
            N' case
                when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0)
                '+IIF(@fetchIltDetails = 1 , 'when Modules.Module_Type = 4  then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,iltDetails.Batch_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)' ,
                    'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)')+
                'when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
                else null end as ' + @aliasEstimatedDuration + ',
                case
                when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),(2 * Module_Est_Time))
                when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
                when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
                '+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4  then CONVERT(varchar(20),NULLIF(dbo.GetActualTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id),0))',
                    'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
                'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent)
                when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
                else null end as ' + @aliasTimeSpent + ','
        ELSE ''
    END

--The case statements inside the @SelectColumns is causing field name fetch issue while splitting only with comma. So add an extra space (', ') for seperating columns and avoid adding extra space inside inner case statement. The logic for UTIL_SplitString(@SelectColumns,', ') has been changed to split based on extra space.
SET @SelectColumns = N'
' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'TotalCount as ' + @aliasTotalCount + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 1 OR @isLearnerLevelReport = 1 ,'', ' Users.User_Id as UserId, ') + '
' + IIF(@isLearnerLevelReport = 0 , ' User_Name as ' + @aliasUserName + ', ','') + '
' + IIF(@fetchCountByStatus = 1 and ISNULL(@isReport,0) = 0,' totalUserCount, completedCount, notStartedCount, inProgressCount, ','') + ' 
' + IIF(@isLearnerLevelReport = 0 ,' Display_Name as ' + @aliasUserDisplayName + ',  Email, ','') + '
' + IIF(@isLearnerLevelReport = 0 , 'case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ', ','')
+ IIF(@fetchModuleSpecificDetails = 1 AND @fetchJourneySpecificDetails = 1,' Journey_Name as ' + @aliasJourneyName+', ','') +
+IIF(ISNULL(@isReport,0) = 0, ' Modules.Module_Id as ModuleId, ','') + ' '
+IIF(ISNULL(@isReport,0) = 0, ' #tblFilteredModuleAndUserIds.Batch_Id as Batch_Id, ','') + ' '
+ IIF(@isClassroomModulesExists = 1 AND ISNULL(@fetchIltDetails, 0) = 0, 'Module_Name + CASE WHEN (Batch_Name is not null) then ''-'' + Batch_Name else '''' end', 'Module_Name') + ' as ' + @aliasModuleName + ', ' 
+ IIF( @isVersionEnabled = 1 AND ( @moduleType IS NULL OR @moduleType = @selfPaced_Module),'Modules.Version_Number as '+ @aliasVersionNumber + ', ' , ' ' ) +
+ ' (Select TOP 1 User_Name from Users where User_Id = Module_Author) as ' + @aliasModuleAuthorId + ', '
+ ' (
		SELECT TOP 1 Display_Name from Users
		WHERE User_Id = Module_Author
	)  as ' + @aliasModuleAuthorName + ', ' 
+IIF(ISNULL(@isReport,0) = 0,'Modules.Module_Cost as '+ @aliasModuleCost + ', ' , '') +
+ IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ', ' + IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.Module_Type_Id as ' + @aliasModuleTypeId + ', ' + ' Partner_Id as PartnerId, ','')  
+ IIF(@journeyId IS NULL AND @isLearnerLevelReport = 0,' Primary_Tag as ' + @aliasPrimaryTag + ', Secondary_Tag as ' + @aliasSecondaryTag + ', ',''),'') + '
' + IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_Start_Date
			ELSE NULL
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ISNULL(Started_On,Published_On)
			when (Is_Complete = 0 and Completion_Percentage = 0)
			then NULL
			else
			Started_On
		END
	end
) 
as '+ @aliasStartedOn + ',', IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 'case when Modules.Module_Type = 1 and (Is_Complete = 1 or Completion_Percentage > 0) then ISNULL(Started_On,Published_On) else Started_On end as ' + @aliasStartedOn + ',', '')) + '
' + IIF((@fetchModuleSpecificDetails = 1 OR @fetchActivityAnalytics = 1) AND @journeyId IS NULL, 
' ' + @moduleDetails + '','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL AND ISNULL(@excludeTimeSpentColumn,0) = 0, 
' case 
 when Modules.Module_Type = 1 AND Cumulative_Time_Spent > 0 AND Module_Est_Time > 0 AND Cumulative_Time_Spent > (2 * Module_Est_Time) THEN CONVERT(varchar(20),CAST((2 * Module_Est_Time) AS DECIMAL(18, 2))) 
 when ((Modules.Module_Type = 1 or Modules.Module_Type = 2) AND Is_Complete=1 AND Cumulative_Time_Spent = 0) then CONVERT(varchar(20),''< 1'')
 when Modules.Module_Type = 1 or Modules.Module_Type = 2 then CONVERT(varchar(20),NULLIF(Cumulative_Time_Spent,0))
 '+IIF(@fetchIltDetails = 1 ,'when Modules.Module_Type = 4  then CONVERT(varchar(20),NULLIF(dbo.GetActualTimeSpentForClassroom(Modules.Module_Id,iltDetails.Batch_Id,Users.User_Id),0))',
	'when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 and Is_Complete = 1 then CONVERT(varchar(20),NULLIF(dbo.GetCumulativeTimeSpentForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),Users.User_Id,''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + ',null,null,null,null),0))')+
 'when Modules.Module_Type = 3 and Cumulative_Time_Spent > 0 then CONVERT(varchar(20),Cumulative_Time_Spent) 
 when Modules.Module_Type = 3 and Module_Est_Time > 0 and Completion_Percentage > 0 then CONVERT(varchar(20),cast((Module_Est_Time * Completion_Percentage) / 100 as int))
 else null end as ' + @aliasTimeSpent + ', ','')
 +IIF(ISNULL(@fetchModuleSpecificDetails,0) = 0 AND ISNULL(@fetchActivityAnalytics,0) = 0  AND @isMyPeopleReport = 1 AND ISNULL(@excludeTimeSpentColumn,0) = 0,''+@timeSpentDetails +'','')
 + IIF(ISNULL(@isReport,0) = 0, ' Enrollment_Type as EnrollmentType, ','')
+IIF(@journeyId IS NULL,'(
	case
		when Enrollment_Type = 1 then ''Push Enrollment''
		when Enrollment_Type = 2 then ''Self Enrollment''
		when Enrollment_Type = 3 then ''Manager Enrolled''
	end
) as ' + @aliasEnrollmentTypeDescription + ', ','')
+ IIF(@fetchLastAccessedOn = 1 AND @journeyId IS NULL, ' case when Modules.Module_Type = 1 and Is_Complete = 1 then ISNULL(Last_Accessed_On,Completed_On) else Last_Accessed_On end as ' + @aliasLatestActivityOn + ', ','')
+IIF(@journeyId IS NULL,IIF(@fetchIltDetails = 1,'(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN ''Completed''
			ELSE ''Not Started''
		END
	ELSE
		case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
			then ''In Progress''
			else
			''Not Started''
		END
	end
) 
as ','(case when (Is_Complete = 1 and Completion_Percentage > 0)
			then ''Completed''
			when ((Is_Complete = 0 and Completion_Percentage > 0 and  Completion_Percentage < 100) OR Started_On is not null)
			then ''In Progress''
			else
			''Not Started''
		END
) 
as ') + @aliasModuleStatus + ', ','')
 + IIF(@fetchCompletionDetails = 1,IIF(@fetchIltDetails = 1, '(
	CASE WHEN Modules.Module_Type = 4
		THEN
			CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN 100
			ELSE 0
		END
	ELSE CAST(Completion_Percentage as decimal(5,2)) END) as ','CAST(Completion_Percentage as decimal(5,2)) as ')  + @aliasCompletionPercentage + ', ','') + '
	' + IIF(@isContentRetirementEnabled = 1 AND @fetchModuleSpecificDetails = 1 , IIF(ISNULL(@isReport,0) = 0, '#tblModuleDetails.IsRetired as ', '(CASE WHEN #tblModuleDetails.IsRetired = 1 THEN ''Retired'' ELSE ''Active'' END) as ') + @aliasIsRetired + ', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Module_LessonId as ModuleLessonId, ','') + 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' Batch_Start_Date ','
Published_On ') + ' ELSE Published_On END as ' + @aliasPublishedOn + ', ' + '
' + IIF(@fetchCompletionDetails = 1, 'CASE WHEN Modules.Module_Type = 4
		THEN '+ IIF(@fetchIltDetails = 1,' CASE WHEN 
				iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3
			THEN Batch_End_Date
			ELSE NULL END',' Completed_On') + ' ELSE Completed_On END as ' + @aliasCompletedOn + ', ','') + '
' + IIF(@fetchCompletionDetails = 1 AND @journeyId IS NULL, 

			IIF(ISNULL(@isReport,0) = 0,
							'Is_Complete as ',
								IIF(@fetchIltDetails = 1,
								'(
										CASE WHEN Modules.Module_Type = 4
											THEN
												CASE WHEN 
													iltDetails.attendance = ''present'' AND iltDetails.batchStatus = 3 AND (iltDetails.survey = ''NA''  OR iltDetails.survey = ''Submitted'')
												THEN ''Yes''
												ELSE ''No''
											END
										ELSE
											case when Is_Complete = 1 then ''Yes'' else ''No'' end 
											end
									) AS ',
								'case when Is_Complete = 1 then ''Yes'' else ''No'' end AS ' )) + @aliasIsComplete + ', ','') +' 
' + IIF(ISNULL(@isReport,0) = 0, 'case when Program_Categories.Category_Id is null then ''-'' else Program_Categories.Category_Id end as ProgramCategoryId, ','') + '
' + IIF(@journeyId IS NULL and @displayProgramCategory = 1,'case when Category_Name is null then ''-'' else Category_Name end as ' + @aliasProgramCategoryName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Programs.Program_Id as ProgramId, ','') + '
' + IIF(@journeyId IS NULL,' Program_Name as ' + @aliasProgramName+', ','') + '
' + IIF(ISNULL(@isReport,0) = 0, ' Skills.Skill_Id as SkillId, ','') + '
Skill_Name as ' + @aliasSkillName  +
IIF((@isLXPClient = 1 AND ISNULL(@isReport,0) = 1),
    ', CASE  
        WHEN Programs.Program_type = 2 THEN
            CASE
                WHEN sums.Is_User_Self_Enrolled = 0 THEN ''' + 
                    CASE
                        WHEN @isLXPEssentialsClient = 1 THEN 'Company-assigned' 
                        ELSE 'Role based' 
                    END + '''
				WHEN sums.Is_User_Self_Enrolled = 1 AND sums.Meta_Data IS NOT NULL AND sums.Meta_Data <> ''''
					AND ISJSON(sums.Meta_Data) > 0 AND JSON_Value(sums.Meta_Data,''$.isCareerBased'') = CAST(1 as bit)
					THEN ''Career based'' -- CAREER BASED
                ELSE ''' + 
                    CASE 
                        WHEN @isLXPEssentialsClient = 1 THEN 'Self-assigned' 
                        ELSE 'Interest based' 
                    END + '''
            END
        ELSE ''-''
     END AS ' + @aliasSkillType , '') + '
' + IIF(@fetchAssesmentDetail = 1, ',ISNULL(#tblModuleAssesmentCount.Assesment_Count,0) as ' + @aliasAssesmentCount + ''+IIF(@isLearnerLevelReport = 0,', ISNULL(PassCount,0) as ' + @aliasPassCount + '',' ')+', AverageScore as ' + @aliasAverageScore  + IIF(@fetchAssesmentResult = 1, ', AssesmentResult as ' + @aliasAssesmentResult,''),'') + '
' + IIF(@fetchIltDetails = 1, ', Attendance, Comments, PreRead as ' + @aliasPreRead + ', InclassMaterial as ' + @aliasInclassMaterial + 
', PostRead as ' + @aliasPostRead + ', Survey, Batch_Name as ' + @aliasBatchName 
+ ', Batch_Start_Date as ' + @aliasBatchStartDate + ', Batch_End_Date as ' + @aliasBatchEndDate + ', CostPerLearner as '+ @aliasCostPerLearner 
+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',', Instructors, InstructorIds as '+@aliasInstructorUserIds)
,'') + '
' + IIF(@fetchIltDetails = 1, +', Venue as ' + @aliasVenueDetails,'') + '
' + IIF(@fetchIltDetails = 1 and @externalTrainingEnabled = 1, ', ILTModuleType as ' + @aliasILTModuleType,'') + '
' + IIF(@fetchIltDetails = 1 and @enableSessionsForBatches = 1, ', TotalSessions as ' + @aliasTotalSessions 
+ ', SessionsAttended as ' + @aliasSessionsAttended,'') + '
' + IIF(@fetchUdfDetails = 1, ', ' + @UdfSummaryColumnName,'') + '
' + IIF(((@isReport = 1 OR @fetchModuleAttributes = 1) AND @isLearnerLevelReport = 0 ) AND @ModuleAttributeColumns <> '', ', ' + @ModuleAttributeColumns,'') + '
' + IIF (@ManagerHeaderColumnName <> '', ',' + @ManagerHeaderColumnName , '') + '
' + IIF (@ManagerHeaderColumnUserName <> '', ',' + @ManagerHeaderColumnUserName , '')

IF @fetchIltDetails = 1 
BEGIN
SET @iltDetailsQuery = N'OUTER APPLY
(
	select
	Batch_Id,
	TotalSessions,
	Attendance_status as attendance,
	comments,
	batchStatus,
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
	end as ILTModuleType,
	isSurveyAttended
	from
	Classroom_Module_Users where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id ' + IIF(@isClassroomModulesExists = 1 AND ISNULL(@isReport, 0) = 0, ' and Batch_Id = #tblUserBatches.Batch_Id', '') + '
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
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 1
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 1
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 1
	) then ''Not Started''
	else ''NA''
	end as PreRead,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 2
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 2
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 2
	) then ''Not Started''
	else ''NA''
	end as InclassMaterial,
	case 
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Completion on Module_Activities_Mapping.Activity_Id = Learner_Activity_Completion.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 3
	) then ''Completed''
	when 
	exists
	(
		select 1 from Module_Activities_Mapping
		inner join Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and User_Id =  ' + @ModuleAudiencesTable + '.User_Id and Mapping_Type = 3
	) then ''In Progress''
	when
	exists
	(
		select 1 from Module_Activities_Mapping
		where Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id and Mapping_Type = 3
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
	JSON_VALUE(Batch_MetaData,''$.costperlearner'') as CostPerLearner,
	Batch_End_Date,
	JSON_VALUE(Batch_MetaData,''$.venue'') as Venue '
	+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, ' ',
	'	,STRING_AGG(Display_Name,'','') as Instructors,
		STRING_AGG(CONVERT(NVARCHAR(max),User_Name),'','') as InstructorIds')
	+'
	from Module_Batches
	inner join #tblModuleAudienceBatchMeta on Module_Batches.Module_Id = #tblModuleAudienceBatchMeta.moduleId and Module_Batches.Batch_Id = #tblModuleAudienceBatchMeta.batchId and #tblModuleAudienceBatchMeta.userId =  ' + @ModuleAudiencesTable + '.User_Id
	left join Module_Batch_Instructors on Module_Batches.Batch_Id  = Module_Batch_Instructors.Batch_Id
	left join Users on Module_Batch_Instructors.Instructor_User_Id = Users.User_Id
	where 
	#tblModuleAudienceBatchMeta.batchId = iltDetails.Batch_Id
	group by Module_Batches.Batch_Id,Batch_Name,Batch_Start_Date,Batch_End_Date,Batch_MetaData
) batchDetails '

END

DECLARE @moduleDetailQuery NVARCHAR(MAX) = N'SELECT  
	Modules.Module_Id AS moduleId,
    COUNT( Users.User_Id) AS totalUserCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 1 AND  ' + @ModuleAudiencesTable + '.Completed_On IS NOT NULL THEN 1 ELSE 0 END) AS CompletedCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 0 AND ( ' + @ModuleAudiencesTable + '.Completion_Percentage > 0 OR (Modules.Module_Type = 1 AND  ' + @ModuleAudiencesTable + '.Started_On IS NOT NULL)) THEN 1 ELSE 0 END) AS InProgressCount,
    SUM(CASE WHEN  ' + @ModuleAudiencesTable + '.Is_Complete = 0 AND  ' + @ModuleAudiencesTable + '.Completion_Percentage = 0 AND (Modules.Module_Type <> 1 OR  ' + @ModuleAudiencesTable + '.Started_On IS NULL) THEN 1 ELSE 0 END) AS NotStartedCount
	FROM #tblFilteredUserIds
	INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
	'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
	INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
	LEFT OUTER join  ' + @ModuleAudiencesTable + ' on  ' + @ModuleAudiencesTable + '.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id =  ' + @ModuleAudiencesTable + '.Module_Id
	INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
	 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
	ELSE 
	'
	INNER JOIN  ' + @ModuleAudiencesTable + ' on  ' + @ModuleAudiencesTable + '.User_Id = #tblFilteredUserIds.User_Id
	INNER JOIN #tblFilteredModuleIds on  ' + @ModuleAudiencesTable + '.Module_ID = #tblFilteredModuleIds.Module_ID 
	INNER JOIN Modules on  ' + @ModuleAudiencesTable + '.Module_ID = Modules.Module_ID 	
	' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
	' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
	' 
	END+'
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
	INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
	group by Modules.Module_id ';

if(@fetchCountByStatus = 1)
BEGIN
	INSERT INTO #tblStatusCounts EXEC(@moduleDetailQuery)
END


IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT
		'+@ModuleAudiencesTable+'.User_Id,
		'+@ModuleAudiencesTable+'.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount','null as TotalCount') + '
		from '+@ModuleAudiencesTable+'
		inner join #tblFilteredUserIds on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		inner join Modules ON Modules.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID
		' + IIF(@fetchLatestVersions = 1 , ' INNER JOIN #tblMaxModuleVersionIds tmmvi ON tmmvi.moduleId = Modules.Module_Id ', ' ') +'
		' +  IIF(@versionFilterNumbers IS NOT NULL,' INNER JOIN #tblModuleVersions tmv ON tmv.versionNumber = Modules.Version_Number ', ' ') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.Module_Id = #tblFilteredModuleIds.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id', '') + '
		' + @moduleAudienceFilter + '
		order by Module_Type, '+@ModuleAudiencesTable+'.Module_Id,'+@ModuleAudiencesTable+'.User_Id
		OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END
ELSE
BEGIN
	SET @Query = N'
	insert into #tblFilteredModuleAndUserIdsWithDuplicates
	select User_Id,Module_Id,Batch_Id,TotalCount
	from
	(
		SELECT  
		Users.User_Id,
		Modules.Module_Id,
		' + IIF(@isClassroomModulesExists = 1, '#tblUserBatches.Batch_Id', 'null') + ' as Batch_Id,
		' + IIF(@fetchTotalCount = 1 and ISNULL(@isReport,0) = 0, 'COUNT(1) OVER() as TotalCount,','null as TotalCount,') + '
		' + (select TOP 1 REPLACE(Item,'Module_Audiences.',@ModuleAudiencesTable+'.') from UTIL_SplitString(@SelectColumns,', ') where Item like '%' + ISNULL(@orderBy,'User_Name') + '%') + '
		FROM #tblFilteredUserIds
		INNER JOIN Users on #tblFilteredUserIds.User_Id = Users.User_Id
		'+CASE WHEN @journeyId IS NOT NULL OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN '
		INNER JOIN #tblModuleJourneyNames ON #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id
		LEFT OUTER join '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblModuleJourneyNames.User_Id AND #tblModuleJourneyNames.Module_Id = '+@ModuleAudiencesTable+'.Module_Id
		INNER JOIN #tblFilteredModuleIds on #tblModuleJourneyNames.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on #tblModuleJourneyNames.Module_ID = Modules.Module_ID '
		+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + 
		 + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') 
		ELSE 
		'
		INNER JOIN '+@ModuleAudiencesTable+' on '+@ModuleAudiencesTable+'.User_Id = #tblFilteredUserIds.User_Id
		INNER JOIN #tblFilteredModuleIds on '+@ModuleAudiencesTable+'.Module_ID = #tblFilteredModuleIds.Module_ID 
		INNER JOIN Modules on '+@ModuleAudiencesTable+'.Module_ID = Modules.Module_ID
		' + IIF(@fetchLatestVersions = 1 , ' INNER JOIN #tblMaxModuleVersionIds tmmvi ON tmmvi.moduleId = Modules.Module_Id ', ' ') +'
		' +  IIF(@versionFilterNumbers IS NOT NULL,' INNER JOIN #tblModuleVersions tmv ON tmv.versionNumber = Modules.Version_Number ', ' ') + '
		LEFT JOIN #tblModuleAssesmentCount on '+@ModuleAudiencesTable+'.Module_ID = #tblModuleAssesmentCount.Module_ID
		'+ IIF(@isClassroomModulesExists = 1, ' LEFT JOIN #tblUserBatches on Modules.Module_Id = #tblUserBatches.Module_Id AND '+@ModuleAudiencesTable+'.User_Id = #tblUserBatches.User_Id AND Modules.Module_Type = 4','') + '
		' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on Modules.Module_ID = #tblModuleDetails.Module_ID','') + '
		' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredUserIds.User_Id','') + '
		' + IIF(@isClassroomModulesExists = 1, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblUserBatches.Batch_Id', '') + '
		' 
		END+'
		INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
		INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id'
		IF(@orderBy in('ProgramCategoryName','ProgramCategoryId','ProgramName','PublishedOn','StartedOn','CompletedOn','LastAccessedOn','IsComplete','SkillId','SkillName'))
		BEGIN
			SET @Query = @Query + ' LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
				INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id'
		END
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and CHARINDEX('['+@orderBy+']',@UdfSummaryColumnName)>0)
		begin
			SET @Query = @Query + 		
			 + IIF(@fetchUdfDetails = 1, ' LEFT JOIN UDF_Summary on #tblFilteredUserIds.User_Id = UDF_Summary.User_Id','') + ' '
		end
		IF((@orderBy IS NOT NULL AND  @orderBy<>'') and @orderBy in ('AssesmentCount','PassCount','AverageScore','AssesmentResult'))
		begin
			SET @Query = @Query 
			+ case when @fetchAssesmentDetail = 1 then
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
			'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	' 	case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			 ELSE AVG(UserScorePercentage) 
		END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	',case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
		    ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
				MAX(Result)
				else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			END
		END'
	else
	',null'
	end
	+
	' as AssesmentResult
			from
			Module_Activities_Mapping 
			INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
			LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND '+@ModuleAudiencesTable+'.User_ID = #tblActivityScoresView.UserId
			where Module_Id = Modules.Module_Id
			group by Module_Id
		) activityDetail '
		else
		' '
		end
		end

		SET @Query = @Query + ' '+
		REPLACE(@iltDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') + REPLACE(@iltActivityDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.')
		--+ REPLACE(@batchDetailsQuery,'Module_Audiences.',@ModuleAudiencesTable+'.') --Commenting this for because #tblModuleAudienceBatchMeta will be executed later.
		+
		REPLACE(@moduleAudienceFilter,'Module_Audiences.',@ModuleAudiencesTable+'.')
		+
		IIF(@isClassroomModulesExists = 1, IIF(@moduleAudienceFilter <> '',' AND',' WHERE') + ' (Modules.Module_Type <> 4 OR (#tblUserBatches.User_Id IS NOT NULL)) ','') 
		+ IIF(ISNULL(@ColumnEncrytpionEnabled,0) = 1, 
		 ' order by Users.Updated_On '  + ISNULL(@orderByType,'Asc') ,
		 ' order by '+' '
         + IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when (Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') 
		 + ISNULL(@orderByType,'Asc') + IIF(@orderBy IN ('AssesmentCount','PassCount','AverageScore','AssesmentResult'), ',Modules.Module_Id ','') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ','')  )
		+ ' OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
		FETCH NEXT ' +ISNULL(cast(@fetchCount as varchar(20)),'2000000000')  + ' ROWS ONLY
	)a
	'
END


EXEC(@Query)
insert into #tblFilteredModuleAndUserIds
select distinct * from #tblFilteredModuleAndUserIdsWithDuplicates

IF @ManagerColumnName IS NOT NULL
BEGIN

	SET @Query = 'ALTER TABLE #tblUserManagerDetails ADD ' + @ManagerTableColumns
	EXEC(@Query)

	SET @Query =
		N'
			 insert into #tblUserManagerDetails
			Select p1.User_Id, ' + @managerColumnName + ',' + @managerColumnUserName + ' from
			(select * from
			(
				select 
				#tblFilteredModuleAndUserIds.User_Id,
				Manager_Type_Name as Manager_Type_Name,     
				User_Managers.Manager_Id as Manager_Id
				from #tblFilteredModuleAndUserIds
				left join User_Managers on #tblFilteredModuleAndUserIds.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_Id) FOR Manager_Type_Name in (' + @managerColumnName + ')
			) as PivotTable) as p1
			JOIN
			(select * from
			(
				select 
				#tblFilteredModuleAndUserIds.User_Id,
				case when Manager_Type_Name is not null then CONCAT(Manager_Type_Name,'' '',''User Id'')  else null end as Manager_Type_User_Id,
				User_Managers.Manager_Id as Manager_User_Id
				from #tblFilteredModuleAndUserIds
				left join User_Managers on #tblFilteredModuleAndUserIds.User_Id = User_Managers.User_Id
				left join Manager_Type_Definitions on User_Managers.Manager_Type_Id = Manager_Type_Definitions.Manager_Type_Id
			) as sourcetable
			PIVOT 
			(
				MAX(Manager_User_Id) FOR Manager_Type_User_Id in (' + @managerColumnUserName + ')
			) as PivotTable) as p2
			ON p1.User_Id = p2.User_Id
		'
	EXEC(@Query)
END

------Changeing Classroom_Module_Users View to this for better performance------------
	
		Select M.module_Id as moduleId,MA.User_Id as userId,audMeta.batchId as batchId
		INTO #tblModuleAudienceBatchMeta
		from Module_Audiences MA
		join Modules M ON M.Module_ID = MA.Module_ID
		JOIN #tblFilteredModuleAndUserIds on MA.Module_ID = #tblFilteredModuleAndUserIds.Module_Id AND MA.User_Id = #tblFilteredModuleAndUserIds.User_Id
		cross apply 
		( 
			select 
			JSON_VALUE(Audience_Metadata,'$.batchId') as batchId			
			union  
			select  
			batchId
			from OPENJSON(Audience_Metadata,'$.additionalBatches') 
			with 
			( 
				batchId int '$.batchId'
			) 
		)as audMeta 
		WHERE M.Module_Type = 4

--------------------------------

IF(@fetchCount IS NULL AND ISNULL(@isReport,0) = 0)
BEGIN
	SELECT mud.User_Id, u.User_Status 
	FROM #tblFilteredModuleAndUserIdsWithDuplicates mud
	INNER JOIN Users u ON mud.User_Id = u.User_Id
	RETURN
END

IF @displayTime = 1
	SET @dateType = 'DATETIME'
ELSE
	SET @dateType = 'DATE'

SET @SelectColumns = REPLACE(@SelectColumns,'Published_On','CAST(SWITCHOFFSET(Published_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Started_On','CAST(SWITCHOFFSET(Started_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completed_On','CAST(SWITCHOFFSET(Completed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_Start_Date','CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Batch_End_Date','CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Last_Accessed_On','CAST(SWITCHOFFSET(Last_Accessed_On,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')
SET @SelectColumns = REPLACE(@SelectColumns,'Completion_Due_Date','CAST(SWITCHOFFSET(Completion_Due_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS ' + @dateType + ')')


SET @Query = N'
SELECT  
' + @SelectColumns + '
FROM #tblFilteredModuleAndUserIds
INNER JOIN Users on #tblFilteredModuleAndUserIds.User_Id = Users.User_Id
LEFT JOIN #tblStatusCounts on #tblFilteredModuleAndUserIds.Module_ID = #tblStatusCounts.moduleId
LEFT JOIN #tblModuleAssesmentCount on #tblModuleAssesmentCount.Module_Id = #tblFilteredModuleAndUserIds.Module_ID
'+CASE WHEN @journeyId IS NOT NULL  OR (@journeyIds IS NOT NULL AND @fetchJourneySpecificDetails = 1) THEN 
'LEFT OUTER join  ' + @ModuleAudiencesTable + ' on #tblFilteredModuleAndUserIds.User_Id =  ' + @ModuleAudiencesTable + '.User_Id  and #tblFilteredModuleAndUserIds.Module_ID =  ' + @ModuleAudiencesTable + '.Module_Id'
ELSE 
'INNER join  ' + @ModuleAudiencesTable + ' on #tblFilteredModuleAndUserIds.User_Id =  ' + @ModuleAudiencesTable + '.User_Id  and #tblFilteredModuleAndUserIds.Module_ID =  ' + @ModuleAudiencesTable + '.Module_Id'
END +'
INNER JOIN Modules on #tblFilteredModuleAndUserIds.Module_ID = Modules.Module_ID
' + IIF(@isClassroomModulesExists = 1 AND ISNULL(@isReport, 0) = 0, 'LEFT JOIN #tblUserBatches ON #tblUserBatches.User_Id = #tblFilteredModuleAndUserIds.User_Id AND #tblUserBatches.Module_Id = #tblFilteredModuleAndUserIds.Module_Id AND #tblUserBatches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(ISNULL(@fetchIltDetails, 0) = 0, 'LEFT JOIN Module_Batches ON Module_Batches.Module_Id = Modules.Module_Id AND Module_Batches.Batch_Id = #tblFilteredModuleAndUserIds.Batch_Id', '') + '
' + IIF(@fetchModuleSpecificDetails = 1, 'INNER JOIN #tblModuleDetails on #tblFilteredModuleAndUserIds.Module_ID = #tblModuleDetails.Module_ID','') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND  @fetchJourneySpecificDetails = 1,'INNER JOIN #tblModuleJourneyNames on #tblModuleDetails.Module_ID = #tblModuleJourneyNames.Module_Id AND #tblModuleJourneyNames.User_Id = #tblFilteredModuleAndUserIds.User_Id','') + '
INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
INNER JOIN Programs on Skills.Program_Id = Programs.Program_Id
LEFT JOIN Program_Categories on Programs.Program_Category_Id = Program_Categories.Category_Id
INNER JOIN Constants_Module_Types on Modules.Module_Type = Constants_Module_Types.Type_Id
' + IIF(@fetchUdfDetails = 1, 'LEFT JOIN UDF_Summary on #tblFilteredModuleAndUserIds.User_Id = UDF_Summary.User_Id','') + '
' + IIF(@isReport = 1 OR @fetchModuleAttributes = 1, 'LEFT JOIN #tblModuleAttributes on  ' + @ModuleAudiencesTable + '.Module_Id = #tblModuleAttributes.Module_Id','') + '
' + IIF(@isLXPClient = 1 AND ISNULL(@isReport,0) = 1, 'INNER JOIN Skill_Users_Mapping sums on sums.Skill_Id = Skills.Skill_Id AND sums.User_Id =  Users.User_Id AND sums.User_Context_Id = 2 ','')+ '
' + IIF(@ManagerHeaderColumnName is not null or @ManagerHeaderColumnUserName is not null, 'LEFT JOIN #tblUserManagerDetails on #tblFilteredModuleAndUserIds.User_Id = #tblUserManagerDetails.User_Id','') + ' ' + case when @fetchAssesmentDetail = 1 then
'
OUTER APPLY
(
	select
	COUNT
	(
		DISTINCT
		(
			case when #tblActivityScoresView.Result = ''Pass'' then Module_Activities_Mapping.Activity_Id else null end
		)
	) as PassCount,
	'+
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	'   case  when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then null 
			ELSE
				AVG(UserScorePercentage) 
	  	END 
	'
	else
	' AVG(UserScorePercentage)'
	end
	+ 
	' as AverageScore'
	+ 
	case when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 0 then
	',case when COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end)  < 2 then
		MAX(Result)
	else
		cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
	end'
	when @fetchAssesmentResult = 1 and @isLearnerLevelReport = 1 then
	', case when COUNT(case when Activity_Type_Id = 3 AND ISJSON(Activity_Meta_Information) = 1 AND CAST(JSON_VALUE(Activity_Meta_Information, ''$.canHideResults'') AS BIT) = 1 then Module_Activities_Mapping.Activity_Id else null end) > 0 then ''N/A'' 
			ELSE
			CASE 
				when 
				COUNT(case when ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%'')) then Module_Activities_Mapping.Activity_Id else null end) < 2 then
				MAX(Result)
				else
				cast(COUNT(case when Result = ''Pass'' then 1 else null end) as varchar(5)) + '' Pass ,'' + cast(COUNT(case when Result = ''Pending Evaluation'' then 1 else null end) as varchar(20)) + '' Pending Evaluation and '' + cast(COUNT(case when Result = ''Fail'' then 1 else null end) as varchar(5)) + '' Fail''
			END
	    END'
	else
	',null'
	end
	+
	' as AssesmentResult
	from
	Module_Activities_Mapping 
	INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_ID
	LEFT JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND  ' + @ModuleAudiencesTable + '.User_ID = #tblActivityScoresView.UserId
	where Module_Id = Modules.Module_Id 
	group by Module_Id
) activityDetail '
else
' '
end

IF EXISTS(Select 1 from Organization_Information WHERE Organization_Identifier in ('IOCL1','Amazon','AmazonIndia2022','IOCLQA','StagingCorp','DisprzIndia','ICICIBank12')) and ISNULL(@isJourneyFlow, 0) = 0
BEGIN
	set @OrderByQuery = 'order by Modules.Module_Type, #tblFilteredModuleAndUserIds.Module_Id, #tblFilteredModuleAndUserIds.User_Id ' + ISNULL(@orderByType,'Asc') 
END
ELSE
BEGIN
	IF (ISNULL(@ColumnEncrytpionEnabled,0) = 1)
	BEGIN
		set @OrderByQuery = 'order by Users.Updated_On ' + ISNULL(@orderByType,'Asc') 
	END
	ELSE
	BEGIN
		set @OrderByQuery = ' order by '+' '
		+ IIF(@orderBy ='completedOn',' case when Completed_On is null then CASE  when (Is_Complete = 1 and Completion_Percentage > 0) then 1 when (Is_Complete = 0 and Completion_Percentage = 0) then 2 when(Is_Complete = 0 and Completion_Percentage > 0 and Completion_Percentage < 100) then 3 END else Completed_On end ',' [' + ISNULL(@orderBy,'User_Name') + '] ') + '
		'+ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',Display_Name ',' ')
	END
END


EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)

END


GO
---- End of Script 5



UPDATE eq SET 
Choices = N'[{"label":"No","value":2,"isSelected":false},{"label":"Yes","value":8,"isSelected":false}]',
Group_Name = N'Section 1'
	FROM Evaluation_Questions eq 
	WHERE Evaluation_Question_Type=2 AND 
	Evaluation_Question_Sub_Type IS NULL AND 
	Choices IS NULL AND
	Evaluation_Id IN ( 
		SELECT Evaluation_Id FROM evaluations WHERE Evaluation_Type=4 and TypeFormId IS NOT NULL )

Go
---- End of Script 6


WITH AggregatedChoices AS (
    SELECT 
        er.Evaluation_Response_Id,
        CASE 
            WHEN ISNULL(er.Choice, '') = '' THEN NULL
            ELSE '[' + STRING_AGG('"' + choiceLabels.value + '"', ',') + ']'
        END AS AggregatedChoice
    FROM Evaluation_Responses er
    INNER JOIN Evaluations e ON er.Evaluation_Id = e.Evaluation_Id 
    INNER JOIN Evaluation_Questions eq ON e.Evaluation_Id = eq.Evaluation_Id 
        AND er.Evaluation_Question_Id = eq.Evaluation_Question_Id
    OUTER APPLY STRING_SPLIT(er.Choice, ',') AS choiceLabels
    WHERE eq.External_Question_Id IS NOT NULL 
      AND e.TypeFormId IS NOT NULL 
      AND eq.Choices IS NOT NULL 
      AND eq.Evaluation_Question_Type = 3 
      AND LEN(er.Choice) > 0 
      AND ISJSON(er.Choice) = 0
    GROUP BY er.Evaluation_Response_Id, er.Choice
)
UPDATE er
SET Choice = ac.AggregatedChoice
FROM Evaluation_Responses er
INNER JOIN AggregatedChoices ac ON er.Evaluation_Response_Id = ac.Evaluation_Response_Id;
GO
---- End of Script 7
