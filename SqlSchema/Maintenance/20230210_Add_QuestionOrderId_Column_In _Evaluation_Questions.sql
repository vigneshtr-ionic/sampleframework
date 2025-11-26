IF COL_LENGTH('Evaluation_Questions', 'Question_Order') IS NULL
BEGIN
	ALTER TABLE Evaluation_Questions ADD Question_Order INT NULL
END
GO

IF COL_LENGTH('Evaluation_Questions_Deleted', 'Question_Order') IS NULL
BEGIN
	ALTER TABLE Evaluation_Questions_Deleted ADD Question_Order INT NULL
END
GO


