ALTER TABLE UDFS_Mapping_Skill_Associations
ADD CONSTRAINT UK_Skill_Mapping_Associations UNIQUE (Mapping_Id, Skill_Id);
GO
