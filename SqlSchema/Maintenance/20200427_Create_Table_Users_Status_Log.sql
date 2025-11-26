IF OBJECT_ID ('Users_Status_Log', 'U') IS NULL
BEGIN
   CREATE TABLE Users_Status_Log 
   (
		Global_Row_Id TIMESTAMP NOT NULL PRIMARY KEY,
		User_Id INT NOT NULL,
		Old_User_Status INT NOT NULL,
		New_User_Status INT NOT NULL,
		Changed_On DATETIME,
		Updated_On DATETIME
	);
END

GO