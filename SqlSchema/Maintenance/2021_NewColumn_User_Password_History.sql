IF COL_LENGTH('User_Password_History', 'Attribute_Updated') IS NULL
BEGIN
	ALTER TABLE dbo.User_Password_History ADD
		Attribute_Updated nvarchar(150) NOT NULL CONSTRAINT DF_User_Password_History_Attribute_Updated DEFAULT N'Password'
	ALTER TABLE dbo.User_Password_History SET (LOCK_ESCALATION = TABLE)
END
GO

IF COL_LENGTH('User_Password_History_Deleted', 'Attribute_Updated') IS NULL
BEGIN
	ALTER TABLE dbo.User_Password_History_Deleted ADD
		Attribute_Updated nvarchar(150) NOT NULL CONSTRAINT DF_User_Password_History_Deleted_Attribute_Updated DEFAULT N'Password'
	ALTER TABLE dbo.User_Password_History_Deleted SET (LOCK_ESCALATION = TABLE)
END
GO

