GO

IF COL_LENGTH('Modules','Module_Cost') is null
BEGIN
  ALTER TABLE Modules ADD Module_Cost DECIMAL(18,2) NULL
END

IF COL_LENGTH('Modules_Archive','Module_Cost') is null
BEGIN
  ALTER TABLE Modules_Archive ADD Module_Cost DECIMAL(18,2) NULL
END

IF COL_LENGTH('Modules_DELETED','Module_Cost') is null
BEGIN
  ALTER TABLE Modules_DELETED ADD Module_Cost DECIMAL(18,2) NULL
END

GO