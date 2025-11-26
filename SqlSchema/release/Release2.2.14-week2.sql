------------ 360 Start -------------
IF COL_LENGTH('Evaluation_Questions', 'Evaluation_Skill_Id') IS NULL
BEGIN
   ALTER TABLE Evaluation_Questions ADD Evaluation_Skill_Id INT;
END

GO

IF COL_LENGTH('Evaluation_Questions', 'Evaluation_Question_Sub_Type') IS NULL
BEGIN
   ALTER TABLE Evaluation_Questions ADD Evaluation_Question_Sub_Type INT;
END

GO

IF COL_LENGTH('Evaluation_Questions', 'Disprz_Question_Id') IS NULL
BEGIN
   ALTER TABLE Evaluation_Questions ADD Disprz_Question_Id INT;
END

GO

IF COL_LENGTH('Evaluation_Runs', 'Administred_To') IS NULL
BEGIN
   ALTER TABLE Evaluation_Runs ADD Administred_To NVARCHAR(50);
END

GO

IF COL_LENGTH('Evaluation_Runs', 'User_Attributes') IS NULL
BEGIN
   ALTER TABLE Evaluation_Runs ADD User_Attributes NVARCHAR(MAX);
END

GO

------------ 360 End -------------

------------ StandAlone Start -------------

IF COL_LENGTH('Evaluations', 'Is_Mandatory') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Is_Mandatory BIT;
END

GO

IF COL_LENGTH('Evaluations', 'Start_Date') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Start_Date DATETIME;
END

GO

IF COL_LENGTH('Evaluations', 'End_Date') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD End_Date DATETIME;
END

GO

IF COL_LENGTH('Evaluations', 'Targeted_At') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Targeted_At INT;
END

GO

IF COL_LENGTH('Evaluations', 'Target_Criteria') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Target_Criteria VARCHAR(MAX);
END

GO

IF COL_LENGTH('Evaluation_Questions', 'Is_Mandatory') IS NULL
BEGIN
   ALTER TABLE Evaluation_Questions ADD Is_Mandatory BIT;
END

GO

IF COL_LENGTH('Evaluations', 'Is_Anonymous') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Is_Anonymous BIT;
END

GO

IF COL_LENGTH('Evaluations', 'Description') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Description VARCHAR(MAX);
END

GO

------------ StandAlone End -------------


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


CREATE OR ALTER PROCEDURE Evaluations_GetQuestionsForEvaluationCategory
@evaluationId INT,
@evaluationCategory INT,
@evaluationRunId INT
AS

BEGIN

select
Evaluation_Questions.Evaluation_Id as EvaluationId,
Evaluation_Questions.Evaluation_Question_Id as QuestionId,
Evaluation_Question_Type as QuestionType,
Evaluation_Question_Sub_Type as QuestionSubType,
Evaluation_Questions.Evaluation_Category as EvaluationCategory,
Evaluation_Question as Question,
Points,
Evaluation_Questions.Choices,
Evaluation_Skill_Id as SkillId
from
Evaluations
inner join Evaluation_Questions on Evaluations.Evaluation_Id = Evaluation_Questions.Evaluation_Id
inner join Evaluation_Aggregations on Evaluation_Aggregations.Evaluation_Id = Evaluation_Aggregations.Evaluation_Id and Evaluation_Questions.Evaluation_Question_Id = Evaluation_Aggregations.Evaluation_Question_Id
where Evaluations.Evaluation_Id = @evaluationId and Evaluation_Type = 2
and Evaluation_Questions.Evaluation_Category = @evaluationCategory
and Evaluation_Run_Id = @evaluationRunId
and Aggregation_Type = 1

END

GO


CREATE OR ALTER PROCEDURE Evaluations_GetSkillsForEvaluationCategory
@evaluationId INT,
@evaluationCategory INT,
@evaluationRunId INT
AS

BEGIN

select
Skills.Skill_ID as SkillId,
Skill_Name as SkillName,
Skill_Image_URL as SkillImageUrl,
COUNT(DISTINCT Evaluation_Questions.Evaluation_Question_Id) as QuestionCount
from
Evaluations
inner join Evaluation_Questions on Evaluations.Evaluation_Id = Evaluation_Questions.Evaluation_Id
inner join Skills on Evaluation_Questions.Evaluation_Skill_Id = Skills.Skill_ID
inner join Evaluation_Aggregations on Evaluation_Aggregations.Evaluation_Id = Evaluation_Aggregations.Evaluation_Id and Evaluation_Questions.Evaluation_Question_Id = Evaluation_Aggregations.Evaluation_Question_Id
where Evaluations.Evaluation_Id = @evaluationId and Evaluation_Type = 2
and Evaluation_Questions.Evaluation_Category = @evaluationCategory
and Evaluation_Run_Id = @evaluationRunId
group by Skills.Skill_ID,Skill_Name,Skill_Image_URL

END

GO


CREATE OR ALTER  PROCEDURE [dbo].[Evaluations_InsertEvaluationRun]
	@evaluationId INT,
	@evaluationRunType INT,
	@evaluationRunEntityId INT,
	@evaluationRunDescription NVARCHAR(200),
	@evaluationRunLaunchDate DATETIME,
	@audienceCount INT,
	@audienceCompleted INT,
	@userAttributes NVARCHAR(MAX)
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
	User_Attributes,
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
	@userAttributes,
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
			when 
				(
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
				)
				and aggregateValue > 0 
			then aggregateValue - 1 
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


CREATE OR ALTER TRIGGER TrgAfterUpdate_Evaluation_Audiences ON Evaluation_Audiences
FOR UPDATE
AS  

DECLARE @userId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluationStatus INT
DECLARE @oldEvaluationStatus INT

DECLARE evaluation_audiences_update_trg_cursor CURSOR LOCAL FOR 
select INSERTED.Evaluation_Run_Id,INSERTED.Evaluator_User_Id,INSERTED.Evaluation_Status,DELETED.Evaluation_Status 
from 
INSERTED
INNER JOIN DELETED ON 
INSERTED.Evaluation_Id = DELETED.Evaluation_Id AND
INSERTED.Evaluation_Run_Id = DELETED.Evaluation_Run_Id AND
INSERTED.Evaluator_User_Id = DELETED.Evaluator_User_Id AND
INSERTED.Evaluatee_User_Id = DELETED.Evaluatee_User_Id

OPEN evaluation_audiences_update_trg_cursor  
FETCH NEXT FROM evaluation_audiences_update_trg_cursor INTO @evaluationRunId,@userId,@evaluationStatus,@oldEvaluationStatus

WHILE @@FETCH_STATUS = 0  
BEGIN
	IF @evaluationStatus = 1 and @oldEvaluationStatus = 0
	BEGIN
		UPDATE Evaluation_Runs SET Audience_Completed = ISNULL(Audience_Completed,0) + 1 WHERE Evaluation_Run_Id = @evaluationRunId
	END
	ELSE IF @evaluationStatus = 0 and @oldEvaluationStatus = 1
	BEGIN
		UPDATE Evaluation_Runs SET Audience_Completed = ISNULL(Audience_Completed,1) - 1 WHERE Evaluation_Run_Id = @evaluationRunId
	END
		
	FETCH NEXT FROM evaluation_audiences_update_trg_cursor INTO @evaluationRunId,@userId,@evaluationStatus,@oldEvaluationStatus
END

CLOSE evaluation_audiences_update_trg_cursor  
DEALLOCATE evaluation_audiences_update_trg_cursor  

GO






IF COL_LENGTH('Leaderboard_Log', 'Skill_Id') IS NULL
BEGIN
   ALTER TABLE Leaderboard_Log ADD Skill_Id INT;
END

GO

IF COL_LENGTH('Leaderboard_Log_DELETED', 'Skill_Id') IS NULL
BEGIN
   ALTER TABLE Leaderboard_Log_DELETED ADD Skill_Id INT;
END

GO

IF COL_LENGTH('Leaderboard_Monthly_Summary', 'Skill_Aggregates') IS NULL
BEGIN
   ALTER TABLE Leaderboard_Monthly_Summary ADD Skill_Aggregates NVARCHAR(MAX);
END

GO


IF OBJECT_ID ('Leaderboard_Temp_Storage', 'U') IS NULL
BEGIN
   CREATE TABLE Leaderboard_Temp_Storage
	(
		User_Id INT,
		User_Rank INT,
		User_Score DECIMAL(18,2),
		Filter_Key VARCHAR(500),
		Updated_On DATETIME 
	);
	CREATE CLUSTERED INDEX ClIndx_Leaderboard_Temp_Storage_User_Id_Filter_Key ON Leaderboard_Temp_Storage (User_Id,Filter_Key);
	CREATE NONCLUSTERED INDEX NclIndx_Leaderboard_Temp_Storage_Filter_Key ON Leaderboard_Temp_Storage (Filter_Key) INCLUDE (User_Rank,User_Id,User_Score)
END

GO 


update Leaderboard_Log set 
Skill_Id = 
(
	case when Event_Identifier in
	(
		'onmaxscorecredit',
		'ondocumentactivitycompleted',
		'onassignmentactivitycompleted',
		'onquizactivitypasscompleted',
		'onquizactivityfailcompleted',
		'onweblinkactivitycompleted',
		'onvideoactivitycompleted',
		'oninteractiveactivitycompleted',
		'onyoutubeactivitycompleted',
		'onflashcardactivitycompleted',
		'onselfpacedmoduleactivitycompleted',
		'onartifactarticlecompleted',
		'onartifactvideocompleted'
	)
	then 
	(
		select
		Skill_Id from Modules
		inner join Module_Activities_Mapping on Modules.Module_ID = Module_Activities_Mapping.Module_ID
		where Activity_ID = Event_Entity_Id
	)
	when Event_Identifier in
	(
		'onselfpacedmodulecompleted',
        'onearlyselfpacedmodulecompletion',
        'onclassroommodulecompletion',
        'externalclassroommodulecompletion',
        'onclassroomsurveysubmitted',
        'onselfpacedmodulesurveysubmitted',
        'onmoocmodulecompleted'
	)
	then
	(
		select
		Skill_Id from Modules
		where Module_ID = Event_Entity_Id
	)
	when Event_Identifier = 'onbuzzpostcreated'
	then
	(
		select 
		Buzz_Context_Id
		from
		BuzzPosts
		where BuzzPost_Id = Event_Entity_Id
		and BuzzPost_Share_Type = 3
	)
	when Event_Identifier = 'onbuzzpostcommentcreated'
	then
	(
		select 
		Buzz_Context_Id
		from
		BuzzPost_Comments
		inner join BuzzPosts on BuzzPost_Comments.BuzzPost_Id = BuzzPosts.BuzzPost_Id
		where Comment_Id = Event_Entity_Id
		and BuzzPost_Share_Type = 3
	)
	end
)

GO

update Leaderboard_Monthly_Summary
set Skill_Aggregates = 
(
	select
	Skill_Id as skillId,
	SUM(Points_Earned) as pointsEarned
	from
	Leaderboard_Log
	where User_Id = Leaderboard_Monthly_Summary.User_Id and
	DATEPART(YEAR, Event_Date) = Leaderboard_Monthly_Summary.Year and
	DATEPART(MONTH, Event_Date) = Leaderboard_Monthly_Summary.MONTH and 
	Skill_Id is not null
	group by Skill_Id
	FOR JSON PATH
)

GO



