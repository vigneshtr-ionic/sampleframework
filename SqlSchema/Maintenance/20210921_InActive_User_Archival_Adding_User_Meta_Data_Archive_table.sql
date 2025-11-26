IF OBJECT_ID ('User_Meta_Data_Archive', 'U') IS NULL
BEGIN
select top 0 * into User_Meta_Data_Archive from User_Meta_Data

ALTER TABLE User_Meta_Data_Archive add Archived_On DATETIME
END

GO

IF OBJECT_ID ('Skill_Users_Mapping_Archive', 'U') IS NULL
BEGIN
select top 0 * into Skill_Users_Mapping_Archive from Skill_Users_Mapping

ALTER TABLE Skill_Users_Mapping_Archive add Archived_On DATETIME
END

GO

IF OBJECT_ID ('Journey_User_Summary_Archive', 'U') IS NULL
BEGIN
select top 0 * into Journey_User_Summary_Archive from Journey_User_Summary

ALTER TABLE Journey_User_Summary_Archive add Archived_On DATETIME
END

GO

IF COL_LENGTH('Users', 'Is_Archived') IS NULL
BEGIN
	ALTER TABLE Users 
    ADD Is_Archived BIT NULL
END

GO

IF COL_LENGTH('Users_DELETED', 'Is_Archived') IS NULL
BEGIN
	ALTER TABLE Users_DELETED 
    ADD Is_Archived BIT NULL
END
GO










