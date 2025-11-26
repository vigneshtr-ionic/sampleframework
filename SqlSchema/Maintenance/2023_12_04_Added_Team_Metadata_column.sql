IF COL_LENGTH('Teams','Team_Metadata') is null
BEGIN 
	ALTER TABLE Teams Add Team_Metadata NVARCHAR(MAX) NULL
END 

IF COL_LENGTH('Teams_deleted','Team_Metadata') is null
BEGIN 
	ALTER TABLE Teams_deleted Add Team_Metadata NVARCHAR(MAX) NULL
END 

GO