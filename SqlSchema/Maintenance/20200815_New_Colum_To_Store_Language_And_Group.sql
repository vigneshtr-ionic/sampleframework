IF COL_LENGTH('Module_Activities_Mapping', 'Mapping_Meta_Data') IS NULL
BEGIN
Alter Table Module_Activities_Mapping
Add Mapping_Meta_Data VARCHAR(MAX);
END
GO

IF COL_LENGTH('Module_Activities_Mapping_DELETED', 'Mapping_Meta_Data') IS NULL
BEGIN
Alter Table Module_Activities_Mapping_DELETED
Add Mapping_Meta_Data VARCHAR(MAX);
END
GO