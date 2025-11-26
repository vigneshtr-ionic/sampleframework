IF COL_LENGTH('Modules', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Modules]
		ADD [Created_On] [DATETIME] NOT NULL DEFAULT GETUTCDATE();
END
GO

UPDATE [dbo].[Modules]
	SET [Created_On] = [Updated_On]
GO

IF COL_LENGTH('Modules_DELETED', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Modules_DELETED]
		ADD [Created_On] [DATETIME] NOT NULL DEFAULT GETUTCDATE();
END
GO

UPDATE [dbo].[Modules_DELETED]
	SET [Created_On] = [Updated_On]
GO
