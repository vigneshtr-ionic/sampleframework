BEGIN TRANSACTION
BEGIN TRY

DECLARE @evaluationId INT;
DECLARE @evaluationRunId INT;
DECLARE @evaluatorUserId INT;

DROP TABLE IF EXISTS #temp_evaluation_aggregation

CREATE TABLE #temp_evaluation_aggregation
(
    Evaluation_Id INT,
    Evaluation_Run_Id INT,
    Evaluator_User_Id INT
)


INSERT INTO #temp_evaluation_aggregation (Evaluation_Id, Evaluation_Run_Id, Evaluator_User_Id)
SELECT DISTINCT ea.Evaluation_Id, ea.Evaluation_Run_Id, eau.Evaluator_User_Id
FROM Evaluation_Aggregations ea
JOIN Evaluations e ON ea.Evaluation_Id = e.Evaluation_Id
JOIN Evaluation_Audiences eau ON e.Evaluation_Id = eau.Evaluation_Id
JOIN Evaluation_Runs er ON e.Evaluation_Id = er.Evaluation_Id
WHERE e.evaluation_type = 3 AND e.Status = 1 
AND eau.Evaluation_Status = 1 
and ea.Evaluation_Run_Id = er.Evaluation_Run_Id 
and ea.Aggregation_Type = 1 and ea.Aggregation_Value > er.Audience_Completed


DECLARE evaluation_aggregation_update_cursor CURSOR FOR
SELECT DISTINCT Evaluation_Id, Evaluation_Run_Id FROM #temp_evaluation_aggregation;


OPEN evaluation_aggregation_update_cursor
FETCH NEXT FROM evaluation_aggregation_update_cursor INTO @evaluationId,@evaluationRunId

WHILE @@FETCH_STATUS = 0 
BEGIN
UPDATE ea SET Evaluation_Status = 0 FROM Evaluation_Audiences ea
JOIN #temp_evaluation_aggregation tmp ON ea.Evaluation_Id = tmp.Evaluation_Id
AND ea.Evaluation_Run_Id = tmp.Evaluation_Run_Id
AND ea.Evaluator_User_Id = tmp.Evaluator_User_Id
WHERE tmp.Evaluation_Id = @evaluationId AND tmp.Evaluation_Run_Id = @evaluationRunId;

Delete from Evaluation_Aggregations where Evaluation_Id = @evaluationId and Evaluation_Run_Id = @evaluationRunId

DECLARE @loopCounter INT = 1
WHILE @loopCounter <= 3

BEGIN

    INSERT INTO Evaluation_Aggregations
    (Evaluation_Id, Evaluation_Run_Id,Evaluation_Question_Id,External_Question_Id,
	Aggregation_Type,Aggregation_Value,Choices,Updated_On)
    select
	Evaluation_Id,@evaluationRunId,Evaluation_Question_Id,External_Question_Id,
	@loopCounter,0,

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

UPDATE ea SET Evaluation_Status = 1 FROM Evaluation_Audiences ea
JOIN #temp_evaluation_aggregation tmp ON ea.Evaluation_Id = tmp.Evaluation_Id
AND ea.Evaluation_Run_Id = tmp.Evaluation_Run_Id
AND ea.Evaluator_User_Id = tmp.Evaluator_User_Id
WHERE tmp.Evaluation_Id = @evaluationId AND tmp.Evaluation_Run_Id = @evaluationRunId;
FETCH NEXT FROM evaluation_aggregation_update_cursor INTO @evaluationId,@evaluationRunId
END

CLOSE evaluation_aggregation_update_cursor  
DEALLOCATE evaluation_aggregation_update_cursor 

COMMIT TRANSACTION
END TRY

BEGIN CATCH
ROLLBACK TRANSACTION
END CATCH

GO