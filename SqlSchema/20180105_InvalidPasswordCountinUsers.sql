ALTER TABLE dbo.Users ADD
	Invalid_Password_Count int NOT NULL CONSTRAINT DF_Users_Invalid_Password_Count DEFAULT 0

GO

ALTER TABLE dbo.Users_DELETED ADD
	Invalid_Password_Count int NOT NULL CONSTRAINT DF_Users_DELETED_Invalid_Password_Count DEFAULT 0
GO