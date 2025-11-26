CREATE OR ALTER PROCEDURE Evaluations_GetAvgAndCountAggregatesForEntity
	@entityId INT,
	@runEntityId INT,
	@evaluationType INT
AS
BEGIN

DECLARE @syncedEntityId INT = 0;
IF(@evaluationType = 4)
	BEGIN
		SET @syncedEntityId =  (select top 1 Journey_Id from Learner_Journeys where Journey_Id = @entityId and Journey_MetaData is not null and Journey_MetaData <> '' and ISJSON(Journey_MetaData) > 0 and CAST(JSON_VALUE(Journey_MetaData,'$.syncedToEvaluations') AS BIT) = 1)
	END
ELSE
	BEGIN
	IF @runEntityId IS NULL
		BEGIN 
			SET @syncedEntityId = (select top 1 Module_ID from Modules where Module_ID = @entityId)
		END
	ELSE
		BEGIN 
			SET @syncedEntityId = (select top 1 Batch_Id from Module_Batches where Module_Id = @entityId and Batch_Id =  @runEntityId)
		END
	END

IF @runEntityId is null
BEGIN
	IF(@syncedEntityId > 0)		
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
			and Evaluation_Question_Id = Question.Evaluation_Question_Id
		)
		end as AllResponseTexts,
		Group_Name as GroupName,
		Runs.Audience_Completed as AudienceCompleted
		from Evaluations 
		inner join Evaluation_Runs Runs on Evaluations.Evaluation_Id = Runs.Evaluation_Id
		inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
		inner join Evaluation_Aggregations AvgAggregate on Evaluations.Evaluation_Id = AvgAggregate.Evaluation_Id and (Question.Evaluation_Question_Id = AvgAggregate.Evaluation_Question_Id or Question.External_Question_Id = AvgAggregate.External_Question_Id)
		inner join Evaluation_Aggregations CountAggregate on Evaluations.Evaluation_Id = CountAggregate.Evaluation_Id and (Question.Evaluation_Question_Id = CountAggregate.Evaluation_Question_Id or Question.External_Question_Id = CountAggregate.External_Question_Id) 
		where 
		Evaluation_Entity_Id = @entityId and
		Evaluation_Type = @evaluationType and
		CountAggregate.Aggregation_Type = 1 and 
		AvgAggregate.Aggregation_Type = 3 and
		CountAggregate.Evaluation_Run_Id is null and
		AvgAggregate.Evaluation_Run_Id is null
	END
	
END
ELSE
BEGIN

	IF(@syncedEntityId > 0)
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
			and Evaluation_Question_Id = Question.Evaluation_Question_Id
		)
		end as AllResponseTexts,
		Group_Name as GroupName,
		Runs.Audience_Completed as AudienceCompleted
		from Evaluations 
		inner join Evaluation_Runs Runs on Evaluations.Evaluation_Id = Runs.Evaluation_Id
		inner join Evaluation_Questions Question on Evaluations.Evaluation_Id = Question.Evaluation_Id
		inner join Evaluation_Aggregations AvgAggregate on Evaluations.Evaluation_Id = AvgAggregate.Evaluation_Id and Runs.Evaluation_Run_Id = AvgAggregate.Evaluation_Run_Id and (Question.Evaluation_Question_Id = AvgAggregate.Evaluation_Question_Id or Question.External_Question_Id = AvgAggregate.External_Question_Id)
		inner join Evaluation_Aggregations CountAggregate on Evaluations.Evaluation_Id = CountAggregate.Evaluation_Id and Runs.Evaluation_Run_Id = CountAggregate.Evaluation_Run_Id and (Question.Evaluation_Question_Id = CountAggregate.Evaluation_Question_Id or Question.External_Question_Id = CountAggregate.External_Question_Id) 
		where 
		Evaluation_Entity_Id = @entityId and
		Evaluation_Type = @evaluationType and
		CountAggregate.Aggregation_Type = 1 and 
		AvgAggregate.Aggregation_Type = 3 and
		Runs.Evaluation_Run_Entity_Id = @runEntityId
	END
	
END

END

GO