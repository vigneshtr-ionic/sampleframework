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
ALTER TABLE dbo.Organization_Information ADD
	Email_Title nvarchar(150) NOT NULL CONSTRAINT DF_Organization_Information_Email_Title DEFAULT N'Learntron'
GO
ALTER TABLE dbo.Organization_Information SET (LOCK_ESCALATION = TABLE)
GO
COMMIT
