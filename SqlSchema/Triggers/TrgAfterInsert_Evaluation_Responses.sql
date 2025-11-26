CREATE OR ALTER TRIGGER [dbo].[TrgAfterInsert_Evaluation_Responses] ON [dbo].[Evaluation_Responses]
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
DECLARE @EVALUTION_TYPE__MODULE INT = 1,
        @EVALUTION_TYPE__STANDALONE INT = 3,
        @EVALUTION_TYPE__OJT INT = 5,
		@EVALUTION_TYPE__JOURNEY INT = 4;

DECLARE evaluation_responses_insert_trg_cursor CURSOR LOCAL FOR 
SELECT 
	INSERTED.Evaluation_Id, INSERTED.Evaluation_Run_Id, INSERTED.Evaluator_User_Id, 
	INSERTED.Evaluation_Question_Id, INSERTED.External_Question_Id, INSERTED.Points,
	INSERTED.Yes_Or_No, INSERTED.Choice 
FROM INSERTED
JOIN Evaluations E ON E.Evaluation_Id = INSERTED.Evaluation_Id
WHERE
 -- restricting OJT checkpoints here to support partial save
	E.Evaluation_Type not in (@EVALUTION_TYPE__MODULE,@EVALUTION_TYPE__STANDALONE,@EVALUTION_TYPE__OJT,@EVALUTION_TYPE__JOURNEY)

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


	-- Count Aggregation for NULL
	IF @questionType != 1 or (@questionType = 1 and @points is not null)
	Begin
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 1

		-- SUM Aggregation  for NULL
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 2

		-- AVG Aggregation for NULL
		UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
		where 
		Evaluation_Id  = @evaluationId 
		and Evaluation_Run_Id is null
		and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
		and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
		and Aggregation_Type = 3
	End

		IF @evaluationRunId IS NOT NULL
		BEGIN 
			-- Count Aggregation
			IF @questionType != 1 or (@questionType = 1 and @points is not null)
			Begin
				UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @count = ISNULL(Aggregation_Value,0) + 1,Aggregation_Value = ISNULL(Aggregation_Value,0) + 1 
				where
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 1		

				-- SUM Aggregation
				UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0) 
				where 
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 2

				-- AVG Aggregation
				UPDATE Evaluation_Aggregations set Updated_On = GETUTCDATE(), Aggregation_Value = case when @count <> 0 then  @sum/@count else 0 end 
				where 
				Evaluation_Id  = @evaluationId 
				and Evaluation_Run_Id = @evaluationRunId
				and (Evaluation_Question_Id = @evaluationQuestionId or @evaluationQuestionId is null)
				and (External_Question_Id = @externalQuestionId or @externalQuestionId is null)
				and Aggregation_Type = 3
			End
		END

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
			),
			Updated_On = GETUTCDATE()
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
			),
			Updated_On = GETUTCDATE()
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
					label NVARCHAR(300) '$.label',
					aggregateValue DECIMAL '$.aggregateValue'
				)
				FOR JSON PATH
			),
			Updated_On = GETUTCDATE()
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
