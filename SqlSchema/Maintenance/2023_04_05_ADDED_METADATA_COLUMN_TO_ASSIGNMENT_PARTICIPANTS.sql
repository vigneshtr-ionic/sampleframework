/*
   5th April 2023 
   Database: Skilltron_DEVLMS
   Application: 
*/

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
ALTER TABLE dbo.Assignment_Participants ADD
	Participant_Metadata NVARCHAR(MAX) NULL
GO
ALTER TABLE dbo.Assignment_Participants SET (LOCK_ESCALATION = TABLE)
GO
COMMIT

/*
   5th April 2023 
   Database: Skilltron_DEVLMS
   Application: 
*/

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
ALTER TABLE dbo.Assignment_Participants_deleted ADD
	Participant_Metadata NVARCHAR(MAX) NULL
GO
ALTER TABLE dbo.Assignment_Participants_deleted SET (LOCK_ESCALATION = TABLE)
GO
COMMIT
