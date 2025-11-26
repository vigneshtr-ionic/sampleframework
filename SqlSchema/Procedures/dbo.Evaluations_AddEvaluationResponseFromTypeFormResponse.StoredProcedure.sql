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

IF NOT EXISTS (SELECT 1 FROM Users WHERE User_Id = @userId)
    RETURN;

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