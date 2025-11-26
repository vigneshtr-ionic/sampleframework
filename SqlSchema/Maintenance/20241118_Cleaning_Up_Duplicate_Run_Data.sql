--Script for cleaning up Duplicate Run Data and Adding Unique constraint for Run Entity 

--Deleting Duplicate Runs 
 DECLARE @EvaluationRunsAffectedRows INT = 0;
 DROP TABLE IF EXISTS #tmpEvaluationDetails

 CREATE TABLE #tmpEvaluationDetails
 (
     evaluation_Id int,
     evaluation_Run_Id int NULL,
     evaluation_Type int
 );

WITH DuplicateRuns AS (
    SELECT 
        Evaluation_Run_Id,
        ROW_NUMBER() OVER (PARTITION BY Evaluation_Run_Entity_Id ORDER BY Audience_Completed DESC) AS RowNum
    FROM Evaluation_Runs
	WHERE Evaluation_Run_Entity_Id IS NOT NULL 
)
INSERT INTO #tmpEvaluationDetails
SELECT er.evaluation_Id as evaluation_Id, er.evaluation_Run_Id as evaluation_Run_Id, e.Evaluation_Type as evaluation_Type FROM Evaluation_Runs er
JOIN Evaluations e ON e.Evaluation_Id = er.evaluation_Id
WHERE Evaluation_Run_Id IN (
    SELECT Evaluation_Run_Id
    FROM DuplicateRuns
    WHERE RowNum > 1
) AND Evaluation_Type = 1;


IF EXISTS (
	SELECT TOP 1 1
	FROM #tmpEvaluationDetails
)
BEGIN
--Delete Runs
 INSERT INTO Evaluation_Aggregations_Deleted
        (Evaluation_Aggregation_Id, Evaluation_Id, Evaluation_Run_Id,
        Evaluation_Question_Id, External_Question_Id, Aggregation_Type,
        Aggregation_Value, Choices, Updated_On)
 SELECT Evaluation_Aggregation_Id, ea.Evaluation_Id, ea.Evaluation_Run_Id,
        Evaluation_Question_Id, External_Question_Id, Aggregation_Type,
        Aggregation_Value, Choices, Updated_On
 FROM Evaluation_Aggregations ea
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )
 DELETE ea
 FROM Evaluation_Aggregations ea
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )

 INSERT INTO Evaluation_Responses_Deleted
        (Evaluation_Response_Id, Evaluation_Id, Evaluation_Run_Id,
        Evaluator_User_Id, Evaluatee_User_Id, Evaluation_Question_Id,
        External_Question_Id, Points, Yes_Or_No, Choice, Response_Text, Updated_On)
 SELECT Evaluation_Response_Id, er.Evaluation_Id, er.Evaluation_Run_Id,
        Evaluator_User_Id, Evaluatee_User_Id, Evaluation_Question_Id,
        External_Question_Id, Points, Yes_Or_No, Choice, Response_Text, Updated_On
 FROM Evaluation_Responses er
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = er.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  er.Evaluation_Run_Id )
 DROP TABLE IF EXISTS #ResponseIds
 SELECT er.Evaluation_Response_Id INTO #ResponseIds
 FROM Evaluation_Responses er
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = er.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  er.Evaluation_Run_Id )
 DELETE
 FROM Evaluation_Responses
 WHERE
     Evaluation_Response_Id IN (SELECT Evaluation_Response_Id FROM #ResponseIds);
 DELETE
 FROM File_Attachments
 WHERE
     Attachment_Context_Type = 22 AND
     Attachment_Context_Id IN (SELECT Evaluation_Response_Id FROM #ResponseIds);


 INSERT INTO Evaluation_Audiences_Deleted
        (Evaluation_Audience_Id, Evaluation_Id, Evaluation_Run_Id,
        Evaluator_User_Id, Evaluatee_User_Id, Evaluation_Category,
        Evaluation_Status, Updated_On, Evaluation_End_Date, Feedback_Skills_Score,Started_On)
 SELECT Evaluation_Audience_Id, ea.Evaluation_Id, ea.Evaluation_Run_Id,
        Evaluator_User_Id, Evaluatee_User_Id, Evaluation_Category,
        Evaluation_Status, Updated_On, Evaluation_End_Date, Feedback_Skills_Score,Started_On
 FROM Evaluation_Audiences ea
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )

 DELETE ea
 FROM Evaluation_Audiences ea
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = ea.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  ea.Evaluation_Run_Id )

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
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = er.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  er.Evaluation_Run_Id )
 DELETE er
 FROM Evaluation_Runs er
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = er.Evaluation_Id AND ( ted.Evaluation_Run_Id IS NULL OR ted.Evaluation_Run_Id =  er.Evaluation_Run_Id );

 SET @EvaluationRunsAffectedRows = @@ROWCOUNT

 DELETE eai
 FROM Evaluation_Audiences_Import eai
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = eai.Evaluation_Id
 WHERE ted.Evaluation_Run_Id IS NULL
 OR (ted.evaluation_Type = 3 AND (SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

 INSERT INTO Evaluation_Questions_Deleted
        (Evaluation_Question_Id, External_Question_Id, Evaluation_Id,
        Evaluation_Category, Evaluation_Question, Evaluation_Question_Type,
        Points, Choices, Group_Name, Updated_On, Locale_Text)
 SELECT DISTINCT Evaluation_Question_Id, External_Question_Id, eq.Evaluation_Id,
        Evaluation_Category, Evaluation_Question, Evaluation_Question_Type,
        Points, Choices, Group_Name, Updated_On, Locale_Text
 FROM Evaluation_Questions eq
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = eq.Evaluation_Id
 WHERE ted.Evaluation_Run_Id IS NULL
 OR (ted.evaluation_Type = 3 AND (SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

 DROP TABLE IF EXISTS #QuestionIds
 SELECT eq.Evaluation_Question_Id INTO #QuestionIds
 FROM Evaluation_Questions eq
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = eq.Evaluation_Id
 WHERE ted.Evaluation_Run_Id IS NULL
 OR (ted.evaluation_Type = 3 AND (SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

 DELETE FROM File_Attachments
 WHERE
     Attachment_Context_Type = 21 AND
     Attachment_Context_Id IN (SELECT Evaluation_Question_Id FROM #QuestionIds);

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
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = e.Evaluation_Id
 WHERE ted.Evaluation_Run_Id IS NULL
 OR (ted.evaluation_Type = 3 AND (SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

 DELETE e
 FROM Evaluations e
 INNER JOIN #tmpEvaluationDetails ted on ted.Evaluation_Id = e.Evaluation_Id
 WHERE ted.Evaluation_Run_Id IS NULL
 OR (ted.evaluation_Type = 3 AND (SELECT COUNT(DISTINCT Evaluation_Run_Id) FROM Evaluation_Runs WHERE Evaluation_Id = ted.Evaluation_Id) = 0)

 SELECT @EvaluationRunsAffectedRows
 UNION ALL
 SELECT @@ROWCOUNT

END


--Adding Unique Index
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'UK_idx_Evaluation_Runs_Evaluation_Id_And_Evaluation_Run_Entity_Id'
      AND object_id = OBJECT_ID('dbo.Evaluation_Runs')
)
BEGIN
    CREATE UNIQUE INDEX UK_idx_Evaluation_Runs_Evaluation_Id_And_Evaluation_Run_Entity_Id
    ON dbo.Evaluation_Runs(Evaluation_Id, Evaluation_Run_Entity_Id)
    WHERE Evaluation_Run_Entity_Id IS NOT NULL;
END
GO
