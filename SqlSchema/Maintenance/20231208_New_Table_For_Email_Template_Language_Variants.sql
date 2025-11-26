IF OBJECT_ID ('Email_Type_Language_Variants', 'U') IS NULL
BEGIN
	CREATE TABLE Email_Type_Language_Variants
	(
		Email_Type_Id INT FOREIGN KEY REFERENCES Constants_Email_Types(Email_Type_Id),
		Language_Code NVARCHAR(20),
		Template_File_Path NVARCHAR(1000),
		Email_Subject NVARCHAR(MAX),
		Email_Header_Text NVARCHAR(MAX),
		Email_Footer_Text NVARCHAR(MAX),
		Created_On DATETIME,
		Updated_On DATETIME
	)
	ALTER TABLE Email_Type_Language_Variants ADD CONSTRAINT unq_t_emailtype_language UNIQUE (Email_Type_Id, Language_Code);
END
GO