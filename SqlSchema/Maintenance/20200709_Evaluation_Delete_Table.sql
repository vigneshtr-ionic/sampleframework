IF OBJECT_ID ('Evaluations_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluations_Deleted
	(
		Evaluation_Id INT,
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


IF OBJECT_ID ('Evaluation_Runs_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Runs_Deleted
	(
		Evaluation_Run_Id INT,
		Evaluation_Id INT,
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



IF OBJECT_ID ('Evaluation_Questions_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Questions_Deleted
	(
		Evaluation_Question_Id INT,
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



IF OBJECT_ID ('Evaluation_Audiences_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Audiences_Deleted
	(
		Evaluation_Audience_Id INT,
		Evaluation_Id INT,
		Evaluation_Run_Id INT,
		Evaluator_User_Id INT,
		Evaluatee_User_Id INT,
		Evaluation_Category INT,
		Evaluation_Status INT NOT NULL,
		Updated_On DATETIME
	)
END
GO


IF OBJECT_ID ('Evaluation_Responses_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Responses_Deleted
	(
		Evaluation_Response_Id BIGINT,
		Evaluation_Id INT,
		Evaluation_Run_Id INT,
		Evaluator_User_Id INT,
		Evaluatee_User_Id INT,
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



IF OBJECT_ID ('Evaluation_Aggregations_Deleted', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Aggregations_Deleted
	(
		Evaluation_Aggregation_Id BIGINT,
		Evaluation_Id INT,
		Evaluation_Run_Id INT,
		Evaluation_Question_Id INT,
		External_Question_Id NVARCHAR(100),
		Aggregation_Type INT NOT NULL,
		Aggregation_Value DECIMAL(18,5),
		Choices NVARCHAR(MAX),
		Updated_On DATETIME
	)
END
GO