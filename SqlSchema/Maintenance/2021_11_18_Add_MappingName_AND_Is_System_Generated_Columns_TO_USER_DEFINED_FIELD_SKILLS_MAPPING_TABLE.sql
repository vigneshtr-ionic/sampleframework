IF COL_LENGTH('User_Defined_Fields_Skills_Mapping', 'Mapping_Name')  IS NULL
BEGIN
	ALTER TABLE User_Defined_Fields_Skills_Mapping
		ADD Mapping_Name  NVARCHAR(200) NULL DEFAULT ''
END
GO

IF COL_LENGTH('User_Defined_Fields_Skills_Mapping_DELETED', 'Mapping_Name')  IS NULL
BEGIN
	ALTER TABLE User_Defined_Fields_Skills_Mapping_DELETED
		ADD Mapping_Name  NVARCHAR(200) NULL DEFAULT ''
END
GO

IF COL_LENGTH('User_Defined_Fields_Skills_Mapping', 'Is_System_Generated')  IS NULL
BEGIN
	ALTER TABLE User_Defined_Fields_Skills_Mapping
		ADD Is_System_Generated  BIT DEFAULT 0
END
GO

IF COL_LENGTH('User_Defined_Fields_Skills_Mapping_DELETED', 'Is_System_Generated') IS NULL
BEGIN
	ALTER TABLE User_Defined_Fields_Skills_Mapping_DELETED
		ADD Is_System_Generated  BIT DEFAULT 0
END
GO
