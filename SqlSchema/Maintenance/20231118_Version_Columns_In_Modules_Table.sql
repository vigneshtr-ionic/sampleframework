GO
IF COL_LENGTH('Modules','Parent_Module_Id') is null
BEGIN
  ALTER TABLE Modules 
  ADD 
  Parent_Module_Id INT,
  FOREIGN KEY ([Parent_Module_Id])
                REFERENCES [dbo].[Modules] ([Module_Id])
END

IF COL_LENGTH('Modules','Version_Number') is null
BEGIN
  ALTER TABLE Modules ADD Version_Number INT 
END

IF COL_LENGTH('Modules','Version_Name') is null
BEGIN
  ALTER TABLE Modules ADD Version_Name NVARCHAR(200)
END

IF COL_LENGTH('Modules','Latest_Version_Id') is null
BEGIN
  ALTER TABLE Modules ADD Latest_Version_Id INT
END

GO

GO
IF COL_LENGTH('Modules_DELETED','Parent_Module_Id') is null
BEGIN
  ALTER TABLE Modules_DELETED ADD Parent_Module_Id INT
END

IF COL_LENGTH('Modules_DELETED','Version_Number') is null
BEGIN
  ALTER TABLE Modules_DELETED ADD Version_Number INT 
END

IF COL_LENGTH('Modules_DELETED','Version_Name') is null
BEGIN
  ALTER TABLE Modules_DELETED ADD Version_Name NVARCHAR(200)
END

IF COL_LENGTH('Modules_DELETED','Latest_Version_Id') is null
BEGIN
  ALTER TABLE Modules_DELETED ADD Latest_Version_Id INT
END

GO

GO
IF COL_LENGTH('Modules_Archive','Parent_Id') is null
BEGIN
  ALTER TABLE Modules_Archive ADD Parent_Id INT
END

IF COL_LENGTH('Modules_Archive','Version_Number') is null
BEGIN
  ALTER TABLE Modules_Archive ADD Version_Number INT 
END

IF COL_LENGTH('Modules_Archive','Version_Name') is null
BEGIN
  ALTER TABLE Modules_Archive ADD Version_Name NVARCHAR(200)
END

IF COL_LENGTH('Modules_Archive','Latest_Version_Id') is null
BEGIN
  ALTER TABLE Modules_Archive ADD Latest_Version_Id INT
END

GO