IF OBJECT_ID ('User_Role_Scores', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[User_Role_Scores](
		[User_Id] [int] NOT NULL,
		[Role_Fitment_Score] [decimal](18, 2) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_User_Role_Scores] PRIMARY KEY CLUSTERED 
	(
		[User_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[User_Role_Scores] ADD  CONSTRAINT [DF_User_Role_Scores_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
END


IF OBJECT_ID ('User_Role_Scores_History', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[User_Role_Scores_History](
		[Global_Row_Id] [timestamp] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Role_Fitment_Score] [decimal](18, 2) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_User_Role_Scores_History] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[User_Role_Scores_History] ADD  CONSTRAINT [DF_User_Role_Scores_History_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
END

IF OBJECT_ID ('User_Skill_Scoring_Components', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[User_Skill_Scoring_Components](
		[User_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Deg_360_Assessments_Score] [decimal](18, 2) NOT NULL,
		[Learning_Discipline_Score] [decimal](18, 2) NOT NULL,
		[Learning_Curiosity_Score] [decimal](18, 2) NOT NULL,
		[Learning_Effectiveness_Score] [decimal](18, 2) NOT NULL,
		[Learning_Agility_Score] [decimal](18, 2) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_User_Skill_Scoring_Components] PRIMARY KEY CLUSTERED 
	(
		[User_Id] ASC,
		[Skill_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[User_Skill_Scoring_Components] ADD  CONSTRAINT [DF_User_Skill_Scoring_Components_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
END

IF OBJECT_ID ('User_Skill_Scoring_History', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[User_Skill_Scoring_History](
		[Global_Row_Id] [timestamp] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Skill_Score] [decimal](18, 2) NULL,
		[Deg_360_Assessments_Score] [decimal](18, 2) NOT NULL,
		[Learning_Discipline_Score] [decimal](18, 2) NOT NULL,
		[Learning_Curiosity_Score] [decimal](18, 2) NOT NULL,
		[Learning_Effectiveness_Score] [decimal](18, 2) NOT NULL,
		[Learning_Agility_Score] [decimal](18, 2) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_User_Skill_Scoring_History] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[User_Skill_Scoring_History] ADD  CONSTRAINT [DF_User_Skill_Scoring_History_Updated_On]  DEFAULT (getutcdate()) FOR [Updated_On]
END

IF COL_LENGTH('Skill_Users_Mapping', 'Current_Skill_Score') IS NULL
BEGIN
	ALTER TABLE dbo.Skill_Users_Mapping ADD
		Current_Skill_Score decimal(18, 2) NULL,
		Previous_Skill_Score decimal(18, 2) NULL,
		Skill_Score_Updated_On datetime NULL
END

IF COL_LENGTH('Skill_Users_Mapping_DELETED', 'Current_Skill_Score') IS NULL
BEGIN
	ALTER TABLE dbo.Skill_Users_Mapping_DELETED ADD
		Current_Skill_Score decimal(18, 2) NULL,
		Previous_Skill_Score decimal(18, 2) NULL,
		Skill_Score_Updated_On datetime NULL
END


-- new application setting
IF NOT EXISTS (SELECT 1 FROM Application_Settings WHERE Setting_Id = 47 )
BEGIN
	INSERT INTO Application_Settings (Setting_Id, Setting_Name, Setting_Value)
	VALUES (47, 'Skill Scoring Configuration', N'{"leadershipRoleUDFId":20,"leadershipRoleUDFLookupMap":[{"leadershipRoleId":1,"leadershipRoleName":"Individual Contributor","listItemId":101,"weightsFor360Feedback":{"self":0.1,"peer":0.3,"manager":0.6,"reportee":0},"weightsForRoleFitment":{"functional":0.45,"digital":0.25,"leadership":0.2,"mindset":0.1}},{"leadershipRoleId":2,"leadershipRoleName":"Team Leader","listItemId":102,"weightsFor360Feedback":{"self":0.1,"peer":0.2,"manager":0.5,"reportee":0.2},"weightsForRoleFitment":{"functional":0.35,"digital":0.25,"leadership":0.25,"mindset":0.15}},{"leadershipRoleId":3,"leadershipRoleName":"People Manager","listItemId":103,"weightsFor360Feedback":{"self":0.1,"peer":0.25,"manager":0.35,"reportee":0.3},"weightsForRoleFitment":{"functional":0.3,"digital":0.2,"leadership":0.3,"mindset":0.2}},{"leadershipRoleId":4,"leadershipRoleName":"Functional Leader","listItemId":104,"weightsFor360Feedback":{"self":0.1,"peer":0.3,"manager":0.3,"reportee":0.3},"weightsForRoleFitment":{"functional":0.3,"digital":0.2,"leadership":0.3,"mindset":0.2}},{"leadershipRoleId":5,"leadershipRoleName":"Business Leader/ Group Leader","listItemId":105,"weightsFor360Feedback":{"self":0.1,"peer":0.3,"manager":0.2,"reportee":0.4},"weightsForRoleFitment":{"functional":0.2,"digital":0.1,"leadership":0.4,"mindset":0.3}},{"leadershipRoleId":6,"leadershipRoleName":"Enterprise Leader","listItemId":106,"weightsFor360Feedback":{"self":0.2,"peer":0,"manager":0.4,"reportee":0.4},"weightsForRoleFitment":{"functional":0.2,"digital":0.05,"leadership":0.4,"mindset":0.35}}],"weightsForLearningAgilityScore":{"learningDiscipline":0.5,"learningCuriosity":0.3,"learningEffectiveness":0.2},"weightsForSkillScore":{"learningAgility":0.3,"feedback360Degree":0.7},"skillCategoryIds":{"functional":1,"leadership":3,"mindset":4,"digital":2}}')
END

GO


IF COL_LENGTH('Learner_Journeys', 'Journey_Type') IS NULL
BEGIN
	ALTER TABLE dbo.Learner_Journeys 
	ADD Journey_Type int NOT NULL 
	CONSTRAINT DF_Learner_Journeys_Journey_Type DEFAULT 1

	DECLARE @v sql_variant 
	SET @v = N'1 - Regular one-size-fits-all Journey; 2 - Personalized AI-driven adaptive journey'
	EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'Learner_Journeys', N'COLUMN', N'Journey_Type';

	ALTER TABLE dbo.Learner_Journeys 
	ADD Default_Skill_Mapping_Id int NULL
END
GO

IF COL_LENGTH('Learner_Journeys_DELETED', 'Journey_Type') IS NULL
BEGIN
	ALTER TABLE dbo.Learner_Journeys_DELETED 
	ADD Journey_Type int NOT NULL 
	CONSTRAINT DF_Learner_Journeys_DELETED_Journey_Type DEFAULT ((1))

	DECLARE @v sql_variant 
	SET @v = N'1 - Regular one-size-fits-all Journey; 2 - Personalized AI-driven adaptive journey'
	EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'Learner_Journeys_DELETED', N'COLUMN', N'Journey_Type'

	ALTER TABLE dbo.Learner_Journeys_DELETED 
	ADD Default_Skill_Mapping_Id int NULL
END
GO

IF COL_LENGTH('Journey_Users', 'Launched_Date') IS NULL
BEGIN
	ALTER TABLE dbo.Journey_Users 
	ADD Launched_Date datetime NULL
	CONSTRAINT DF_Journey_Users_Launched_Date DEFAULT (getutcdate())
END

IF COL_LENGTH('Journey_Users_DELETED', 'Launched_Date') IS NULL
BEGIN
	ALTER TABLE dbo.Journey_Users_DELETED 
	ADD Launched_Date datetime NULL
	CONSTRAINT DF_Journey_Users_DELETED_Launched_Date DEFAULT (getutcdate()) 
END

-- Journey_Skills_Plan table script
IF OBJECT_ID ('Journey_Skills_Plan', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Journey_Skills_Plan](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Journey_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Recommended_Learning_Hours] [decimal](18, 2) NOT NULL,
		[Meta_Data] [nvarchar](4000) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Journey_Skills_Plan] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[Journey_Skills_Plan] 
	ADD  CONSTRAINT [DF_Journey_Skills_Plan_Meta_Data]  
	DEFAULT ('') FOR [Meta_Data]

	ALTER TABLE [dbo].[Journey_Skills_Plan] 
	ADD  CONSTRAINT [DF_Journey_Skills_Plan_Updated_On]  
	DEFAULT (getutcdate()) FOR [Updated_On]
END
GO

-- Journey_Mandatory_Learning
IF OBJECT_ID ('Journey_Mandatory_Learning', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Journey_Mandatory_Learning](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Journey_Id] [int] NOT NULL,
		[Learning_Item_Type] [int] NOT NULL,
		[Learning_Item_Id] [int] NOT NULL,
		[Meta_Data] [nvarchar](4000) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Journey_Mandatory_Learning] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]
	
	ALTER TABLE [dbo].[Journey_Mandatory_Learning] 
	ADD  CONSTRAINT [DF_Journey_Mandatory_Learning_Meta_Data]  
	DEFAULT ('') FOR [Meta_Data]
	
	ALTER TABLE [dbo].[Journey_Mandatory_Learning] 
	ADD  CONSTRAINT [DF_Journey_Mandatory_Learning_Updated_On]  
	DEFAULT (getutcdate()) FOR [Updated_On]

	EXEC sys.sp_addextendedproperty @name=N'MS_Description', @value=N'1- Module, 2-Artefact, 3-Coaching' , @level0type=N'SCHEMA',@level0name=N'dbo', @level1type=N'TABLE',@level1name=N'Journey_Mandatory_Learning', @level2type=N'COLUMN',@level2name=N'Learning_Item_Type'
END
GO

IF OBJECT_ID ('User_Module_Day_Wise_Learning_History', 'U') IS NULL
BEGIN	
	CREATE TABLE [dbo].[User_Module_Day_Wise_Learning_History](
		[Global_Row_Id] [timestamp] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Module_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Learning_Date] [date] NOT NULL,
		[Time_Spent] [decimal](18, 0) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_User_Module_Day_Wise_Learning_History] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	CREATE TABLE [dbo].[User_Module_Day_Wise_Learning_History_Deleted](
		[Global_Row_Id] [timestamp] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Module_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Learning_Date] [date] NOT NULL,
		[Time_Spent] [decimal](18, 0) NOT NULL,
		[Updated_On] [datetime] NOT NULL
	) ON [PRIMARY]
END
GO

IF OBJECT_ID ('Journey_Skill_Enrollments', 'U') IS NULL
BEGIN
	CREATE TABLE [dbo].[Journey_Skill_Enrollments](
		[Global_Row_Id] [timestamp] NOT NULL,
		[Journey_Id] [int] NOT NULL,
		[User_Id] [int] NOT NULL,
		[Skill_Id] [int] NOT NULL,
		[Initial_Skill_Score] [decimal](18, 0) NOT NULL,
		[Learning_Hours_Completed] [decimal](18, 2) NOT NULL,
		[Target_Learning_Hours] [decimal](18, 2) NOT NULL,
		[Percentage_Completion] [decimal](18, 2) NOT NULL,
		[Updated_On] [datetime] NOT NULL,
	 CONSTRAINT [PK_Journey_Skill_Enrollments] PRIMARY KEY CLUSTERED 
	(
		[Global_Row_Id] ASC
	)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON) ON [PRIMARY]
	) ON [PRIMARY]

	ALTER TABLE [dbo].[Journey_Skill_Enrollments] 
		ADD  CONSTRAINT [DF_Table_1_Update_On]  
		DEFAULT (getutcdate()) FOR [Updated_On]
END
GO

/****** Object:  View [dbo].[Assignment_Grades_View]    Script Date: 23/11/20 1:46:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE OR ALTER VIEW [dbo].[Assignment_Grades_View] AS      

-- Assignment Activity Grades from Assignment_Scores_View
SELECT Activity_Id AS ActivityId, 
       User_Id AS UserId, 
	   CAST (100 * Avg_Score / Total_Score AS DECIMAL(18,2)) AS UserScorePercentage,
	   'Pass' AS Result -- Treating default as 'Pass', as that functionality is not there in Assignment
FROM   Assignment_Scores_View
WHERE  Participant_Status = 4 -- SUBMITTED_AND_GRADED

GO

/****** Object:  View [dbo].[ActivityScores_View]    Script Date: 23/11/20 1:46:48 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO


CREATE OR ALTER  VIEW [dbo].[ActivityScores_View] AS

select ActivityId,UserId,UserScorePercentage,Result from QuizScore_View
UNION
select ActivityId,UserId,UserScorePercentage,Result from TGAScore_View
UNION 
select ActivityId,UserId,UserScorePercentage,Result from Assignment_Grades_View

GO
 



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
						case when JSON_VALUE(User_Response_MetaData,''$.gradedByUserId'') = ' + cast(@adminUserId as varchar(10)) + ' 
						then
							JSON_VALUE(User_Response_MetaData,''$.grade'')
						else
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



/****** Object:  StoredProcedure [dbo].[GetJourneyReportByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetJourneyReportByUser]
GO
/****** Object:  StoredProcedure [dbo].[GetJourneyReportByUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE  OR ALTER     PROCEDURE [dbo].[GetJourneyReportByUser]
	@journeyId INT,
	@takeCount INT = 0,
	@skipCount INT = 0,
	@totalUserCount INT OUTPUT  
AS
BEGIN

--set statistics time on
--set statistics io on

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL DROP TABLE #tblUserIds
--IF OBJECT_ID('tempdb..#tblJourneyModuleIds') IS NOT NULL DROP TABLE #tblJourneyModuleIds
--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL DROP TABLE #tblActivityScoresView
--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL DROP TABLE #tblUdfDetails
--DECLARE @journeyId INT = 21

--IF OBJECT_ID('tempdb..#tblUserIds') IS NOT NULL
--    DROP TABLE #tblUserIds

--IF OBJECT_ID('tempdb..#tblUdfDetails') IS NOT NULL
--    DROP TABLE #tblUdfDetails

--IF OBJECT_ID('tempdb..#tblActivityScoresView') IS NOT NULL
--    DROP TABLE #tblActivityScoresView

CREATE TABLE #tblUserDetail
(
User_Id INT,
User_Name NVARCHAR(MAX),
User_FullName NVARCHAR(MAX)
)

CREATE TABLE #tblJourneyModuleIds
(
 module_id INT
)

CREATE TABLE #tblActivityScoresView
(
ActivityId INT,
UserId INT,
UserScorePercentage DECIMAL,
Result NVARCHAR(10)
)

CREATE TABLE #tblTempResults
(
UserId INT,
userName NVARCHAR(MAX),
userFullName NVARCHAR(MAX),
journeyModuleCount INT,
SkillCount INT,
ModuleCount INT,
ParticipationCount INT,
CompletionCount INT,
AssesmentCount INT,
AssesmentUserCount INT,
PassCount INT,
AverageScore INT
)

IF @takeCount > 0
BEGIN
INSERT INTO #tblUserDetail
	SELECT Users.User_Id,Users.User_Name,Users.First_Name + " " + Users.Last_Name as User_FullName from Journey_Users 
	JOIN Users on Journey_Users.User_Id = Users.User_Id
	where Journey_Id = @journeyId
	order by User_FullName
OFFSET @skipCount ROWS FETCH NEXT @takeCount ROWS ONLY
END
ELSE
BEGIN
INSERT INTO #tblUserDetail
	SELECT Users.User_Id,Users.User_Name,Users.First_Name + " " + Users.Last_Name as User_FullName from Journey_Users 
	JOIN Users on Journey_Users.User_Id = Users.User_Id
	where Journey_Id = @journeyId
	order by User_FullName
END


INSERT INTO #tblJourneyModuleIds
   Select distinct Module_Id from Journey_Modules jm
   where jm.Journey_Id = @journeyId and Order_No != 0 and Order_No is not null 

SET @totalUserCount = (Select count(User_id) from Journey_Users 
						where Journey_Id = @journeyId);

insert into #tblActivityScoresView
select * from ActivityScores_View
where UserId in
(
	select User_Id from #tblUserDetail
)

INSERT INTO #tblTempResults
select #tblUserDetail.User_Id as UserId,
User_Name as userName,
User_FullName as userFullName,
 (select count(*) from #tblJourneyModuleIds) as journeyModuleCount,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where 
	User_Id = User_Id AND 
	EXISTS
	(
		SELECT M.Module_ID from Modules M 
		WHERE M.Module_ID IN (select * from #tblJourneyModuleIds) AND
		M.Skill_Id = Skill_Users_Mapping.Skill_Id and 
		(M.Module_State in (2,4)  or (M.Module_Type = 4 and M.Module_State in (2,3)) 
		or (M.Module_Type =  2 and M.Module_State = 1)) 
	)
) as SkillCount,
(
	select count(distinct Module_Audiences.Module_ID) from Module_Audiences 
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds)
	AND User_Id = #tblUserDetail.User_Id AND (Modules.Module_State in (2,4)  
	or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or
	(Modules.Module_Type =  2 and Modules.Module_State = 1)) 
) as ModuleCount,
(
	select COUNT(Module_ID) from
	(
		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 1 and Module_Audiences.User_Id =  #tblUserDetail.User_Id 
			
		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
		AND Module_Audiences.Completion_Percentage > 0
		AND User_Id =  #tblUserDetail.User_Id 

		UNION

		SELECT distinct Module_Audiences.Module_ID FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
		(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 4
		AND Module_Audiences.Is_Complete = 1
		AND User_Id =  #tblUserDetail.User_Id 
	)a
) as ParticipationCount,
(
	SELECT COUNT(distinct Module_Audiences.Module_ID) FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID and Is_Complete = 1
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id =  #tblUserDetail.User_Id 
) as CompletionCount,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
	where User_Id =  #tblUserDetail.User_Id 
	and Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND 
	((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
) as AssesmentCount,
1 as AssesmentUserCount,
ISNULL
(
(
	SELECT COUNT(distinct Module_Activities_Mapping.Activity_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and #tblActivityScoresView.Result = 'Pass'
	AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
),0) as PassCount,
ISNULL
(
(
	SELECT AVG(UserScorePercentage) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN #tblActivityScoresView  ON Module_Activities_Mapping.Activity_ID = #tblActivityScoresView.activityId AND Module_Audiences.User_ID = #tblActivityScoresView.UserId
	WHERE Module_Audiences.Module_ID IN (select * from #tblJourneyModuleIds) AND
	(Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	AND Module_Audiences.User_Id =  #tblUserDetail.User_Id 
),0) as AverageScore
from #tblUserDetail
order by User_FullName


Select UserId,
userName,
userFullName,
journeyModuleCount,
SkillCount,
ModuleCount,
CASE WHEN 
ModuleCount > 0 THEN CAST(((CAST(ParticipationCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2))
ELSE 0 END as ParticipationCount,
CASE WHEN 
ModuleCount > 0 THEN CAST(((CAST(CompletionCount AS FLOAT)/ CAST(ModuleCount AS FLOAT)) * 100) AS DECIMAL(18,2))
ELSE 0 END as CompletionCount,
AssesmentCount,
AssesmentUserCount  ,
case WHEN
AssesmentCount > 0 THEN CAST((CAST(PassCount AS FLOAT) / CAST(AssesmentCount AS FLOAT)) * 100 AS DECIMAL(18,2))
ELSE 0 END as PassCount,
AverageScore   from #tblTempResults
END

GO



CREATE OR ALTER PROCEDURE [dbo].[GetLeaderBoardDetails]
	@filterDataCriteria NVARCHAR(MAX) ,
	@offset INT,
	@recordCount INT,
	@searchText NVARCHAR(100),
	@currentUserId INT,
	@totalUsersCount INT OUTPUT,
	@fromYear INT = null,
	@fromMonth INT = null,
	@toYear INT = null,
	@toMonth INT = null,
	@minYear INT =null OUTPUT,
	@minMonth INT= null OUTPUT,
	@skillIds NVARCHAR(MAX),
	@fetchCurrentUserDetailOnly BIT
AS

BEGIN

--DROP TABLE IF EXISTS #tblFilterUserIds
--DROP TABLE IF EXISTS #tblSearchUserIds
--DROP TABLE IF EXISTS #tblLeaderboardDetailsFiltered
--DROP TABLE IF EXISTS #tblSkillIds


DECLARE @filterKey NVARCHAR(MAX)
DECLARE @cacheTimeToLive INT 

SET @cacheTimeToLive = (select ISNULL(cast(JSON_VALUE(Setting_Value,'$.cacheTimeToLive') as INT),15) from Application_Settings where Setting_Id = 18)

CREATE TABLE #tblSearchUserIds
(
User_Id INT
)

CREATE TABLE #tblLeaderboardDetailsFiltered
(
userRank INT,
userId INT,
userScore DECIMAL(18,2)

)

IF @searchText is not null
BEGIN

		insert into #tblSearchUserIds
		select User_Id from Users where 
		First_Name like '%' + @searchText + '%' or
		Last_Name like '%' + @searchText + '%' or
		Email like '%' + @searchText + '%' or
		User_Name like '%' + @searchText + '%'
END

SET @filterKey = CONCAT(@filterDataCriteria,@fromYear,@fromMonth,@toYear,@toMonth,@skillIds)

IF NOT EXISTS (select 1 from Leaderboard_Temp_Storage where Filter_Key = @filterKey and DATEDIFF(MINUTE, Updated_On, GETUTCDATE()) < @cacheTimeToLive)
BEGIN
	DELETE FROM Leaderboard_Temp_Storage where Filter_Key = @filterKey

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
		exec FilterUserIds @filterDataCriteria,null,null,null,null,null,null,null,null,null,null,null,null,null,null
	END

	IF @fromYear is null and @skillIds is null
	BEGIN
		insert into Leaderboard_Temp_Storage
		select 
		Leaderboard.User_Id as userId,
		DENSE_RANK () OVER (ORDER BY MAX(Score) DESC) AS userRank,
		MAX(Score) as userScore,
		@filterKey,
		GETUTCDATE()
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
		having MAX(Score) > 0
	END
	ELSE IF @skillIds is null
	BEGIN
		insert into Leaderboard_Temp_Storage
		select 
		Leaderboard_Monthly_Summary.User_Id as userId,
		DENSE_RANK () OVER (ORDER BY SUM(Points_Earned) DESC) AS userRank,
		SUM(Points_Earned) as userScore,
		@filterKey,
		GETUTCDATE()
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
		having SUM(Points_Earned) > 0
	END
	ELSE
	BEGIN
		insert into Leaderboard_Temp_Storage
		select 
		Leaderboard_Monthly_Summary.User_Id as userId,
		DENSE_RANK () OVER (ORDER BY SUM(pointsEarned) DESC) AS userRank,
		SUM(pointsEarned) as userScore,
		@filterKey,
		GETUTCDATE()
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
		having SUM(Points_Earned) > 0
	END
END

IF ISNULL(@fetchCurrentUserDetailOnly,0) = 0 
BEGIN
	SET @totalUsersCount = (select COUNT(1) from Leaderboard_Temp_Storage where Filter_Key = @filterKey)

	SELECT top 1 @minYear=Year,@minMonth=Month  from Leaderboard_Monthly_Summary order by Year,Month asc;
	
	insert into #tblLeaderboardDetailsFiltered
	select * from
	(
		select User_Rank,User_Id,User_Score from Leaderboard_Temp_Storage 
		where 
		Filter_Key = @filterKey and
		(
			@searchText is null
			or
			User_Id in
			(
				select User_Id from #tblSearchUserIds
			)
		)
		order by User_Rank
		OFFSET @offset ROWS 
		FETCH NEXT @recordCount ROWS ONLY
	) a
	UNION
	select 
	User_Rank as userRank,
	Users.User_Id as userId,
	ISNULL(User_Score,0) as userScore
	from Users  
	left join Leaderboard_Temp_Storage on Users.User_Id = Leaderboard_Temp_Storage.User_Id and Filter_Key = @filterKey
	where Users.User_Id = @currentUserId 
	
	select 
	userRank,
	userId,
	userScore,
	First_Name + ' ' + Last_Name as userFullName,
	Profile_Pic as userImage
	from
	#tblLeaderboardDetailsFiltered
	inner join Users on #tblLeaderboardDetailsFiltered.userId = Users.User_Id
	order by userRank
END
ELSE
BEGIN
	select 
	User_Rank as userRank,
	Users.User_Id as userId,
	ISNULL(User_Score,0) as userScore
	from Users  
	left join Leaderboard_Temp_Storage on Users.User_Id = Leaderboard_Temp_Storage.User_Id
	where Leaderboard_Temp_Storage.User_Id = @currentUserId and Filter_Key = @filterKey
END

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
	@searchText NVARCHAR(150)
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
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId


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




CREATE OR ALTER   PROCEDURE [dbo].[GetLearnerModuleAnalytics]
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
	@includeInActiveUsers BIT,
	@searchText NVARCHAR(150)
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
exec FilterUserIds @udfFilterJson,@managerId,@managerTypeId,@fetchNestedReportees,@userId,@adminUserId,@firstName,@lastName,@userName,@email,@userContexts,@userStatus,@journeyId,@includeInActiveUsers,@searchText

insert into #tblFilteredModuleIds
exec FilterModuleIds @programId,@skillId,@moduleId,@moduleType,@partnerId,@moduleIds,@journeyId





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
'+IIF(@journeyId IS NULL, 'case when User_Status = 1 then ''Active'' when User_Status = 2 then ''Inactive'' when User_Status = 3 then ''Locked'' else ''Active'' end as ' + @aliasUserStatus + ',','')
+IIF(ISNULL(@isReport,0) = 0, 'Modules.Module_Id as ModuleId,','') + '
Module_Name as ' + @aliasModuleName + ',
' + IIF(@fetchModuleSpecificDetails = 1, '#tblModuleDetails.Module_Type as ' + @aliasModuleType + ',' + IIF(ISNULL(@isReport,0) = 0, 'Partner_Id as PartnerId,','')  + IIF(@journeyId IS NULL,'Primary_Tag as ' + @aliasPrimaryTag + ',Secondary_Tag as ' + @aliasSecondaryTag + ',',''),'') + '
' + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
'case when Modules.Module_Type = 1 or Modules.Module_Type = 3 then NULLIF(Module_Est_Time,0) 
when Modules.Module_Type = 4 and Audience_Metadata is not null and Audience_Metadata <> '''' and ISJSON(Audience_Metadata) > 0 then NULLIF(dbo.GetEstimatedDurationForClassroom(Modules.Module_Id,cast(ISNULL(JSON_VALUE(Audience_Metadata,''$.batchId''),0) as int),''' + @timeZone + ''',' + cast(@fullDayHours as varchar(10)) + '),0)
when Modules.Module_Type = 2 and Module_Metadata is not null and Module_Metadata <> '''' and ISJSON(Module_Metadata) > 0 then NULLIF(cast(COALESCE(JSON_VALUE(Module_Metadata,''$.actualSessionDuration''),JSON_VALUE(Module_Metadata,''$.sessionDuration'')) as decimal(18,2)),0)
else null end as ' + @aliasEstimatedDuration + ',','') 
 + IIF(@fetchModuleSpecificDetails = 1 AND @journeyId IS NULL, 
 'case when Modules.Module_Type = 1 or Modules.Module_Type = 2 then NULLIF(Cumulative_Time_Spent,0)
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
	'OUTER APPLY
	(
		select
		MIN(Start_Time) as Started_On,
		MAX(Start_Time) as Latest_Activity_On
		from Module_Activities_Mapping
		INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
		where Module_Id = Modules.Module_Id
	) learnerActivityAnalytics 
	'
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
+ 
'OUTER APPLY
(
	select
	MIN(Start_Time) as Started_On,
	MAX(Start_Time) as Latest_Activity_On
	from Module_Activities_Mapping
	INNER JOIN Learner_Activity_Analytics on Module_Activities_Mapping.Activity_Id = Learner_Activity_Analytics.Activity_Id and Module_Audiences.User_Id = Learner_Activity_Analytics.User_ID
	where Module_Id = Modules.Module_Id
) learnerActivityAnalytics 
'





set @OrderByQuery = ' order by [' + ISNULL(@orderBy,'User_Name') + '] ' + ISNULL(@orderByType,'Asc') + IIF(@orderBy <> 'UserDisplayName', ',(First_Name + '' '' + Last_Name) ','') 

EXEC(@Query + @iltDetailsQuery + @iltActivityDetailsQuery + @batchDetailsQuery + @moduleAudienceFilter + @OrderByQuery)


END

GO


/****** Object:  StoredProcedure [dbo].[GetModuleAssesmentDetailsForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetModuleAssesmentDetailsForUser]
GO
/****** Object:  StoredProcedure [dbo].[GetModuleAssesmentDetailsForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO


CREATE   PROCEDURE [dbo].[GetModuleAssesmentDetailsForUser]
	@userId INT
AS
BEGIN

select 
Module_Id as ModuleId,
(
	SELECT 
	Activities.Activity_Id as ActivityId,
	Activity_Name as ActivityName,
	UserScorePercentage,
	Result 
	FROM Module_Audiences
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN Activities ON Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
	LEFT JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
	WHERE Module_Audiences.Module_Id = Modules.Module_Id
	and Module_Audiences.User_Id = @userId
	and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
	FOR JSON PATH, INCLUDE_NULL_VALUES 
) as AssesmentDetailsJson
from 
Modules where Module_Id in
(
	select DISTINCT Module_Id from Module_Audiences where User_Id = @userId
)

END


GO



/****** Object:  StoredProcedure [dbo].[GetModuleCompletionDataForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetModuleCompletionDataForUser]
GO
/****** Object:  StoredProcedure [dbo].[GetModuleCompletionDataForUser]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE    PROCEDURE [dbo].[GetModuleCompletionDataForUser]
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
			and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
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


GO


/****** Object:  StoredProcedure [dbo].[GetOrganisationReportAggregateCounts]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetOrganisationReportAggregateCounts]
GO
/****** Object:  StoredProcedure [dbo].[GetOrganisationReportAggregateCounts]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE PROCEDURE [dbo].[GetOrganisationReportAggregateCounts]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT
AS
BEGIN

--IF OBJECT_ID('tempdb..#cteUserManager') IS NOT NULL
--    DROP TABLE #cteUserManager

--IF OBJECT_ID('tempdb..#cteModuleEngagementDetails') IS NOT NULL
--    DROP TABLE #cteModuleEngagementDetails

--IF OBJECT_ID('tempdb..#cteAssesmentEngagementDetails') IS NOT NULL
--    DROP TABLE #cteAssesmentEngagementDetails

CREATE TABLE #cteUserManager
(
User_Id INT
)

CREATE TABLE #cteModuleEngagementDetails
(
Module_Id INT,
UserCount INT,
ParticipationPercentage DECIMAL(5,2),
CompletionPercentage  DECIMAL(5,2)
)


CREATE TABLE #cteAssesmentEngagementDetails
(
Activity_ID INT,
UserCount INT,
PassPercentage DECIMAL(5,2),
AverageScore  DECIMAL(5,2)
);


WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
)
insert into #cteUserManager

select * from cteUserManager



insert into #cteModuleEngagementDetails

select 
Module_Id,
(
	SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
) as UserCount,
(
	case when outerModules.Module_Type = 1 then 
		cast(
				(
					SELECT COUNT(DISTINCT Module_Audiences.User_Id) 
					FROM Module_Audiences
					INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
					INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
					INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
					AND Modules.Module_Type = 1 and Module_Audiences.User_Id in
					(
						SELECT User_Id FROM #cteUserManager
					) 
				)
		as decimal(5,2))
		/
		ISNULL
		(
			(
				NULLIF
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						)
					)
				,0)
			)
		,1) * 100
	when outerModules.Module_Type = 2 or outerModules.Module_Type = 3 then 
		cast(
				(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
						AND Modules.Module_Type IN (2,3)
						AND Module_Audiences.Completion_Percentage > 0
						AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						) 
				)
		as decimal(5,2))
		/
		ISNULL
		(
			(
				NULLIF
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						)
					)
				,0)
			)
		,1) * 100
	when outerModules.Module_Type = 4 then 
		cast(
				(
					SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
					INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))
					AND Modules.Module_Type= 4
					AND Module_Audiences.Is_Complete = 1
					AND User_Id in
					(
						SELECT User_Id FROM #cteUserManager
					) 
				)
		as decimal(5,2))
		/
		ISNULL
		(
			(
				NULLIF
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						)
					)
				,0)
			)
		,1) * 100
	end
) as ParticipationPercentage,
(
	cast
	(
		(
			SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
			INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_Id = outerModules.Module_Id and  (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND Is_Complete = 1 AND User_Id in
			(
				SELECT User_Id FROM #cteUserManager
			) 
		)
	as decimal(5,2))
	/
	ISNULL
	(
		(
			NULLIF
			(
				(
					SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
					INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
					(
						SELECT User_Id FROM #cteUserManager
					)
				)
			,0)
		)
	,1)  * 100
) as CompletionPercentage
from Modules outerModules where Module_Id in
(
	SELECT Module_Id FROM Module_Audiences where User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
) and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))

insert into #cteAssesmentEngagementDetails

select
Activity_ID,
(
	SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
	Learner_Activity_Analytics
	where Activity_Id = outerActivities.Activity_Id and
	User_Id IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as UserCount,
(
	cast
	(
		(
			select COUNT(UserId)
			from ActivityScores_View
			where activityId = outerActivities.Activity_Id and Result = 'Pass' and
			UserId IN
			(
				SELECT User_Id FROM #cteUserManager
			)
		)
	as decimal(5,2))
	/
	ISNULL
	(
		(
			NULLIF
			(
				(
					SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
					Learner_Activity_Analytics
					where Activity_Id = outerActivities.Activity_Id and
					User_Id IN
					(
						SELECT User_Id FROM #cteUserManager
					)
				)
			,0)
		)
	,1) * 100
) as PassPercentage,
(
	select AVG(UserScorePercentage)
	from ActivityScores_View
	where activityId = outerActivities.Activity_Id and
	UserId IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as AverageScore
from Activities outerActivities
where Activity_ID in
(
	select
	Activity_ID
	FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
	WHERE (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND Module_Audiences.User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
)
AND ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(outerActivities.Activity_Id) = 1) or Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) 



select
(
	SELECT COUNT(DISTINCT Skill_ID) FROM Skill_Users_Mapping
	WHERE User_ID IN
	(
		SELECT User_Id FROM #cteUserManager
	) AND EXISTS
	(
		SELECT Module_Id FROM Modules
		WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) 
	)
) as SkillCount,
(
	SELECT COUNT(DISTINCT Module_Audiences.Module_ID) FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	WHERE (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_ID IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as ModuleCount,
(
	SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	WHERE (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
) as ModuleUsersCount,
ISNULL
(
	(
		select cast(SUM(UserCount * ParticipationPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from #cteModuleEngagementDetails
	) 
,0) as ModuleParticipationPercentage,
ISNULL
(
	(
		select cast(SUM(UserCount * CompletionPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from #cteModuleEngagementDetails
	) 
,0) as ModuleCompletionPercentage,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities 
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND 
	((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) AND
	User_Id IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as AssesmentCount,
ISNULL((
	select COUNT(User_Id) from 
	(
		SELECT DISTINCT Module_Audiences.User_Id FROM Activities 
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND 
		((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3)) AND
		Module_Audiences.User_Id IN
		(
			SELECT User_Id FROM #cteUserManager
		)

		UNION

		SELECT DISTINCT Module_Audiences.User_Id FROM Activities 
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1)) AND 
		(Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%') AND
		Module_Audiences.User_Id IN
		(
			SELECT User_Id FROM #cteUserManager
		)
	)a
),0) as AssesmentUserCount,
ISNULL
(
	(
		select cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from #cteAssesmentEngagementDetails
	)
,0) as AssesmentPassPercentage,
ISNULL
(
	(
		select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) from #cteAssesmentEngagementDetails
	)
,0) as AssesmentAverageScore


END


GO




/****** Object:  StoredProcedure [dbo].[GetOrganisationReportByAssesments]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetOrganisationReportByAssesments]
GO
/****** Object:  StoredProcedure [dbo].[GetOrganisationReportByAssesments]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE PROCEDURE [dbo].[GetOrganisationReportByAssesments]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@result NVARCHAR(10) = null
	
AS
BEGIN

--IF OBJECT_ID('tempdb..#cteUserManager') IS NOT NULL
--    DROP TABLE #cteUserManager

--IF OBJECT_ID('tempdb..#cteModuleAudiences') IS NOT NULL
--    DROP TABLE #cteModuleAudiences

CREATE TABLE #cteUserManager
(
User_Id INT
)


CREATE TABLE #cteModuleAudiences
(
Module_Id INT,
User_Id INT,
Completion_Percentage FLOAT,
Is_Complete BIT
);

WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
)
insert into #cteUserManager

select * from cteUserManager

insert into #cteModuleAudiences

select 
Module_Id,
User_Id,
Completion_Percentage,
Is_Complete
from Module_Audiences where User_Id in
(
	select User_Id from #cteUserManager
)


SELECT Activities.Activity_ID as ActivityId,
Activity_Name as ActivityName,
Module_Name as ModuleName,
Skill_Name as SkillName,
(
	select count(distinct User_Id) from #cteModuleAudiences
	INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON #cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND #cteModuleAudiences.Module_Id =  M.Module_Id
	AND Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
) as UserCount,
(
	SELECT count(distinct Learner_Activity_Analytics.User_Id) from Learner_Activity_Analytics
	INNER JOIN #cteModuleAudiences on Learner_Activity_Analytics.User_Id = #cteModuleAudiences.User_Id
	where Activity_Id = Activities.Activity_Id 
) as AttemptCount,
(
	SELECT COUNT(distinct #cteModuleAudiences.User_Id) FROM #cteModuleAudiences
	INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON #cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND #cteModuleAudiences.User_ID = ActivityScores_View.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id 
	AND ActivityScores_View.Result = 'Pass'
	AND Module_Activities_Mapping.Activity_Id = Activities.Activity_Id 
) as PassCount,
ISNULL(
(
	SELECT AVG(UserScorePercentage) as UserScorePercentage FROM #cteModuleAudiences
	INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON #cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND #cteModuleAudiences.User_ID = ActivityScores_View.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id 
	and Module_Activities_Mapping.Activity_ID = Activities.Activity_Id
	AND Module_Activities_Mapping.Activity_Id = Activities.Activity_Id 
),0) as Averagescore
FROM Activities 
inner join Module_Activities_Mapping on Activities.Activity_ID = Module_Activities_Mapping.Activity_ID
inner join Modules M on Module_Activities_Mapping.Module_Id = M.Module_Id
inner join Skills on M.Skill_Id = Skills.Skill_Id
where Activities.Activity_Id in
(
	select
	Activity_ID
	FROM #cteModuleAudiences
	INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON #cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND #cteModuleAudiences.User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
	AND ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) 
)
and
(
	(@result is null)
	or
	(
		@result = 'Pass'
		and
		exists
		(
			select ActivityId from ActivityScores_View where ActivityId = Activities.Activity_Id and Result = 'Pass'
			and UserId in
			(
				SELECT User_Id FROM #cteUserManager
			)
		)
	)
)
order by Activity_Name


END


GO



CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByModules]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@skillId INT,
	@isComplete INT = null,
	@isParticipation INT = null
AS
BEGIN

--IF OBJECT_ID('tempdb..#cteUserManager') IS NOT NULL
--    DROP TABLE #cteUserManager

--IF OBJECT_ID('tempdb..#cteAssesmentEngagementDetails') IS NOT NULL
--    DROP TABLE #cteAssesmentEngagementDetails

--IF OBJECT_ID('tempdb..#cteModuleAudiences') IS NOT NULL
--    DROP TABLE #cteModuleAudiences

--IF OBJECT_ID('tempdb..#cteModuleHasAssesmentsForManager') IS NOT NULL
--    DROP TABLE #cteModuleHasAssesmentsForManager

CREATE TABLE #cteUserManager
(
User_Id INT
)


CREATE TABLE #cteAssesmentEngagementDetails
(
Activity_ID INT,
Module_Id INT,
UserCount INT,
PassPercentage DECIMAL(5,2),
AverageScore  DECIMAL(5,2)
)


CREATE TABLE #cteModuleAudiences
(
Module_Id INT,
User_Id INT,
Completion_Percentage FLOAT,
Is_Complete BIT
)

CREATE TABLE #cteModuleHasAssesmentsForManager
(
Module_Id INT,
HasAssesments INT
);

WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
)
insert into #cteUserManager

select * from cteUserManager

insert into #cteModuleAudiences

select 
Module_Id,
User_Id,
Completion_Percentage,
Is_Complete
from Module_Audiences where User_Id in
(
	select User_Id from #cteUserManager
) 

insert into #cteModuleHasAssesmentsForManager

select 
Module_Id,
case when dbo.HasAssesmentsForManager(@managerId,@managerTypeId,@reporteeType,null,Module_Id) = 1
then 1 else 0 end
as HasAssesments
from
(
	select distinct Module_Id from #cteModuleAudiences
)a

insert into #cteAssesmentEngagementDetails

select
Activity_ID,
(
	select top 1 Module_Id from Module_Activities_Mapping where Activity_Id = outerActivities.Activity_Id
) as Module_Id,
(
	SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
	Learner_Activity_Analytics
	where Activity_Id = outerActivities.Activity_Id and
	User_Id IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as UserCount,
(
	cast
	(
		(
			select COUNT(UserId)
			from ActivityScores_View
			where activityId = outerActivities.Activity_Id and Result = 'Pass' and
			UserId IN
			(
				SELECT User_Id FROM #cteUserManager
			)
		)
	as decimal(5,2))
	/
	ISNULL
	(
		(
			NULLIF
			(
				(
					SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
					Learner_Activity_Analytics
					where Activity_Id = outerActivities.Activity_Id and
					User_Id IN
					(
						SELECT User_Id FROM #cteUserManager
					)
				)
			,0)
		)
	,1) * 100
) as PassPercentage,
(
	select AVG(UserScorePercentage)
	from ActivityScores_View
	where activityId = outerActivities.Activity_Id and
	UserId IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as AverageScore
from Activities outerActivities
where Activity_ID in
(
	select
	activityId
	FROM #cteModuleAudiences
	INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON #cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND #cteModuleAudiences.User_ID = ActivityScores_View.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND #cteModuleAudiences.User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
)

select
M.Module_Id as ModuleId,
M.Module_Name as ModuleName,
M.Module_Image_URL as ModuleImage,
Module_Type as ModuleType,
Skills.Skill_Id as SkillId,
Skill_Name as SkillName,
(
	select count(distinct User_Id) from #cteModuleAudiences
	INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND #cteModuleAudiences.Module_Id =  M.Module_Id
) as UserCount,
(
	select COUNT(User_Id) from
	(
		SELECT distinct #cteModuleAudiences.User_Id FROM #cteModuleAudiences
		INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
		INNER JOIN Module_Activities_Mapping ON #cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND #cteModuleAudiences.User_ID = Learner_Activity_Analytics.User_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id
		AND Modules.Module_Type = 1 
			
		UNION

		SELECT distinct User_Id FROM #cteModuleAudiences
		INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type IN (2,3)
		AND Modules.Module_Id = M.Module_Id
		AND #cteModuleAudiences.Completion_Percentage > 0

		UNION

		SELECT distinct User_Id FROM #cteModuleAudiences
		INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
		WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
		AND Modules.Module_Type = 4
		AND Modules.Module_Id = M.Module_Id
		AND #cteModuleAudiences.Is_Complete = 1
	) a
) as ParticipationCount,
(
	SELECT COUNT(distinct User_Id) FROM #cteModuleAudiences
	INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID and Is_Complete = 1
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id 
) as CompletionCount,
case when HasAssesments = 1
then
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN #cteModuleAudiences on Module_Activities_Mapping.Module_ID = #cteModuleAudiences.Module_ID
	INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id and 
	((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
)
else 0 end as AssesmentCount,
case when HasAssesments = 1
then
ISNULL
(
(
	select COUNT(User_Id) from
	(
		SELECT DISTINCT #cteModuleAudiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN #cteModuleAudiences on Module_Activities_Mapping.Module_ID = #cteModuleAudiences.Module_ID and Learner_Activity_Analytics.User_Id = #cteModuleAudiences.User_Id
		INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id and 
		((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3))

		UNION

		SELECT DISTINCT #cteModuleAudiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN #cteModuleAudiences on Module_Activities_Mapping.Module_ID = #cteModuleAudiences.Module_ID and Learner_Activity_Analytics.User_Id = #cteModuleAudiences.User_Id
		INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Modules.Module_Id = M.Module_Id and 
		(Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')
	)a
),0) 
else 0 end as AssesmentUserCount,
case when HasAssesments = 1
then
ISNULL
(
	(
		select cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where Module_Id = M.Module_Id
	)
,0) 
else 0 end as PassPercentage,
case when HasAssesments = 1
then
ISNULL
(
	(
		select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where Module_Id = M.Module_Id
	)
,0) 
else 0 end as AverageScore
from Modules M
inner join Skills on M.Skill_Id = Skills.Skill_Id
inner join #cteModuleHasAssesmentsForManager on M.Module_Id = #cteModuleHasAssesmentsForManager.Module_Id
where M.Skill_Id = ISNULL(@skillId,M.Skill_Id) and 
(M.Module_State in (2,4)  or (M.Module_Type = 4 and M.Module_State in (2,3)) or (M.Module_Type =  2 and M.Module_State = 1))
and
(
	(@isParticipation is null)
	or
	(
		@isParticipation =  1 
		and 
		Module_Type = 1
		and
		exists
		(
			select Activity_Id from Learner_Activity_Analytics where
			Activity_Id in
			(
			select Activity_Id from Module_Activities_Mapping where Module_Id = M.Module_Id
			)
			and User_Id in
			(
				select User_Id from #cteModuleAudiences
			)
		)
	)
	or
	(
		@isParticipation =  1 
		and 
		Module_Type IN (2,3,4)
		and
		exists
		(
			select Module_Id from #cteModuleAudiences where Module_Id = M.Module_Id and Completion_Percentage > 0
		)
	)
)
and
(
	(@isComplete is null)
	or
	(
		@isComplete = 1
		and
		exists
		(
			select Module_Id from #cteModuleAudiences where Module_Id = M.Module_Id and Is_Complete = 1
		)
	)
)
Order By M.Module_Name


END

GO



/****** Object:  StoredProcedure [dbo].[GetOrganisationReportBySkills]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetOrganisationReportBySkills]
GO
/****** Object:  StoredProcedure [dbo].[GetOrganisationReportBySkills]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

CREATE PROCEDURE [dbo].[GetOrganisationReportBySkills]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT
AS
BEGIN

--IF OBJECT_ID('tempdb..#cteUserManager') IS NOT NULL
--    DROP TABLE #cteUserManager

--IF OBJECT_ID('tempdb..#cteModuleEngagementDetails') IS NOT NULL
--    DROP TABLE #cteModuleEngagementDetails

--IF OBJECT_ID('tempdb..#cteAssesmentEngagementDetails') IS NOT NULL
--    DROP TABLE #cteAssesmentEngagementDetails

--IF OBJECT_ID('tempdb..#ctemappedSkillIds') IS NOT NULL
--    DROP TABLE #ctemappedSkillIds

--IF OBJECT_ID('tempdb..#cteModuleAudiences') IS NOT NULL
--    DROP TABLE #cteModuleAudiences

CREATE TABLE #cteUserManager
(
User_Id INT
)

CREATE TABLE #cteModuleEngagementDetails
(
Module_Id INT,
Skill_Id INT,
UserCount INT,
ParticipationPercentage DECIMAL(5,2),
CompletionPercentage  DECIMAL(5,2)
)


CREATE TABLE #cteAssesmentEngagementDetails
(
Activity_ID INT,
Skill_Id INT,
UserCount INT,
PassPercentage DECIMAL(5,2),
AverageScore  DECIMAL(5,2)
)

CREATE TABLE #ctemappedSkillIds
(
Skill_Id INT,
HasAssesments INT,
ModuleIds NVARCHAR(MAX)
)

CREATE TABLE #cteModuleAudiences
(
Module_Id INT,
User_Id INT,
Completion_Percentage FLOAT,
Is_Complete BIT
);

WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
)
insert into #cteUserManager

select * from cteUserManager

insert into #ctemappedSkillIds

select Skill_Id,
case when dbo.HasAssesmentsForManager(@managerId,@managerTypeId,@reporteeType,Skill_Users_Mapping.Skill_Id,null) = 1
then 1 else 0 end
as HasAssesments,
(
	STUFF((SELECT ',' + cast(Module_Id as varchar(50))
		FROM Modules
		WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
		FOR XML PATH('')), 1, 1, '')
) as ModuleIds
from Skill_Users_Mapping where User_Id in
(
	select User_Id from #cteUserManager
)
group by Skill_Id


insert into #cteModuleAudiences

select 
Module_Id,
User_Id,
Completion_Percentage,
Is_Complete
from Module_Audiences where User_Id in
(
	select User_Id from #cteUserManager
)

insert into #cteModuleEngagementDetails

select 
Module_Id,
Skill_Id,
(
	SELECT COUNT(DISTINCT User_Id) FROM #cteModuleAudiences
	INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
	WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
) as UserCount,
(
	case when outerModules.Module_Type = 1 then 
		cast(
				(
					SELECT COUNT(DISTINCT #cteModuleAudiences.User_Id) 
					FROM #cteModuleAudiences
					INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
					INNER JOIN Module_Activities_Mapping ON #cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
					INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND #cteModuleAudiences.User_ID = Learner_Activity_Analytics.User_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
					AND Modules.Module_Type = 1 and #cteModuleAudiences.User_Id in
					(
						SELECT User_Id FROM #cteUserManager
					) 
				)
		as decimal(5,2))
		/
		ISNULL
		(
			(
				NULLIF
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM #cteModuleAudiences
						INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						)
					)
				,0)
			)
		,1) * 100
	when outerModules.Module_Type = 2 or outerModules.Module_Type = 3 then 
		cast(
				(
						SELECT COUNT(DISTINCT User_Id) FROM #cteModuleAudiences
						INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
						AND Modules.Module_Type IN (2,3)
						AND #cteModuleAudiences.Completion_Percentage > 0
						AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						) 
				)
		as decimal(5,2))
		/
		ISNULL
		(
			(
				NULLIF
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM #cteModuleAudiences
						INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						)
					)
				,0)
			)
		,1) * 100
	when outerModules.Module_Type = 4 then 
		cast(
				(
					SELECT COUNT(DISTINCT User_Id) FROM #cteModuleAudiences
					INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
					AND Modules.Module_Type= 4
					AND #cteModuleAudiences.Is_Complete = 1
					AND User_Id in
					(
						SELECT User_Id FROM #cteUserManager
					) 
				)
		as decimal(5,2))
		/
		ISNULL
		(
			(
				NULLIF
				(
					(
						SELECT COUNT(DISTINCT User_Id) FROM #cteModuleAudiences
						INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id in
						(
							SELECT User_Id FROM #cteUserManager
						)
					)
				,0)
			)
		,1) * 100
	end
) as ParticipationPercentage,
(
	cast
	(
		(
			SELECT COUNT(DISTINCT User_Id) FROM #cteModuleAudiences
			INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
			WHERE Modules.Module_Id = outerModules.Module_Id and  (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Is_Complete = 1 AND User_Id in
			(
				SELECT User_Id FROM #cteUserManager
			) 
		)
	as decimal(5,2))
	/
	ISNULL
	(
		(
			NULLIF
			(
				(
					SELECT COUNT(DISTINCT User_Id) FROM #cteModuleAudiences
					INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id in
					(
						SELECT User_Id FROM #cteUserManager
					)
				)
			,0)
		)
	,1)  * 100
) as CompletionPercentage
from Modules outerModules where Module_Id in
(
	SELECT Module_Id FROM #cteModuleAudiences where User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
) and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))

insert into #cteAssesmentEngagementDetails

select
Activity_ID,
(
	select top 1 Skill_Id from Modules where Module_Id in
	(
		select Module_Id from Module_Activities_Mapping where Activity_Id = outerActivities.Activity_Id
	)
) as Skill_Id,
(
	SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
	Learner_Activity_Analytics
	where Activity_Id = outerActivities.Activity_Id and
	User_Id IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as UserCount,
(
	cast
	(
		(
			select COUNT(UserId)
			from ActivityScores_View
			where activityId = outerActivities.Activity_Id and Result = 'Pass' and
			UserId IN
			(
				SELECT User_Id FROM #cteUserManager
			)
		)
	as decimal(5,2))
	/
	ISNULL
	(
		(
			NULLIF
			(
				(
					SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
					Learner_Activity_Analytics
					where Activity_Id = outerActivities.Activity_Id and
					User_Id IN
					(
						SELECT User_Id FROM #cteUserManager
					)
				)
			,0)
		)
	,1) * 100
) as PassPercentage,
(
	select AVG(UserScorePercentage)
	from ActivityScores_View
	where activityId = outerActivities.Activity_Id and
	UserId IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as AverageScore
from Activities outerActivities
where Activity_ID in
(
	select
	activityId
	FROM #cteModuleAudiences
	INNER JOIN Modules On #cteModuleAudiences.Module_ID = Modules.Module_ID
	INNER JOIN Module_Activities_Mapping ON #cteModuleAudiences.Module_ID = Module_Activities_Mapping.Module_ID
	INNER JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND #cteModuleAudiences.User_ID = ActivityScores_View.UserId
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND #cteModuleAudiences.User_Id in
	(
		SELECT User_Id FROM #cteUserManager
	)
)
		

select 
Skills.Skill_Id as SkillId,
Skill_Name as SkillName,
(
	select count(distinct Modules.Module_Id) from Modules
	inner join #cteModuleAudiences on Modules.Module_Id = #cteModuleAudiences.Module_Id
	where Skill_Id = Skills.Skill_Id and User_Id in
	(
		select User_Id from #cteUserManager
	) and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
) as ModuleCount,
(
	select count(distinct User_Id) from Skills SubSkill
	INNER JOIN Modules on Skills.Skill_Id = Modules.Skill_Id
	INNER JOIN #cteModuleAudiences on Modules.Module_Id = #cteModuleAudiences.Module_Id
	where SubSkill.Skill_Id = Skills.Skill_Id
	and #cteModuleAudiences.User_Id in
	(
		select User_Id from #cteUserManager
	) and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
) as UserCount,
ISNULL
(
	(
		select cast(SUM(UserCount * ParticipationPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteModuleEngagementDetails
		where Skill_Id = Skills.Skill_Id
	) 
,0) as ParticipationPercentage,
ISNULL
(
	(
		select cast(SUM(UserCount * CompletionPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteModuleEngagementDetails
		where Skill_Id = Skills.Skill_Id
	) 
,0) as CompletionPercentage,
case when HasAssesments = 1
then
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Modules on Module_Activities_Mapping.Module_ID = Modules.Module_ID
	INNER JOIN #cteModuleAudiences on Modules.Module_ID = #cteModuleAudiences.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Skill_Id = Skills.Skill_Id and 
	((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or  Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')) 
) 
else 0 end as AssesmentCount,
case when HasAssesments = 1
then
ISNULL
(
(
	select COUNT(User_Id) from 
	(
		SELECT DISTINCT #cteModuleAudiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN #cteModuleAudiences on Module_Activities_Mapping.Module_ID = #cteModuleAudiences.Module_ID and Learner_Activity_Analytics.User_Id = #cteModuleAudiences.User_Id
		INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Skill_Id = Skills.Skill_Id and 
		((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3))

		UNION

		SELECT DISTINCT #cteModuleAudiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN #cteModuleAudiences on Module_Activities_Mapping.Module_ID = #cteModuleAudiences.Module_ID and Learner_Activity_Analytics.User_Id = #cteModuleAudiences.User_Id
		INNER JOIN Modules on #cteModuleAudiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Skill_Id = Skills.Skill_Id and 
		(Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%') 
	)a
),0) 
else 0 end as AssesmentUserCount,
case when HasAssesments = 1
then
ISNULL
(
	(
		select 
		cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where Skill_Id = Skills.Skill_Id
	)
,0) 
else 0 end as PassPercentage,
case when HasAssesments = 1
then
ISNULL
(
	(
		select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where Skill_Id = Skills.Skill_Id
	)
,0) 
else 0 end as AverageScore
from Skills
inner join #ctemappedSkillIds on Skills.Skill_Id = #ctemappedSkillIds.Skill_Id
where ModuleIds is not null 
order by Skill_Name

END

GO



CREATE OR ALTER PROCEDURE [dbo].[GetOrganisationReportByUDF]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@fieldId INT
AS
BEGIN
	
--DROP TABLE IF EXISTS #cteUserManager
--DROP TABLE IF EXISTS #cteUserMetaDataUsers
--DROP TABLE IF EXISTS #cteUserDefinedFields
--DROP TABLE IF EXISTS #cteUserDefinedFieldsWithUserIds
--DROP TABLE IF EXISTS #cteModuleIdsForUserDefinedFields
--DROP TABLE IF EXISTS #cteModuleEngagementDetails
--DROP TABLE IF EXISTS #cteAssesmentEngagementDetails
--DROP TABLE IF EXISTS #cteActivityIdsForUserDefinedFields
--DROP TABLE IF EXISTS #cteModuleCountsForUserDefinedFields
	

CREATE TABLE #cteUserManager
(
User_Id INT
)

CREATE TABLE #cteUserMetaDataUsers
(
User_Id INT,
Field_Id INT,
Field_Value NVARCHAR(300)
)

CREATE TABLE #cteUserDefinedFields
(
FieldId INT,
FieldName NVARCHAR(300),
FieldType NVARCHAR(100),
ListId INT,
FieldValue NVARCHAR(300)
)

CREATE TABLE #cteUserDefinedFieldsWithUserIds
(
FieldId INT,
FieldName NVARCHAR(300),
FieldType NVARCHAR(100),
ListId INT,
FieldValue NVARCHAR(300),
UserIds NVARCHAR(MAX)
)

CREATE TABLE #cteModuleIdsForUserDefinedFields
(
Module_Id INT,
FieldId INT,
UserIds NVARCHAR(MAX),
FieldValue NVARCHAR(300)
)

CREATE TABLE #cteModuleCountsForUserDefinedFields
(
Module_Id INT,
FieldId INT,
FieldValue NVARCHAR(300),
UserCount INT,
ParticipationCount decimal(5,2),
CompletionCount decimal(5,2)
)

CREATE TABLE #cteModuleEngagementDetails
(
Module_Id INT,
FieldId INT,
FieldValue NVARCHAR(300),
UserCount INT,
ParticipationPercentage DECIMAL(5,2),
CompletionPercentage  DECIMAL(5,2)
)


CREATE TABLE #cteAssesmentEngagementDetails
(
Activity_ID INT,
FieldId INT,
FieldValue NVARCHAR(300),
UserCount INT,
PassPercentage DECIMAL(5,2),
AverageScore  DECIMAL(5,2)
)

CREATE TABLE #cteActivityIdsForUserDefinedFields
(
Activity_ID INT,
FieldId INT,
UserIds NVARCHAR(MAX),
FieldValue NVARCHAR(300)
);


WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id=@managerId and Manager_Type_Id = @managerTypeId and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != @managerId and Manager_Type_Id = @managerTypeId and @reporteeType = 2 and User_Status in (1,3)
)
insert into #cteUserManager

select * from cteUserManager

insert into #cteUserMetaDataUsers

select User_Id,Field_Id,Field_Value from User_Meta_Data where user_id in 
(
	select User_Id from #cteUserManager
) and Field_Id = @fieldId




insert into #cteUserDefinedFields

select distinct #cteUserMetaDataUsers.Field_Id as FieldId,
Organisation_Meta_Data_Definitions.Field_Name as FieldName,
Organisation_Meta_Data_Definitions.Field_Type as FieldType,
null as ListId,
#cteUserMetaDataUsers.Field_Value as FieldValue
from Organisation_Meta_Data_Definitions 
inner join #cteUserMetaDataUsers on Organisation_Meta_Data_Definitions.Field_Id = #cteUserMetaDataUsers.Field_Id
where lower(Field_Type) = 'string'

Union 

select distinct Organisation_Meta_Data_Definitions.Field_Id,
Organisation_Meta_Data_Definitions.Field_Name as FieldName,
Organisation_Meta_Data_Definitions.Field_Type as FieldType,
User_Defined_Fields_List_Master.List_Item_Id as ListId,
List_Item_Value as Field_Value
from Organisation_Meta_Data_Definitions 
inner join #cteUserMetaDataUsers on Organisation_Meta_Data_Definitions.Field_Id = #cteUserMetaDataUsers.Field_Id
inner join User_Defined_Fields_List_Master on #cteUserMetaDataUsers.Field_Id = User_Defined_Fields_List_Master.Field_Id and #cteUserMetaDataUsers.Field_Value = cast(List_Item_Id as nvarchar(300))

insert into #cteUserDefinedFieldsWithUserIds

select 
FieldId,
FieldName,
FieldType,
ListId,
FieldValue,
(
STUFF((SELECT distinct ',' + cast(User_Id as varchar(50))
FROM #cteUserMetaDataUsers
WHERE Field_Id = #cteUserDefinedFields.FieldId and
Field_Value = (case when lower(#cteUserDefinedFields.FieldType) = 'string' then #cteUserDefinedFields.FieldValue else cast(#cteUserDefinedFields.ListId as nvarchar(300)) end)

FOR XML PATH('')
), 1, 1, '')
) as UserIds
from #cteUserDefinedFields


insert into #cteModuleIdsForUserDefinedFields

select distinct Module_Id,FieldId,UserIds,FieldValue 
from #cteUserDefinedFieldsWithUserIds 
CROSS APPLY
(
	SELECT Module_Id,value 
	FROM 
	STRING_SPLIT(UserIds,',') inner join Module_Audiences on value = User_Id
)a


insert into #cteModuleCountsForUserDefinedFields
select 
#cteModuleIdsForUserDefinedFields.Module_Id,
FieldId,
FieldValue,
(
	SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
	INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
	WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as UserCount,
(
	case when outerModules.Module_Type = 1 then 	
		cast(
				(
					SELECT COUNT(DISTINCT Module_Audiences.User_Id) 
					FROM Module_Audiences
					INNER JOIN Modules On Module_Audiences.Module_ID = Modules.Module_ID
					INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
					INNER JOIN Learner_Activity_Analytics  ON Module_Activities_Mapping.Activity_ID = Learner_Activity_Analytics.Activity_ID AND Module_Audiences.User_ID = Learner_Activity_Analytics.User_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
					AND Modules.Module_Type = 1 and Module_Audiences.User_Id in
					(
						SELECT value FROM STRING_SPLIT(UserIds,',')
					)
				)
		as decimal(5,2))
	when outerModules.Module_Type = 2 or outerModules.Module_Type = 3 then 
		cast(
				(
						SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
						INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
						WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
						AND Modules.Module_Type IN (2,3)
						AND Module_Audiences.Completion_Percentage > 0
						AND User_Id in
						(
							SELECT value FROM STRING_SPLIT(UserIds,',')
						)
				)
		as decimal(5,2))
				
	when outerModules.Module_Type = 4 then 
		cast(
				(
					SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
					INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
					WHERE Modules.Module_Id = outerModules.Module_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1))
					AND Modules.Module_Type= 4
					AND Module_Audiences.Is_Complete = 1
					AND User_Id in
					(
						SELECT value FROM STRING_SPLIT(UserIds,',')
					)
				)
		as decimal(5,2))
				
	end
) as ParticipationCount,
cast
(
	(
		SELECT COUNT(DISTINCT User_Id) FROM Module_Audiences
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		WHERE Modules.Module_Id = outerModules.Module_Id and  (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND Is_Complete = 1 AND User_Id in
		(
			SELECT value FROM STRING_SPLIT(UserIds,',')
		)
	)
as decimal(5,2)) as CompletionCount
from #cteModuleIdsForUserDefinedFields 
INNER JOIN Modules outerModules on #cteModuleIdsForUserDefinedFields.Module_Id = outerModules.Module_Id
where (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))	

insert into #cteModuleEngagementDetails

select 
#cteModuleCountsForUserDefinedFields.Module_Id,
FieldId,
FieldValue,
UserCount,
ParticipationCount / ISNULL(UserCount,1) * 100 as ParticipationPercentage,
CompletionCount / ISNULL(UserCount,1) * 100 as CompletionPercentage
from #cteModuleCountsForUserDefinedFields 



insert into #cteActivityIdsForUserDefinedFields
select
DISTINCT Activities.Activity_ID,FieldId,UserIds,FieldValue  from #cteModuleIdsForUserDefinedFields
INNER JOIN Modules on #cteModuleIdsForUserDefinedFields.Module_Id = Modules.Module_Id
INNER JOIN Module_Activities_Mapping ON #cteModuleIdsForUserDefinedFields.Module_ID = Module_Activities_Mapping.Module_ID
INNER JOIN Activities on Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
where ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) OR (Activity_Type_Id = 6 AND Activity_Meta_Information like '%thetrainingarcade.com%')) 
and (Module_State in (2,4)  or (Module_Type = 4 and Module_State in (2,3)) or (Module_Type =  2 and Module_State = 1))	

insert into #cteAssesmentEngagementDetails

select
Activity_ID,
FieldId,
FieldValue,
(
	SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
	Learner_Activity_Analytics
	where Activity_Id = outerActivities.Activity_Id and
	User_Id IN
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as UserCount,
(
	cast
	(
		(
			select COUNT(UserId)
			from ActivityScores_View
			where activityId = outerActivities.Activity_Id and Result = 'Pass' and
			UserId IN
			(
				SELECT value FROM STRING_SPLIT(UserIds,',')
			)
		)
	as decimal(5,2))
	/
	ISNULL
	(
		(
			NULLIF
			(
				(
					SELECT COUNT(DISTINCT Learner_Activity_Analytics.User_Id) FROM
					Learner_Activity_Analytics
					where Activity_Id = outerActivities.Activity_Id and
					User_Id IN
					(
						SELECT value FROM STRING_SPLIT(UserIds,',')
					)
				)
			,0)
		)
	,1) * 100
) as PassPercentage,
(
	select AVG(UserScorePercentage)
	from ActivityScores_View
	where activityId = outerActivities.Activity_Id and
	UserId IN
	(
		SELECT User_Id FROM #cteUserManager
	)
) as AverageScore
from #cteActivityIdsForUserDefinedFields outerActivities

select
FieldName,
FieldValue,
ListId,
(
	SELECT count(distinct Item) FROM UTIL_SplitString(UserIds,',')
) as UserCount,
(
	select count(distinct Skill_Id) from Skill_Users_Mapping 
	where User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	) 
	AND EXISTS
	(
		SELECT Module_Id FROM Modules
		WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	)
) as SkillCount,
(
	select count(distinct Modules.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) and User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as ModuleCount,
ISNULL
(
	(
		select cast(SUM(UserCount * ParticipationPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteModuleEngagementDetails
		where #cteModuleEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteModuleEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	) 
,0) as ParticipationPercentage,
ISNULL
(
	(
		select cast(SUM(UserCount * CompletionPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteModuleEngagementDetails
		where #cteModuleEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteModuleEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	) 
,0) as CompletionPercentage,
(
	SELECT COUNT(DISTINCT Activities.Activity_ID) FROM Activities
	INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
	INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%'))
	and User_Id in
	(
		SELECT value FROM STRING_SPLIT(UserIds,',')
	)
) as AssesmentCount,
ISNULL
(
(
	select COUNT(User_Id) from 
	(
		SELECT DISTINCT Module_Audiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID  and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
		and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3))
		and Module_Audiences.User_Id in
		(
			SELECT value FROM STRING_SPLIT(UserIds,',')
		)
			
		UNION

		SELECT DISTINCT Module_Audiences.User_Id FROM Activities
		INNER JOIN Module_Activities_Mapping on Activities.Activity_Id = Module_Activities_Mapping.Activity_Id
		INNER JOIN Learner_Activity_Analytics on Activities.Activity_Id = Learner_Activity_Analytics.Activity_Id
		INNER JOIN Module_Audiences on Module_Activities_Mapping.Module_ID = Module_Audiences.Module_ID  and Learner_Activity_Analytics.User_Id = Module_Audiences.User_Id
		INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
		where (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
		and (Activity_Type_Id = 6 and Activity_Meta_Information like '%thetrainingarcade.com%')
		and Module_Audiences.User_Id in
		(
			SELECT value FROM STRING_SPLIT(UserIds,',')
		)
	)a
),0) as AssesmentUserCount,
ISNULL
(
(
	(
		select cast(SUM(UserCount * PassPercentage)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where #cteAssesmentEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteAssesmentEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	)
),0) as PassPercentage,
ISNULL
(
(
	(
		select cast(SUM(UserCount * AverageScore)/ISNULL(NULLIF(SUM(UserCount),0),1) as decimal(5,2)) 
		from #cteAssesmentEngagementDetails
		where #cteAssesmentEngagementDetails.FieldId = #cteUserDefinedFieldsWithUserIds.FieldId
		and  #cteAssesmentEngagementDetails.FieldValue = #cteUserDefinedFieldsWithUserIds.FieldValue
	)
),0) as AverageScore
from
#cteUserDefinedFieldsWithUserIds
order by FieldValue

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
	User_Id = Users.User_Id AND 
	EXISTS
	(
		SELECT Module_Id FROM Modules
		WHERE Modules.Skill_Id = Skill_Users_Mapping.Skill_Id and (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
	)
) as SkillCount,
(
	select count(distinct Module_Audiences.Module_ID) from Module_Audiences INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	where User_Id = Users.User_Id AND (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) 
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



/****** Object:  StoredProcedure [dbo].[GetOrganisationReportCompletionDetailsForModule]    Script Date: 1/30/2020 2:42:45 PM ******/
DROP PROCEDURE [dbo].[GetOrganisationReportCompletionDetailsForModule]
GO
/****** Object:  StoredProcedure [dbo].[GetOrganisationReportCompletionDetailsForModule]    Script Date: 1/30/2020 2:42:45 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER OFF
GO

	

CREATE PROCEDURE [dbo].[GetOrganisationReportCompletionDetailsForModule]
	@managerId INT,
	@managerTypeId INT,
	@reporteeType INT,
	@moduleId INT,
	@skillId INT = null
AS
BEGIN

DECLARE @DynamicPivotQuery AS NVARCHAR(MAX)
DECLARE @ColumnName AS NVARCHAR(MAX)

SELECT @ColumnName= ISNULL(@ColumnName + ',','') 
       + QUOTENAME(Field_Id)
FROM (SELECT DISTINCT Field_Id FROM Organisation_Meta_Data_Definitions) AS columnNames

SET @DynamicPivotQuery = 
N'
WITH cteUserManager
AS 
(
	select User_Managers.User_Id from User_Managers 
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	where Manager_Id = ' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + '  and User_Status in (1,3)
	UNION ALL
	select User_Managers.User_Id from User_Managers
	INNER JOIN cteUserManager ON User_Managers.Manager_Id = cteUserManager.User_Id
	INNER JOIN Users on User_Managers.User_Id = Users.User_Id
	WHERE User_Managers.manager_id != ' + cast(@managerId as varchar(50)) + ' and Manager_Type_Id = ' + cast(@managerTypeId as varchar(50)) + ' and ' + cast(@reporteeType as varchar(50)) + ' = 2  and User_Status in (1,3)
)

select * from
(
	SELECT 
	Users.User_Id as UserId,
	Users.User_Name as UserName,
	(Users.First_Name + '' '' + Users.Last_Name) as UserFullName,
	Modules.Module_Id as ModuleId,
	Module_Name as ModuleName,
	Module_Type as ModuleType,
	(
		case
			when Enrollment_Type = 1 then ''Push Enrollment''
			when Enrollment_Type = 2 then ''Self Enrolled''
			when Enrollment_Type = 3 then ''Manager Enrolled''
		end
	) as EnrollmentType,
	Modules.Skill_Id as SkillId,
	Skill_Name as SkillName,
	Completion_Percentage as CompletionPercentage,
	Published_On as PublishedOn,
	(
		case when Module_Type = 1 then
			(
				select MIN(Start_Time) from Learner_Activity_Analytics
				INNER JOIN Module_Activities_Mapping ON Learner_Activity_Analytics.Activity_Id = Module_Activities_Mapping.Activity_Id
				WHERE Module_Activities_Mapping.Module_Id = Modules.Module_Id
				AND Learner_Activity_Analytics.User_Id = Users.User_Id
			)
		else
		null
		end
	) as StartedOn,
	Completed_On as CompletedOn,
	(
		SELECT Activities.Activity_Id,Activity_Name,UserScorePercentage,Result FROM Module_Audiences
		INNER JOIN Module_Activities_Mapping ON Module_Audiences.Module_ID = Module_Activities_Mapping.Module_ID
		INNER JOIN Activities ON Module_Activities_Mapping.Activity_Id = Activities.Activity_Id
		LEFT JOIN ActivityScores_View  ON Module_Activities_Mapping.Activity_ID = ActivityScores_View.activityId AND Module_Audiences.User_ID = ActivityScores_View.UserId
		WHERE Module_Audiences.Module_Id = Modules.Module_Id
		and Module_Audiences.User_Id = Users.User_Id
		and ((Activity_Type_Id = 2 AND dbo.IsGradingAllowedOnAssignmentActivity(Module_Activities_Mapping.Activity_Id) = 1) or Activity_Type_Id IN (3) or (Activity_Type_Id = 6 and Activity_Meta_Information like ''%thetrainingarcade.com%''))
		FOR JSON PATH, INCLUDE_NULL_VALUES 
	) as AssesmentDetail,
	Organisation_Meta_Data_Definitions.Field_Id as fieldId,
	case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
	FROM Module_Audiences
	INNER JOIN Modules on Module_Audiences.Module_ID = Modules.Module_ID
	INNER JOIN Skills on Modules.Skill_Id = Skills.Skill_Id
	INNER JOIN Users on Module_Audiences.User_Id = Users.User_Id
	LEFT JOIN User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
	INNER JOIN Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	LEFT JOIN User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
	WHERE (Modules.Module_State in (2,4)  or (Modules.Module_Type = 4 and Modules.Module_State in (2,3)) or (Modules.Module_Type =  2 and Modules.Module_State = 1)) AND 
	Modules.Module_Id = ' + ISNULL(cast(@moduleId as varchar(50)),'Modules.Module_Id') + ' AND 
	Modules.Skill_Id = ' + ISNULL(cast(@skillId as varchar(50)),'Modules.Skill_Id') + ' AND 
	Users.User_Id in
	(
		select User_Id from cteUserManager
	)
)as sourcetable
PIVOT
(
	MAX(fieldValue) FOR fieldId in (' + @ColumnName + ')
) as PivotTable'

EXEC(@DynamicPivotQuery)

END


GO



CREATE OR ALTER PROCEDURE [dbo].[GetScormReportByQuestions]
	@activityId INT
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


insert into #tblCompletedAnalytics
select 
Analytics_Id,
User_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time ASC) AS Row_Number
from Learner_Activity_Analytics 
where Activity_ID = @activityId 
and Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and (JSON_VALUE(Meta_Data,'$.cmi.completion_status') in ('completed','passed') or JSON_VALUE(Meta_Data,'$.cmi.success_status') in ('completed','passed'))


insert into #tblNotCompletedAnalytics
select 
Analytics_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time DESC) AS Row_Number
from Learner_Activity_Analytics 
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



CREATE OR ALTER  PROCEDURE [dbo].[GetScormReportByUser]
	@activityId INT,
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



CREATE TABLE #tblUserIds
(
	User_Id INT
)

CREATE TABLE #tblUserCount
(
	UserCount INT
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

CREATE TABLE #tblScormDetails
(
User_Id INT,
CompletionStatus nvarchar(50),
SuccessStatus nvarchar(50),
RawScore DECIMAL(5,2),
--MinScore DECIMAL(5,2),
MaxScore DECIMAL(5,2),
StartTime DATETIME,
EndTime DATETIME
)

CREATE TABLE #tblQuestionInteractions
(
User_Id INT,
Question_Id nvarchar(MAX),
Result nvarchar(50)
)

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

	insert into #tblFilteredUserIds

	select 
	Learner_Activity_Analytics.User_Id
	from Learner_Activity_Analytics
	inner join User_Meta_Data on Learner_Activity_Analytics.User_Id = User_Meta_Data.User_Id
	inner join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
	where  Activity_ID = @activityId  and Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0
	and  (@fieldId  is null or (User_Meta_Data.Field_Id = ISNULL(@fieldId,User_Meta_Data.Field_Id) and 
	(
		@fieldValue is null 
		or 
		Field_Value like case when Field_Type = 'String' then '%' + @fieldValue + '%' else @fieldValue end
	)
	))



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
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where Users.User_Id
		in
		(
			select User_Id from #tblFilteredUserIds
		)
		and 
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
		where Users.User_Id
		in
		(
			select User_Id from #tblFilteredUserIds
		)
		and 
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
	

	SET @Query = 
	N'
	select 
	Users.User_Id as UserId
	from Users 
	where Users.User_Id
	in
	(
		select 
		Learner_Activity_Analytics.User_Id
		from Learner_Activity_Analytics
		where  Activity_ID = ' + cast(@activityId as nvarchar(20)) + '  and Meta_Data != '''' and Meta_Data like ''{"cmi%'' and ISJSON(Meta_Data) > 0
	)
	and 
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
	COUNT(User_Id)
	from Users 
	where Users.User_Id
	in
	(
		select 
		Learner_Activity_Analytics.User_Id
		from Learner_Activity_Analytics
		where  Activity_ID = ' + cast(@activityId as nvarchar(20)) + '  and Meta_Data != '''' and Meta_Data like ''{"cmi%'' and ISJSON(Meta_Data) > 0
	)
	and 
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
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time ASC) AS Row_Number
from Learner_Activity_Analytics 
where Activity_ID = @activityId 
and Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and (JSON_VALUE(Meta_Data,'$.cmi.completion_status') in ('completed','passed') or JSON_VALUE(Meta_Data,'$.cmi.success_status') in ('completed','passed'))
and User_Id in
(
	select User_Id from #tblUserIds
)

insert into #tblNotCompletedAnalytics
select 
Analytics_Id,
ROW_NUMBER() OVER (PARTITION BY User_Id ORDER BY Start_Time DESC) AS Row_Number
from Learner_Activity_Analytics 
where Activity_ID = @activityId 
and Meta_Data != '' and Meta_Data like '{"cmi%' and ISJSON(Meta_Data) > 0  
and User_Id not in
(
	select User_Id from #tblCompletedAnalytics
)
and User_Id in
(
	select User_Id from #tblUserIds
)

insert into #tblScormDetails 
select 
User_Id,
JSON_VALUE(Meta_Data,'$.cmi.completion_status') as completionstatus,
JSON_VALUE(Meta_Data,'$.cmi.success_status') as successStatus,
JSON_VALUE(Meta_Data,'$.cmi.score.raw') as rawScore,
--JSON_VALUE(Meta_Data,'$.cmi.score.min') as minScore,
JSON_VALUE(Meta_Data,'$.cmi.score.max') as maxScore,
Start_Time,
End_Time
from Learner_Activity_Analytics 
where Analytics_Id in
(
	select Analytics_Id from #tblCompletedAnalytics where RowNumber = 1
	union 
	select Analytics_Id from #tblNotCompletedAnalytics where RowNumber = 1
) and ISJSON(Meta_Data) > 0  



insert into #tblQuestionInteractions  

select 
User_Id,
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
			where User_Id = Users.User_Id
		) as ' + case when @isReport = 0 then 'startDate' else '[Start Date]' end + ',
		(
			case when exists
			(
				select Completed_On from Learner_Activity_Completion 
				where Activity_Id = + ' + cast(@activityId as varchar(20)) + ' 
				and User_Id = Users.User_Id
			)
			then
			(
				select MAX(Completed_On) from Learner_Activity_Completion 
				where Activity_Id = ' + cast(@activityId as varchar(20)) + '  
				and User_Id = Users.User_Id
			)
			else
			(
				select MAX(EndTime) from #tblScormDetails 
				where User_Id = Users.User_Id
			)
			end
		) as ' + case when @isReport = 0 then 'endDate' else '[End Date]' end + ',
		(

			(
				select
				cast(COUNT(distinct Question_Id) as varchar(10))
				from #tblQuestionInteractions where User_Id = Users.User_Id and result = ''correct''
			)
			+ ''/''
			+ 
			(
				select
				cast(COUNT(distinct Question_Id) as varchar(10))
				from #tblQuestionInteractions where User_Id = Users.User_Id
			)
	
		) as ' + case when @isReport = 0 then 'quizResult' else '[Quiz Result]' end + ',
		(
			case when exists
			(
				select User_Id from #tblScormDetails where User_Id = Users.User_Id and 
				(CompletionStatus in(''completed'',''passed'') or SuccessStatus in(''completed'',''passed''))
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
					where User_Id = Users.User_Id
					order by StartTime desc
				)
			,''0'') > 0 then
				(
					ISNULL
					(
						(
							select top 1 RTRIM(REPLACE(rawScore, ''.00'','' '')) from #tblScormDetails 
							where User_Id = Users.User_Id
							order by StartTime desc
						)
					,''0'')
					+ ''/''
					+
					ISNULL
					(
						(
							select top 1 RTRIM(REPLACE(maxScore, ''.00'','' '')) from #tblScormDetails 
							where User_Id = Users.User_Id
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
							where User_Id = Users.User_Id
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
		'case when lower(Field_Type) = ''string'' then User_Meta_Data.Field_Value else List_Item_Value end as fieldValue
		from 
		Users 
		left join User_Meta_Data on Users.User_Id = User_Meta_Data.User_Id
		left join Organisation_Meta_Data_Definitions on User_Meta_Data.Field_Id = Organisation_Meta_Data_Definitions.Field_Id
		left join User_Defined_Fields_List_Master on User_Meta_Data.Field_Id = User_Defined_Fields_List_Master.Field_Id and User_Meta_Data.Field_Value = cast(User_Defined_Fields_List_Master.List_Item_Id as nvarchar(300))
		where Users.User_Id in
		(
			select User_Id from #tblUserIds
		)
		
) as SourceTable
PIVOT 
(
	MAX(fieldValue) FOR fieldName in (' + @ColumnName + ')
) as PivotTable
order by ' + case when @isReport = 0 then 
ISNULL(@OrderByResult,'[userDisplayName]') 
else '[User Name]' end  + ' '  + 
case when @isReport = 0 then ISNULL(@orderByType,'ASC') else 'ASC' end +
+ case when @isReport = 0 and @orderBy in ('[startDate]','[endDate]','[quizResult]','[isCompleted]','[score]')
then
'
OFFSET ' + ISNULL(cast(@offset as varchar(20)),'0') + ' ROWS 
FETCH NEXT ' + ISNULL(cast(@fetchCount as varchar(20)),'2000000000') + ' ROWS ONLY'
else
''
end


EXEC(@Query)


END

GO



/****** Object:  UserDefinedFunction [dbo].[IsGradingAllowedOnAssignmentActivity]    Script Date: 01/12/20 2:52:07 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE OR ALTER FUNCTION [dbo].[IsGradingAllowedOnAssignmentActivity]
(
	@AssignmentId INT
)
RETURNS BIT
AS
BEGIN
	-- Declare the return variable here
	DECLARE @allowGrading BIT;

	SET @allowGrading = 
	(
		select cast(JSON_VALUE(Grading_Settings,'$.allowGrading') as BIT) 
		from Assignments 
		where 
		Assignment_Id = @AssignmentId and
		Grading_Settings is not null and
		Grading_Settings <> '' and
		ISJSON(Grading_Settings) > 0
	)
	IF @allowGrading IS NULL
		SET @allowGrading = 0;

	RETURN @allowGrading;

END
GO



/****** Object:  View [dbo].[Leadership_Role_Weightages]    Script Date: 19/10/20 4:45:09 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE   VIEW [dbo].[Leadership_Role_Weightages] AS
SELECT Leadership_Role_Id,
       Leadership_Role_Name,
	   List_Item_Id,
	   Feedback_Self_Weightage,
	   Feedback_Peer_Weightage,
	   Feedback_Manager_Weightage, 
	   Feedback_Reportee_Weightage,
	   Role_Functional_Weightage,
	   Role_Digital_Weightage,
	   Role_Leadership_Weightage,
	   Role_Mindset_Weightage
FROM Application_Settings 
CROSS APPLY OPENJSON(Setting_Value, '$.leadershipRoleUDFLookupMap')
WITH (
	Leadership_Role_Id INT '$.leadershipRoleId',
	Leadership_Role_Name NVARCHAR(200) '$.leadershipRoleName',
	List_Item_Id INT '$.listItemId',
	Feedback_Self_Weightage DECIMAL(18,2) '$.weightsFor360Feedback.self',
	Feedback_Peer_Weightage DECIMAL(18,2) '$.weightsFor360Feedback.peer',
	Feedback_Manager_Weightage DECIMAL(18,2) '$.weightsFor360Feedback.manager',
	Feedback_Reportee_Weightage DECIMAL(18,2) '$.weightsFor360Feedback.reportee',
	Role_Functional_Weightage DECIMAL(18,2) '$.weightsForRoleFitment.functional',
	Role_Digital_Weightage DECIMAL(18,2) '$.weightsForRoleFitment.digital',
	Role_Leadership_Weightage DECIMAL(18,2) '$.weightsForRoleFitment.leadership',
	Role_Mindset_Weightage DECIMAL(18,2) '$.weightsForRoleFitment.mindset'
)
WHERE Setting_Id = 47
GO



CREATE OR ALTER PROCEDURE [dbo].[MapSkillToUsers]  
 @userIds NVARCHAR(max),  
 @skillId NVARCHAR(max),  
 @userContext INT,  
 @userRoleName nvarchar(200),  
 @isSelfEnrolled BIT,  
 @competencyLevel INT 
AS  
BEGIN   
  
  CREATE TABLE #tblUserIds
  (
	User_Id INT
  );
  
  INSERT INTO #tblUserIds 
	SELECT CAST(value AS INT) FROM string_split(@userIds,',')
  
  CREATE TABLE #tblUserIdsToInsert
  (
	User_Id INT
  );

  INSERT INTO #tblUserIdsToInsert
	SELECT #tblUserIds.User_Id from #tblUserIds
	LEFT JOIN Skill_Users_Mapping on #tblUserIds.User_Id = Skill_Users_Mapping.User_Id AND Skill_Users_Mapping.Skill_ID = @skillId AND Skill_Users_Mapping.User_Context_Id = @userContext
	WHERE Skill_Users_Mapping.User_Id IS NULL


  INSERT INTO Skill_Users_Mapping (Skill_ID,User_Id,User_Context_Id,Is_User_Self_Enrolled,Updated_On,Skill_User_Role_Name,Current_Competency_Level)
    Select @skillId,User_Id,@userContext,@isSelfEnrolled,GETUTCDATE(),@userRoleName,@competencyLevel from #tblUserIdsToInsert
  IF(@userContext = 2) -- 2 - Learner
  BEGIN
	UPDATE Skills set Skill_Learners_Count = (Skill_Learners_Count + (Select count(*) from #tblUserIds)),Updated_On = GETUTCDATE() WHERE Skill_ID = @skillId
  END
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
  END as Estimated_Duration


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



CREATE OR ALTER PROCEDURE SelfPacedAudienceBulkInsert
	@userIdsJson NVARCHAR(MAX),
	@moduleId INT,
	@dueDate DATETIME,
	@publishedOn DATETIME,
	@enrollmentType INT	
AS
BEGIN

	CREATE TABLE #tblInputUserIds
	(
	  User_Id INT
	);

	CREATE TABLE #tblUserToInsert
	(
	  User_Id INT
	);

	INSERT INTO #tblInputUserIds
	   Select value from OPENJSON(@userIdsJson,'$')

	INSERT INTO #tblUserToInsert
		Select #tblInputUserIds.User_Id from #tblInputUserIds
		LEFT JOIN Module_Audiences on #tblInputUserIds.User_Id = Module_Audiences.User_Id
		AND Module_Audiences.Module_Id = @moduleId
		WHERE Module_Audiences.User_Id IS NULL

	DECLARE @now DATETIME = GETUTCDATE();	
	INSERT INTO Module_Audiences (User_Id,Module_ID,Completion_Due_Date,Published_On,Updated_On,Is_Replay_Accessible,Enrollment_Type) 
	(Select User_Id,@moduleId,@dueDate,@publishedOn,@now,CAST(1 AS BIT),@enrollmentType from #tblUserToInsert)  

END
GO


/****** Object:  StoredProcedure [dbo].[SkillScoring_CheckAndUpdateRoleScoreForUser]    Script Date: 23/10/20 5:47:21 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER Procedure [dbo].[SkillScoring_CheckAndUpdateRoleScoreForUser]
	@userId INT,
	@DEBUG INT = 0
AS
BEGIN

	DECLARE @NewRoleScore DECIMAL(18,2);  
	DECLARE @json NVARCHAR(MAX) =   
	  (SELECT TOP 1 Setting_Value FROM Application_Settings WHERE Setting_Id = 47);

	-- Gets the skill category weightages based of Leadership Role
	DECLARE @leadershipRoleUDFId INT= CAST (JSON_VALUE(@json, '$.leadershipRoleUDFId') AS INT)      
	DECLARE @leadershipRoleListItemId INT = 
		(SELECT CAST (Field_Value AS INT) FROM User_Meta_Data WHERE Field_Id = @leadershipRoleUDFId AND User_Id = @userId); 
	DECLARE @functionalCategoryWeight DECIMAL(18,2) =0  
	DECLARE @leadershipCategoryWeight DECIMAL(18,2) =0  
	DECLARE @mindsetCategoryWeight DECIMAL(18,2) =0  
	DECLARE @digitalCategoryWeight DECIMAL(18,2) =0    
	SELECT @functionalCategoryWeight = Role_Functional_Weightage, 
	       @leadershipCategoryWeight = Role_Leadership_Weightage, 
		   @mindsetCategoryWeight = Role_Mindset_Weightage,  
           @digitalCategoryWeight = Role_Digital_Weightage 
	FROM Leadership_Role_Weightages WHERE List_Item_Id = @leadershipRoleListItemId;
  
    -- Get average Skill Scores by Program Category
	-- DROP TABLE IF EXISTS #SkillCategoryScoreAverages;
	CREATE TABLE #SkillCategoryScoreAverages ( 
		Category_Id INT, Avg_Skill_Score DECIMAL(18,2)
	)
	INSERT INTO #SkillCategoryScoreAverages
	SELECT CAT.Category_Id, AVG(SKU.Current_Skill_Score) FROM Program_Categories CAT
	LEFT JOIN Programs P ON P.Program_Category_Id = CAT.Category_Id
	LEFT JOIN Skills S ON S.Program_Id = P.Program_Id
	LEFT JOIN Skill_Users_Mapping SKU ON SKU.Skill_ID = S.Skill_ID 
		AND SKU.User_Id = @userId AND SKU.User_Context_Id = 2
	GROUP BY CAT.Category_Id;

	DECLARE @functionalCategoryScore DECIMAL(18,2) = 
		(SELECT ISNULL(Avg_Skill_Score, 0) FROM #SkillCategoryScoreAverages 
		WHERE Category_Id = CAST (JSON_VALUE(@json, '$.skillCategoryIds.functional') AS INT))
	DECLARE @leadershipCategoryScore DECIMAL(18,2) = 
		(SELECT ISNULL(Avg_Skill_Score, 0) FROM #SkillCategoryScoreAverages 
		WHERE Category_Id = CAST (JSON_VALUE(@json, '$.skillCategoryIds.leadership') AS INT))
	DECLARE @mindsetCategoryScore DECIMAL(18,2) =
		(SELECT ISNULL(Avg_Skill_Score, 0) FROM #SkillCategoryScoreAverages 
		WHERE Category_Id = CAST (JSON_VALUE(@json, '$.skillCategoryIds.mindset') AS INT))
	DECLARE @digitalCategoryScore DECIMAL(18,2) =  
		(SELECT ISNULL(Avg_Skill_Score, 0) FROM #SkillCategoryScoreAverages 
		WHERE Category_Id = CAST (JSON_VALUE(@json, '$.skillCategoryIds.digital') AS INT))  
  
	SET @NewRoleScore = (    
	  (@functionalCategoryWeight * @functionalCategoryScore) +     
	  (@leadershipCategoryWeight * @leadershipCategoryScore) +    
	  (@mindsetCategoryWeight * @mindsetCategoryScore)  +  
	  (@digitalCategoryWeight * @digitalCategoryScore)  
	 );

	IF @DEBUG = 1
	BEGIN
		PRINT CONCAT('@functionalCategoryScore = ', @functionalCategoryScore);
		PRINT CONCAT('@leadershipCategoryScore = ', @leadershipCategoryScore);
		PRINT CONCAT('@mindsetCategoryScore = ', @mindsetCategoryScore);
		PRINT CONCAT('@digitalCategoryScore = ', @digitalCategoryScore);
		PRINT CONCAT('@NewRoleScore = ', @NewRoleScore);
	END
  
	  -- Check if record exists in User_Role_Scores   
	 IF EXISTS (SELECT 1 FROM User_Role_Scores WHERE USER_Id = @UserId)  
	 BEGIN    
	   -- Update User_Role_Scores with new values  
	   UPDATE User_Role_Scores   
	   SET    Role_Fitment_Score = @NewRoleScore, Updated_On = GETUTCDATE()  
	   WHERE  USER_Id = @UserId;
	 END
	 ELSE -- Else if User_Role_Scores record does not exist
	 BEGIN  
	  -- INSERT INTO User_Role_Scores  
	  INSERT INTO [dbo].[User_Role_Scores]  
		   ([User_Id]  
		   ,[Role_Fitment_Score]
		   ,[Updated_On])  
		VALUES  
		   (@UserId  
		   ,@NewRoleScore  
		   ,GETUTCDATE())    
	 END  

END
GO



/****** Object:  StoredProcedure [dbo].[SkillScoring_CheckAndUpdateSkillScoreForUser]    Script Date: 23/10/20 5:47:21 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER  PROCEDURE [dbo].[SkillScoring_CheckAndUpdateSkillScoreForUser] 
	@UserId INT,
	@SkillId INT,
	@DEBUG INT = 0
AS
BEGIN

	DECLARE @CountOfModulesEnrolledUnderSkill INT = 
		(SELECT COUNT(MA.Module_ID) FROM Module_Audiences MA
		INNER JOIN Modules M ON M.Module_ID = MA.Module_ID
		WHERE MA.User_Id = @UserId AND M.Skill_ID = @SkillId);

	-- Compute each individual Score - Deg_360_Assessments_Score, 
	-- Learning_Discipline_Score, Learning_Curiosity_Score, Learning_Effectiveness_Score
	DECLARE @New360AssessmentsScore DECIMAL(18,2) = 
		dbo.SkillScoring_Get360AssessmentsScoreForUserSkill(@UserId, @SkillId);
	DECLARE @NewLearningDisciplineScore DECIMAL(18,2) = 0;
	DECLARE @NewLearningCuriosityScore DECIMAL(18,2) = 0;
	DECLARE @NewLearningEffectivenessScore DECIMAL(18,2) = 
		(SELECT ISNULL(CAST (AVG(V.UserScorePercentage) AS DECIMAL(18,2)), 0)
		FROM ActivityScores_View V
		INNER JOIN Module_Activities_Mapping MAM ON MAM.Activity_ID = V.ActivityId
		INNER JOIN Modules M on M.Module_ID = MAM.Module_ID
		WHERE V.UserId = @UserId AND M.Skill_ID = @SkillId);

	IF @CountOfModulesEnrolledUnderSkill > 0 
	BEGIN
		-- @NewLearningDisciplineScore = coursescompleted / @CountOfModulesEnrolledUnderSkill
		SELECT @NewLearningDisciplineScore = CAST(COUNT(MA.Module_ID) AS DECIMAL(18,2)) * 100 / @CountOfModulesEnrolledUnderSkill
		FROM Module_Audiences MA INNER JOIN Modules M ON M.Module_ID = MA.Module_ID
		WHERE MA.User_Id = @UserId AND M.Skill_ID = @SkillId AND MA.Is_Complete = 1;

		-- @@NewLearningCuriosityScore = coursesSelfEnrolled / @CountOfModulesEnrolledUnderSkill
		SELECT @NewLearningCuriosityScore = CAST(COUNT(MA.Module_ID) AS DECIMAL(18,2)) * 100 / @CountOfModulesEnrolledUnderSkill
		FROM Module_Audiences MA INNER JOIN Modules M ON M.Module_ID = MA.Module_ID
		WHERE MA.User_Id = @UserId AND M.Skill_ID = @SkillId AND MA.Enrollment_Type = 2;
	END

	IF @DEBUG = 1
	BEGIN
		PRINT CONCAT('@New360AssessmentsScore = ', @New360AssessmentsScore);
		PRINT CONCAT('@NewLearningDisciplineScore = ', @NewLearningDisciplineScore);
		PRINT CONCAT('@NewLearningCuriosityScore = ', @NewLearningCuriosityScore);
		PRINT CONCAT('@NewLearningEffectivenessScore = ', @NewLearningEffectivenessScore);
	END

	DECLARE @json NVARCHAR(4000) = 
		(SELECT TOP 1 Setting_Value FROM Application_Settings WHERE Setting_Id = 47);

	-- Compute @NewLearningAgilityScore 
	DECLARE @NewLearningAgilityScore DECIMAL(18,2) = (
		(@NewLearningDisciplineScore * CAST (JSON_VALUE(@json, '$.weightsForLearningAgilityScore.learningDiscipline') AS DECIMAL(5,2))) + 
		(@NewLearningCuriosityScore * CAST (JSON_VALUE(@json, '$.weightsForLearningAgilityScore.learningCuriosity') AS DECIMAL(5,2))) +
		(@NewLearningEffectivenessScore * CAST (JSON_VALUE(@json, '$.weightsForLearningAgilityScore.learningEffectiveness') AS DECIMAL(5,2)))
 	);

	-- Compute @NewSkillScore
	DECLARE @NewSkillScore DECIMAL(18,2) = (
		(@NewLearningAgilityScore * CAST (JSON_VALUE(@json, '$.weightsForSkillScore.learningAgility') AS DECIMAL(5,2))) + 
		(@New360AssessmentsScore * CAST (JSON_VALUE(@json, '$.weightsForSkillScore.feedback360Degree') AS DECIMAL(5,2))) 
	);

	IF @DEBUG = 1
	BEGIN
		PRINT CONCAT('@NewLearningAgilityScore = ', @NewLearningAgilityScore);
		PRINT CONCAT('@NewSkillScore = ', @NewSkillScore);
	END

	-- Check if record exists in User_Skill_Scoring_Components 
	IF EXISTS (SELECT 1 FROM User_Skill_Scoring_Components 
			   WHERE USER_Id = @UserId AND SKill_Id = @SkillId)
	BEGIN
		-- check if the new computed scores are different and if so update
		IF NOT EXISTS (SELECT 1 FROM User_Skill_Scoring_Components 
			   WHERE USER_Id = @UserId AND SKill_Id = @SkillId 
			   AND Deg_360_Assessments_Score = @New360AssessmentsScore 
			   AND Learning_Discipline_Score = @NewLearningDisciplineScore 
			   AND Learning_Curiosity_Score = @NewLearningCuriosityScore 
			   AND Learning_Effectiveness_Score = @NewLearningEffectivenessScore)
		BEGIN
			-- Update User_Skill_Scoring_Components with new values
			UPDATE User_Skill_Scoring_Components 
			SET    Deg_360_Assessments_Score = @New360AssessmentsScore,
				   Learning_Discipline_Score = @NewLearningDisciplineScore,
				   Learning_Curiosity_Score = @NewLearningCuriosityScore,
				   Learning_Effectiveness_Score = @NewLearningEffectivenessScore,
				   Learning_Agility_Score = @NewLearningAgilityScore,
				   Updated_On = GETUTCDATE()
			WHERE  USER_Id = @UserId AND SKill_Id = @SkillId;

			-- update Skill_Users_Mapping with new Skill Score
			UPDATE Skill_Users_Mapping
			SET    Current_Skill_Score = @NewSkillScore,
			       Previous_Skill_Score = Current_Skill_Score,
				   Skill_Score_Updated_On = GETUTCDATE()
			WHERE Skill_ID = @SkillId AND User_Id = @UserId
			AND   User_Context_Id = 2 -- LEARNER Context record;
		END
	END
	ELSE -- Else if no User_Skill_Scoring_Components record exists
	BEGIN
		-- INSERT INTO User_Skill_Scoring_Components
		INSERT INTO [dbo].[User_Skill_Scoring_Components]
				   ([User_Id]
				   ,[Skill_Id]
				   ,[Deg_360_Assessments_Score]
				   ,[Learning_Discipline_Score]
				   ,[Learning_Curiosity_Score]
				   ,[Learning_Effectiveness_Score]
				   ,[Learning_Agility_Score]
				   ,[Updated_On])
			 VALUES
				   (@UserId
				   ,@SkillId
				   ,@New360AssessmentsScore
				   ,@NewLearningDisciplineScore
				   ,@NewLearningCuriosityScore
				   ,@NewLearningEffectivenessScore
				   ,@NewLearningAgilityScore
				   ,GETUTCDATE())

		-- update Skill_Users_Mapping with new Skill Score
			UPDATE Skill_Users_Mapping
			SET    Current_Skill_Score = @NewSkillScore,
			       Skill_Score_Updated_On = GETUTCDATE()
			WHERE Skill_ID = @SkillId AND User_Id = @UserId
			AND   User_Context_Id = 2 -- LEARNER Context record;
	END

END
GO



/****** Object:  UserDefinedFunction [dbo].[SkillScoring_Get360AssessmentsScoreForUserSkill]    Script Date: 23/10/20 5:49:03 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE OR ALTER   FUNCTION [dbo].[SkillScoring_Get360AssessmentsScoreForUserSkill]    
	( @UserId INT, @SkillId INT )    
RETURNS DECIMAL(18,2)    
AS    
BEGIN    
	DECLARE @360DegreeFeedbackScore DECIMAL(18,2) = 0;
    DECLARE @json NVARCHAR(4000) =         
		(SELECT TOP 1 Setting_Value FROM Application_Settings WHERE Setting_Id = 47);      
      
	-- Gets the appraisal weightages based of Leadership Role
	DECLARE @leadershipRoleUDFId INT= CAST (JSON_VALUE(@json, '$.leadershipRoleUDFId') AS INT)      
	DECLARE @leadershipRoleListItemId INT = 
		(SELECT CAST (Field_Value AS INT) FROM User_Meta_Data WHERE Field_Id = @leadershipRoleUDFId AND User_Id = @userId);    
	DECLARE @selfAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @peerAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @reporteeAppraisalWeight DECIMAL(18,2) =0      
	DECLARE @managerAppraisalWeight DECIMAL(18,2) =0            
	SELECT @selfAppraisalWeight=Feedback_Self_weightage, 
	       @peerAppraisalWeight=Feedback_Peer_weightage, 
		   @managerAppraisalWeight=Feedback_Manager_weightage,      
	       @reporteeAppraisalWeight=Feedback_Reportee_weightage 
    FROM   Leadership_Role_Weightages WHERE List_Item_Id = @leadershipRoleListItemId;      
    
	--self    
	DECLARE @selfAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,1);
	--peer    
	DECLARE @peerAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,2);
	--reportee, Using 4 as we need this data from Evaluatee perspective
	DECLARE @reporteeAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,4);
	--manager, Using 3 as we need this data from Evaluatee perspective
	DECLARE @managerAppraisalScore DECIMAL(18,2) = 
		dbo.SkillScoring_GetAppraisalScoreForEvaluationCategoryAndUserSkill(@userId,@skillId,3);    
    
	DECLARE @Nr DECIMAL(18,2) = 0;
	DECLARE @Dr DECIMAL(18,2) = 0;
	IF @selfAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@selfAppraisalWeight * @selfAppraisalScore);    
		SET @Dr = @Dr + @selfAppraisalWeight;  
		--PRINT CONCAT('@selfAppraisalWeight * @selfAppraisalScore = ', @selfAppraisalWeight, ' * ', @selfAppraisalScore);
	END    
	IF @peerAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@peerAppraisalWeight * @peerAppraisalScore);    
		SET @Dr = @Dr + @peerAppraisalWeight;    
		--PRINT CONCAT('@peerAppraisalWeight * @peerAppraisalScore = ', @peerAppraisalWeight, ' * ', @peerAppraisalScore);
	END    
	IF @reporteeAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@reporteeAppraisalWeight * @reporteeAppraisalScore);    
		SET @Dr = @Dr + @reporteeAppraisalWeight;    
		--PRINT CONCAT('@reporteeAppraisalWeight * @reporteeAppraisalScore = ', @reporteeAppraisalWeight, ' * ', @reporteeAppraisalScore);
	END    
	IF @managerAppraisalScore IS NOT NULL    
	BEGIN    
		SET @Nr = @Nr + (@managerAppraisalWeight * @managerAppraisalScore);    
		SET @Dr = @Dr + @managerAppraisalWeight;    
		--PRINT CONCAT('@managerAppraisalWeight * @managerAppraisalScore = ', @managerAppraisalWeight, ' * ', @managerAppraisalScore);
	END    

	IF @Dr > 0
	BEGIN
		SET @360DegreeFeedbackScore = @Nr / @Dr;
	END

	RETURN @360DegreeFeedbackScore;    
    
END;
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
	 Id INT ,      
	 Evaluation_QuestionId INT,      
	 Evaluation_Skill_Id INT,      
	 Evaluation_Category INT,      
	 label nvarchar(300),      
	 TargetChoice bit    
	)      
      
	INSERT INTO @tblEvaluationQuestionsWithChoices      
	SELECT       
	a.id,    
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
	 id			INT '$.id',    
	 label		NVARCHAR(2000) '$.label',      
	 isTarget	NVARCHAR(100) '$.isTarget'      
	) a      
	WHERE Evaluation_Skill_Id = @SkillId 
	AND   Evaluation_Category = @evaluationCategory      
	AND   Evaluation_Question_Sub_Type = 1      
      
	SET @appraisalScore = (	
		SELECT AVG(score) FROM (
			--avg points for rating and LIKERT questions          
			SELECT AVG(r.Points/8) as score         
			FROM Evaluation_Responses r         
			INNER JOIN Evaluation_Questions q on r.Evaluation_Id=q.Evaluation_Id           
				AND r.Evaluation_Question_Id=q.Evaluation_Question_Id              
			INNER JOIN Evaluations e on e.Evaluation_Id=r.Evaluation_Id              
			WHERE Evaluation_Skill_Id = @skillId AND Evaluatee_User_Id=@userId         
			AND e.Evaluation_Type=2 AND q.Evaluation_Category=@EvaluationCategory               
			AND Evaluation_Question_Sub_Type IS NULL AND Evaluation_Question_Type!=2         
			GROUP BY Evaluation_Category
          
			UNION ALL

			--avg points for guided scale          
			SELECT AVG(CASE WHEN CAST(Id AS decimal(18,2))/Target <= 1.25 THEN CAST(Id AS decimal(18,2))/Target ELSE 1.25 END) as score 
			FROM (    
				SELECT id,      
				(      
					SELECT Id FROM @tblEvaluationQuestionsWithChoices 
					WHERE TargetChoice = 1 AND Evaluation_QuestionId = Evaluation_Question_Id
				) AS Target
				FROM Evaluation_Responses r
				INNER JOIN @tblEvaluationQuestionsWithChoices ON r.Evaluation_Question_Id = Evaluation_QuestionId      
					AND r.Choice = label
				WHERE Evaluation_Skill_Id = @SkillId 
				AND   Evaluatee_User_Id = @UserId 
				AND   Evaluation_Category = @evaluationCategory
			) AS t
		) AS t1
	)              
                   
   RETURN @appraisalScore * 100;        
              
END 
GO



CREATE OR ALTER    PROCEDURE [dbo].[UpdateParticipantQuestionResponses]
		@participantQuizResponses NVARCHAR(MAX),
		@userId int,
		@quizId int
AS

BEGIN

-- Each time when this SP is called all the responses will be sent. So deleting all the existing records and inserting the latest values here.

DELETE  FROM Quiz_Participant_Answers where Quiz_Id = @quizId and Participant_User_Id = @userId

INSERT into Quiz_Participant_Answers(Quiz_Id,Participant_User_Id,Question_No,Participant_Answer_Data,Is_Correct,Updated_On,Participant_Answer) 
SELECT 
@quizId,
@userId,
CAST(QuestionNo AS INT),
ParticipantAnswerData,
case when LOWER(IsCorrect) = 'true' then 1 ELSE 0 END,
GETUTCDATE(),0
FROM OPENJSON (@participantQuizResponses)
WITH 
(
    [QuestionNo] NVARCHAR(20)  '$.questionNo',
    [ParticipantAnswerData] NVARCHAR(MAX) '$.participantAnswerData' AS JSON, 
    [IsCorrect] NVARCHAR(20) '$.isCorrect'
)


END
GO



CREATE OR ALTER TRIGGER [dbo].[TrgAfterDelete_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR DELETE
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @skillId INT;

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Points_Earned,Event_Date,Skill_Id from DELETED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId

WHILE @@FETCH_STATUS = 0  
BEGIN

	UPDATE Leaderboard_Monthly_Summary set Points_Earned = Points_Earned - @pointsEarned,Updated_On = GETUTCDATE(),
	Skill_Aggregates = 
	(
		case 
		when @skillId is not null then
		(
			case when Skill_Aggregates is null then
				null
			when exists
			(
				select 
				skillId
				from
				OPENJSON(Skill_Aggregates)
				WITH
				(
					skillId int '$.skillId',
					pointsEarned DECIMAL(18,2) '$.pointsEarned'
				)
				where skillId = @skillId
			) then
			(
				select 
				skillId,
				case when skillId = @skillId then pointsEarned - @pointsEarned else pointsEarned end as pointsEarned
				from
				OPENJSON(Skill_Aggregates)
				WITH
				(
					skillId int '$.skillId',
					pointsEarned DECIMAL(18,2) '$.pointsEarned'
				)
				FOR JSON PATH
			)
			else
				Skill_Aggregates
			end
		)
		else
			Skill_Aggregates
		end
	)
	WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO





CREATE OR ALTER  TRIGGER [dbo].[TrgAfterInsert_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR INSERT
AS  

DECLARE @userId INT;  
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @skillId INT;

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Points_Earned,Event_Date,Skill_Id from INSERTED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId

WHILE @@FETCH_STATUS = 0  
BEGIN

	DECLARE @skillAggregatesJson VARCHAR(MAX)
	IF NOT EXISTS (select User_Id from Leaderboard_Monthly_Summary where User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate))
	BEGIN
		IF @skillId is not null
		BEGIN
			SET @skillAggregatesJson = (select @skillId as skillId,@pointsEarned as pointsEarned FOR JSON PATH)
		END
		INSERT INTO Leaderboard_Monthly_Summary(User_Id,Year,Month,Points_Earned,Skill_Aggregates,Updated_On) values (@userId,DATEPART(YEAR, @eventDate),DATEPART(MONTH, @eventDate),@pointsEarned,@skillAggregatesJson,GETUTCDATE())
	END
	ELSE
	BEGIN
		UPDATE Leaderboard_Monthly_Summary set Points_Earned = Points_Earned + @pointsEarned,Updated_On = GETUTCDATE(),
		Skill_Aggregates = 
		(
			case 
			when @skillId is not null then
			(
				case when Skill_Aggregates is null then
				(
					(select @skillId as skillId,@pointsEarned as pointsEarned FOR JSON PATH)
				)
				when exists
				(
					select 
					skillId
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					where skillId = @skillId
				) then
				(
					select 
					skillId,
					case when skillId = @skillId then pointsEarned + @pointsEarned else pointsEarned end as pointsEarned
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					FOR JSON PATH
				)
				else
					JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((select @skillId as skillId,@pointsEarned as pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
				end
			)
			else
				Skill_Aggregates
			end
		)
		WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
	END
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@pointsEarned,@eventDate,@skillId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO





CREATE OR ALTER  TRIGGER [dbo].[TrgAfterUpdate_Leaderboard_Log] ON [dbo].[Leaderboard_Log]
FOR UPDATE
AS  

DECLARE @userId INT;  
DECLARE @eventIdentifier NVARCHAR(400);
DECLARE @eventDate DATETIME;
DECLARE @pointsEarned DECIMAL(18,2);
DECLARE @eventEntityId INT;
DECLARE @deletedPointsEarned DECIMAL(18,2);
DECLARE @skillId INT;

DECLARE leaderboard_log_trg_cursor CURSOR LOCAL FOR select User_Id,Event_Identifier,Event_Date,Points_Earned,Event_Entity_Id,Skill_Id from INSERTED

OPEN leaderboard_log_trg_cursor  
FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@eventIdentifier,@eventDate,@pointsEarned,@eventEntityId,@skillId

WHILE @@FETCH_STATUS = 0  
BEGIN
	
	DECLARE @skillAggregatesJson VARCHAR(MAX)
	IF NOT EXISTS (select User_Id from Leaderboard_Monthly_Summary where User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate))
	BEGIN
		IF @skillId is not null
		BEGIN
			SET @skillAggregatesJson = (select @skillId as skillId,@pointsEarned as pointsEarned FOR JSON PATH)
		END
		INSERT INTO Leaderboard_Monthly_Summary(User_Id,Year,Month,Points_Earned,Skill_Aggregates,Updated_On) values (@userId,DATEPART(YEAR, @eventDate),DATEPART(MONTH, @eventDate),@pointsEarned,@skillAggregatesJson,GETUTCDATE())
	END
	ELSE
	BEGIN
		SET @deletedPointsEarned =  (select Points_Earned from Deleted where User_Id = @userId and Event_Identifier = @eventIdentifier and Event_Date = @eventDate and Event_Entity_Id = @eventEntityId)
		UPDATE Leaderboard_Monthly_Summary set Points_Earned = Points_Earned + (@pointsEarned - @deletedPointsEarned),Updated_On = GETUTCDATE(),
		Skill_Aggregates = 
		(
			case 
			when @skillId is not null then
			(
				case when Skill_Aggregates is null then
				(
					(select @skillId as skillId,@pointsEarned as pointsEarned FOR JSON PATH)
				)
				when exists
				(
					select 
					skillId
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					where skillId = @skillId
				) then
				(
					select 
					skillId,
					case when skillId = @skillId then pointsEarned + (@pointsEarned - @deletedPointsEarned) else pointsEarned end as pointsEarned
					from
					OPENJSON(Skill_Aggregates)
					WITH
					(
						skillId int '$.skillId',
						pointsEarned DECIMAL(18,2) '$.pointsEarned'
					)
					FOR JSON PATH
				)
				else
					JSON_MODIFY(Skill_Aggregates,'append $', JSON_QUERY((select @skillId as skillId,@pointsEarned as pointsEarned FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)))
				end
			)
			else
				Skill_Aggregates
			end
		)
		WHERE User_Id = @userId AND YEAR =  DATEPART(YEAR, @eventDate) AND MONTH = DATEPART(MONTH, @eventDate) 
	END
		
	FETCH NEXT FROM leaderboard_log_trg_cursor INTO @userId,@eventIdentifier,@eventDate,@pointsEarned,@eventEntityId,@skillId
END

CLOSE leaderboard_log_trg_cursor  
DEALLOCATE leaderboard_log_trg_cursor 

GO




