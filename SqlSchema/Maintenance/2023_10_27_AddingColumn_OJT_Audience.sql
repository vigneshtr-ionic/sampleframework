
GO
IF COL_LENGTH('OJT_Audience_Summary','Is_Completed') is null
BEGIN
  ALTER TABLE OJT_Audience_Summary ADD Is_Completed BIT Default 0
END

IF COL_LENGTH('OJT_Audience_Summary','Completed_On') is null
BEGIN
  ALTER TABLE OJT_Audience_Summary ADD Completed_On DATETIME 
END

GO


UPDATE OAS SET Is_Completed = CASE WHEN EA.Evaluation_Status = 7 THEN 1 ELSE 0 END ,  Completed_On = CASE WHEN EA.Evaluation_Status = 7 THEN COALESCE(OAS.End_Date,OAS.Updated_On) ELSE null END   
FROM OJT_Audience_Summary OAS
JOIN Evaluation_Audiences EA on EA.Evaluation_Id = OAS.Evaluation_Id AND EA.Evaluatee_User_Id = OAS.Audience_User_Id

GO

