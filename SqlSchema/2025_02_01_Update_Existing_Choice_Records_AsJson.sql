WITH AggregatedChoices AS (
    SELECT 
        er.Evaluation_Response_Id,
        CASE 
            WHEN ISNULL(er.Choice, '') = '' THEN NULL
            ELSE '[' + STRING_AGG('"' + choiceLabels.value + '"', ',') + ']'
        END AS AggregatedChoice
    FROM Evaluation_Responses er
    INNER JOIN Evaluations e ON er.Evaluation_Id = e.Evaluation_Id 
    INNER JOIN Evaluation_Questions eq ON e.Evaluation_Id = eq.Evaluation_Id 
        AND er.Evaluation_Question_Id = eq.Evaluation_Question_Id
    OUTER APPLY STRING_SPLIT(er.Choice, ',') AS choiceLabels
    WHERE eq.External_Question_Id IS NOT NULL 
      AND e.TypeFormId IS NOT NULL 
      AND eq.Choices IS NOT NULL 
      AND eq.Evaluation_Question_Type = 3 
      AND LEN(er.Choice) > 0 
      AND ISJSON(er.Choice) = 0
    GROUP BY er.Evaluation_Response_Id, er.Choice
)
UPDATE er
SET Choice = ac.AggregatedChoice
FROM Evaluation_Responses er
INNER JOIN AggregatedChoices ac ON er.Evaluation_Response_Id = ac.Evaluation_Response_Id;
GO