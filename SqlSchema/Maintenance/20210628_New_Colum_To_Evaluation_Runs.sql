IF COL_LENGTH('Evaluation_Runs', 'Evaluation_End_Date') IS NULL
BEGIN
Alter Table Evaluation_Runs
Add Evaluation_End_Date DATETIME;
END
GO

IF COL_LENGTH('Evaluation_Runs_Deleted', 'Administred_To') IS NULL
BEGIN
Alter Table Evaluation_Runs_Deleted
Add Administred_To NVARCHAR(50);
END
GO

IF COL_LENGTH('Evaluation_Runs_Deleted', 'User_Attributes') IS NULL
BEGIN
Alter Table Evaluation_Runs_Deleted
Add User_Attributes NVARCHAR(MAX);
END
GO

IF COL_LENGTH('Evaluation_Runs_Deleted', 'Evaluation_End_Date') IS NULL
BEGIN
Alter Table Evaluation_Runs_Deleted
Add Evaluation_End_Date DATETIME;
END
GO