IF COL_LENGTH('Learner_Activity_Completion', 'Activity_Score') IS NULL
BEGIN
	ALTER TABLE Learner_Activity_Completion
	ADD Activity_Score DECIMAL(18,2)
END
GO

IF COL_LENGTH('Learner_Activity_Completion_DELETED', 'Activity_Score') IS NULL
BEGIN
	ALTER TABLE Learner_Activity_Completion_DELETED
	ADD Activity_Score DECIMAL(18,2)
END
GO