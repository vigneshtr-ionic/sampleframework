IF COL_LENGTH('Skill_Users_Mapping', 'Meta_Data') IS NULL
	BEGIN
		ALTER TABLE Skill_Users_Mapping 
		ADD Meta_Data NVARCHAR(MAX) default N'{}'
	END
GO

IF COL_LENGTH('Skill_Users_Mapping_DELETED', 'Meta_Data') IS NULL
	BEGIN
		ALTER TABLE Skill_Users_Mapping_DELETED 
		ADD Meta_Data NVARCHAR(MAX) default N'{}'
	END
GO