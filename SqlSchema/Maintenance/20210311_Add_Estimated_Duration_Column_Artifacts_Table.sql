IF COL_LENGTH('Artifacts', 'Estimated_Duration_Seconds') IS NULL
BEGIN
    Alter table Artifacts add Estimated_Duration_Seconds int not null default(0);
END
GO

IF COL_LENGTH('Artifacts_DELETED', 'Estimated_Duration_Seconds') IS NULL
BEGIN
    Alter table Artifacts_DELETED add Estimated_Duration_Seconds int;
END
GO