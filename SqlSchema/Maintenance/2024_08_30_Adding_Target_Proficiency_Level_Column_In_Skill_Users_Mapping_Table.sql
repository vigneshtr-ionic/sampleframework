IF COL_LENGTH('Skill_Users_Mapping','Target_Proficiency_Level') IS NULL
BEGIN
  ALTER TABLE Skill_Users_Mapping ADD Target_Proficiency_Level INT NULL
END
GO

IF COL_LENGTH('Skill_Users_Mapping_DELETED','Target_Proficiency_Level') IS NULL
BEGIN
  ALTER TABLE Skill_Users_Mapping_DELETED ADD Target_Proficiency_Level INT NULL
END
GO
