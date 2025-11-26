IF OBJECT_ID ('Learning_Context_User_Mapping', 'U') IS NULL
BEGIN
   CREATE TABLE Learning_Context_User_Mapping 
   (
		Global_Row_Id TIMESTAMP NOT NULL PRIMARY KEY,
		Context_Id INT NOT NULL,
		Context_Type INT NOT NULL,
		User_Id INT NOT NULL,
		Updated_On DATETIME
	);
END
GO

EXEC sp_addextendedproperty 'MS_Description', '1 - Module Publishing', 'schema', dbo, 'table', 'Learning_Context_User_Mapping', 'column', Context_Type

IF OBJECT_ID ('Learning_Context_User_Mapping_DELETED', 'U') IS NULL
BEGIN
   CREATE TABLE Learning_Context_User_Mapping_DELETED 
   (
		Global_Row_Id TIMESTAMP NOT NULL PRIMARY KEY,
		Context_Id INT NOT NULL,
		Context_Type INT NOT NULL,
		User_Id INT NOT NULL,
		Updated_On DATETIME
	);
END
GO