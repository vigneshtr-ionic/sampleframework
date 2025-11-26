IF COL_LENGTH('Feedback_Collection', 'Evaluation_Id') IS NULL
BEGIN
Alter Table Feedback_Collection
Add Evaluation_Id INT;
END
GO

IF COL_LENGTH('Feedback_Collection_DELETED', 'Evaluation_Id') IS NULL
BEGIN
Alter Table Feedback_Collection_DELETED
Add Evaluation_Id INT;
END
GO