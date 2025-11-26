ALTER TABLE dbo.User_Collection ADD
	Salt_String nvarchar(250) NOT NULL CONSTRAINT DF_User_Collection_Salt_String DEFAULT ''