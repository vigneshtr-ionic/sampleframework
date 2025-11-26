ALTER TABLE dbo.Organization_Information ADD
	Email_From_Address nvarchar(150) NOT NULL CONSTRAINT DF_Organization_Information_Email_From_Address DEFAULT N'apps@heuristix.in'
GO
ALTER TABLE dbo.Organization_Information SET (LOCK_ESCALATION = TABLE)
GO