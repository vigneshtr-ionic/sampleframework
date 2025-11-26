--Altering Group_Name column size to max if it is not set to max

IF COL_LENGTH('Evaluation_Questions', 'Group_Name') IS NOT NULL
BEGIN
   ALTER TABLE Evaluation_Questions ALTER COLUMN Group_Name NVARCHAR(max);
END
GO


IF COL_LENGTH('Evaluation_Questions_Deleted', 'Group_Name') IS NOT NULL
BEGIN
   ALTER TABLE Evaluation_Questions_Deleted ALTER COLUMN Group_Name NVARCHAR(max);
END
GO