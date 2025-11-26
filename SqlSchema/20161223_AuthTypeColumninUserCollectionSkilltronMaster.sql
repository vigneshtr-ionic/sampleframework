ALTER TABLE dbo.User_Collection ADD
	Auth_Type int NOT NULL CONSTRAINT DF_User_Collection_Auth_Type DEFAULT 1
GO
ALTER TABLE dbo.User_Collection SET (LOCK_ESCALATION = TABLE)
GO
COMMIT