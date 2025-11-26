IF COL_LENGTH('Evaluation_Audiences', 'Evaluation_End_Date') IS NULL
BEGIN
   ALTER TABLE Evaluation_Audiences ADD Evaluation_End_Date DATETIME;
END

GO

IF COL_LENGTH('Evaluation_Audiences_Deleted', 'Evaluation_End_Date') IS NULL
BEGIN
   ALTER TABLE Evaluation_Audiences_Deleted ADD Evaluation_End_Date DATETIME;
END

GO