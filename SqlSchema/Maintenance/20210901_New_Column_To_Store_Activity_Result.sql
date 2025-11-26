IF COL_LENGTH('Learner_Activity_Completion', 'Activity_Result') IS NULL
BEGIN
	ALTER TABLE Learner_Activity_Completion
	ADD Activity_Result NVARCHAR(20)
END
GO

IF COL_LENGTH('Learner_Activity_Completion_DELETED', 'Activity_Result') IS NULL
BEGIN
	ALTER TABLE Learner_Activity_Completion_DELETED
	ADD Activity_Result NVARCHAR(20)
END
GO