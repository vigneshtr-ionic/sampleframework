CREATE OR ALTER TRIGGER [dbo].[TrgAfterUpdated_Evaluation_Audience_Completion] ON [dbo].[Evaluation_Audiences]
FOR UPDATE
AS
IF UPDATE(Evaluation_Status)
BEGIN
  DECLARE @evaluationId INT;
  DECLARE @evaluationRunId INT;
  DECLARE @evaluatorUserId INT;
  DECLARE @evaluationQuestionId INT;
  DECLARE @externalQuestionId NVARCHAR(100);
  DECLARE @points INT;
  DECLARE @yesOrNo BIT;
  DECLARE @choice NVARCHAR(MAX);
  DECLARE @EVALUATION_TYPE__MODULE INT = 1,
          @EVALUATION_TYPE__360 INT = 2,
          @EVALUATION_TYPE__STANDALONE INT = 3,
          @EVALUATION_TYPE__OJT INT = 5;
  DECLARE @AGGREGATION_TYPE__COUNT INT = 1,
      @AGGREGATION_TYPE__SUM INT = 2,
      @AGGREGATION_TYPE__AVG INT = 3;

  DECLARE evaluation_responses_cursor CURSOR LOCAL FOR
  SELECT
    ER.Evaluation_Id, ER.Evaluation_Run_Id, ER.Evaluator_User_Id,
    ER.Evaluation_Question_Id, ER.External_Question_Id, ER.Points,
    ER.Yes_Or_No, ER.Choice
  FROM INSERTED EA
  JOIN DELETED DEA
    ON EA.Evaluation_Audience_Id = DEA.Evaluation_Audience_Id
  JOIN Evaluations E
    ON E.Evaluation_Id = EA.Evaluation_Id
  JOIN Evaluation_Responses ER
    ON ER.Evaluation_Id = EA.Evaluation_Id
    AND ER.Evaluation_Run_Id = EA.Evaluation_Run_Id
    AND ER.Evaluator_User_Id = EA.Evaluator_User_Id
  WHERE
    -- including OJT type also to support partial save
    -- including 360 feedback for lxp essentials(only for proficiency scale questions)
    (E.Evaluation_Type = @EVALUATION_TYPE__OJT
      AND EA.Evaluation_Status = 7 AND DEA.Evaluation_Status <> 7)
    OR (E.Evaluation_Type IN (@EVALUATION_TYPE__MODULE, @EVALUATION_TYPE__STANDALONE)
      AND EA.Evaluation_Status = 1 AND DEA.Evaluation_Status <> 1)
    OR (E.Evaluation_Type = @EVALUATION_TYPE__360
      AND EA.Evaluation_Status = 1 AND DEA.Evaluation_Status <> 1
      AND EXISTS (SELECT 1 FROM [dbo].[Evaluation_Questions]
        WHERE Evaluation_Question_Type = 3 AND Evaluation_Question_Sub_Type = 10))


  OPEN evaluation_responses_cursor
  FETCH NEXT FROM evaluation_responses_cursor
    INTO @evaluationId, @evaluationRunId, @evaluatorUserId, @evaluationQuestionId, @externalQuestionId, @points, @yesOrNo, @choice

  WHILE @@FETCH_STATUS = 0
  BEGIN
    DECLARE @count INT = NULL
    DECLARE @sum DECIMAL = NULL
    DECLARE @choices NVARCHAR(MAX) = NULL
    DECLARE @questionType INT = NULL

    SELECT @questionType = Evaluation_Question_Type
    FROM Evaluation_Questions
    WHERE Evaluation_Id = @evaluationId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)

    -- Count Aggregation for NULL
    UPDATE Evaluation_Aggregations
      SET Updated_On = GETUTCDATE(),
      @count = ISNULL(Aggregation_Value,0) + 1,
      Aggregation_Value = ISNULL(Aggregation_Value,0) + 1
    WHERE
    Evaluation_Id  = @evaluationId
    AND Evaluation_Run_Id IS NULL
    AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
    AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
    AND Aggregation_Type = @AGGREGATION_TYPE__COUNT

    -- SUM Aggregation  for NULL
    UPDATE Evaluation_Aggregations
      SET Updated_On = GETUTCDATE(),
      @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),
      Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0)
    WHERE
    Evaluation_Id  = @evaluationId
    AND Evaluation_Run_Id IS NULL
    AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
    AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
    AND Aggregation_Type = @AGGREGATION_TYPE__SUM

    -- AVG Aggregation for NULL
    UPDATE Evaluation_Aggregations
      SET Updated_On = GETUTCDATE(),
      Aggregation_Value = CASE WHEN @count <> 0 THEN  @sum/@count ELSE 0 END
    WHERE
    Evaluation_Id  = @evaluationId
    AND Evaluation_Run_Id IS NULL
    AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
    AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
    AND Aggregation_Type = @AGGREGATION_TYPE__AVG

    IF @evaluationRunId IS NOT NULL
    BEGIN
      -- Count Aggregation
      UPDATE Evaluation_Aggregations
        SET Updated_On = GETUTCDATE(),
        @count = ISNULL(Aggregation_Value,0) + 1,
        Aggregation_Value = ISNULL(Aggregation_Value,0) + 1
      WHERE
      Evaluation_Id  = @evaluationId
      AND Evaluation_Run_Id = @evaluationRunId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type = @AGGREGATION_TYPE__COUNT

      -- SUM Aggregation
      UPDATE Evaluation_Aggregations
        SET Updated_On = GETUTCDATE(),
        @sum =  ISNULL(Aggregation_Value,0) + ISNULL(@points,0),
        Aggregation_Value = ISNULL(Aggregation_Value,0) + ISNULL(@points,0)
      WHERE
      Evaluation_Id  = @evaluationId
      AND Evaluation_Run_Id = @evaluationRunId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type = @AGGREGATION_TYPE__SUM

      -- AVG Aggregation
      UPDATE Evaluation_Aggregations
        SET Updated_On = GETUTCDATE(),
        Aggregation_Value = CASE WHEN @count <> 0 THEN  @sum/@count ELSE 0 END
      WHERE
      Evaluation_Id = @evaluationId
      AND Evaluation_Run_Id = @evaluationRunId
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type = @AGGREGATION_TYPE__AVG

    END

    -- Updating Choices for COUNT
    IF @questionType = 1
    BEGIN
      UPDATE Evaluation_Aggregations
        SET Choices =
        (
          SELECT [label],
            CASE
              WHEN [label] = CAST(@points AS VARCHAR(5)) THEN aggregateValue + 1
              ELSE aggregateValue
            END AS aggregateValue
          FROM OPENJSON(Choices)
          WITH
          (
            [label] NVARCHAR(200) '$.label',
            aggregateValue DECIMAL '$.aggregateValue'
          )
          FOR JSON PATH
        ),
        Updated_On = GETUTCDATE()
      WHERE
      Evaluation_Id = @evaluationId
      AND (Evaluation_Run_Id = @evaluationRunId OR Evaluation_Run_Id IS NULL)
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)
    END
    ELSE IF @questionType = 2
    BEGIN
      UPDATE Evaluation_Aggregations
        SET Choices =
        (
          SELECT [label],
            CASE
              WHEN [label] = 'yes' AND @yesOrNo = 1 THEN aggregateValue + 1
              WHEN [label] = 'no' AND @yesOrNo = 0 THEN aggregateValue + 1
              ELSE aggregateValue
            END AS aggregateValue
          FROM OPENJSON(Choices)
          WITH
          (
            [label] NVARCHAR(200) '$.label',
            aggregateValue DECIMAL '$.aggregateValue'
          )
          FOR JSON PATH
        ),
        Updated_On = GETUTCDATE()
      WHERE
      Evaluation_Id = @evaluationId
      AND (Evaluation_Run_Id = @evaluationRunId OR Evaluation_Run_Id IS NULL)
      AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
      AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
      AND Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)
    END
    ELSE IF @questionType = 3
    BEGIN
      UPDATE Evaluation_Aggregations
          SET Choices =
          (
            SELECT [label],
              CASE
              WHEN [label] = @choice
                OR
                ( ISJSON(@choice) = 1
                  AND
                  EXISTS
                  ( SELECT [value]
                    FROM OPENJSON(@choice)
                    WHERE [value] = [label]
                  )
                )
              THEN aggregateValue + 1
              ELSE aggregateValue
              END AS aggregateValue
            FROM OPENJSON(Choices)
            WITH
            (
              [label] NVARCHAR(300) '$.label',
              aggregateValue DECIMAL '$.aggregateValue'
            )
            FOR JSON PATH
          ),
        Updated_On = GETUTCDATE()
        WHERE
        Evaluation_Id = @evaluationId
        AND (Evaluation_Run_Id = @evaluationRunId OR Evaluation_Run_Id IS NULL)
        AND (Evaluation_Question_Id = @evaluationQuestionId OR @evaluationQuestionId IS NULL)
        AND (External_Question_Id = @externalQuestionId OR @externalQuestionId IS NULL)
        AND Aggregation_Type IN (@AGGREGATION_TYPE__COUNT, @AGGREGATION_TYPE__AVG)
    END

    FETCH NEXT FROM evaluation_responses_cursor
      INTO @evaluationId, @evaluationRunId, @evaluatorUserId, @evaluationQuestionId, @externalQuestionId, @points, @yesOrNo, @choice
  END

  CLOSE evaluation_responses_cursor
  DEALLOCATE evaluation_responses_cursor
END
GO
