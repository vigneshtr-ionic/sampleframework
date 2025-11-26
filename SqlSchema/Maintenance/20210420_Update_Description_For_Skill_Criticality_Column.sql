DECLARE @v sql_variant
SET @v = N'1 - LOW, 2 - MODERATE, 3 - HIGH,NULL - Default'
EXECUTE sp_updateextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'UDFS_Mapping_Skill_Associations', N'COLUMN', N'Skill_Criticality'
GO

DECLARE @v sql_variant
SET @v = N'1 - LOW, 2 - MODERATE, 3 - HIGH,NULL - Default'
EXECUTE sp_updateextendedproperty N'MS_Description', @v, N'SCHEMA', N'dbo', N'TABLE', N'UDFS_Mapping_Skill_Associations_DELETED', N'COLUMN', N'Skill_Criticality'
GO