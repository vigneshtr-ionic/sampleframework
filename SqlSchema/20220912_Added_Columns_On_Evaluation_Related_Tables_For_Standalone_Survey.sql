IF COL_LENGTH('Evaluations', 'Is_Scoring_Enabled') IS NULL
BEGIN
	ALTER TABLE Evaluations ADD  Is_Scoring_Enabled BIT
END
GO

IF COL_LENGTH('Evaluations', 'Is_Question_Attachement_Allowed') IS NULL
BEGIN
	ALTER TABLE Evaluations ADD  Is_Question_Attachement_Allowed BIT
END
GO

IF COL_LENGTH('Evaluations', 'Is_Response_Attachement_Allowed') IS NULL
BEGIN
	ALTER TABLE Evaluations ADD  Is_Response_Attachement_Allowed BIT
END
GO

IF COL_LENGTH('Evaluations_DELETED', 'Is_Scoring_Enabled') IS NULL
BEGIN
	ALTER TABLE Evaluations_DELETED ADD Is_Scoring_Enabled BIT
END
GO

IF COL_LENGTH('Evaluations_DELETED', 'Is_Question_Attachement_Allowed') IS NULL
BEGIN
	ALTER TABLE Evaluations_DELETED ADD Is_Question_Attachement_Allowed BIT
END
GO

IF COL_LENGTH('Evaluations_DELETED', 'Is_Response_Attachement_Allowed') IS NULL
BEGIN
	ALTER TABLE Evaluations_DELETED ADD  Is_Response_Attachement_Allowed BIT
END
GO
IF COL_LENGTH('Evaluation_Questions', 'Is_Evidence_Required') IS NULL
BEGIN
	ALTER TABLE Evaluation_Questions ADD Is_Evidence_Required BIT
END
GO

IF COL_LENGTH('Evaluation_Questions_Deleted', 'Is_Evidence_Required') IS NULL
BEGIN
	ALTER TABLE Evaluation_Questions_Deleted ADD Is_Evidence_Required BIT
END
GO
