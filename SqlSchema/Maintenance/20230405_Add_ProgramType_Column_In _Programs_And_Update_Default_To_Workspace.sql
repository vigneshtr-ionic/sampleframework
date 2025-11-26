IF COL_LENGTH('Programs', 'Program_Type') IS NULL
BEGIN
	ALTER TABLE Programs ADD Program_Type INT NOT NULL CONSTRAINT DF_Programs_Program_Type DEFAULT 1
END
GO

EXEC sp_addextendedproperty 'MS_Description', '1 - Workspaces, 2 - Skill Family', 'schema', dbo, 'table', 'Programs', 'column', Program_Type

IF COL_LENGTH('Programs_DELETED', 'Program_Type') IS NULL
BEGIN
	ALTER TABLE Programs_DELETED ADD Program_Type INT NOT NULL CONSTRAINT DF_Programs_DELETED_Program_Type DEFAULT 1
END
GO