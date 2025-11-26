IF COL_LENGTH('Artifacts', 'Artifact_Name') IS NULL
BEGIN
    Alter table Artifacts add Artifact_Name nvarchar(500) null;
END
GO

IF COL_LENGTH('Artifacts_DELETED', 'Artifact_Name') IS NULL
BEGIN
    Alter table Artifacts_DELETED add Artifact_Name nvarchar(500) null;
END
GO