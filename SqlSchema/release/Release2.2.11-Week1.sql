Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.selfpacedModuleConfig.trainerCanMarkCompletion',CAST(0 as BIT)) where Setting_Id = 44
GO


IF OBJECT_ID ('Evaluations', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluations
	(
		Evaluation_Id INT IDENTITY(1,1) PRIMARY KEY,
		Evaluation_Name NVARCHAR(150) NOT NULL,
		Status INT NOT NULL,
		Evaluation_Type INT NOT NULL,
		Evaluation_Entity_Id INT NOT NULL,
		Evaluation_Sub_Entity_Id INT,
		Evaluation_Recurrence INT NOT NULL,
		TypeFormId VARCHAR(100),
		Created_On DATETIME,
		Updated_On DATETIME
	)
END
GO


IF OBJECT_ID ('Evaluation_Runs', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Runs
	(
		Evaluation_Run_Id INT IDENTITY(1,1) PRIMARY KEY,
		Evaluation_Id INT FOREIGN KEY REFERENCES Evaluations(Evaluation_Id),
		Evaluation_Run_Entity_Id INT,
		Evaluation_Run_Description NVARCHAR(200),
		Evaluation_Run_Type INT NOT NULL,
		Evaluation_Run_Launch_Date DATETIME NOT NULL,
		Audience_Count INT,
		Audience_Completed INT,
		Updated_On DATETIME
	)
END
GO



IF OBJECT_ID ('Evaluation_Questions', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Questions
	(
		Evaluation_Question_Id INT IDENTITY(1,1) PRIMARY KEY,
		External_Question_Id NVARCHAR(100),
		Evaluation_Id INT NOT NULL,
		Evaluation_Category INT,
		Evaluation_Question NVARCHAR(MAX) NOT NULL,
		Evaluation_Question_Type INT NOT NULL,
		Points DECIMAL(18,5),
		Choices NVARCHAR(MAX),
		Group_Name NVARCHAR(200),
		Updated_On DATETIME
	)
END
GO



IF OBJECT_ID ('Evaluation_Audiences', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Audiences
	(
		Evaluation_Audience_Id INT IDENTITY(1,1) PRIMARY KEY,
		Evaluation_Id INT FOREIGN KEY REFERENCES Evaluations(Evaluation_Id),
		Evaluation_Run_Id INT FOREIGN KEY REFERENCES Evaluation_Runs(Evaluation_Run_Id),
		Evaluator_User_Id INT FOREIGN KEY REFERENCES Users(User_Id),
		Evaluatee_User_Id INT FOREIGN KEY REFERENCES Users(User_Id),
		Evaluation_Category INT,
		Evaluation_Status INT NOT NULL,
		Updated_On DATETIME
	)
END
GO


IF OBJECT_ID ('Evaluation_Responses', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Responses
	(
		Evaluation_Response_Id BIGINT IDENTITY(1,1),
		Evaluation_Id INT FOREIGN KEY REFERENCES Evaluations(Evaluation_Id),
		Evaluation_Run_Id INT FOREIGN KEY REFERENCES Evaluation_Runs(Evaluation_Run_Id),
		Evaluator_User_Id INT FOREIGN KEY REFERENCES Users(User_Id),
		Evaluatee_User_Id INT FOREIGN KEY REFERENCES Users(User_Id),
		Evaluation_Question_Id INT,
		External_Question_Id NVARCHAR(100),
		Points DECIMAL(18,5),
		Yes_Or_No BIT,
		Choice NVARCHAR(100),
		Response_Text NVARCHAR(MAX),
		Updated_On DATETIME
	)
END
GO



IF OBJECT_ID ('Evaluation_Aggregations', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Aggregations
	(
		Evaluation_Aggregation_Id BIGINT IDENTITY(1,1) PRIMARY KEY,
		Evaluation_Id INT FOREIGN KEY REFERENCES Evaluations(Evaluation_Id),
		Evaluation_Run_Id INT,
		Evaluation_Question_Id INT FOREIGN KEY REFERENCES Evaluation_Questions(Evaluation_Question_Id),
		External_Question_Id NVARCHAR(100),
		Aggregation_Type INT NOT NULL,
		Aggregation_Value DECIMAL(18,5),
		Choices NVARCHAR(MAX),
		Updated_On DATETIME
	)
END
GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluations_Evaluation_Entity_Id_Evaluation_Sub_Entity_Id' AND object_id = OBJECT_ID('Evaluations')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluations_Evaluation_Entity_Id_Evaluation_Sub_Entity_Id ON Evaluations
	(
		Evaluation_Entity_Id ASC,
		Evaluation_Sub_Entity_Id ASC
	)
END

GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluation_Runs_Evaluation_Run_Entity_Id' AND object_id = OBJECT_ID('Evaluation_Runs')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluation_Runs_Evaluation_Run_Entity_Id ON Evaluation_Runs
	(
		Evaluation_Run_Entity_Id ASC
	)
END

GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluation_Runs_Evaluation_Id' AND object_id = OBJECT_ID('Evaluation_Runs')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluation_Runs_Evaluation_Id ON Evaluation_Runs
	(
		Evaluation_Id ASC
	)
END

GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluation_Questions_Evaluation_Question_Id_External_Question_Id' AND object_id = OBJECT_ID('Evaluation_Questions')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluation_Questions_Evaluation_Question_Id_External_Question_Id ON Evaluation_Questions
	(
		Evaluation_Question_Id ASC,
		External_Question_Id ASC
	)
END

GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluation_Responses_Evaluation_Id_Evaluation_Run_Id_Evaluator_User_Id_Evaluatee_User_Id' AND object_id = OBJECT_ID('Evaluation_Responses')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluation_Responses_Evaluation_Id_Evaluation_Run_Id_Evaluator_User_Id_Evaluatee_User_Id ON Evaluation_Responses
	(
		Evaluation_Id ASC,
		Evaluation_Run_Id ASC,
		Evaluator_User_Id ASC,
		Evaluatee_User_Id ASC
	)
END

GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluation_Aggregations_Evaluation_Id_Evaluation_Run_Id_Evaluation_Question_Id_External_Question_Id' AND object_id = OBJECT_ID('Evaluation_Aggregations')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluation_Aggregations_Evaluation_Id_Evaluation_Run_Id_Evaluation_Question_Id_External_Question_Id ON Evaluation_Aggregations
	(
		Evaluation_Id ASC,
		Evaluation_Run_Id ASC,
		Evaluation_Question_Id ASC,
		External_Question_Id ASC
	)
END

GO


Update Application_Settings set Setting_Value = JSON_MODIFY(Setting_Value,'$.webEntitlements.archiveQuizResponsesOnReattemptSubmission ',CAST(0 AS BIT)) where Setting_Id = 33
GO


CREATE OR ALTER PROCEDURE Evaluations_AddEvaluationResponseFromTypeFormResponse
	@entityId INT,
	@runEntityId INT,
	@userId INT,
	@answerJSON NVARCHAR(MAX)
AS
BEGIN

DECLARE @evaluationId INT = (select Evaluation_Id from Evaluations where Evaluation_Entity_Id = @entityId)
DECLARE @moduleType INT = (select Module_Type from Modules where Module_ID = @entityId)
DECLARE @evaluationRunId INT = (select Evaluation_Run_Id from Evaluation_Runs where Evaluation_Id = @evaluationId and (Evaluation_Run_Entity_Id = @runEntityId or @moduleType = 1))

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
                            
	UPDATE Evaluation_Audiences SET Evaluation_Status = 1 where Evaluator_User_Id = @userId and Evaluation_Run_Id = @evaluationRunId and Evaluation_Status = 0
	select @evaluationId as EvaluationId,@evaluationRunId as EvaluationRunId
END

END
GO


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


CREATE OR ALTER PROCEDURE Evaluations_GetAvgAndCountAggregatesForEntity
	@entityId INT,
	@runEntityId INT
AS
BEGIN

IF @runEntityId is null
BEGIN
	IF EXISTS
	(
		select 1 from Modules where Module_ID = @entityId and Module_Metadata is not null and Module_Metadata <> '' and ISJSON(Module_Metadata) > 0 and JSON_VALUE(Module_Metadata,'$.syncedToEvaluations') = 1
	)
	BEGIN
		select 
		Question.Evaluation_Question_Id as QuestionId,
		Question.External_Question_Id as ExternalQuestionId,
		Evaluation_Question as Question,
		Evaluation_Question_Type as QuestionType,
		AvgAggregate.Aggregation_Value as AvgValue,
		AvgAggregate.Choices as AvgValueOfChoices,
		CountAggregate.Aggregation_Value as CountValue,
		CountAggregate.Choices as CountValueOfChoices,
		case when Evaluation_Question_Type = 4 then
		(
			select STRING_AGG(Response_Text,'~~~')
			from Evaluation_Responses
			where Evaluation_Id = Question.Evaluation_Id
		
		)
		end as AllResponseTexts,
		Group_Name as GroupName
		from Evaluations 
		inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
		inner join Evaluation_Aggregations AvgAggregate on Evaluations.Evaluation_Id = AvgAggregate.Evaluation_Id and (Question.Evaluation_Question_Id = AvgAggregate.Evaluation_Question_Id or Question.External_Question_Id = AvgAggregate.External_Question_Id)
		inner join Evaluation_Aggregations CountAggregate on Evaluations.Evaluation_Id = CountAggregate.Evaluation_Id and (Question.Evaluation_Question_Id = CountAggregate.Evaluation_Question_Id or Question.External_Question_Id = CountAggregate.External_Question_Id) 
		where 
		Evaluation_Entity_Id = @entityId and
		CountAggregate.Aggregation_Type = 1 and 
		AvgAggregate.Aggregation_Type = 3 and
		CountAggregate.Evaluation_Run_Id is null and
		AvgAggregate.Evaluation_Run_Id is null
	END
	
END
ELSE
BEGIN
	IF EXISTS
	(
		select 1 from Module_Batches where Module_Id = @entityId and Batch_Id =  @runEntityId and Batch_MetaData is not null and Batch_MetaData <> '' and ISJSON(Batch_MetaData) > 0 and JSON_VALUE(Batch_MetaData,'$.syncedToEvaluations') = 1
	)
	BEGIN
		select 
		Question.Evaluation_Question_Id as QuestionId,
		Question.External_Question_Id as ExternalQuestionId,
		Evaluation_Question as Question,
		Evaluation_Question_Type as QuestionType,
		AvgAggregate.Aggregation_Value as AvgValue,
		AvgAggregate.Choices as AvgValueOfChoices,
		CountAggregate.Aggregation_Value as CountValue,
		CountAggregate.Choices as CountValueOfChoices,
		case when Evaluation_Question_Type = 4 then
		(
			select STRING_AGG(Response_Text,'~~~')
			from Evaluation_Responses
			where Evaluation_Id = Question.Evaluation_Id
			and Evaluation_Run_Id = AvgAggregate.Evaluation_Run_Id
		)
		end as AllResponseTexts,
		Group_Name as GroupName
		from Evaluations 
		inner join Evaluation_Runs Runs on Evaluations.Evaluation_Id = Runs.Evaluation_Id
		inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
		inner join Evaluation_Aggregations AvgAggregate on Evaluations.Evaluation_Id = AvgAggregate.Evaluation_Id and Runs.Evaluation_Run_Id = AvgAggregate.Evaluation_Run_Id and (Question.Evaluation_Question_Id = AvgAggregate.Evaluation_Question_Id or Question.External_Question_Id = AvgAggregate.External_Question_Id)
		inner join Evaluation_Aggregations CountAggregate on Evaluations.Evaluation_Id = CountAggregate.Evaluation_Id and Runs.Evaluation_Run_Id = CountAggregate.Evaluation_Run_Id and (Question.Evaluation_Question_Id = CountAggregate.Evaluation_Question_Id or Question.External_Question_Id = CountAggregate.External_Question_Id) 
		where 
		Evaluation_Entity_Id = @entityId and
		CountAggregate.Aggregation_Type = 1 and 
		AvgAggregate.Aggregation_Type = 3 and
		Runs.Evaluation_Run_Entity_Id = @runEntityId
	END
	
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
	Evaluation_Run_Id INT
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
FROM (SELECT DISTINCT QUOTENAME(Evaluation_Question_Id) + ' NVARCHAR(1000)' as columnName,Evaluation_Question_Id FROM Evaluation_Questions where Evaluation_Id = @evaluationId) AS columnNames ORDER BY Evaluation_Question_Id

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
Evaluator_User_Id,
Evaluation_Run_Id,
Question.Evaluation_Question_Id as Question,
case
when Question.Evaluation_Question_Type = 1 then convert(nvarchar,convert(DOUBLE PRECISION,Evaluation_Responses.Points))
when Question.Evaluation_Question_Type = 2 then case when Yes_Or_No = 1 then ''Yes'' else ''No'' end
when Question.Evaluation_Question_Type = 3 then Choice
when Question.Evaluation_Question_Type = 4 then Response_Text
end
as UserResponse
from Evaluations 
inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
left join Evaluation_Responses on Evaluations.Evaluation_Id = Evaluation_Responses.Evaluation_Id and Question.Evaluation_Question_Id = Evaluation_Responses.Evaluation_Question_Id and Question.External_Question_Id = Evaluation_Responses.External_Question_Id

where 
Evaluation_Entity_Id = ' + cast(@entityId as VARCHAR(50)) + ' 
' + IIF(@runEntityId is not null, ' and Evaluation_Run_Id = ' + cast(@evaluationRunId as VARCHAR(50)) ,'') + '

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
' + IIF(ISNULL(@moduleHasBatch,0) = 1, ' Batch_Name as [Batch Name],CAST(SWITCHOFFSET(Batch_Start_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch Start Date],CAST(SWITCHOFFSET(Batch_End_Date,' + cast(ISNULL(@timezoneOffsetInMins,'330') as varchar(5)) + ') AS DATETIME) as [Batch End Date],' ,'') + '
' + REPLACE(REPLACE(@QuestionsAlias, CHAR(10),''),CHAR(13),'') + ',
' + @UdfSummaryColumnName + '
from
#tblResponses
inner join Users on #tblResponses.User_Id = Users.User_Id
' + 

case when ISNULL(@moduleHasBatch,0) = 1
then
'inner join Evaluation_Runs on  #tblResponses.Evaluation_Run_Id = Evaluation_Runs.Evaluation_Run_Id
inner join Module_Batches on Evaluation_Runs.Evaluation_Run_Entity_Id = Module_Batches.Batch_Id and Module_Batches.Module_Id = ' + cast(@entityId as VARCHAR(50)) + '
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



CREATE OR ALTER PROCEDURE Evaluations_InsertEvaluationRun
	@evaluationId INT,
	@evaluationRunType INT,
	@evaluationRunEntityId INT,
	@evaluationRunDescription NVARCHAR(200),
	@evaluationRunLaunchDate DATETIME,
	@audienceCount INT,
	@audienceCompleted INT
AS
BEGIN

DECLARE @evaluationRunId INT
INSERT INTO Evaluation_Runs
(
	Evaluation_Id,
	Evaluation_Run_Type,
	Evaluation_Run_Entity_Id,
	Evaluation_Run_Description,
	Evaluation_Run_Launch_Date,
    Audience_Count,
    Audience_Completed,
    Updated_On
)
VALUES
(
	@evaluationId,
	@evaluationRunType,
	@evaluationRunEntityId,
	@evaluationRunDescription,
	@evaluationRunLaunchDate,
    @audienceCount,
    @audienceCompleted,
    GETUTCDATE()
)

SET @evaluationRunId = (SELECT CAST(SCOPE_IDENTITY() AS INT));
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
	@evaluationRunId,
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

DECLARE @entityId INT
DECLARE @evaluationType INT

select @entityId = Evaluation_Entity_Id,@evaluationType = Evaluation_Type from Evaluations where Evaluation_Id = @evaluationId

IF @evaluationType = 1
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
	select
	@evaluationId,
	@evaluationRunId,
	User_Id,
	User_Id,
	1,
	0,
	GETUTCDATE()
	from
	Module_Audiences 
	where 
	Module_ID = @entityId AND
	(
		@evaluationRunEntityId is null 
		or 
		(
			Audience_Metadata is not null and 
			Audience_Metadata <> '' and 
			ISJSON(Audience_Metadata) > 0 and 
			CAST(JSON_VALUE(Audience_Metadata,'$.batchId') as int) = @evaluationRunEntityId
		)
	)
END

select  @evaluationRunId;

END
GO



CREATE OR ALTER   PROCEDURE [dbo].[FilterModuleIds]
	@programId INT,
	@skillId INT,
	@moduleId INT,
	@moduleType INT,
	@partnerId INT,
	@moduleIds VARCHAR(MAX),
	@journeyId INT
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

select * from #tblFilteredModuleIds

END

GO



CREATE OR ALTER   PROCEDURE [dbo].[FilterUserIds]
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
	@includeInActiveUsers BIT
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

IF @journeyId IS NOT NULL
BEGIN
	DELETE #tblFilteredUserIds FROM #tblFilteredUserIds 
	left join journey_users on #tblFilteredUserIds.User_Id = journey_users.User_Id and journey_id = @journeyId
	WHERE  journey_users.User_Id is null

END

select #tblFilteredUserIds.User_Id from #tblFilteredUserIds
inner join Users on #tblFilteredUserIds.User_Id = Users.User_Id
where (User_Status != 2 or ISNULL(@includeInActiveUsers,0) = 1)

END

GO



CREATE OR ALTER  PROCEDURE [dbo].[GetDetailsOnWhatsNewForLearner]      
 @userID INT
AS      
BEGIN    
 /* total skills and my skills count */    
 SELECT COUNT(DISTINCT Skills.Skill_ID) As Total_Skills,  
     COALESCE(SUM(CASE WHEN (sku.User_Id = @userID AND sku.User_Context_Id = 2) THEN 1 ELSE 0 END),0) AS My_Skills_Count   
 FROM Skills    
 INNER JOIN Skill_Users_Mapping AS sku    
 ON Skills.Skill_ID=sku.Skill_ID;    
  
 --journey details    
 SELECT DATA.Journey_Id,   
       COUNT(DATA.Module_ID) AS Module_Count,   
    COALESCE(SUM(CASE WHEN DATA.Is_Complete = 1 THEN 1 ELSE 0 END),0) as Completed_Modules_Count  
 FROM (  
  SELECT ju.Journey_Id as Journey_Id,    
   ma.Module_ID,  
   ma.Is_Complete   
  FROM Journey_Users AS ju    
  INNER JOIN Journey_Modules AS jm ON ju.Journey_Id = jm.Journey_Id    
  LEFT OUTER JOIN Module_Audiences as ma ON ma.Module_ID = jm.Module_Id and ma.User_Id = ju.User_Id  
  WHERE ju.User_Id = @userID   
 ) DATA  
 GROUP BY DATA.Journey_Id  
     
     
 --Teams details    
 CREATE TABLE #MyTeamIds ( Team_Id INT );  
 INSERT INTO #MyTeamIds  
 SELECT DISTINCT Team_Id   
 FROM   Teams   
 WHERE  (Created_By = @userID OR   
        Team_Id IN (SELECT Team_Id FROM Team_Members where Member_Id = @userID and Member_Status=2))
		AND Is_Disabled!=1;  
  
 SELECT COUNT(DISTINCT Teams.Team_ID) AS count,
Member_Status as memberStatus
FROM Teams 
INNER JOIN Team_Members as tm on tm.Team_Id=Teams.Team_Id
WHERE Is_Disabled!=1 AND tm.Member_Id=@userID
GROUP BY Member_Status;
	
 SELECT COUNT(*) AS Team_Members_Enrollment_Count  
 FROM   Module_Audiences   
 WHERE  User_Id IN   
        (SELECT DISTINCT Member_Id FROM Team_Members   
  WHERE Team_Id IN (SELECT Team_Id FROM #MyTeamIds) AND Member_Id != @userID AND Member_Status=2)   
 AND  ((DATEDIFF(day, Published_On, GETUTCDATE()) <= 7) OR (DATEDIFF(day, Completed_On, GETUTCDATE()) <= 7))
   
 --Leaderboard points earned since last login    
 DECLARE @lastDate DATETIME;
 DECLARE @prevDate DATETIME;

  SELECT TOP 1 @lastDate=Event_Date FROM Leaderboard_Log   
  WHERE User_Id = @userID AND Event_Identifier = 'onUserLogin'   
  ORDER BY Event_Date DESC;

  SELECT @prevDate=Event_Date
  FROM Leaderboard_Log   
  WHERE User_Id = @userID AND Event_Identifier = 'onUserLogin'   
  ORDER BY Event_Date DESC   
  OFFSET 1 ROW FETCH NEXT 1 ROW ONLY

 IF @prevDate IS NOT NULL
	
	SELECT COALESCE(SUM(Points_Earned),0) AS Leaderboard_Points_Earned   
	FROM   Leaderboard_Log   
	WHERE  User_Id = @userID   
	AND    Event_Date >  @prevDate AND Event_Date <= @lastDate;
	  -- Current Login date  
ELSE
	SELECT Score AS Leaderboard_Points_Earned
	FROM Leaderboard
	WHERE User_Id= @userID;

----

  --Buzz Posts
  --Buzz Posts Temp table
  CREATE TABLE #tmpBuzzPosts
  (
	buzzPostId int not null,
	buzzPostContent nvarchar(max) not null,
	buzzPostContextId int not null,
	buzzPostShareType int not null,
	buzzPostContextType int not null,
	buzzPostType int not null,
	buzzPostMetaData nvarchar(max) not null,
	createdOn datetime not null,
	updatedOn datetime not null,
	createdBy int not null,
	status int not null,
	viewCount int not null,
	audioReplyCount int not null,
	videoReplyCount int not null,
	textReplyCount int not null,
	attachmentsJson nvarchar(max),
	isUnRead BIT not null,
	authorName nvarchar(200),
	authorProfileImage nvarchar(500),
	commentedText nvarchar(max),
	contextName nvarchar(200),
	businessRoleName nvarchar(200)	
  );
  --Get All Buzz Posts with Count

  INSERT INTO #tmpBuzzPosts
  EXEC GetBuzzPostsForCorp @userId,null,null,1,0,100,0,1,null,null,null,0,0,0,null;

  --Get Buzz Post Counts Based On Share Type
  SELECT 
  buzzPostShareType AS buzzPostShareType,
  Count(*) AS count
  FROM #tmpBuzzPosts WHERE DATEDIFF(day,updatedOn,GETUTCDATE()) <= 7 AND isUnRead=1
  AND (createdBy != @userID OR (textReplyCount>0 OR audioReplyCount>0 OR videoReplyCount>0)) GROUP BY buzzPostShareType;

  --Other Team Counts
  SELECT COUNT(Team_Id) FROM Teams
	WHERE Team_Id NOT IN (SELECT Team_Id FROM #MyTeamIds);
	
END  
GO



/****** Object:  StoredProcedure [dbo].[InsertActivityUsageRecordsForModuleUser]    Script Date: 6/9/2020 12:09:21 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER   PROCEDURE [dbo].[MarkModuleCompletionForUser]
@ModuleId INT,
@UserId INT
AS
BEGIN
DECLARE @ActivityId INT;
DECLARE @ActivityCount INT = 0;
DECLARE @CompletedOn DATETIME = GETUTCDATE();
DECLARE @totalEstimatedDurationForActivities INT = 0;

DECLARE db_cursor CURSOR FOR
SELECT Activity_ID
FROM Module_Activities_Mapping
WHERE Module_ID = @ModuleId;

OPEN db_cursor  
FETCH NEXT FROM db_cursor INTO @ActivityId  

WHILE @@FETCH_STATUS = 0  
BEGIN  

DECLARE @AccessedOn DATETIME;
DECLARE @StartTime DATETIME;
DECLARE @estimatedDuration INT;

SET @estimatedDuration = (Select top 1 Estimated_Duration from Activities where Activity_ID = @ActivityId);

SET @totalEstimatedDurationForActivities = @totalEstimatedDurationForActivities + @estimatedDuration;

SET @AccessedOn = GETUTCDATE();
SET @StartTime = DATEADD(SECOND, -@estimatedDuration, @AccessedOn);
-- Insert into Learner_Activity_Analytics
INSERT INTO [dbo].[Learner_Activity_Analytics]
  ([User_Id]
  ,[Activity_Id]
  ,[Start_Time]
  ,[End_Time]
  ,[Meta_Data]
  ,[Updated_On]
  ,[Is_Accessed_Online])
VALUES
  (@UserId
  ,@ActivityId
  ,@StartTime
  ,@AccessedOn
  ,''
  ,@AccessedOn
  ,1);

-- Insert into Learner_Activity_Completion
INSERT INTO [dbo].[Learner_Activity_Completion]
  ([Activity_Id]
  ,[User_Id]
  ,[Completion_Metadata]
  ,[Is_Complete]
  ,[Completed_On]
  ,[Cumulative_Time_Spent]
  ,[Updated_On])
VALUES
  (@ActivityId
  ,@UserId
  ,''
  ,1
  ,@CompletedOn
  ,0
  ,@CompletedOn);
 
 FETCH NEXT FROM db_cursor INTO @ActivityId  
END

CLOSE db_cursor  
DEALLOCATE db_cursor

Update Module_Audiences set Is_Complete = 1, Completed_On = GETUTCDATE(), Completion_Percentage = 100, Cumulative_Time_Spent = (@totalEstimatedDurationForActivities / 60),  Audience_Metadata = JSON_MODIFY(Audience_Metadata, '$.isTrainerCompletion', CAST(1 AS BIT)) where Module_Id = @ModuleId AND User_Id = @UserId

END
GO





CREATE OR ALTER TRIGGER TrgAfterDelete_Evaluation_Audiences ON Evaluation_Audiences
FOR DELETE
AS  

DECLARE @evaluatorUserId INT;
DECLARE @evaluteeUserId INT;
DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluationStatus INT

DECLARE evaluation_audiences_delete_trg_cursor CURSOR LOCAL FOR select Evaluation_Id,Evaluation_Run_Id,Evaluator_User_Id,Evaluatee_User_Id,Evaluation_Status from DELETED

OPEN evaluation_audiences_delete_trg_cursor  
FETCH NEXT FROM evaluation_audiences_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluteeUserId,@evaluationStatus

WHILE @@FETCH_STATUS = 0  
BEGIN
	DELETE FROM Evaluation_Responses where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId and Evaluator_User_Id = @evaluatorUserId and Evaluatee_User_Id = @evaluteeUserId
	UPDATE Evaluation_Runs SET Audience_Count = Audience_Count - 1 WHERE Evaluation_Run_Id = @evaluationRunId and Audience_Count is not null
	IF @evaluationStatus = 1
	BEGIN
		UPDATE Evaluation_Runs SET Audience_Completed = Audience_Completed - 1 WHERE Evaluation_Run_Id = @evaluationRunId and Audience_Completed is not null
	END
		
	FETCH NEXT FROM evaluation_audiences_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluteeUserId,@evaluationStatus
END

CLOSE evaluation_audiences_delete_trg_cursor  
DEALLOCATE evaluation_audiences_delete_trg_cursor 

GO


CREATE OR ALTER TRIGGER TrgAfterDelete_Evaluation_Responses ON Evaluation_Responses
FOR DELETE
AS  

DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluatorUserId INT;
DECLARE @evaluationQuestionId INT;
DECLARE @externalQuestionId NVARCHAR(100);
DECLARE @points INT;
DECLARE @yesOrNo INT;
DECLARE @choice NVARCHAR(MAX);

DECLARE evaluation_responses_delete_trg_cursor CURSOR LOCAL FOR 
select Evaluation_Id,Evaluation_Run_Id,Evaluator_User_Id,Evaluation_Question_Id,External_Question_Id,Points,Yes_Or_No,Choice from DELETED

OPEN evaluation_responses_delete_trg_cursor  
FETCH NEXT FROM evaluation_responses_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice

WHILE @@FETCH_STATUS = 0  
BEGIN
	DECLARE @count INT
	DECLARE @sum DECIMAL
	DECLARE @questionType INT = null

	select @questionType = Evaluation_Question_Type  from Evaluation_Questions 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)


	-- Update Count Aggregate
	UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) - 1,Aggregation_Value = ISNULL(Aggregation_Value,0) - 1 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 1
	and ISNULL(Aggregation_Value,0) <> 0

	-- Update SUM Aggregate
	UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) - ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) - ISNULL(@points,0) 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 2
	and ISNULL(Aggregation_Value,0) <> 0

	--Update AVG Aggregate
	UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 3
	and ISNULL(Aggregation_Value,0) <> 0

	
	-- Updating Choices for COUNT
	IF @questionType = 1
	BEGIN
		UPDATE Evaluation_Aggregations set Choices = 
		(
			select label,
			case 
			when label = CAST(@points as varchar(5)) and aggregateValue > 0 then aggregateValue - 1 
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
			when label = 'yes' and @yesOrNo = 1 and aggregateValue > 0 then aggregateValue - 1 
			when label = 'no' and @yesOrNo = 0 and aggregateValue > 0 then aggregateValue - 1 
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
			when label = @choice and aggregateValue > 0 then aggregateValue - 1 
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

	FETCH NEXT FROM evaluation_responses_delete_trg_cursor INTO @evaluationId,@evaluationRunId,@evaluatorUserId,@evaluationQuestionId,@externalQuestionId,@points,@yesOrNo,@choice
END

CLOSE evaluation_responses_delete_trg_cursor  
DEALLOCATE evaluation_responses_delete_trg_cursor 

GO



CREATE OR ALTER TRIGGER TrgAfterInsert_Evaluation_Audiences ON Evaluation_Audiences
FOR INSERT
AS  

DECLARE @userId INT;
DECLARE @evaluationRunId INT;

DECLARE evaluation_audiences_insert_trg_cursor CURSOR LOCAL FOR select Evaluation_Run_Id,Evaluator_User_Id from INSERTED

OPEN evaluation_audiences_insert_trg_cursor  
FETCH NEXT FROM evaluation_audiences_insert_trg_cursor INTO @evaluationRunId,@userId

WHILE @@FETCH_STATUS = 0  
BEGIN

	UPDATE Evaluation_Runs SET Audience_Count = ISNULL(Audience_Count,0) + 1 WHERE Evaluation_Run_Id = @evaluationRunId
		
	FETCH NEXT FROM evaluation_audiences_insert_trg_cursor INTO @evaluationRunId,@userId
END

CLOSE evaluation_audiences_insert_trg_cursor  
DEALLOCATE evaluation_audiences_insert_trg_cursor 

GO


CREATE OR ALTER TRIGGER TrgAfterInsert_Evaluation_Responses ON Evaluation_Responses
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

	-- Count Aggregation
	UPDATE Evaluation_Aggregations set @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 1

	-- SUM Aggregation
	UPDATE Evaluation_Aggregations set @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 2

	-- AVG Aggregation
	UPDATE Evaluation_Aggregations set Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
	where 
	Evaluation_Id  = @evaluationId 
	and (Evaluation_Run_Id = @evaluationRunId or Evaluation_Run_Id is null)
	and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
	and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
	and Aggregation_Type = 3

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
			when label = @choice then aggregateValue + 1 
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


CREATE OR ALTER TRIGGER TrgAfterUpdate_Evaluation_Audiences ON Evaluation_Audiences
FOR UPDATE
AS  

DECLARE @userId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluationStatus INT

DECLARE evaluation_audiences_update_trg_cursor CURSOR LOCAL FOR select Evaluation_Run_Id,Evaluator_User_Id,Evaluation_Status from INSERTED

OPEN evaluation_audiences_update_trg_cursor  
FETCH NEXT FROM evaluation_audiences_update_trg_cursor INTO @evaluationRunId,@userId,@evaluationStatus

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF @evaluationStatus = 1
	BEGIN
		UPDATE Evaluation_Runs SET Audience_Completed = ISNULL(Audience_Completed,0) + 1 WHERE Evaluation_Run_Id = @evaluationRunId
	END
		
	FETCH NEXT FROM evaluation_audiences_update_trg_cursor INTO @evaluationRunId,@userId,@evaluationStatus
END

CLOSE evaluation_audiences_update_trg_cursor  
DEALLOCATE evaluation_audiences_update_trg_cursor 

GO


ALTER   PROCEDURE [dbo].[RecomputeSelfPacedModuleProgressWithCompletion]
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

  DECLARE @tblModuleActivityIds TABLE(Activity_Id INT, Is_Mandatory BIT);
  INSERT INTO @tblModuleActivityIds
  SELECT      MAP.Activity_ID, ACT.Is_Mandatory 
  FROM        Module_Activities_Mapping MAP
  INNER JOIN  Activities ACT ON ACT.Activity_ID = MAP.Activity_ID
  WHERE       MAP.Module_ID = @ModuleId;

  DECLARE @TotalActivitiesCount INT = 0;
  SELECT @TotalActivitiesCount = COUNT(*) FROM @tblModuleActivityIds;

  DECLARE @MandatoryActivitiesCount INT;
  SELECT  @MandatoryActivitiesCount = COUNT(*) FROM @tblModuleActivityIds WHERE Is_Mandatory = 1;
 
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
				  	  COUNT(COMP.Activity_Id) AS Completed_Activities_Count,
				  	  SUM (CASE WHEN IDS.Is_Mandatory = 1 THEN 1 ELSE 0 END) AS Completed_Mandatory_Activities_Count
	  	  FROM        Learner_Activity_Completion COMP
	  	  INNER JOIN  @tblModuleActivityIds IDS ON IDS.Activity_Id = COMP.Activity_Id
	  	  WHERE       COMP.Is_Complete = 1
		  AND         (@UserId IS NULL OR COMP.User_Id = @UserId)
	  	  GROUP BY    COMP.User_Id
	) ACT_COMP_DATA ON MA.User_Id = ACT_COMP_DATA.User_id
	LEFT OUTER JOIN (
	  	  SELECT      ANALS.User_Id, 
				  	  COUNT (DISTINCT ANALS.Activity_Id) AS Accessed_Activities_Count,
					  SUM(DATEDIFF(MINUTE, Start_Time, End_Time)) AS Activities_Total_Time_Spent_Mins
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
					WHEN ACT.Completed_Activities_Count > 0 THEN 
						100 * (CAST (ACT.Completed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)
					WHEN ACT.Accessed_Activities_Count > 0 THEN -- Each accessed activity gets 50% completion
						50 * (CAST (ACT.Accessed_Activities_Count AS decimal(18,2)) / @TotalActivitiesCount)
					ELSE 0
				END
	  	   ),
       	   Module_Audiences.Is_Complete = (
				CASE
					WHEN @MandatoryActivitiesCount > 0 THEN
						CASE 
							WHEN @MandatoryActivitiesCount = ACT.Completed_Mandatory_Activities_Count THEN 1 ELSE 0
						END
					ELSE
						CASE 
							WHEN @TotalActivitiesCount = ACT.Completed_Activities_Count THEN 1 ELSE 0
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