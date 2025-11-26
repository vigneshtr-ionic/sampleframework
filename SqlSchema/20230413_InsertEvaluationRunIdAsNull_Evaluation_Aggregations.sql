/*
IF EXISTS(SELECT 1 FROM Evaluation_Aggregations
WHERE Evaluation_Run_Id IS NOT NULL
GROUP BY Evaluation_Id, Evaluation_Run_Id, Evaluation_Question_Id
HAVING COUNT(Evaluation_Aggregation_Id) <> 3)
BEGIN
	THROW 50001, 'Partial aggregation record exists', 1;
END

DECLARE @evaluationIds NVARCHAR(MAX)
SELECT 
	@evaluationIds = STRING_AGG(E.Evaluation_Id, ',')
FROM 
    Evaluations E
JOIN Modules M ON M.Module_Id = E.Evaluation_Entity_Id
WHERE 
    M.Module_State IN (2,4)
    AND E.Evaluation_Id NOT IN (
        SELECT DISTINCT Evaluation_Id FROM Evaluation_Aggregations WHERE Evaluation_Run_Id IS NULL
    )
AND Evaluation_Type IN (1, 4) AND Evaluation_Entity_Id > 0

DECLARE @loopCounter INT = 1
WHILE @loopCounter <= 3  
BEGIN
    INSERT INTO Evaluation_Aggregations(  
		Evaluation_Id, Evaluation_Run_Id, Evaluation_Question_Id, External_Question_Id, Aggregation_Type, Aggregation_Value, 
		Choices, Updated_On  
	)  
    SELECT  
		E.value, NULL, Evaluation_Question_Id, External_Question_Id, @loopCounter, 0,  
		CASE   
			WHEN Evaluation_Question_Type = 1 and @loopCounter in (1,3) 
			THEN   
				(
					(  
						SELECT 
							CAST(N AS VARCHAR(3)) AS label,0 AS aggregateValue   
						FROM 
							(VALUES(1),(2),(3),(4),(5),(6),(7),(8),(9),(10))a(n) WHERE n < = Points  
						FOR JSON PATH  
					)  
				)   
			WHEN Evaluation_Question_Type = 2 and @loopCounter in (1,3) 
			THEN   
				(  
					(  
						SELECT * 
						FROM  
						(  
							SELECT 'yes' as label,0 as aggregateValue  
							UNION  
							SELECT 'no' as label,0 as aggregateValue  
						)a  
						FOR JSON PATH  
					)  
				)
			WHEN Evaluation_Question_Type = 3 and @loopCounter in (1,3) 
			THEN  
				(  
					SELECT label, 0 as aggregateValue  
					FROM OPENJSON(Choices)  
					WITH  
					(  
						label NVARCHAR(500) '$.label'  
					)  
					FOR JSON PATH  
				)  
		END, GETUTCDATE()  
	FROM Evaluation_Questions
	JOIN string_split(@evaluationIds, ',') E ON E.value = Evaluation_Id
    SET @loopCounter = @loopCounter + 1    
END  
GO
*/