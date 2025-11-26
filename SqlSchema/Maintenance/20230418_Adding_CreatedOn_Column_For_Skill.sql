IF COL_LENGTH('Skills', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Skills]
		ADD [Created_On] [DATETIME] NOT NULL DEFAULT GETUTCDATE();
END
GO

UPDATE [dbo].[Skills]
	SET [Created_On] = [Updated_On]
GO

IF COL_LENGTH('Skills_DELETED', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Skills_DELETED]
		ADD [Created_On] [DATETIME] NOT NULL DEFAULT GETUTCDATE();
END
GO

UPDATE [dbo].[Skills_DELETED]
	SET [Created_On] = [Updated_On]
GO
