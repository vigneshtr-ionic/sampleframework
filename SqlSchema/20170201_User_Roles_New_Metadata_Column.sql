BEGIN TRANSACTION
GO
ALTER TABLE dbo.User_Roles ADD
	User_Role_Context_Metadata nvarchar(300) NULL
GO
ALTER TABLE dbo.User_Roles_DELETED ADD
	User_Role_Context_Metadata nvarchar(300) NULL
GO
COMMIT
