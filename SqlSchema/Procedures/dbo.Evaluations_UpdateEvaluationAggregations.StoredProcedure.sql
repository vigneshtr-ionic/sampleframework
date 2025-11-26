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
        @EVALUTION_TYPE__JOURNEY INT = 4,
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
    OR (E.Evaluation_Type IN (@EVALUATION_TYPE__MODULE, @EVALUATION_TYPE__STANDALONE,@EVALUTION_TYPE__JOURNEY)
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
	Count(ER.Evaluation_Id) as NewEvaluationCount,  Sum(ISNULL(ER.Points,0)) as NewEvaluationSum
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
    AND (eavCTE.Evaluation_Run_Id = rCTE.Evaluation_Run_Id)
    AND (eavCTE.Evaluation_Question_Id = rCTE.Evaluation_Question_Id)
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
            OR (
                EXISTS
                ( SELECT [value]
                  FROM OPENJSON(IIF(LEN(tbr.Choice) > 0 AND ISJSON(tbr.Choice) = 1, tbr.Choice, '[]'))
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