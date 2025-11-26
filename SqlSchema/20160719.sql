/* To prevent any potential data loss issues, you should review this script in detail before running it outside the context of the database designer.*/
BEGIN TRANSACTION
SET QUOTED_IDENTIFIER ON
SET ARITHABORT ON
SET NUMERIC_ROUNDABORT OFF
SET CONCAT_NULL_YIELDS_NULL ON
SET ANSI_NULLS ON
SET ANSI_PADDING ON
SET ANSI_WARNINGS ON
COMMIT
BEGIN TRANSACTION
GO
ALTER TABLE dbo.Document_Activity_Details ADD
	Is_Downloadable bit NULL
GO
ALTER TABLE dbo.Document_Activity_Details ADD CONSTRAINT
	DF_Document_Activity_Details_Is_Downloadable DEFAULT 1 FOR Is_Downloadable
GO
ALTER TABLE dbo.Document_Activity_Details SET (LOCK_ESCALATION = TABLE)
GO
COMMIT


Update DOcument_Activity_Details set Is_Downloadable = 1
GO

/* To prevent any potential data loss issues, you should review this script in detail before running it outside the context of the database designer.*/
BEGIN TRANSACTION
SET QUOTED_IDENTIFIER ON
SET ARITHABORT ON
SET NUMERIC_ROUNDABORT OFF
SET CONCAT_NULL_YIELDS_NULL ON
SET ANSI_NULLS ON
SET ANSI_PADDING ON
SET ANSI_WARNINGS ON
COMMIT
BEGIN TRANSACTION
GO
ALTER TABLE dbo.Document_Activity_Details_DELETED ADD
	Is_Downloadable bit NULL
GO
ALTER TABLE dbo.Document_Activity_Details_DELETED ADD CONSTRAINT
	DF_Document_Activity_Details_DELETED_Is_Downloadable DEFAULT 1 FOR Is_Downloadable
GO
ALTER TABLE dbo.Document_Activity_Details_DELETED SET (LOCK_ESCALATION = TABLE)
GO
COMMIT

Update Document_Activity_Details_DELETED set Is_Downloadable = 1
GO