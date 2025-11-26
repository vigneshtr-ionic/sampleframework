IF COL_LENGTH('Programs', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Programs]
		ADD [Created_On] [datetime] NOT NULL DEFAULT getutcdate();
END
GO

UPDATE [dbo].[Programs]
	SET [Created_On] = [Updated_On]
GO

IF COL_LENGTH('Programs_DELETED', 'Created_On') IS NULL
BEGIN
	ALTER TABLE [dbo].[Programs_DELETED]
		ADD [Created_On] [datetime] NOT NULL DEFAULT getutcdate();
END
GO

UPDATE [dbo].[Programs_DELETED]
	SET [Created_On] = [Updated_On]
GO
