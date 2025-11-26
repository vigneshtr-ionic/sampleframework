IF COL_LENGTH('Artifacts', 'Artifact_Provider') IS NULL
BEGIN
    Alter table Artifacts add Artifact_Provider nvarchar(300) null;
END
GO

IF COL_LENGTH('Artifacts', 'Artifact_Provider_Type') IS NULL
BEGIN
    Alter table Artifacts add Artifact_Provider_Type nvarchar(300) null;
END
GO

IF COL_LENGTH('Artifacts_DELETED', 'Artifact_Provider_Type') IS NULL
BEGIN
    Alter table Artifacts_DELETED add Artifact_Provider_Type nvarchar(300) null;
END
GO

IF OBJECT_ID('Constants_Artifact_Providers') IS NULL
BEGIN
	CREATE TABLE Constants_Artifact_Providers
	(
		Provider_Id int NOT NULL,
		Provider_Code nvarchar(100) NOT NULL,
		Provider_Name nvarchar(300) NOT NULL,
		Provider_Type nvarchar(100) NOT NULL,
		Primary key (Provider_Id),
		Unique (Provider_Name, Provider_Type)
	)
END
GO 

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'forbes')
BEGIN
	INSERT INTO Constants_Artifact_Providers (Provider_Id, Provider_Code, Provider_Name, Provider_Type) VALUES (60000, 'forbes', 'Forbes', 'Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'mckinsey')
BEGIN
	INSERT INTO Constants_Artifact_Providers (Provider_Id, Provider_Code, Provider_Name, Provider_Type) VALUES (60001, 'mckinsey', 'McKinsey', 'Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'fb')
BEGIN
	INSERT INTO Constants_Artifact_Providers (Provider_Id, Provider_Code, Provider_Name, Provider_Type) VALUES (60002, 'fb', 'Facebook', 'Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'harvardbusiness')
BEGIN
	INSERT INTO Constants_Artifact_Providers (Provider_Id, Provider_Code, Provider_Name, Provider_Type) VALUES (60003, 'harvardbusiness', 'Harvard Business', 'Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'ey')
BEGIN
	INSERT INTO Constants_Artifact_Providers (Provider_Id, Provider_Code, Provider_Name, Provider_Type) VALUES (60004, 'ey', 'Ernst & Young', 'Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'google')
BEGIN
	INSERT INTO Constants_Artifact_Providers (Provider_Id, Provider_Code, Provider_Name, Provider_Type) VALUES (60005, 'google', 'Google', 'Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'scienceofpeople')
BEGIN
	INSERT INTO Constants_Artifact_Providers (Provider_Id, Provider_Code, Provider_Name, Provider_Type) VALUES (60006, 'scienceofpeople', 'Science of People', 'Article')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'ted')
BEGIN
	INSERT INTO Constants_Artifact_Providers (Provider_Id, Provider_Code, Provider_Name, Provider_Type) VALUES (60007, 'ted', 'TED', 'Video')
END
GO

IF NOT EXISTS(Select 1 from Constants_Artifact_Providers where Provider_Code = 'goalcast')
BEGIN
	INSERT INTO Constants_Artifact_Providers (Provider_Id, Provider_Code, Provider_Name, Provider_Type) VALUES (60008, 'goalcast', 'Goalcast', 'Video')
END
GO