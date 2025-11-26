IF COL_LENGTH('Learner_Activity_Analytics', 'Time_Spent') IS NULL
BEGIN
	ALTER TABLE Learner_Activity_Analytics 
    ADD Time_Spent DECIMAL(10,2) NULL
END
GO

IF COL_LENGTH('Learner_Activity_Analytics_DELETED', 'Time_Spent') IS NULL
BEGIN
	ALTER TABLE Learner_Activity_Analytics_DELETED 
    ADD Time_Spent DECIMAL(10,2) NULL
END
GO
