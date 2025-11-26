ALTER TABLE dbo.Users ADD
	Salt_String nvarchar(250) NOT NULL CONSTRAINT DF_Users_Salt_String DEFAULT ''
GO

ALTER TABLE dbo.Users_DELETED ADD
	Salt_String nvarchar(250) NOT NULL CONSTRAINT DF_Users_DELETED_Salt_String DEFAULT ''
GO