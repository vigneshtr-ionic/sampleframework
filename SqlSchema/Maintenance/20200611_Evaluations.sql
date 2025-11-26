IF OBJECT_ID ('Evaluations', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluations
	(
		Evaluation_Id INT IDENTITY(1,1) PRIMARY KEY,
		Evaluation_Name NVARCHAR(150) NOT NULL,
		Status INT NOT NULL,
		Evaluation_Type INT NOT NULL,
		Evaluation_Entity_Id INT NOT NULL,
		Evaluation_Sub_Entity_Id INT,
		Evaluation_Recurrence INT NOT NULL,
		TypeFormId VARCHAR(100),
		Created_On DATETIME,
		Updated_On DATETIME
	)
END
GO


IF OBJECT_ID ('Evaluation_Runs', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Runs
	(
		Evaluation_Run_Id INT IDENTITY(1,1) PRIMARY KEY,
		Evaluation_Id INT FOREIGN KEY REFERENCES Evaluations(Evaluation_Id),
		Evaluation_Run_Entity_Id INT,
		Evaluation_Run_Description NVARCHAR(200),
		Evaluation_Run_Type INT NOT NULL,
		Evaluation_Run_Launch_Date DATETIME NOT NULL,
		Audience_Count INT,
		Audience_Completed INT,
		Updated_On DATETIME
	)
END
GO



IF OBJECT_ID ('Evaluation_Questions', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Questions
	(
		Evaluation_Question_Id INT IDENTITY(1,1) PRIMARY KEY,
		External_Question_Id NVARCHAR(100),
		Evaluation_Id INT NOT NULL,
		Evaluation_Category INT,
		Evaluation_Question NVARCHAR(MAX) NOT NULL,
		Evaluation_Question_Type INT NOT NULL,
		Points DECIMAL(18,5),
		Choices NVARCHAR(MAX),
		Group_Name NVARCHAR(200),
		Updated_On DATETIME
	)
END
GO



IF OBJECT_ID ('Evaluation_Audiences', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Audiences
	(
		Evaluation_Audience_Id INT IDENTITY(1,1) PRIMARY KEY,
		Evaluation_Id INT FOREIGN KEY REFERENCES Evaluations(Evaluation_Id),
		Evaluation_Run_Id INT FOREIGN KEY REFERENCES Evaluation_Runs(Evaluation_Run_Id),
		Evaluator_User_Id INT FOREIGN KEY REFERENCES Users(User_Id),
		Evaluatee_User_Id INT FOREIGN KEY REFERENCES Users(User_Id),
		Evaluation_Category INT,
		Evaluation_Status INT NOT NULL,
		Updated_On DATETIME
	)
END
GO


IF OBJECT_ID ('Evaluation_Responses', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Responses
	(
		Evaluation_Response_Id BIGINT IDENTITY(1,1),
		Evaluation_Id INT FOREIGN KEY REFERENCES Evaluations(Evaluation_Id),
		Evaluation_Run_Id INT FOREIGN KEY REFERENCES Evaluation_Runs(Evaluation_Run_Id),
		Evaluator_User_Id INT FOREIGN KEY REFERENCES Users(User_Id),
		Evaluatee_User_Id INT FOREIGN KEY REFERENCES Users(User_Id),
		Evaluation_Question_Id INT,
		External_Question_Id NVARCHAR(100),
		Points DECIMAL(18,5),
		Yes_Or_No BIT,
		Choice NVARCHAR(100),
		Response_Text NVARCHAR(MAX),
		Updated_On DATETIME
	)
END
GO



IF OBJECT_ID ('Evaluation_Aggregations', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Aggregations
	(
		Evaluation_Aggregation_Id BIGINT IDENTITY(1,1) PRIMARY KEY,
		Evaluation_Id INT FOREIGN KEY REFERENCES Evaluations(Evaluation_Id),
		Evaluation_Run_Id INT,
		Evaluation_Question_Id INT FOREIGN KEY REFERENCES Evaluation_Questions(Evaluation_Question_Id),
		External_Question_Id NVARCHAR(100),
		Aggregation_Type INT NOT NULL,
		Aggregation_Value DECIMAL(18,5),
		Choices NVARCHAR(MAX),
		Updated_On DATETIME
	)
END
GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluations_Evaluation_Entity_Id_Evaluation_Sub_Entity_Id' AND object_id = OBJECT_ID('Evaluations')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluations_Evaluation_Entity_Id_Evaluation_Sub_Entity_Id ON Evaluations
	(
		Evaluation_Entity_Id ASC,
		Evaluation_Sub_Entity_Id ASC
	)
END

GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluation_Runs_Evaluation_Run_Entity_Id' AND object_id = OBJECT_ID('Evaluation_Runs')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluation_Runs_Evaluation_Run_Entity_Id ON Evaluation_Runs
	(
		Evaluation_Run_Entity_Id ASC
	)
END

GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluation_Runs_Evaluation_Id' AND object_id = OBJECT_ID('Evaluation_Runs')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluation_Runs_Evaluation_Id ON Evaluation_Runs
	(
		Evaluation_Id ASC
	)
END

GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluation_Questions_Evaluation_Question_Id_External_Question_Id' AND object_id = OBJECT_ID('Evaluation_Questions')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluation_Questions_Evaluation_Question_Id_External_Question_Id ON Evaluation_Questions
	(
		Evaluation_Question_Id ASC,
		External_Question_Id ASC
	)
END

GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluation_Responses_Evaluation_Id_Evaluation_Run_Id_Evaluator_User_Id_Evaluatee_User_Id' AND object_id = OBJECT_ID('Evaluation_Responses')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluation_Responses_Evaluation_Id_Evaluation_Run_Id_Evaluator_User_Id_Evaluatee_User_Id ON Evaluation_Responses
	(
		Evaluation_Id ASC,
		Evaluation_Run_Id ASC,
		Evaluator_User_Id ASC,
		Evaluatee_User_Id ASC
	)
END

GO

IF NOT EXISTS
(
	SELECT * FROM sys.indexes WHERE name='NclIndx_Evaluation_Aggregations_Evaluation_Id_Evaluation_Run_Id_Evaluation_Question_Id_External_Question_Id' AND object_id = OBJECT_ID('Evaluation_Aggregations')
)
BEGIN
	CREATE NONCLUSTERED INDEX NclIndx_Evaluation_Aggregations_Evaluation_Id_Evaluation_Run_Id_Evaluation_Question_Id_External_Question_Id ON Evaluation_Aggregations
	(
		Evaluation_Id ASC,
		Evaluation_Run_Id ASC,
		Evaluation_Question_Id ASC,
		External_Question_Id ASC
	)
END

GO