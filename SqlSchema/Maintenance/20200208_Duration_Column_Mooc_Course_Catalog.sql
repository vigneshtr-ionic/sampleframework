/* To prevent any potential data loss issues, you should review this script in detail before running it outside the context of the database designer.*/
IF COL_LENGTH('MOOC_Course_Catalog', 'Course_Duration') IS NULL
BEGIN
ALTER TABLE dbo.MOOC_Course_Catalog ADD
	Course_Duration int NOT NULL CONSTRAINT DF_MOOC_Course_Catalog_Course_Duration DEFAULT 0

ALTER TABLE dbo.MOOC_Course_Catalog SET (LOCK_ESCALATION = TABLE)
END
GO