UPDATE Evaluation_Audiences
SET Evaluation_End_Date = DATEADD(DAY, 30, GETUTCDATE())
WHERE Evaluation_End_Date IS NULL AND Evaluation_Status = 0
