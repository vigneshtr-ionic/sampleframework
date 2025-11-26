IF COL_LENGTH('UDFS_Mapping_Skill_Associations', 'Skill_Criticality') IS NULL
BEGIN
Alter Table UDFS_Mapping_Skill_Associations
Add Skill_Criticality INT;


DECLARE @v sql_variant
SET @v = N'1 - LOW, 2 - MEDIUM, 3 - HIGH, Default - NULL'
EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'UDFS_Mapping_Skill_Associations', N'COLUMN', N'Skill_Criticality'

END
GO

IF COL_LENGTH('UDFS_Mapping_Skill_Associations_DELETED', 'Skill_Criticality') IS NULL
BEGIN
Alter Table UDFS_Mapping_Skill_Associations_DELETED
Add Skill_Criticality INT;

DECLARE @v sql_variant
SET @v = N'1 - LOW, 2 - MEDIUM, 3 - HIGH, Default - NULL'
EXECUTE sp_addextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'UDFS_Mapping_Skill_Associations_DELETED', N'COLUMN', N'Skill_Criticality'

END
GO
