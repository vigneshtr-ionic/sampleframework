BEGIN TRANSACTION
BEGIN TRY

DROP TABLE IF EXISTS #tmpEvaluationsToBeDeleted

CREATE TABLE #tmpEvaluationsToBeDeleted
(
    evaluation_Id int,
    evaluation_Run_Id int NULL,
    evaluation_Type int
)

DECLARE @ModuleSurvey INT = 1;

INSERT INTO #tmpEvaluationsToBeDeleted (evaluation_Id, evaluation_Run_Id, evaluation_Type)
SELECT subquery.Evaluation_Id, er.Evaluation_Run_Id, subquery.Evaluation_Type
FROM (
  SELECT *,
    ROW_NUMBER() OVER (
      PARTITION BY Evaluation_Entity_Id
      ORDER BY Updated_On DESC
    ) AS row_num
  FROM Evaluations
  WHERE Evaluation_Entity_Id IN (
    SELECT Evaluation_Entity_Id
    FROM Evaluations
    GROUP BY Evaluation_Entity_Id
    HAVING COUNT(*) > 1
  )
) AS subquery
LEFT JOIN EVALUATION_RUNS er ON er.evaluation_id = subquery.evaluation_Id 
WHERE subquery.row_num > 1
  AND subquery.Evaluation_Type = @ModuleSurvey
  AND subquery.Evaluation_Entity_Id != 0
  AND (
    SELECT COUNT(1) FROM Evaluation_Responses
    WHERE Evaluation_Id = subquery.Evaluation_Id
      AND Evaluation_Run_Id = er.Evaluation_Run_Id
  ) = 0

INSERT INTO Evaluation_Aggregations_Deleted
       (Evaluation_Aggregation_Id, Evaluation_Id, Evaluation_Run_Id,
       Evaluation_Question_Id, External_Question_Id, Aggregation_Type,
       Aggregation_Value, Choices, Updated_On)
SELECT Evaluation_Aggregation_Id, ea.Evaluation_Id, ea.Evaluation_Run_Id,
       Evaluation_Question_Id, External_Question_Id, Aggregation_Type,
       Aggregation_Value, Choices, Updated_On 
FROM Evaluation_Aggregations ea
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )
DELETE ea 
FROM Evaluation_Aggregations ea
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )

INSERT INTO Evaluation_Audiences_Deleted
       (Evaluation_Audience_Id, Evaluation_Id, Evaluation_Run_Id,
       Evaluator_User_Id, Evaluatee_User_Id, Evaluation_Category,
       Evaluation_Status, Updated_On, Evaluation_End_Date)
SELECT Evaluation_Audience_Id, ea.Evaluation_Id, ea.Evaluation_Run_Id,
       Evaluator_User_Id, Evaluatee_User_Id, Evaluation_Category,
       Evaluation_Status, Updated_On, Evaluation_End_Date 
FROM Evaluation_Audiences ea
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )

DELETE ea 
FROM Evaluation_Audiences ea
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )

INSERT INTO Evaluation_Runs_Deleted
       (Evaluation_Run_Id, Evaluation_Id, Evaluation_Run_Entity_Id,
       Evaluation_Run_Description, Evaluation_Run_Type, Evaluation_Run_Launch_Date,
       Audience_Count, Audience_Completed, Updated_On, Locale_Text,
       Administred_To, User_Attributes, Evaluation_End_Date)
SELECT er.Evaluation_Run_Id, er.Evaluation_Id, Evaluation_Run_Entity_Id,
       Evaluation_Run_Description, Evaluation_Run_Type, Evaluation_Run_Launch_Date,
       Audience_Count, Audience_Completed, Updated_On, Locale_Text,
       Administred_To, User_Attributes, Evaluation_End_Date 
FROM Evaluation_Runs er
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = er.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  er.Evaluation_Run_Id )
DELETE er
FROM Evaluation_Runs er
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = er.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  er.Evaluation_Run_Id );

DELETE eai
FROM Evaluation_Audiences_Import eai
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = eai.Evaluation_Id
WHERE ted.Evaluation_Run_Id IS NULL
OR ((SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

INSERT INTO Evaluation_Questions_Deleted
       (Evaluation_Question_Id, External_Question_Id, Evaluation_Id,
       Evaluation_Category, Evaluation_Question, Evaluation_Question_Type,
       Points, Choices, Group_Name, Updated_On, Locale_Text)
SELECT DISTINCT Evaluation_Question_Id, External_Question_Id, eq.Evaluation_Id,
       Evaluation_Category, Evaluation_Question, Evaluation_Question_Type,
       Points, Choices, Group_Name, Updated_On, Locale_Text 
FROM Evaluation_Questions eq 
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = eq.Evaluation_Id
WHERE ted.Evaluation_Run_Id IS NULL
OR ((SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

DROP TABLE IF EXISTS #QuestionIds
SELECT eq.Evaluation_Question_Id INTO #QuestionIds
FROM Evaluation_Questions eq
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = eq.Evaluation_Id
WHERE ted.Evaluation_Run_Id IS NULL
OR ((SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

DELETE EQ
FROM Evaluation_Questions EQ
INNER JOIN #QuestionIds Q ON EQ.Evaluation_Question_Id = Q.Evaluation_Question_Id

INSERT INTO Evaluations_Deleted
       (Evaluation_Id, Evaluation_Name, Status, Evaluation_Type,
       Evaluation_Entity_Id, Evaluation_Sub_Entity_Id, Evaluation_Recurrence,
       TypeFormId, Created_On, Updated_On, Locale_Text, Is_Scoring_Enabled, Is_Question_Attachement_Allowed, Is_Response_Attachement_Allowed)
SELECT DISTINCT e.Evaluation_Id, Evaluation_Name, Status, e.Evaluation_Type,
       Evaluation_Entity_Id, Evaluation_Sub_Entity_Id, Evaluation_Recurrence,
       TypeFormId, Created_On, Updated_On, Locale_Text, Is_Scoring_Enabled, Is_Question_Attachement_Allowed, Is_Response_Attachement_Allowed 
FROM Evaluations e 
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = e.Evaluation_Id
WHERE ted.Evaluation_Run_Id IS NULL
OR ((SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

DELETE e 
FROM Evaluations e   
INNER JOIN #tmpEvaluationsToBeDeleted ted on ted.Evaluation_Id = e.Evaluation_Id
WHERE ted.Evaluation_Run_Id IS NULL
OR ((SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

COMMIT TRANSACTION
END TRY

BEGIN CATCH
ROLLBACK TRANSACTION
END CATCH