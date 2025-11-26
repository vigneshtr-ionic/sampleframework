IF OBJECT_ID ('Module_UnEnrollment_Log', 'U') IS NULL
BEGIN
CREATE TABLE Module_UnEnrollment_Log
(
	Module_Id INT NOT NULL,
	User_Id INT NOT NULL,
	Unenrolled_By INT NOT NULL,
	Unenrolment_Context INT NOT NULL,
	Updated_On DATETIME DEFAULT GETUTCDATE()
)
END
GO
