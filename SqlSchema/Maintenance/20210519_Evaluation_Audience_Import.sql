IF OBJECT_ID ('Evaluation_Audiences_Import', 'U') IS NULL
BEGIN
	CREATE TABLE Evaluation_Audiences_Import
	(
		Evaluation_Audience_Import_Id INT IDENTITY(1,1) PRIMARY KEY,
		Evaluation_Id INT FOREIGN KEY REFERENCES Evaluations(Evaluation_Id),
		Evaluator_User_Id INT FOREIGN KEY REFERENCES Users(User_Id),
		Evaluatee_User_Id INT FOREIGN KEY REFERENCES Users(User_Id),
		Evaluation_Category INT,
		Audience_Import_type INT,
		Persona_Mapping_Id INT,
		Updated_On DATETIME
	)
END
GO