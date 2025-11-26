------------ 360 Start -------------
IF COL_LENGTH('Evaluation_Questions', 'Evaluation_Skill_Id') IS NULL
BEGIN
   ALTER TABLE Evaluation_Questions ADD Evaluation_Skill_Id INT;
END

GO

IF COL_LENGTH('Evaluation_Questions', 'Evaluation_Question_Sub_Type') IS NULL
BEGIN
   ALTER TABLE Evaluation_Questions ADD Evaluation_Question_Sub_Type INT;
END

GO

IF COL_LENGTH('Evaluation_Questions', 'Disprz_Question_Id') IS NULL
BEGIN
   ALTER TABLE Evaluation_Questions ADD Disprz_Question_Id INT;
END

GO

IF COL_LENGTH('Evaluation_Runs', 'Administred_To') IS NULL
BEGIN
   ALTER TABLE Evaluation_Runs ADD Administred_To NVARCHAR(50);
END

GO

IF COL_LENGTH('Evaluation_Runs', 'User_Attributes') IS NULL
BEGIN
   ALTER TABLE Evaluation_Runs ADD User_Attributes NVARCHAR(MAX);
END

GO

------------ 360 End -------------

------------ StandAlone Start -------------

IF COL_LENGTH('Evaluations', 'Is_Mandatory') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Is_Mandatory BIT;
END

GO

IF COL_LENGTH('Evaluations', 'Start_Date') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Start_Date DATETIME;
END

GO

IF COL_LENGTH('Evaluations', 'End_Date') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD End_Date DATETIME;
END

GO

IF COL_LENGTH('Evaluations', 'Targeted_At') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Targeted_At INT;
END

GO

IF COL_LENGTH('Evaluations', 'Target_Criteria') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Target_Criteria VARCHAR(MAX);
END

GO

IF COL_LENGTH('Evaluation_Questions', 'Is_Mandatory') IS NULL
BEGIN
   ALTER TABLE Evaluation_Questions ADD Is_Mandatory BIT;
END

GO

IF COL_LENGTH('Evaluations', 'Is_Anonymous') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Is_Anonymous BIT;
END

GO

IF COL_LENGTH('Evaluations', 'Description') IS NULL
BEGIN
   ALTER TABLE Evaluations ADD Description VARCHAR(MAX);
END

GO

------------ StandAlone End -------------